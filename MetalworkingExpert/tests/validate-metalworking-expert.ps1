$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$modRoot = Join-Path $projectRoot 'Contents\mods\MetalworkingExpert'
$commonInfo = Join-Path $modRoot 'common\mod.info'
$versionInfo = Join-Path $modRoot '42.20\mod.info'
$registryPath = Join-Path $modRoot '42.20\media\registries.lua'
$definitionPath = Join-Path $modRoot '42.20\media\scripts\MetalworkingExpert.txt'
$iconPath = Join-Path $modRoot 'common\media\ui\Traits\trait_metalworkingexpert.png'
$cnJsonPath = Join-Path $modRoot '42.20\media\lua\shared\Translate\CN\UI.json'
$enJsonPath = Join-Path $modRoot '42.20\media\lua\shared\Translate\EN\UI.json'

function Assert-True {
    param(
        [bool]$Condition,
        [string]$Message
    )

    if (-not $Condition) {
        throw "Validation failed: $Message"
    }
}

$requiredFiles = @(
    $commonInfo,
    $versionInfo,
    $registryPath,
    $definitionPath,
    $iconPath,
    $cnJsonPath,
    $enJsonPath
)

foreach ($file in $requiredFiles) {
    Assert-True (Test-Path -LiteralPath $file -PathType Leaf) "missing file: $file"
}

foreach ($manifest in @($commonInfo, $versionInfo)) {
    $manifestText = Get-Content -LiteralPath $manifest -Encoding UTF8 -Raw
    Assert-True ($manifestText -match '(?m)^id=MetalworkingExpert$') "wrong Mod id in $manifest"
    Assert-True ($manifestText -match '(?m)^modversion=1\.0\.0$') "wrong Mod version in $manifest"
    Assert-True ($manifestText -match '(?m)^versionMin=42\.20$') "wrong minimum game version in $manifest"
    Assert-True ($manifestText -notmatch '(?m)^require=') "unexpected dependency in $manifest"
}

$registryText = Get-Content -LiteralPath $registryPath -Encoding UTF8 -Raw
Assert-True (([regex]::Matches($registryText, 'CharacterTrait\.register\(')).Count -eq 1) 'registry must register exactly one trait'
Assert-True ($registryText -match 'CharacterTrait\.register\(\s*[\r\n\t ]*"MetalworkingExpert:metalworkingexpert"') 'registry id mismatch'
Assert-True ($registryText -notmatch 'Events\.|TraitFactory\.|require\s*\(') 'registry contains a runtime hook or legacy trait mutation'

$definitionText = Get-Content -LiteralPath $definitionPath -Encoding UTF8 -Raw
Assert-True (([regex]::Matches($definitionText, 'character_trait_definition\s+')).Count -eq 1) 'definition file must contain exactly one trait'
Assert-True ($definitionText -match 'CharacterTrait\s*=\s*MetalworkingExpert:metalworkingexpert\s*,') 'definition registry id mismatch'
Assert-True ($definitionText -match 'Cost\s*=\s*4\s*,') 'trait cost must be 4'
Assert-True ($definitionText -match 'XPBoosts\s*=\s*MetalWelding=1\s*,') 'trait must grant MetalWelding=1 only'
Assert-True ($definitionText -match 'DisabledInMultiplayer\s*=\s*false\s*,') 'trait must remain enabled in multiplayer'
Assert-True ($definitionText -notmatch 'GrantedRecipes|GrantedTraits|FreeRecipes|Items?\s*=') 'trait must not grant recipes, traits, or items'
Assert-True (([regex]::Matches($definitionText, 'XPBoosts\s*=')).Count -eq 1) 'definition contains unexpected XP boost blocks'

$strictUtf8 = New-Object System.Text.UTF8Encoding($false, $true)
$cn = [System.IO.File]::ReadAllText($cnJsonPath, $strictUtf8) | ConvertFrom-Json
$en = [System.IO.File]::ReadAllText($enJsonPath, $strictUtf8) | ConvertFrom-Json
$actualCnCodePoints = (($cn.UI_trait_MetalworkingExpert.ToCharArray() | ForEach-Object { [int][char]$_ }) -join ',')
Assert-True ($actualCnCodePoints -eq '37329,24037,19987,23478') 'Chinese trait name mismatch'
Assert-True (-not [string]::IsNullOrWhiteSpace($cn.UI_trait_MetalworkingExpertDesc)) 'Chinese description missing'
Assert-True ($en.UI_trait_MetalworkingExpert -eq 'Metalworking Expert') 'English trait name mismatch'
Assert-True (-not [string]::IsNullOrWhiteSpace($en.UI_trait_MetalworkingExpertDesc)) 'English description missing'

Add-Type -AssemblyName System.Drawing
$image = [System.Drawing.Image]::FromFile($iconPath)
try {
    Assert-True ($image.Width -eq 18 -and $image.Height -eq 18) 'trait icon must be 18x18 pixels'
    Assert-True (($image.PixelFormat.ToString()) -match 'Alpha|Argb') 'trait icon must contain an alpha channel'
}
finally {
    $image.Dispose()
}

Write-Host 'Validation passed: one 4-point MetalWelding=1 trait, no dependencies or extra effects.'
