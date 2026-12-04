$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$modRoot = Join-Path $projectRoot 'Contents\mods\IronWill'
$commonInfo = Join-Path $modRoot 'common\mod.info'
$versionInfo = Join-Path $modRoot '42.20\mod.info'
$registryPath = Join-Path $modRoot '42.20\media\registries.lua'
$definitionPath = Join-Path $modRoot '42.20\media\scripts\IronWill.txt'
$effectPath = Join-Path $modRoot '42.20\media\lua\shared\IronWillStress.lua'
$iconPath = Join-Path $modRoot 'common\media\ui\Traits\trait_ironwill.png'
$cnJsonPath = Join-Path $modRoot '42.20\media\lua\shared\Translate\CN\UI.json'
$enJsonPath = Join-Path $modRoot '42.20\media\lua\shared\Translate\EN\UI.json'
$cnTxtPath = Join-Path $modRoot '42.20\media\lua\shared\Translate\CN\UI_CN.txt'
$enTxtPath = Join-Path $modRoot '42.20\media\lua\shared\Translate\EN\UI_EN.txt'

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
    $effectPath,
    $iconPath,
    $cnJsonPath,
    $enJsonPath,
    $cnTxtPath,
    $enTxtPath
)

foreach ($file in $requiredFiles) {
    Assert-True (Test-Path -LiteralPath $file -PathType Leaf) "missing file: $file"
}

foreach ($manifest in @($commonInfo, $versionInfo)) {
    $manifestText = Get-Content -LiteralPath $manifest -Encoding UTF8 -Raw
    Assert-True ($manifestText -match '(?m)^id=IronWill$') "wrong Mod id in $manifest"
    Assert-True ($manifestText -match '(?m)^modversion=1\.0\.0$') "wrong Mod version in $manifest"
    Assert-True ($manifestText -match '(?m)^versionMin=42\.20$') "wrong minimum game version in $manifest"
    Assert-True ($manifestText -notmatch '(?m)^require=') "unexpected dependency in $manifest"
}

$registryText = Get-Content -LiteralPath $registryPath -Encoding UTF8 -Raw
Assert-True (([regex]::Matches($registryText, 'CharacterTrait\.register\(')).Count -eq 1) 'registry must register exactly one trait'
Assert-True ($registryText -match 'CharacterTrait\.register\(\s*[\r\n\t ]*"IronWill:ironwill"') 'registry id mismatch'
Assert-True ($registryText -notmatch 'Events\.|TraitFactory\.|require\s*\(') 'registry contains a runtime hook or legacy trait mutation'

$definitionText = Get-Content -LiteralPath $definitionPath -Encoding UTF8 -Raw
Assert-True (([regex]::Matches($definitionText, 'character_trait_definition\s+')).Count -eq 1) 'definition file must contain exactly one trait'
Assert-True ($definitionText -match 'CharacterTrait\s*=\s*IronWill:ironwill\s*,') 'definition registry id mismatch'
Assert-True ($definitionText -match 'Cost\s*=\s*6\s*,') 'trait cost must be 6'
Assert-True ($definitionText -match 'DisabledInMultiplayer\s*=\s*false\s*,') 'trait must remain enabled in multiplayer'
Assert-True ($definitionText -match 'MutuallyExclusiveTraits\s*=\s*base:cowardly;base:agoraphobic;base:claustrophobic;base:hemophobic;base:adrenalinejunkie;base:brave;base:desensitized\s*,') 'mutual exclusivity list mismatch'
Assert-True ($definitionText -notmatch 'XPBoosts|GrantedRecipes|GrantedTraits|FreeRecipes|Items?\s*=') 'trait must not grant skills, recipes, traits, or items'

$effectText = Get-Content -LiteralPath $effectPath -Encoding UTF8 -Raw
Assert-True ($effectText -match 'Events\.OnPlayerUpdate\.Add') 'effect must hook OnPlayerUpdate'
Assert-True ($effectText -match 'hasTrait\(') 'effect must check the trait'
Assert-True ($effectText -match 'CharacterStat\.STRESS') 'effect must target CharacterStat.STRESS'
Assert-True ($effectText -match 'set\(CharacterStat\.STRESS,\s*0\)') 'effect must set stress to 0'

$strictUtf8 = New-Object System.Text.UTF8Encoding($false, $true)
$cn = [System.IO.File]::ReadAllText($cnJsonPath, $strictUtf8) | ConvertFrom-Json
$en = [System.IO.File]::ReadAllText($enJsonPath, $strictUtf8) | ConvertFrom-Json
$actualCnCodePoints = (($cn.UI_trait_IronWill.ToCharArray() | ForEach-Object { [int][char]$_ }) -join ',')
Assert-True ($actualCnCodePoints -eq '38050,38081,24847,24535') 'Chinese trait name mismatch'
Assert-True (-not [string]::IsNullOrWhiteSpace($cn.UI_trait_IronWillDesc)) 'Chinese description missing'
Assert-True ($en.UI_trait_IronWill -eq 'Iron Will') 'English trait name mismatch'
Assert-True (-not [string]::IsNullOrWhiteSpace($en.UI_trait_IronWillDesc)) 'English description missing'

Add-Type -AssemblyName System.Drawing
$image = [System.Drawing.Image]::FromFile($iconPath)
try {
    Assert-True ($image.Width -eq 18 -and $image.Height -eq 18) 'trait icon must be 18x18 pixels'
    Assert-True (($image.PixelFormat.ToString()) -match 'Alpha|Argb') 'trait icon must contain an alpha channel'
}
finally {
    $image.Dispose()
}

Write-Host 'Validation passed: one 6-point stress-immune trait, no dependencies or extra effects.'
