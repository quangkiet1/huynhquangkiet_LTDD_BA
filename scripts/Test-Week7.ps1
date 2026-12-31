param([string]$BaseUrl = 'http://localhost:5132')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Net.Http
$client = [System.Net.Http.HttpClient]::new()
$client.BaseAddress = [Uri]($BaseUrl.TrimEnd('/') + '/')
$suffix = [Guid]::NewGuid().ToString('N').Substring(0,12)
$username = "week7_$suffix"
$password = 'W7!' + [Guid]::NewGuid().ToString('N') + 'aA9'
$results = [System.Collections.Generic.List[object]]::new()
function Request([string]$method, [string]$route, $body = $null, [string]$token = '') {
    $message = [System.Net.Http.HttpRequestMessage]::new([System.Net.Http.HttpMethod]::new($method), $route)
    if ($null -ne $body) { $message.Content = [System.Net.Http.StringContent]::new(($body | ConvertTo-Json -Depth 8), [Text.Encoding]::UTF8, 'application/json') }
    if ($token) { $message.Headers.Authorization = [System.Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer', $token) }
    $response = $client.SendAsync($message).GetAwaiter().GetResult()
    $raw = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
    $data = $null
    if ($raw.StartsWith('{') -or $raw.StartsWith('[')) { $data = $raw | ConvertFrom-Json }
    return @{ Code = [int]$response.StatusCode; Data = $data; Raw = $raw }
}
function Check([string]$name, $response, [int]$expected) {
    if ($response.Code -ne $expected) { throw "$name expected $expected, actual $($response.Code). Response body suppressed." }
    $results.Add([pscustomobject]@{ Check = $name; Status = $response.Code; Result = 'PASS' })
}
try {
    $swagger = Request GET 'swagger/v1/swagger.json'
    Check 'Swagger document' $swagger 200
    if ($swagger.Data.components.securitySchemes.Bearer.scheme -ne 'bearer') { throw 'Swagger Bearer scheme missing' }
    Check 'Anonymous protected endpoint' (Request GET 'api/Authenticate/me') 401
    Check 'Anonymous products' (Request GET 'api/ProductApi') 401
    $registration = @{ username=$username; email="$username@example.invalid"; password=$password; initials='W7'; role='Admin' }
    Check 'Register (attempted Admin role)' (Request POST 'api/Authenticate/register' $registration) 200
    Check 'Duplicate registration' (Request POST 'api/Authenticate/register' $registration) 400
    Check 'Invalid email/password/initials' (Request POST 'api/Authenticate/register' @{username="bad_$suffix";email='invalid';password='a';initials='TOOLONG'}) 400
    $weakPassword = Request POST 'api/Authenticate/register' @{username="weak_$suffix";email="weak_$suffix@example.invalid";password='abcdefghi';initials='W7'}
    Check 'Identity rejects weak password' $weakPassword 400
    if (@($weakPassword.Data.errors | ForEach-Object { $_.code }) -notcontains 'PasswordRequiresDigit') { throw 'Expected UserManager password-policy errors' }
    Check 'Wrong password' (Request POST 'api/Authenticate/login' @{username=$username;password=($password+'wrong')}) 401
    Check 'Unknown account' (Request POST 'api/Authenticate/login' @{username="missing_$suffix";password=$password}) 401
    $login = Request POST 'api/Authenticate/login' @{username=$username;password=$password}
    Check 'User login' $login 200
    $token = $login.Data.token
    if (!$token -or $token.Split('.').Length -ne 3) { throw 'JWT missing' }
    $payload = $token.Split('.')[1].Replace('-','+').Replace('_','/')
    $payload = $payload.PadRight($payload.Length + ((4 - $payload.Length % 4) % 4), '=')
    $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload)) | ConvertFrom-Json
    if (!$claims.sub -or $claims.unique_name -ne $username -or @($claims.role) -notcontains 'User' -or @($claims.role) -contains 'Admin' -or $claims.exp -le [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()) { throw 'Unexpected JWT claims/roles/expiry' }
    $me = Request GET 'api/Authenticate/me' $null $token
    Check 'Authenticated user' $me 200
    if ($me.Data.id -ne $claims.sub) { throw 'User ID claim mapping mismatch' }
    Check 'User reads products' (Request GET 'api/ProductApi' $null $token) 200
    Check 'User blocked at Admin endpoint' (Request GET 'api/Authenticate/admin' $null $token) 403
    Check 'User blocked from product writes' (Request POST 'api/ProductApi' @{name='should not be created';price=1} $token) 403
    Check 'Malformed token' (Request GET 'api/Authenticate/me' $null 'not-a-jwt') 401
    if (!$env:DevelopmentAdmin__Username -or !$env:DevelopmentAdmin__Password) { throw 'DevelopmentAdmin environment credentials required for Admin checks' }
    $admin = Request POST 'api/Authenticate/login' @{username=$env:DevelopmentAdmin__Username;password=$env:DevelopmentAdmin__Password}
    Check 'Admin login' $admin 200
    Check 'Admin endpoint' (Request GET 'api/Authenticate/admin' $null $admin.Data.token) 200
    Check 'Admin reads products' (Request GET 'api/ProductApi' $null $admin.Data.token) 200
    $results | Format-Table -AutoSize
    Write-Output "ALL $($results.Count) CHECKS PASSED. Test account: $username (User). No secrets printed."
} finally { $client.Dispose() }
