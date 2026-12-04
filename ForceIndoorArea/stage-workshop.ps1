[CmdletBinding()]
param([string]$WorkshopRoot = (Join-Path $env:USERPROFILE 'Zomboid/Workshop'))
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$source = Join-Path $root 'Contents/mods/ForceIndoorArea'
$projectStage = Join-Path $root 'Workshop'
$destination = Join-Path ([IO.Path]::GetFullPath($WorkshopRoot)) 'ForceIndoorArea'
if (-not (Test-Path -LiteralPath $source -PathType Container)) { throw 'Built mod folder is missing.' }
if (-not (Test-Path -LiteralPath (Join-Path $projectStage 'preview.png'))) { throw 'Workshop cover is missing.' }
$text = @('version=1', 'title=Force Indoor Area / 强制室内区域 [B42]')
$text += @(Get-Content -LiteralPath (Join-Path $root 'WORKSHOP_DESCRIPTION.txt') -Encoding utf8 | ForEach-Object { 'description=' + $_ })
$text += @('tags=Build 42;Building;Interface', 'visibility=public')
$workshopFile = Join-Path $projectStage 'workshop.txt'
# Preserve a published ID if this staging directory is later linked to an item.
$existingFile = Join-Path $destination 'workshop.txt'
if (Test-Path -LiteralPath $existingFile) {
    $publishedId = @(Get-Content -LiteralPath $existingFile -Encoding utf8 | Where-Object { $_ -match '^id=\d+$' })
    if ($publishedId.Count -gt 0) { $text += $publishedId[0] }
}
$text | Set-Content -LiteralPath $workshopFile -Encoding utf8
New-Item -ItemType Directory -Force -Path (Join-Path $projectStage 'Contents/mods'),$destination | Out-Null
$stages = @($projectStage, $destination)
foreach ($stage in $stages) {
    $modsDir = Join-Path $stage 'Contents/mods'
    New-Item -ItemType Directory -Force -Path $modsDir | Out-Null
    $modDir = Join-Path $modsDir 'ForceIndoorArea'
    New-Item -ItemType Directory -Force -Path $modDir | Out-Null
    Copy-Item -Path (Join-Path $source '*') -Destination $modDir -Recurse -Force
    foreach ($file in @('README.md', 'WORKSHOP_DESCRIPTION.txt', 'CHANGELOG.txt')) {
        Copy-Item -LiteralPath (Join-Path $root $file) -Destination $stage -Force
    }
}
foreach ($file in @('preview.png', 'workshop.txt')) {
    Copy-Item -LiteralPath (Join-Path $projectStage $file) -Destination $destination -Force
}
$uploadFiles = @('Contents', 'preview.png', 'workshop.txt', 'README.md', 'WORKSHOP_DESCRIPTION.txt', 'CHANGELOG.txt') | ForEach-Object { Join-Path $projectStage $_ }
Compress-Archive -LiteralPath $uploadFiles -DestinationPath (Join-Path $root 'ForceIndoorArea-Workshop.zip') -Force
$package = Join-Path $root 'build/workshop-install-package'
New-Item -ItemType Directory -Force -Path $package | Out-Null
$packageMod = Join-Path $package 'ForceIndoorArea'
New-Item -ItemType Directory -Force -Path $packageMod | Out-Null
Copy-Item -Path (Join-Path $source '*') -Destination $packageMod -Recurse -Force
Copy-Item -LiteralPath (Join-Path $root 'README.md') -Destination $package -Force
Compress-Archive -Path (Join-Path $package '*') -DestinationPath (Join-Path $root 'ForceIndoorArea-B42.zip') -Force
Write-Output "Workshop staged: $destination"
