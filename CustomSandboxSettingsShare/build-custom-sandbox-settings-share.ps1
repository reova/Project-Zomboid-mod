$ErrorActionPreference = 'Stop'

$expectedName = '自定义沙盒设置一键分享 / One-Click Custom Sandbox Settings Share'
$modDirectory = Join-Path $PSScriptRoot 'Contents\mods\CustomSandboxSettingsShare'
$archive = Join-Path $PSScriptRoot 'CustomSandboxSettingsShare-B42.20.zip'
$stagingRoot = Join-Path $PSScriptRoot 'WorkshopStaging\CustomSandboxSettingsShare'
$stagingModDirectory = Join-Path $stagingRoot 'Contents\mods\CustomSandboxSettingsShare'
$userWorkshopStaging = Join-Path ([Environment]::GetFolderPath('UserProfile')) 'Zomboid\Workshop\CustomSandboxSettingsShare'

& (Join-Path $PSScriptRoot 'tests\test_ui_contract.ps1')

if (-not (Test-Path -LiteralPath $modDirectory)) {
    throw "Mod directory not found: $modDirectory"
}

$manifests = @(
    (Join-Path $modDirectory 'common\mod.info'),
    (Join-Path $modDirectory '42\mod.info')
)
foreach ($manifest in $manifests) {
    $content = Get-Content -Raw -Encoding UTF8 -LiteralPath $manifest
    if ($content -notmatch ('(?m)^name=' + [regex]::Escape($expectedName) + '$')) {
        throw "Unexpected Mod display name in $manifest"
    }
}

Compress-Archive -LiteralPath $modDirectory -DestinationPath $archive -CompressionLevel Optimal -Force

if (-not (Test-Path -LiteralPath (Join-Path $stagingRoot 'workshop.txt'))) {
    throw "Workshop metadata not found: $stagingRoot\workshop.txt"
}
if (-not (Test-Path -LiteralPath (Join-Path $stagingRoot 'preview.png'))) {
    throw "Workshop preview not found: $stagingRoot\preview.png"
}

if (-not (Test-Path -LiteralPath $stagingModDirectory)) {
    New-Item -ItemType Directory -Path $stagingModDirectory -Force | Out-Null
}
foreach ($item in Get-ChildItem -LiteralPath $modDirectory -Force) {
    Copy-Item -LiteralPath $item.FullName -Destination $stagingModDirectory -Recurse -Force
}

$resolvedUserWorkshop = [IO.Path]::GetFullPath($userWorkshopStaging)
$expectedWorkshopParent = [IO.Path]::GetFullPath(
    (Join-Path ([Environment]::GetFolderPath('UserProfile')) 'Zomboid\Workshop'))
if (-not $resolvedUserWorkshop.StartsWith(
        $expectedWorkshopParent + [IO.Path]::DirectorySeparatorChar,
        [StringComparison]::OrdinalIgnoreCase)) {
    throw "Unsafe user Workshop staging target: $resolvedUserWorkshop"
}
New-Item -ItemType Directory -Path $resolvedUserWorkshop -Force | Out-Null
foreach ($item in Get-ChildItem -LiteralPath $stagingRoot -Force) {
    Copy-Item -LiteralPath $item.FullName -Destination $resolvedUserWorkshop -Recurse -Force
}

Write-Host "Built: $archive"
Write-Host "Workshop staging: $stagingRoot"
Write-Host "User Workshop staging: $resolvedUserWorkshop"
