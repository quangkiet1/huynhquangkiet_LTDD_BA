param(
    [switch]$InitializeOnly,
    [ValidateSet('Debug','Release')][string]$Configuration = 'Release',
    [string]$Url = 'http://localhost:5132'
)
$ErrorActionPreference = 'Stop'
$project = Join-Path (Split-Path $PSScriptRoot -Parent) '23DTHB5_HuynhQuangKiet\23DTHB5_HuynhQuangKiet.csproj'
# Persist the development signing secret outside the repository, without printing it.
# Registration itself is performed through the lesson API, with role Admin or User.
if (!$env:JWTKey__Secret) {
    [xml]$projectXml = Get-Content -LiteralPath $project
    $secretsId = [string]$projectXml.Project.PropertyGroup.UserSecretsId
    $secretsPath = Join-Path $env:APPDATA "Microsoft\UserSecrets\$secretsId\secrets.json"
    $secrets = @{}
    if (Test-Path -LiteralPath $secretsPath) {
        $existing = Get-Content -LiteralPath $secretsPath -Raw | ConvertFrom-Json
        foreach ($property in $existing.PSObject.Properties) { $secrets[$property.Name] = $property.Value }
    }
    if (!$secrets['JWTKey:Secret']) {
        $random = [Security.Cryptography.RandomNumberGenerator]::Create()
        $bytes = New-Object byte[] 64
        $random.GetBytes($bytes)
        $random.Dispose()
        # Use the standard .NET User Secrets file; preserve any other settings already there.
        # This also avoids native stdin/BOM issues in Windows PowerShell 5.
        $secrets['JWTKey:Secret'] = [Convert]::ToBase64String($bytes)
        New-Item -ItemType Directory -Path (Split-Path $secretsPath -Parent) -Force | Out-Null
        [IO.File]::WriteAllText($secretsPath, ($secrets | ConvertTo-Json -Depth 10), [Text.UTF8Encoding]::new($false))
        Write-Output 'Initialized development JWT signing secret outside the repository. Value not printed.'
    }
}
if ($InitializeOnly) { return }
& dotnet run --project $project --configuration $Configuration --launch-profile http --urls $Url
if ($LASTEXITCODE -ne 0) { throw 'Backend exited with an error.' }
