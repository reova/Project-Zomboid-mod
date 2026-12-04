$ErrorActionPreference = 'Stop'

$modDirectory = Join-Path $PSScriptRoot 'Contents\mods\MetalworkingExpert'
$archive = Join-Path $PSScriptRoot 'MetalworkingExpert-B42.20.zip'
$validation = Join-Path $PSScriptRoot 'tests\validate-metalworking-expert.ps1'

if (-not (Test-Path -LiteralPath $modDirectory -PathType Container)) {
    throw "Mod directory not found: $modDirectory"
}

& $validation
Compress-Archive -LiteralPath $modDirectory -DestinationPath $archive -CompressionLevel Optimal -Force

Write-Host "Built: $archive"

