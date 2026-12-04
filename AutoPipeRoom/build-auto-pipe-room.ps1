$ErrorActionPreference = 'Stop'

$modDirectory = Join-Path $PSScriptRoot 'Contents\mods\AutoPipeRoom'
$archive = Join-Path $PSScriptRoot 'AutoPipeRoom-B42.zip'

if (-not (Test-Path -LiteralPath $modDirectory)) {
    throw "Mod directory not found: $modDirectory"
}

Compress-Archive -LiteralPath $modDirectory -DestinationPath $archive -CompressionLevel Optimal -Force

Write-Host "Built: $archive"
