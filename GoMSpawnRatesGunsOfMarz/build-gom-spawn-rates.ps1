[CmdletBinding()]
param(
    [string]$GameRoot = "E:\Steam\steamapps\common\ProjectZomboid",
    [string]$InstallRoot = (Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\mods\GoMSpawnRatesGunsOfMarz"),
    [string]$WorkshopStaging = "",
    [string]$UserWorkshop = (Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\Workshop\GoMSpawnRatesGunsOfMarz"),
    [switch]$SkipInstall,
    [switch]$SkipWorkshop
)

$ErrorActionPreference = "Stop"

if (-not $SkipWorkshop) {
    throw "Standalone Workshop publishing is retired. Run ..\GoMSpawnRates\build-gom-spawn-rates.ps1, or use -SkipWorkshop for branch-only validation."
}

$projectRoot = $PSScriptRoot
$modId = "GoMSpawnRatesGunsOfMarz"
$WorkshopStaging = if ([string]::IsNullOrWhiteSpace($WorkshopStaging)) {
    Join-Path $projectRoot "WorkshopStaging\$modId"
} else {
    $WorkshopStaging
}
$expectedName = "GoM 刷新率扩展（新版主体） / GoM Spawn Rate Extension (New GoM)"
$expectedOptions = 48
$modDirectory = Join-Path $projectRoot "Contents\mods\$modId"
$archiveOutput = Join-Path $projectRoot "$modId-B42.20.zip"
$manifestSource = Join-Path $projectRoot "workshop.txt"
$previewSource = Join-Path $projectRoot "preview.png"
$gomRoot = "E:\Steam\steamapps\workshop\content\108600\3722134990\mods\GunsOfMarz\42.16"
$toolsBin = Join-Path (Split-Path -Parent $projectRoot) "tools\bin"
$projectZomboidJar = Join-Path $GameRoot "projectzomboid.jar"
$java = (Get-Command java -ErrorAction Stop).Source
$oldProject = Join-Path (Split-Path -Parent $projectRoot) "GoMSpawnRates"

function Get-TreeDigest {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { return "<missing>" }
    $lines = foreach ($file in Get-ChildItem -LiteralPath $Path -Recurse -File | Sort-Object FullName) {
        $relative = $file.FullName.Substring($Path.Length + 1).Replace("\", "/")
        "$relative|$((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash)"
    }
    $bytes = [Text.Encoding]::UTF8.GetBytes(($lines -join "`n"))
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace("-", "") }
    finally { $sha.Dispose() }
}

function Assert-SafeLeafTarget {
    param([string]$Target, [string]$AllowedParent, [string]$ExpectedLeaf)
    $resolvedTarget = [IO.Path]::GetFullPath($Target).TrimEnd([IO.Path]::DirectorySeparatorChar)
    $resolvedParent = [IO.Path]::GetFullPath($AllowedParent).TrimEnd([IO.Path]::DirectorySeparatorChar)
    if (-not $resolvedTarget.StartsWith($resolvedParent + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Unsafe target outside expected parent: $resolvedTarget"
    }
    if ((Split-Path -Leaf $resolvedTarget) -ne $ExpectedLeaf) {
        throw "Unsafe target leaf: $resolvedTarget"
    }
    return $resolvedTarget
}

function Sync-Directory {
    param([string]$Source, [string]$Target)
    if (Test-Path -LiteralPath $Target) { Remove-Item -LiteralPath $Target -Recurse -Force }
    New-Item -ItemType Directory -Path $Target -Force | Out-Null
    foreach ($item in Get-ChildItem -LiteralPath $Source -Force) {
        Copy-Item -LiteralPath $item.FullName -Destination $Target -Recurse -Force
    }
}

function Assert-Mirror {
    param([string]$Source, [string]$Target, [string]$Label)
    $sourceFiles = @(Get-ChildItem -LiteralPath $Source -Recurse -File)
    $targetFiles = @(Get-ChildItem -LiteralPath $Target -Recurse -File)
    if ($sourceFiles.Count -ne $targetFiles.Count) {
        throw "$Label file count mismatch: $($sourceFiles.Count) vs $($targetFiles.Count)"
    }
    foreach ($file in $sourceFiles) {
        $relative = $file.FullName.Substring($Source.Length + 1)
        $other = Join-Path $Target $relative
        if (-not (Test-Path -LiteralPath $other -PathType Leaf)) { throw "$Label missing: $relative" }
        if ((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash -ne
            (Get-FileHash -LiteralPath $other -Algorithm SHA256).Hash) {
            throw "$Label hash mismatch: $relative"
        }
    }
}

foreach ($required in @(
    $modDirectory, $manifestSource, $previewSource, $gomRoot, $projectZomboidJar,
    (Join-Path $toolsBin "LuaSyntaxCheck.class"), (Join-Path $toolsBin "LuaTestRunner.class")
)) {
    if (-not (Test-Path -LiteralPath $required)) { throw "Required path not found: $required" }
}

$oldDigestBefore = Get-TreeDigest -Path $oldProject

# 1. Metadata
$manifestPaths = @(
    (Join-Path $modDirectory "common\mod.info"),
    (Join-Path $modDirectory "42\mod.info")
)
foreach ($path in $manifestPaths) {
    $text = Get-Content -Raw -Encoding UTF8 -LiteralPath $path
    foreach ($line in @(
        "id=$modId", "name=$expectedName", "modversion=2.0.0", "versionMin=42.16",
        "require=GunsOfMarz", "loadModAfter=GunsOfMarz", "incompatible=GoMSpawnRates,MarzGuns"
    )) {
        if ($text -notmatch ("(?m)^" + [regex]::Escape($line) + "\s*$")) {
            throw "Missing metadata '$line' in $path"
        }
    }
}
if ((Get-Content -Raw -Encoding UTF8 -LiteralPath $manifestPaths[0]) -ne
    (Get-Content -Raw -Encoding UTF8 -LiteralPath $manifestPaths[1])) {
    throw "common and 42 mod.info differ"
}
Write-Host "[1/11] metadata verified"

# 2. Sandbox and translations
$sandboxPath = Join-Path $modDirectory "42\media\sandbox-options.txt"
$sandboxText = Get-Content -Raw -Encoding UTF8 -LiteralPath $sandboxPath
$options = @([regex]::Matches($sandboxText, '(?m)^option\s+GoMSpawnRates\.([A-Za-z0-9_]+)\s*\{'))
if ($options.Count -ne $expectedOptions) { throw "Expected $expectedOptions sandbox options, found $($options.Count)" }
foreach ($match in $options) {
    $name = $match.Groups[1].Value
    $block = [regex]::Match($sandboxText.Substring($match.Index), '(?s)^option\s+GoMSpawnRates\.[A-Za-z0-9_]+\s*\{(.*?)\}').Groups[1].Value
    foreach ($requiredValue in @('type\s*=\s*double', 'min\s*=\s*0', 'max\s*=\s*10', 'default\s*=\s*1')) {
        if ($block -notmatch $requiredValue) { throw "Invalid option ${name}: missing $requiredValue" }
    }
}
$translationPaths = @(
    (Join-Path $modDirectory "42\media\lua\shared\Translate\CN\Sandbox.json"),
    (Join-Path $modDirectory "42\media\lua\shared\Translate\EN\Sandbox.json")
)
$translations = @($translationPaths | ForEach-Object { Get-Content -Raw -Encoding UTF8 -LiteralPath $_ | ConvertFrom-Json })
$cnKeys = @($translations[0].PSObject.Properties.Name | Sort-Object)
$enKeys = @($translations[1].PSObject.Properties.Name | Sort-Object)
if (($cnKeys -join "`n") -ne ($enKeys -join "`n")) { throw "CN/EN translation keys differ" }
foreach ($match in $options) {
    $base = "Sandbox_GoMSpawnRates_$($match.Groups[1].Value)"
    if ($cnKeys -notcontains $base -or $cnKeys -notcontains "${base}_tooltip") {
        throw "Missing translation pair: $base"
    }
}
Write-Host "[2/11] $expectedOptions sandbox options and translations verified"

# 3. Classification and current GoM coverage
$classificationPath = Join-Path $modDirectory "42\media\lua\server\GoMSpawnRates\Classification.lua"
$classificationText = Get-Content -Raw -Encoding UTF8 -LiteralPath $classificationPath
$categoryCount = [regex]::Matches($classificationText, '\bid\s*=\s*"[^"]+"').Count
if ($categoryCount -ne $expectedOptions) { throw "Expected $expectedOptions classification categories, found $categoryCount" }
$known = @{}
foreach ($match in [regex]::Matches($classificationText, '"([A-Za-z0-9_&\-]+)"')) {
    $known[$match.Groups[1].Value] = $true
}
$spawnerTablePath = Join-Path $gomRoot "media\lua\shared\MarzWeapons\OnCreate\ItemSpawnerTable.lua"
$vanillaTablePath = Join-Path $gomRoot "media\lua\shared\MarzWeapons\OnCreate\VanillaReplacerTable.lua"
$attachmentTablePath = Join-Path $gomRoot "media\lua\shared\MarzWeapons\OnCreate\AttachmentPointsTable.lua"
$spawnerText = Get-Content -Raw -Encoding UTF8 -LiteralPath $spawnerTablePath
$vanillaText = Get-Content -Raw -Encoding UTF8 -LiteralPath $vanillaTablePath
$candidateNames = @{}
foreach ($text in @($spawnerText, $vanillaText)) {
    foreach ($match in [regex]::Matches($text, '"MarzGuns\.([^":]+)"')) {
        $name = $match.Groups[1].Value
        if ($name -notmatch '_Spawner$') { $candidateNames[$name] = $true }
    }
}
$knownUpstreamInvalid = @{ "bullet_357" = $true }
$missingCandidates = @($candidateNames.Keys | Where-Object {
    -not $known.ContainsKey($_) -and -not $knownUpstreamInvalid.ContainsKey($_)
} | Sort-Object)
if ($missingCandidates.Count -gt 0) { throw "Unclassified spawner/replacement candidates: $($missingCandidates -join ', ')" }
$optionalNames = @{}
$attachmentText = Get-Content -Raw -Encoding UTF8 -LiteralPath $attachmentTablePath
foreach ($match in [regex]::Matches($attachmentText, '["'']MarzGuns\.([^"'':]+):[0-9]')) {
    $optionalNames[$match.Groups[1].Value] = $true
}
$missingOptionals = @($optionalNames.Keys | Where-Object { -not $known.ContainsKey($_) } | Sort-Object)
if ($missingOptionals.Count -gt 0) { throw "Unclassified attached optionals: $($missingOptionals -join ', ')" }
$requiredNew = @('CAMP_CARBINE','MINI_14','MODEL_70','REMINGTON_700','TOZ34','VP70M','223Magazine10_Mini14','223Magazine20_Mini14','223Magazine30_Mini14','Model_70_Sling','Rem700_Sling')
foreach ($name in $requiredNew) { if (-not $known.ContainsKey($name)) { throw "Missing required new classification: $name" } }
Write-Host "[3/11] classification coverage verified ($($candidateNames.Count) spawner/replacement candidates, $($optionalNames.Count) optionals)"

# 4. Upstream API and world spawner coverage
$itemInsertionPath = Join-Path $gomRoot "media\lua\server\MarzWeapons\Distribution\ItemInsertion.lua"
$itemSpawnCorePath = Join-Path $gomRoot "media\lua\shared\MarzWeapons\OnCreate\ItemSpawnCore.lua"
$itemSpawnerPath = Join-Path $gomRoot "media\lua\shared\MarzWeapons\OnCreate\ItemSpawner.lua"
$vanillaReplacerPath = Join-Path $gomRoot "media\lua\shared\MarzWeapons\OnCreate\VanillaReplacer.lua"
$insertionText = Get-Content -Raw -Encoding UTF8 -LiteralPath $itemInsertionPath
$spawnerKeys = @{}
foreach ($match in [regex]::Matches($spawnerText, '\["MarzGuns\.([^"\]]+_Spawner)"\]\s*=\s*\{')) {
    $spawnerKeys[$match.Groups[1].Value] = $true
}
$insertedSpawners = @{}
foreach ($match in [regex]::Matches($insertionText, '"MarzGuns\.([^"\]]+_Spawner)"')) {
    $insertedSpawners[$match.Groups[1].Value] = $true
}
foreach ($name in $insertedSpawners.Keys) {
    if (-not $spawnerKeys.ContainsKey($name)) { throw "Inserted spawner missing from ItemSpawnerMap: $name" }
}
foreach ($api in @(
    @{ Path=$itemSpawnCorePath; Pattern='function ItemSpawnCore\.resolve' },
    @{ Path=$itemSpawnerPath; Pattern='function MarzGuns_OnCreate\.SelectItem' },
    @{ Path=$vanillaReplacerPath; Pattern='function MarzGuns_OnCreate\.VanillaReplace' }
)) {
    if ((Get-Content -Raw -Encoding UTF8 -LiteralPath $api.Path) -notmatch $api.Pattern) {
        throw "Required upstream API changed: $($api.Path)"
    }
}
Write-Host "[4/11] new GoM APIs verified ($($spawnerKeys.Count) spawners, $($insertedSpawners.Count) world-inserted spawners)"

# 5. Kahlua syntax and behavior
$luaFiles = @(Get-ChildItem -LiteralPath $modDirectory -Recurse -Filter "*.lua" -File)
$luaFiles += Get-Item -LiteralPath (Join-Path $projectRoot "tests\test_gom_spawn_rates.lua")
foreach ($file in $luaFiles) {
    & $java -classpath "$toolsBin;$projectZomboidJar" LuaSyntaxCheck $file.FullName
    if ($LASTEXITCODE -ne 0) { throw "Lua syntax failed: $($file.FullName)" }
}
Write-Host "[5/11] Kahlua syntax verified ($($luaFiles.Count) files)"

Push-Location -LiteralPath $GameRoot
try {
    & $java -classpath "$toolsBin;$projectZomboidJar" LuaTestRunner (Join-Path $projectRoot "tests\test_gom_spawn_rates.lua")
    if ($LASTEXITCODE -ne 0) { throw "Lua behavior tests failed" }
}
finally { Pop-Location }
Write-Host "[6/11] Lua behavior tests passed"

# 6. ZIP
if (Test-Path -LiteralPath $archiveOutput) { Remove-Item -LiteralPath $archiveOutput -Force }
Compress-Archive -LiteralPath $modDirectory -DestinationPath $archiveOutput -CompressionLevel Optimal
if (-not (Test-Path -LiteralPath $archiveOutput -PathType Leaf)) { throw "ZIP was not created" }
Write-Host "[7/11] ZIP created: $archiveOutput"

# 7. Local install
if (-not $SkipInstall) {
    $running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like "*ProjectZomboid*" })
    if ($running.Count -gt 0) { throw "Project Zomboid is running; close it before installing" }
    $allowedMods = Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\mods"
    $resolvedInstall = Assert-SafeLeafTarget -Target $InstallRoot -AllowedParent $allowedMods -ExpectedLeaf $modId
    Sync-Directory -Source $modDirectory -Target $resolvedInstall
    Assert-Mirror -Source $modDirectory -Target $resolvedInstall -Label "local install"
    Write-Host "[8/11] local install mirrored and hashed: $resolvedInstall"
}
else { Write-Host "[8/11] local install skipped" }

# 8. Workshop packages
if (-not $SkipWorkshop) {
    $allowedProjectStaging = Join-Path $projectRoot "WorkshopStaging"
    $resolvedStaging = Assert-SafeLeafTarget -Target $WorkshopStaging -AllowedParent $allowedProjectStaging -ExpectedLeaf $modId
    if (Test-Path -LiteralPath $resolvedStaging) { Remove-Item -LiteralPath $resolvedStaging -Recurse -Force }
    New-Item -ItemType Directory -Path (Join-Path $resolvedStaging "Contents\mods") -Force | Out-Null
    Copy-Item -LiteralPath $modDirectory -Destination (Join-Path $resolvedStaging "Contents\mods\$modId") -Recurse
    Copy-Item -LiteralPath $previewSource -Destination (Join-Path $resolvedStaging "preview.png")
    Copy-Item -LiteralPath $manifestSource -Destination (Join-Path $resolvedStaging "workshop.txt")

    $allowedWorkshop = Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\Workshop"
    $resolvedUserWorkshop = Assert-SafeLeafTarget -Target $UserWorkshop -AllowedParent $allowedWorkshop -ExpectedLeaf $modId
    Sync-Directory -Source $resolvedStaging -Target $resolvedUserWorkshop
    Assert-Mirror -Source $resolvedStaging -Target $resolvedUserWorkshop -Label "Workshop staging"
    Write-Host "[9/11] Workshop packages mirrored and hashed: $resolvedUserWorkshop"
}
else { Write-Host "[9/11] Workshop staging skipped" }

# 9. Release metadata
$workshopText = Get-Content -Raw -Encoding UTF8 -LiteralPath $manifestSource
if ($workshopText -match '(?m)^id=') { throw "New Workshop package must not pre-fill id=" }
if ($workshopText -notmatch ("(?m)^title=" + [regex]::Escape($expectedName) + "\s*$")) { throw "Workshop title mismatch" }
$descriptionBytes = [Text.Encoding]::UTF8.GetByteCount((@($workshopText -split "`r?`n" | Where-Object { $_ -like 'description=*' }) -join "`n"))
if ($descriptionBytes -gt 8000) { throw "Workshop description exceeds 8000 bytes: $descriptionBytes" }
Write-Host "[10/11] Workshop metadata verified ($descriptionBytes UTF-8 description bytes, new-item state)"

$oldDigestAfter = Get-TreeDigest -Path $oldProject
if ($oldDigestBefore -ne $oldDigestAfter) { throw "Legacy GoMSpawnRates project changed during the build" }
Write-Host "[11/11] legacy branch unchanged"

Write-Host "Build complete."
Write-Host "Source: $modDirectory"
Write-Host "ZIP: $archiveOutput"
if (-not $SkipInstall) { Write-Host "Install: $InstallRoot" }
if (-not $SkipWorkshop) { Write-Host "Workshop: $UserWorkshop" }
