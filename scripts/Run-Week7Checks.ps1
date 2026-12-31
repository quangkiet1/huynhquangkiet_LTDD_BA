param([string]$BaseUrl = 'http://localhost:5132', [switch]$Swagger)
$ErrorActionPreference = 'Stop'
$projectDir = Join-Path (Split-Path $PSScriptRoot -Parent) '23DTHB5_HuynhQuangKiet'
$logDir = Join-Path (Split-Path $PSScriptRoot -Parent) '.artifacts'
New-Item -ItemType Directory -Path $logDir -Force | Out-Null
$names = @('ASPNETCORE_ENVIRONMENT','ASPNETCORE_URLS','DevelopmentAdmin__Enabled','DevelopmentAdmin__Username','DevelopmentAdmin__Email','DevelopmentAdmin__Password')
$previous = @{}
foreach ($name in $names) { $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process') }
$server = $null
try {
    $env:ASPNETCORE_ENVIRONMENT = 'Development'
    $env:ASPNETCORE_URLS = $BaseUrl
    $env:DevelopmentAdmin__Enabled = 'true'
    $env:DevelopmentAdmin__Username = 'week7_admin_' + [Guid]::NewGuid().ToString('N').Substring(0,12)
    $env:DevelopmentAdmin__Email = $env:DevelopmentAdmin__Username + '@example.invalid'
    $env:DevelopmentAdmin__Password = 'W7!' + [Guid]::NewGuid().ToString('N') + 'aA9'
    $dll = Join-Path $projectDir 'bin\Debug\net10.0\23DTHB5_HuynhQuangKiet.dll'
    $server = Start-Process -FilePath 'dotnet' -ArgumentList ('"{0}"' -f $dll) -WorkingDirectory $projectDir -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $logDir 'server.log') -RedirectStandardError (Join-Path $logDir 'server-error.log')
    Add-Type -AssemblyName System.Net.Http
    $probe = [System.Net.Http.HttpClient]::new()
    $ready = $false
    for ($i = 0; $i -lt 60; $i++) {
        if ($server.HasExited) { throw 'Backend exited. Inspect .artifacts/server-error.log.' }
        try { $reply = $probe.GetAsync("$BaseUrl/swagger/v1/swagger.json").GetAwaiter().GetResult(); $ready = $reply.IsSuccessStatusCode } catch { }
        if ($ready) { break }
        Start-Sleep -Milliseconds 250
    }
    $probe.Dispose()
    if (!$ready) { throw 'Backend did not become ready.' }
    & (Join-Path $PSScriptRoot 'Test-Week7.ps1') -BaseUrl $BaseUrl
    if ($Swagger) {
        & node (Join-Path $PSScriptRoot 'Test-Week7Swagger.cjs') $BaseUrl
        if ($LASTEXITCODE -ne 0) { throw 'Swagger UI checks failed.' }
    }
} finally {
    if ($server -and !$server.HasExited) { Stop-Process -Id $server.Id }
    foreach ($name in $names) { [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process') }
}
