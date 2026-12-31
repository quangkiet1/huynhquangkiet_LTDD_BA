param([string]$BaseUrl = 'http://127.0.0.1:5187', [switch]$ExpectAdminDenied)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Net.Http
$client = [System.Net.Http.HttpClient]::new()
$client.BaseAddress = [Uri]($BaseUrl.TrimEnd('/') + '/')
$suffix = [Guid]::NewGuid().ToString('N').Substring(0,12)
$password = 'W7!' + [Guid]::NewGuid().ToString('N') + 'aA9'
$results = [System.Collections.Generic.List[object]]::new()
$nameClaim = 'http://schemas.xmlsoap.org/ws/2005/05/identity/claims/name'
$roleClaim = 'http://schemas.microsoft.com/ws/2008/06/identity/claims/role'
$createdProductId = $null
$adminToken = ''
function Request([string]$method, [string]$route, $body = $null, [string]$token = '') {
    $message = [System.Net.Http.HttpRequestMessage]::new([System.Net.Http.HttpMethod]::new($method), $route)
    if ($null -ne $body) { $message.Content = [System.Net.Http.StringContent]::new(($body | ConvertTo-Json -Depth 8), [Text.Encoding]::UTF8, 'application/json') }
    if ($token) { $message.Headers.Authorization = [System.Net.Http.Headers.AuthenticationHeaderValue]::new('Bearer', $token) }
    try {
        $response = $client.SendAsync($message).GetAwaiter().GetResult()
        $raw = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
        $data = $null
        if ($raw.StartsWith('{') -or $raw.StartsWith('[')) { $data = $raw | ConvertFrom-Json }
        return @{ Code = [int]$response.StatusCode; Data = $data }
    } finally { $message.Dispose() }
}
function Check([string]$name, $response, [int]$expected) {
    if ($response.Code -ne $expected) { throw "$name expected $expected, actual $($response.Code). Response suppressed." }
    $results.Add([pscustomobject]@{ Check = $name; Status = $response.Code; Result = 'PASS' })
}
function Registration([string]$username, [string]$role) {
    return @{username=$username; email="$username@example.invalid"; password=$password; initials='W7'; role=$role}
}
function AssertClaims([string]$token, [string]$username, [string]$role) {
    if (!$token -or $token.Split('.').Length -ne 3) { throw 'JWT missing' }
    $payload = $token.Split('.')[1].Replace('-','+').Replace('_','/')
    $payload = $payload.PadRight($payload.Length + ((4 - $payload.Length % 4) % 4), '=')
    $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($payload)) | ConvertFrom-Json
    if ($claims.$nameClaim -ne $username -or $claims.$roleClaim -isnot [string] -or $claims.$roleClaim -ne $role -or !$claims.jti -or $claims.exp -le [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() -or $claims.iss -ne 'https://localhost:7029' -or $claims.aud -ne 'https://localhost:7029') { throw 'Unexpected JWT ClaimTypes.Name/Role, issuer, audience or expiry.' }
}
try {
    Check 'Anonymous product listing' (Request GET 'api/ProductApi') 401
    if ($ExpectAdminDenied) {
        $adminName = "denied_admin_$suffix"
        Check 'Admin registration blocked outside local practice' (Request POST 'api/Authenticate/register' (Registration $adminName 'Admin')) 403
        Check 'Rejected Admin account was not created' (Request POST 'api/Authenticate/login' @{username=$adminName;password=$password}) 401
        $userName = "public_user_$suffix"
        Check 'Public User registration remains available' (Request POST 'api/Authenticate/register' (Registration $userName 'User')) 200
        $login = Request POST 'api/Authenticate/login' @{username=$userName;password=$password}
        Check 'Public User login' $login 200
        AssertClaims $login.Data.token $userName 'User'
        Check 'Public User reads products' (Request GET 'api/ProductApi' $null $login.Data.token) 200
        return
    }

    $adminName = "week7_admin_$suffix"
    $adminRegistration = Registration $adminName 'Admin'
    Check 'Register Admin via local API' (Request POST 'api/Authenticate/register' $adminRegistration) 200
    $adminLogin = Request POST 'api/Authenticate/login' @{username=$adminName;password=$password}
    Check 'Admin login' $adminLogin 200
    $adminToken = $adminLogin.Data.token
    AssertClaims $adminToken $adminName 'Admin'

    $swagger = Request GET 'swagger/v1/swagger.json'
    Check 'Swagger document' $swagger 200
    if ($swagger.Data.components.securitySchemes.Bearer.scheme -ne 'bearer' -or $swagger.Data.paths.'/api/Authenticate/me' -or $swagger.Data.paths.'/api/Authenticate/admin') { throw 'Swagger must expose only lesson Authenticate routes and Bearer support.' }
    Check 'Removed me route' (Request GET 'api/Authenticate/me') 404
    Check 'Removed admin route' (Request GET 'api/Authenticate/admin') 404

    $userName = "week7_user_$suffix"
    $registration = Registration $userName 'User'
    Check 'Register User via API' (Request POST 'api/Authenticate/register' $registration) 200
    Check 'Duplicate username rejected' (Request POST 'api/Authenticate/register' $registration) 400
    Check 'Invalid role rejected' (Request POST 'api/Authenticate/register' (Registration "badrole_$suffix" 'SuperAdmin')) 400
    Check 'Invalid email/password/initials' (Request POST 'api/Authenticate/register' @{username="bad_$suffix";email='invalid';password='a';initials='TOOLONG';role='User'}) 400
    $weakPassword = Request POST 'api/Authenticate/register' @{username="weak_$suffix";email="weak_$suffix@example.invalid";password='abcdefghi';initials='W7';role='User'}
    Check 'Identity rejects weak password' $weakPassword 400
    if (@($weakPassword.Data.errors | ForEach-Object { $_.code }) -notcontains 'PasswordRequiresDigit') { throw 'Expected UserManager password-policy errors' }
    Check 'Wrong password' (Request POST 'api/Authenticate/login' @{username=$userName;password=($password+'wrong')}) 401
    Check 'Unknown account' (Request POST 'api/Authenticate/login' @{username="missing_$suffix";password=$password}) 401
    $login = Request POST 'api/Authenticate/login' @{username=$userName;password=$password}
    Check 'User login' $login 200
    $userToken = $login.Data.token
    AssertClaims $userToken $userName 'User'
    $baseline = Request GET 'api/ProductApi' $null $adminToken
    Check 'Admin reads existing products' $baseline 200
    $baselineJson = ConvertTo-Json -InputObject @($baseline.Data | Sort-Object id) -Depth 10 -Compress
    Check 'User reads products' (Request GET 'api/ProductApi' $null $userToken) 200
    Check 'User searches products' (Request GET 'api/ProductApi/search?sortBy=desc' $null $userToken) 200
    Check 'Malformed token rejected' (Request GET 'api/ProductApi' $null 'not-a-jwt') 401
    Check 'User cannot create' (Request POST 'api/ProductApi' @{name="forbidden_$suffix";price=1} $userToken) 403

    $product = @{name="Week7 disposable $suffix";price=17.25;description='Temporary authorization check';image=$null;images=@()}
    $created = Request POST 'api/ProductApi' $product $adminToken
    Check 'Admin creates disposable product' $created 201
    $createdProductId = $created.Data.id
    if (!$createdProductId) { throw 'Created product ID missing' }
    Check 'User reads product by ID' (Request GET "api/ProductApi/$createdProductId" $null $userToken) 200
    $update = @{id=$createdProductId;name="Week7 updated $suffix";price=18.50;description='Updated authorization check';image=$null;images=@()}
    Check 'User cannot update' (Request PUT "api/ProductApi/$createdProductId" $update $userToken) 403
    Check 'User cannot delete' (Request DELETE "api/ProductApi/$createdProductId" $null $userToken) 403
    Check 'Admin updates disposable product' (Request PUT "api/ProductApi/$createdProductId" $update $adminToken) 204
    $readUpdated = Request GET "api/ProductApi/$createdProductId" $null $adminToken
    Check 'Read updated product' $readUpdated 200
    if ($readUpdated.Data.name -ne $update.name -or $readUpdated.Data.price -ne $update.price) { throw 'Product update was not persisted' }
    Check 'Admin deletes disposable product' (Request DELETE "api/ProductApi/$createdProductId" $null $adminToken) 204
    Check 'Deleted product no longer exists' (Request GET "api/ProductApi/$createdProductId" $null $adminToken) 404
    $createdProductId = $null
    $after = Request GET 'api/ProductApi' $null $adminToken
    Check 'Original products preserved' $after 200
    if ((ConvertTo-Json -InputObject @($after.Data | Sort-Object id) -Depth 10 -Compress) -ne $baselineJson) { throw 'Original product data changed' }
} finally {
    if ($createdProductId -and $adminToken) { $null = Request DELETE "api/ProductApi/$createdProductId" $null $adminToken }
    $client.Dispose()
    $results | Format-Table -AutoSize
    Write-Output "Completed $($results.Count) checks. Credentials and JWT values were not printed."
}
