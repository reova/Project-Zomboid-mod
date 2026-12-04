$ErrorActionPreference = 'Stop'

$modDirectory = Join-Path $PSScriptRoot 'Contents\mods\StableCorpseDriving'
$archive = Join-Path $PSScriptRoot 'StableCorpseDriving-B42.zip'

if (-not (Test-Path -LiteralPath $modDirectory)) {
    throw "Mod directory not found: $modDirectory"
}

Compress-Archive -LiteralPath $modDirectory -DestinationPath $archive -CompressionLevel Optimal -Force

Write-Host "Built: $archive"
