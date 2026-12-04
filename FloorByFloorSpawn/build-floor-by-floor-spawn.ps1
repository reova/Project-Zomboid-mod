$ErrorActionPreference = 'Stop'

$projectDirectory = $PSScriptRoot
$archive = Join-Path $PSScriptRoot 'FloorByFloorSpawn-B42.zip'

$packageItems = @(
    (Join-Path $projectDirectory 'Contents'),
    (Join-Path $projectDirectory 'tests'),
    (Join-Path $projectDirectory 'README.md'),
    (Join-Path $projectDirectory 'WORKSHOP_DESCRIPTION.txt')
)

foreach ($item in $packageItems) {
    if (-not (Test-Path -LiteralPath $item)) {
        throw "Package item not found: $item"
    }
}

# Keep Workshop staging and the output archive itself out of the distributable.
Compress-Archive -Path $packageItems -DestinationPath $archive -CompressionLevel Optimal -Force

Write-Host "Built: $archive"
