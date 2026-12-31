param([switch]$CreateAdmin, [string]$AdminUsername = 'week7_admin', [string]$AdminEmail = 'week7_admin@example.invalid')
$ErrorActionPreference = 'Stop'
$project = Join-Path (Split-Path $PSScriptRoot -Parent) '23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj'
$names = @('DevelopmentAdmin__Enabled','DevelopmentAdmin__Username','DevelopmentAdmin__Email','DevelopmentAdmin__Password')
$previous = @{}
foreach ($name in $names) { $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process') }
try {
    if ($CreateAdmin) {
        $securePassword = Read-Host 'Development Admin password (at least 6 chars, upper/lowercase, digit and symbol)' -AsSecureString
        $credential = [PSCredential]::new($AdminUsername, $securePassword)
        $env:DevelopmentAdmin__Enabled = 'true'
        $env:DevelopmentAdmin__Username = $AdminUsername
        $env:DevelopmentAdmin__Email = $AdminEmail
        $env:DevelopmentAdmin__Password = $credential.GetNetworkCredential().Password
    }
    & dotnet run --project $project --launch-profile http
    if ($LASTEXITCODE -ne 0) { throw 'Backend exited with an error.' }
} finally {
    foreach ($name in $names) { [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process') }
}
