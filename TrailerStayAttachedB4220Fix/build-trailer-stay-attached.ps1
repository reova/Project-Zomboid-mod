$ErrorActionPreference = 'Stop'

$projectDirectory = $PSScriptRoot
$archive = Join-Path $PSScriptRoot 'TrailerStayAttachedB4220Fix-B42.20.zip'

if (-not (Test-Path -LiteralPath $projectDirectory)) {
    throw "Mod directory not found: $projectDirectory"
}

Compress-Archive -Path (Join-Path $projectDirectory '*') -DestinationPath $archive -CompressionLevel Optimal -Force

Write-Host "Built: $archive"
