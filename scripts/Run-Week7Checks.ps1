param(
    [string]$BaseUrl = 'http://127.0.0.1:5187',
    [ValidateSet('Debug','Release')][string]$Configuration = 'Release',
    [ValidateSet('Development','Production')][string]$Environment = 'Development',
    [switch]$DisableLocalAdminRegistration,
    [switch]$Swagger
)
$ErrorActionPreference = 'Stop'
$projectDir = Join-Path (Split-Path $PSScriptRoot -Parent) '23DTHB5_HuynhQuangKiet'
$logDir = Join-Path (Split-Path $PSScriptRoot -Parent) '.artifacts'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$names = @('ASPNETCORE_ENVIRONMENT','ASPNETCORE_URLS','Authentication__AllowLocalAdminRegistration','JWTKey__Secret')
$previous = @{}
foreach ($name in $names) { $previous[$name] = [System.Environment]::GetEnvironmentVariable($name, 'Process') }
$server = $null
try {
    $env:ASPNETCORE_ENVIRONMENT = $Environment
    $env:ASPNETCORE_URLS = $BaseUrl
    $env:Authentication__AllowLocalAdminRegistration = (!$DisableLocalAdminRegistration).ToString()
    $random = [Security.Cryptography.RandomNumberGenerator]::Create()
    $keyBytes = New-Object byte[] 64
    $random.GetBytes($keyBytes)
    $random.Dispose()
    $env:JWTKey__Secret = [Convert]::ToBase64String($keyBytes)
    $dll = Join-Path $projectDir "bin\$Configuration\net10.0\23DTHB5_HuynhQuangKiet.dll"
    $server = Start-Process -FilePath 'dotnet' -ArgumentList ('"{0}"' -f $dll) -WorkingDirectory $projectDir -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $logDir 'server.log') -RedirectStandardError (Join-Path $logDir 'server-error.log')
    Add-Type -AssemblyName System.Net.Http
    $probe = [System.Net.Http.HttpClient]::new()
    $probe.Timeout = [TimeSpan]::FromSeconds(2)
    $ready = $false
    for ($i = 0; $i -lt 60; $i++) {
        if ($server.HasExited) { throw 'Backend exited. Inspect .artifacts/server-error.log.' }
        try { $reply = $probe.GetAsync("$BaseUrl/api/ProductApi").GetAwaiter().GetResult(); $ready = [int]$reply.StatusCode -eq 401 } catch { }
        if ($ready) { break }
        Start-Sleep -Milliseconds 250
    }
    $probe.Dispose()
    if (!$ready) { throw 'Backend did not become ready.' }
    & (Join-Path $PSScriptRoot 'Test-Week7.ps1') -BaseUrl $BaseUrl -ExpectAdminDenied:($DisableLocalAdminRegistration -or $Environment -ne 'Development')
    if ($Swagger) {
        & node (Join-Path $PSScriptRoot 'Test-Week7Swagger.cjs') $BaseUrl
        if ($LASTEXITCODE -ne 0) { throw 'Swagger UI checks failed.' }
    }
} finally {
    if ($server -and !$server.HasExited) { Stop-Process -Id $server.Id }
    foreach ($name in $names) { [System.Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process') }
}
