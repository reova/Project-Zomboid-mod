[CmdletBinding()]
param(
    [string]$GameRoot = "E:\Steam\steamapps\common\ProjectZomboid",
    [string]$InstallRoot = (Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\mods\GoMSpawnRates"),
    [string]$NewInstallRoot = (Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\mods\GoMSpawnRatesGunsOfMarz"),
    [string]$WorkshopStaging = (Join-Path $PSScriptRoot "WorkshopStaging\GoMSpawnRates"),
    [string]$UserWorkshop = (Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\Workshop\GoMSpawnRates"),
    [switch]$SkipWorkshop,
    [switch]$SkipInstall
)

$ErrorActionPreference = "Stop"

$projectRoot = $PSScriptRoot
$modDirectory = Join-Path $projectRoot "Contents\mods\GoMSpawnRates"
$archiveOutput = Join-Path $projectRoot "GoMSpawnRates-B42.16.zip"
$combinedArchiveOutput = Join-Path $projectRoot "GoMSpawnRates-Dual-GoM-B42.20.zip"
$newProjectRoot = Join-Path (Split-Path -Parent $projectRoot) "GoMSpawnRatesGunsOfMarz"
$newBuildScript = Join-Path $newProjectRoot "build-gom-spawn-rates.ps1"
$newModSource = Join-Path $newProjectRoot "Contents\mods\GoMSpawnRatesGunsOfMarz"
$releaseNewModDirectory = Join-Path $projectRoot "Contents\mods\GoMSpawnRatesGunsOfMarz"
$toolsBin = Join-Path (Split-Path -Parent $projectRoot) "tools\bin"
$projectZomboidJar = Join-Path $GameRoot "projectzomboid.jar"
$gomRoot = "E:\Steam\steamapps\workshop\content\108600\3722134990\mods\GunsOfMarzPreviousVersion\42.16"
$workshopPreview = Join-Path $projectRoot "preview.png"
$workshopManifest = Join-Path $projectRoot "workshop.txt"
$stagingModDirectory = Join-Path $WorkshopStaging "Contents\mods\GoMSpawnRates"
$stagingNewModDirectory = Join-Path $WorkshopStaging "Contents\mods\GoMSpawnRatesGunsOfMarz"
$userModDirectory = Join-Path $UserWorkshop "Contents\mods\GoMSpawnRates"
$userNewModDirectory = Join-Path $UserWorkshop "Contents\mods\GoMSpawnRatesGunsOfMarz"

$expectedName = "GoM 刷新率扩展 / GoM Spawn Rate Extension"
$expectedNewName = "GoM 刷新率扩展（新版主体） / GoM Spawn Rate Extension (New GoM)"
$expectedOptions = 55
$expectedPages = @("GoMSpawnRatesWeapons", "GoMSpawnRatesAttachments", "GoMSpawnRatesAmmo")
$java = Get-Command java -ErrorAction Stop

foreach ($required in @($projectZomboidJar, $newBuildScript, $workshopManifest, (Join-Path $toolsBin "LuaSyntaxCheck.class"), (Join-Path $toolsBin "LuaTestRunner.class"))) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required tool/dependency not found: $required"
    }
}
if (-not (Test-Path -LiteralPath $newModSource -PathType Container)) {
    throw "Required new-branch production directory not found: $newModSource"
}
if (-not (Test-Path -LiteralPath $gomRoot)) {
    throw "GoM workshop source not found (read-only reference): $gomRoot"
}

function Invoke-NewBranchValidation {
    Write-Host "[new branch] running GunsOfMarz compatibility validation"
    & $newBuildScript -GameRoot $GameRoot -SkipInstall -SkipWorkshop
    if ($LASTEXITCODE -ne 0) {
        throw "New GunsOfMarz branch validation failed"
    }
}

function Sync-DirectoryExact {
    param([string]$Source, [string]$Target)
    if (Test-Path -LiteralPath $Target) {
        Remove-Item -LiteralPath $Target -Recurse -Force
    }
    New-Item -ItemType Directory -Path $Target -Force | Out-Null
    foreach ($item in Get-ChildItem -LiteralPath $Source -Force) {
        Copy-Item -LiteralPath $item.FullName -Destination $Target -Recurse -Force
    }
}

function Sync-NewReleaseBranch {
    Sync-DirectoryExact -Source $newModSource -Target $releaseNewModDirectory
    Write-Host "[merge] new GunsOfMarz branch mirrored into the original release source"
}

function Assert-Manifests {
    $manifests = @(
        (Join-Path $modDirectory "common\mod.info"),
        (Join-Path $modDirectory "42\mod.info")
    )
    foreach ($manifest in $manifests) {
        $content = Get-Content -Raw -Encoding UTF8 -LiteralPath $manifest
        if ($content -notmatch ('(?m)^name=' + [regex]::Escape($expectedName) + '$')) {
            throw "Unexpected Mod display name in $manifest"
        }
        foreach ($requiredLine in @("^id=GoMSpawnRates$", "^versionMin=42\.16$", "^require=MarzGuns$", "^loadModAfter=MarzGuns$", "^incompatible=GoMSpawnRatesGunsOfMarz,GunsOfMarz$")) {
            if ($content -notmatch ('(?m)' + $requiredLine)) {
                throw "Missing required metadata line '$requiredLine' in $manifest"
            }
        }
    }
    $common = Get-Content -Raw -Encoding UTF8 -LiteralPath $manifests[0]
    $b42 = Get-Content -Raw -Encoding UTF8 -LiteralPath $manifests[1]
    if ($common -ne $b42) {
        throw "common and 42 mod.info must be identical"
    }
    Write-Host "[1/12] dual-layer mod.info verified"
}

function Get-TranslationKeys {
    param([string]$Path)
    $json = Get-Content -Raw -Encoding UTF8 -LiteralPath $Path | ConvertFrom-Json
    $keys = @($json.PSObject.Properties.Name)
    return [PSCustomObject]@{ Json = $json; Keys = $keys }
}

function Assert-SandboxOptions {
    $sandboxPath = Join-Path $modDirectory "42\media\sandbox-options.txt"
    $cn = Get-TranslationKeys -Path (Join-Path $modDirectory "42\media\lua\shared\Translate\CN\Sandbox.json")
    $en = Get-TranslationKeys -Path (Join-Path $modDirectory "42\media\lua\shared\Translate\EN\Sandbox.json")
    if ((($cn.Keys | Sort-Object) -join "`n") -ne (($en.Keys | Sort-Object) -join "`n")) {
        throw "CN and EN Sandbox.json key sets differ"
    }
    foreach ($page in $expectedPages) {
        if (-not ($cn.Keys -contains "Sandbox_$page")) {
            throw "Missing page translation key: Sandbox_$page"
        }
    }

    $lines = Get-Content -Encoding UTF8 -LiteralPath $sandboxPath
    $options = @()
    $current = $null
    foreach ($line in $lines) {
        $optionMatch = [regex]::Match($line, '^option\s+GoMSpawnRates\.([A-Za-z0-9_]+)\s*\{')
        if ($optionMatch.Success) {
            if ($null -ne $current) {
                throw "Unexpected nested option before $($optionMatch.Groups[1].Value)"
            }
            $current = @{
                Name = $optionMatch.Groups[1].Value
                Type = $null; Min = $null; Max = $null; Default = $null
                Page = $null; Translation = $null
            }
            continue
        }
        if ($null -ne $current) {
            $typeMatch = [regex]::Match($line, '^\s*type\s*=\s*([a-z]+)\s*,')
            if ($typeMatch.Success) { $current.Type = $typeMatch.Groups[1].Value; continue }
            $minMatch = [regex]::Match($line, '^\s*min\s*=\s*([0-9.]+)\s*,')
            if ($minMatch.Success) { $current.Min = $minMatch.Groups[1].Value; continue }
            $maxMatch = [regex]::Match($line, '^\s*max\s*=\s*([0-9.]+)\s*,')
            if ($maxMatch.Success) { $current.Max = $maxMatch.Groups[1].Value; continue }
            $defaultMatch = [regex]::Match($line, '^\s*default\s*=\s*([0-9.]+)\s*,')
            if ($defaultMatch.Success) { $current.Default = $defaultMatch.Groups[1].Value; continue }
            $pageMatch = [regex]::Match($line, '^\s*page\s*=\s*([A-Za-z0-9_]+)\s*,')
            if ($pageMatch.Success) { $current.Page = $pageMatch.Groups[1].Value; continue }
            $translationMatch = [regex]::Match($line, '^\s*translation\s*=\s*([A-Za-z0-9_]+)\s*,')
            if ($translationMatch.Success) { $current.Translation = $translationMatch.Groups[1].Value; continue }
            if ($line -match '^\}') {
                $options += $current
                $current = $null
            }
        }
    }
    if ($null -ne $current) {
        throw "Unterminated option block"
    }
    if ($options.Count -ne $expectedOptions) {
        throw "Expected $expectedOptions options, found $($options.Count)"
    }
    foreach ($option in $options) {
        if ($option.Type -ne "double" -or $option.Min -ne "0" -or $option.Max -ne "10" -or $option.Default -ne "1") {
            throw "Option $($option.Name) must be double min=0 max=10 default=1"
        }
        if (-not ($expectedPages -contains $option.Page)) {
            throw "Option $($option.Name) has unexpected page $($option.Page)"
        }
        foreach ($key in @("Sandbox_$($option.Translation)", "Sandbox_$($option.Translation)_tooltip")) {
            if (-not ($cn.Keys -contains $key)) {
                throw "Missing CN translation key: $key"
            }
        }
    }
    $seen = @{}
    foreach ($option in $options) {
        if ($seen.ContainsKey($option.Name)) {
            throw "Duplicate sandbox option: $($option.Name)"
        }
        $seen[$option.Name] = $true
    }
    Write-Host "[2/12] sandbox-options.txt and CN/EN Sandbox.json verified ($($options.Count) options, $($cn.Keys.Count) keys per language)"
}

function Extract-Classification {
    $path = Join-Path $modDirectory "42\media\lua\server\GoMSpawnRates\Classification.lua"
    $lines = Get-Content -Encoding UTF8 -LiteralPath $path
    $categories = @{}
    $currentId = $null
    $currentKey = $null
    $standalone = @()
    $attached = @()
    $currentList = $null

    foreach ($line in $lines) {
        $idMatch = [regex]::Match($line, 'id = "([^"]+)"')
        if ($idMatch.Success) {
            if ($null -ne $currentId) {
                $categories[$currentId] = @{
                    Id = $currentId; SandboxKey = $currentKey
                    Standalone = $standalone; Attached = $attached
                }
            }
            $currentId = $idMatch.Groups[1].Value
            $currentKey = $null
            $standalone = @()
            $attached = @()
            $currentList = $null
        }
        if ($null -eq $currentId) { continue }

        $keyMatch = [regex]::Match($line, 'sandboxKey = "([^"]+)"')
        if ($keyMatch.Success) {
            $currentKey = $keyMatch.Groups[1].Value
        }
        $listMatch = [regex]::Match($line, '\b(standalone|attached)\s*=\s*\{')
        $scanPos = 0
        if ($listMatch.Success) {
            $currentList = $listMatch.Groups[1].Value
            $scanPos = $listMatch.Index + $listMatch.Length
        }
        if ($null -ne $currentList) {
            $scanText = if ($scanPos -gt 0) { $line.Substring($scanPos) } else { $line }
            foreach ($nameMatch in [regex]::Matches($scanText, '"([^"]+)"')) {
                if ($currentList -eq "standalone") {
                    $standalone += $nameMatch.Groups[1].Value
                } else {
                    $attached += $nameMatch.Groups[1].Value
                }
            }
            if ($line -match '\}') {
                $currentList = $null
            }
        }
    }
    if ($null -ne $currentId) {
        $categories[$currentId] = @{
            Id = $currentId; SandboxKey = $currentKey
            Standalone = $standalone; Attached = $attached
        }
    }
    if ($categories.Count -ne 55) {
        throw "Expected 55 classification categories, parsed $($categories.Count)"
    }
    return $categories
}

function Assert-ClassificationCoverage {
    $categories = Extract-Classification
    $reverse = @{}
    foreach ($category in $categories.Values) {
        foreach ($item in @($category.Standalone + $category.Attached)) {
            if ($reverse.ContainsKey($item)) {
                if ($reverse[$item] -ne $category.Id) {
                    throw "Item $item classified in both $($reverse[$item]) and $($category.Id)"
                }
            } else {
                $reverse[$item] = $category.Id
            }
        }
    }

    $insertion = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $gomRoot "media\lua\server\MarzWeapons\Distribution\ItemInsertion.lua")
    $injected = @{}
    foreach ($m in [regex]::Matches($insertion, '(?m)(?:weapon|ammo)\(\s*"([A-Za-z0-9_&\-]+)"')) {
        $injected[$m.Groups[1].Value] = $true
    }
    foreach ($m in [regex]::Matches($insertion, '"MarzGuns\.([A-Za-z0-9_&\-]+)"')) {
        $injected[$m.Groups[1].Value] = $true
    }
    $missing = @($injected.Keys | Where-Object { -not $reverse.ContainsKey($_) })
    if ($missing.Count -gt 0) {
        throw "Injected GoM items without classification: $($missing -join ', ')"
    }

    $attachmentText = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $gomRoot "media\lua\shared\MarzWeapons\OnCreate\AttachmentPointsTable.lua")
    $attachedPool = @{}
    foreach ($m in [regex]::Matches($attachmentText, '"MarzGuns\.([^":]+):\d+')) {
        $attachedPool[$m.Groups[1].Value] = $true
    }
    $unclassifiedAttached = @($attachedPool.Keys | Where-Object { -not $reverse.ContainsKey($_) })
    if ($unclassifiedAttached.Count -gt 0) {
        throw "Attached optional items without classification: $($unclassifiedAttached -join ', ')"
    }

    foreach ($category in $categories.Values) {
        foreach ($item in $category.Standalone) {
            if (-not $injected.ContainsKey($item)) {
                throw "Standalone classification item '$item' is not injected by GoM (possible miscategorization)"
            }
        }
        foreach ($item in $category.Attached) {
            if (-not $attachedPool.ContainsKey($item)) {
                throw "Attached classification item '$item' is not in GoM attached pool (possible miscategorization)"
            }
        }
    }

    $magazineBase = Join-Path $gomRoot "media\scripts\MarzWeapons\items\ammunition"
    $capacities = @{}
    foreach ($script in @(Get-ChildItem -LiteralPath $magazineBase -Filter "*magazines*.txt" -File)) {
        $text = Get-Content -Raw -Encoding UTF8 -LiteralPath $script.FullName
        foreach ($itemMatch in [regex]::Matches($text, '(?s)item\s+([A-Za-z0-9_]+)\s*\{(.*?)(?=\n    \})')) {
            $name = $itemMatch.Groups[1].Value
            $capacityMatch = [regex]::Match($itemMatch.Groups[2].Value, 'MaxAmmo\s*=\s*(\d+)')
            if ($capacityMatch.Success) {
                $capacities[$name] = [int]$capacityMatch.Groups[1].Value
            }
        }
    }
    foreach ($categoryId in @("attached_magazine", "attached_large_magazine")) {
        foreach ($item in $categories[$categoryId].Attached) {
            if (-not $capacities.ContainsKey($item)) {
                throw "Magazine $item not found in GoM magazine scripts"
            }
        }
    }
    foreach ($item in $categories["attached_magazine"].Attached) {
        if ($capacities[$item] -gt 30) {
            throw "Magazine $item (capacity $($capacities[$item])) must be in the large group"
        }
    }
    foreach ($item in $categories["attached_large_magazine"].Attached) {
        if ($capacities[$item] -le 30) {
            throw "Magazine $item (capacity $($capacities[$item])) must be in the standard group"
        }
    }

    Write-Host "[3/12] classification coverage verified: $($reverse.Count) unique items, $($injected.Count) injected, $($attachedPool.Count) attached optionals, magazine capacity groups consistent"
}

function Assert-LuaSyntax {
    $luaFiles = @(Get-ChildItem -LiteralPath $modDirectory -Recurse -Filter "*.lua" -File)
    $luaFiles += Get-Item -LiteralPath (Join-Path $projectRoot "tests\test_gom_spawn_rates.lua")
    foreach ($luaFile in $luaFiles) {
        & $java.Source "-classpath" "$toolsBin;$projectZomboidJar" "LuaSyntaxCheck" $luaFile.FullName
        if ($LASTEXITCODE -ne 0) {
            throw "Lua syntax check failed: $($luaFile.FullName)"
        }
    }
    Write-Host "[4/12] Kahlua syntax OK ($($luaFiles.Count) Lua files)"
}

function Assert-LuaBehavior {
    Push-Location -LiteralPath $GameRoot
    try {
        & $java.Source "-classpath" "$toolsBin;$projectZomboidJar" "LuaTestRunner" (Join-Path $projectRoot "tests\test_gom_spawn_rates.lua")
        if ($LASTEXITCODE -ne 0) {
            throw "Lua behavior test failed"
        }
    } finally {
        Pop-Location
    }
    Write-Host "[5/12] Lua behavior tests passed"
}

function Assert-Zip {
    if (Test-Path -LiteralPath $archiveOutput) {
        Remove-Item -LiteralPath $archiveOutput -Force
    }
    Compress-Archive -LiteralPath $modDirectory -DestinationPath $archiveOutput -CompressionLevel Optimal -Force
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $sourceFiles = @(Get-ChildItem -LiteralPath $modDirectory -Recurse -File)
    $zip = [System.IO.Compression.ZipFile]::OpenRead($archiveOutput)
    try {
        $entries = @{}
        foreach ($entry in $zip.Entries) {
            $normalized = $entry.FullName.Replace("\", "/")
            $entries[$normalized] = $true
        }
        $expectedPrefix = "GoMSpawnRates/"
        foreach ($file in $sourceFiles) {
            $relative = $file.FullName.Substring($modDirectory.Length + 1).Replace("\", "/")
            if (-not $entries.ContainsKey($expectedPrefix + $relative)) {
                throw "Missing ZIP entry: $expectedPrefix$relative"
            }
        }
        foreach ($key in $entries.Keys) {
            if ($key.EndsWith("/")) { continue }
            if (-not $key.StartsWith($expectedPrefix)) {
                throw "Unexpected ZIP entry outside mod root: $key"
            }
            $relative = $key.Substring($expectedPrefix.Length)
            $localPath = Join-Path $modDirectory ($relative.Replace("/", "\"))
            if (-not (Test-Path -LiteralPath $localPath -PathType Leaf)) {
                throw "ZIP entry has no matching source file: $key"
            }
        }
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName.EndsWith("/")) { continue }
            $relative = $entry.FullName.Replace("\", "/").Substring($expectedPrefix.Length)
            $localPath = Join-Path $modDirectory ($relative.Replace("/", "\"))
            $stream = $entry.Open()
            try {
                $sha = [System.Security.Cryptography.SHA256]::Create()
                $zipHash = [BitConverter]::ToString($sha.ComputeHash($stream)).Replace("-", "")
                $fileHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $localPath).Hash
                if ($zipHash -ne $fileHash) {
                    throw "ZIP entry hash mismatch: $relative"
                }
            } finally {
                $stream.Dispose()
            }
        }
    } finally {
        $zip.Dispose()
    }
    Write-Host "[6/12] ZIP structure and per-file SHA-256 verified ($($sourceFiles.Count) files)"
}

function Assert-CombinedZip {
    if (Test-Path -LiteralPath $combinedArchiveOutput) {
        Remove-Item -LiteralPath $combinedArchiveOutput -Force
    }
    Compress-Archive -LiteralPath @($modDirectory, $releaseNewModDirectory) -DestinationPath $combinedArchiveOutput -CompressionLevel Optimal -Force
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($combinedArchiveOutput)
    try {
        $entries = @{}
        foreach ($entry in $zip.Entries) {
            if ([string]::IsNullOrEmpty($entry.Name)) { continue }
            $entries[$entry.FullName.Replace("\", "/")] = $entry
        }
        foreach ($branch in @($modDirectory, $releaseNewModDirectory)) {
            $prefix = (Split-Path -Leaf $branch) + "/"
            foreach ($file in Get-ChildItem -LiteralPath $branch -Recurse -File) {
                $relative = $file.FullName.Substring($branch.Length + 1).Replace("\", "/")
                $entryName = $prefix + $relative
                if (-not $entries.ContainsKey($entryName)) { throw "Combined ZIP missing: $entryName" }
                $stream = $entries[$entryName].Open()
                try {
                    $sha = [Security.Cryptography.SHA256]::Create()
                    $entryHash = [BitConverter]::ToString($sha.ComputeHash($stream)).Replace("-", "")
                } finally {
                    if ($null -ne $sha) { $sha.Dispose() }
                    $stream.Dispose()
                }
                if ($entryHash -ne (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash) {
                    throw "Combined ZIP hash mismatch: $entryName"
                }
            }
        }
        $allowedPrefixes = @("GoMSpawnRates/", "GoMSpawnRatesGunsOfMarz/")
        foreach ($entryName in $entries.Keys) {
            if (-not @($allowedPrefixes | Where-Object { $entryName.StartsWith($_) })) {
                throw "Combined ZIP has unexpected entry: $entryName"
            }
        }
    } finally {
        $zip.Dispose()
    }
    Write-Host "[merge] combined dual-branch ZIP verified"
}

function Assert-Install {
    $running = @(Get-Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessName -like "*ProjectZomboid*" -or $_.ProcessName -eq "java" })
    if ($running.Count -gt 0) {
        throw "Game/Java is running; refusing to install over a live process"
    }
    $resolvedInstall = [IO.Path]::GetFullPath($InstallRoot)
    $expectedParent = [IO.Path]::GetFullPath((Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\mods"))
    if (-not $resolvedInstall.StartsWith($expectedParent + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Unsafe install target: $resolvedInstall"
    }
    if (Test-Path -LiteralPath $resolvedInstall) {
        Remove-Item -LiteralPath $resolvedInstall -Recurse -Force
    }
    New-Item -ItemType Directory -Path $resolvedInstall -Force | Out-Null
    foreach ($item in Get-ChildItem -LiteralPath $modDirectory -Force) {
        Copy-Item -LiteralPath $item.FullName -Destination $resolvedInstall -Recurse -Force
    }
    $sourceFiles = @(Get-ChildItem -LiteralPath $modDirectory -Recurse -File)
    $installFiles = @(Get-ChildItem -LiteralPath $resolvedInstall -Recurse -File)
    if ($sourceFiles.Count -ne $installFiles.Count) {
        throw "Source/install file count mismatch: $($sourceFiles.Count) vs $($installFiles.Count)"
    }
    foreach ($file in $sourceFiles) {
        $relative = $file.FullName.Substring($modDirectory.Length + 1)
        $installed = Join-Path $resolvedInstall $relative
        if (-not (Test-Path -LiteralPath $installed -PathType Leaf)) {
            throw "Missing installed file: $relative"
        }
        $sourceHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $file.FullName).Hash
        $installHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $installed).Hash
        if ($sourceHash -ne $installHash) {
            throw "Installed file hash mismatch: $relative"
        }
    }
    Write-Host "[7/12] Installed to $resolvedInstall and verified ($($installFiles.Count) files)"
}

function Assert-NewInstall {
    $resolvedInstall = [IO.Path]::GetFullPath($NewInstallRoot)
    $expectedParent = [IO.Path]::GetFullPath((Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\mods"))
    if (-not $resolvedInstall.StartsWith($expectedParent + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -or
        (Split-Path -Leaf $resolvedInstall) -ne "GoMSpawnRatesGunsOfMarz") {
        throw "Unsafe new-branch install target: $resolvedInstall"
    }
    Sync-DirectoryExact -Source $releaseNewModDirectory -Target $resolvedInstall
    $sourceHashes = Get-FileHashList -Root $releaseNewModDirectory
    $installHashes = Get-FileHashList -Root $resolvedInstall
    if ($sourceHashes.Count -ne $installHashes.Count) { throw "New-branch install file count mismatch" }
    foreach ($relative in $sourceHashes.Keys) {
        if (-not $installHashes.ContainsKey($relative) -or $installHashes[$relative] -ne $sourceHashes[$relative]) {
            throw "New-branch install mismatch: $relative"
        }
    }
    Write-Host "[7/12] New branch installed and verified: $resolvedInstall"
}

function Assert-ReleaseMetadata {
    if (-not (Test-Path -LiteralPath $workshopManifest -PathType Leaf)) {
        throw "Workshop metadata not found: $workshopManifest"
    }
    $content = Get-Content -Raw -Encoding UTF8 -LiteralPath $workshopManifest
    if ($content -notmatch '(?m)^version=1\s*$') {
        throw "workshop.txt must declare version=1"
    }
    if ($content -notmatch ('(?m)^title=' + [regex]::Escape($expectedName) + '\s*$')) {
        throw "workshop.txt title must be '$expectedName'"
    }
    if ($content -match '(?m)^id=\d+\s*$') {
        throw "workshop.txt must NOT pre-fill a Workshop id (new item state)"
    }
    foreach ($requiredText in @(
        "Gunworks Framework", "3722064198", "Guns of Marz", "3722134990",
        "GoMSpawnRatesGunsOfMarz", "GoMSpawnRates", "GunsOfMarz", "MarzGuns",
        "48", "55", "AttachedWeaponDefinitions", "完整重启", "clamp", "loadModAfter"
    )) {
        if ($content -notmatch [regex]::Escape($requiredText)) {
            throw "workshop.txt description missing required text: $requiredText"
        }
    }
    if ($content -notmatch '(?m)^tags=Build 42(;|$)') {
        throw "workshop.txt tags must start with 'Build 42'"
    }
    if ($content -notmatch '(?m)^visibility=private\s*$') {
        throw "workshop.txt visibility must remain private until the user publishes it"
    }
    $descLines = @($content -split "`r?`n" | Where-Object { $_ -match '^description=' })
    if ($descLines.Count -lt 40) {
        throw "workshop.txt description too short ($($descLines.Count) description lines)"
    }
    $descriptionBytes = [Text.Encoding]::UTF8.GetByteCount(($descLines -join "`n"))
    if ($descriptionBytes -gt 8000) {
        throw "workshop.txt description exceeds 8000 UTF-8 bytes: $descriptionBytes"
    }
    $strictUtf8 = New-Object System.Text.UTF8Encoding($false, $true)
    try {
        $null = $strictUtf8.GetString([System.IO.File]::ReadAllBytes($workshopManifest))
    } catch {
        throw "workshop.txt is not valid UTF-8: $($_.Exception.Message)"
    }
    if (-not (Test-Path -LiteralPath $workshopPreview -PathType Leaf)) {
        throw "User-confirmed preview.png not found in project root: $workshopPreview"
    }
    Write-Host "[8/12] dual-branch workshop metadata verified ($descriptionBytes UTF-8 description bytes)"
}

function Sync-WorkshopStaging {
    $stagingContents = Join-Path $WorkshopStaging "Contents"
    if (Test-Path -LiteralPath $stagingContents) {
        Remove-Item -LiteralPath $stagingContents -Recurse -Force
    }
    New-Item -ItemType Directory -Path (Join-Path $stagingContents "mods") -Force | Out-Null
    Copy-Item -LiteralPath $modDirectory -Destination $stagingModDirectory -Recurse -Force
    Copy-Item -LiteralPath $releaseNewModDirectory -Destination $stagingNewModDirectory -Recurse -Force
    Copy-Item -LiteralPath $workshopPreview -Destination (Join-Path $WorkshopStaging "preview.png") -Force
    Copy-Item -LiteralPath $workshopManifest -Destination (Join-Path $WorkshopStaging "workshop.txt") -Force
    Write-Host "[9/12] Project Workshop staging synced with both branches: $WorkshopStaging"
}

function Sync-UserWorkshop {
    $resolvedUser = [IO.Path]::GetFullPath($UserWorkshop)
    $expectedParent = [IO.Path]::GetFullPath(
        (Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\Workshop"))
    if (-not $resolvedUser.StartsWith(
            $expectedParent + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "Unsafe user Workshop target: $resolvedUser"
    }
    $existingManifest = Join-Path $resolvedUser "workshop.txt"
    if (-not (Test-Path -LiteralPath $existingManifest -PathType Leaf)) {
        throw "Existing Workshop manifest missing; refusing to lose original item id: $existingManifest"
    }
    $existingText = Get-Content -Raw -Encoding UTF8 -LiteralPath $existingManifest
    $idMatch = [regex]::Match($existingText, '(?m)^id=(\d+)\s*$')
    if (-not $idMatch.Success -or $idMatch.Groups[1].Value -ne "3782515299") {
        throw "Expected original Workshop id 3782515299 in $existingManifest"
    }
    $visibilityMatch = [regex]::Match($existingText, '(?m)^visibility=(public|friendsOnly|private|unlisted)\s*$')
    $existingVisibility = if ($visibilityMatch.Success) { $visibilityMatch.Groups[1].Value } else { "private" }

    $resolvedContents = [IO.Path]::GetFullPath((Join-Path $resolvedUser "Contents"))
    if (-not $resolvedContents.StartsWith(
            $resolvedUser + [IO.Path]::DirectorySeparatorChar,
            [StringComparison]::OrdinalIgnoreCase)) {
        throw "Unsafe Contents target: $resolvedContents"
    }
    if (Test-Path -LiteralPath $resolvedContents) {
        Remove-Item -LiteralPath $resolvedContents -Recurse -Force
    }
    New-Item -ItemType Directory -Path $resolvedUser -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $WorkshopStaging "Contents") -Destination $resolvedContents -Recurse -Force
    Copy-Item -LiteralPath (Join-Path $WorkshopStaging "preview.png") -Destination (Join-Path $resolvedUser "preview.png") -Force

    $releaseText = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $WorkshopStaging "workshop.txt")
    $releaseText = [regex]::Replace($releaseText, '(?m)^visibility=(public|friendsOnly|private|unlisted)\s*$', "visibility=$existingVisibility")
    $releaseText = [regex]::Replace($releaseText, '(?m)^version=1\s*$', "version=1`r`nid=3782515299", 1)
    [IO.File]::WriteAllText($existingManifest, $releaseText, (New-Object Text.UTF8Encoding($false)))
    Write-Host "[10/12] Original Workshop upload directory synced; id=3782515299 and visibility=$existingVisibility preserved"
}

function Get-FileHashList {
    param([string]$Root)
    $result = @{}
    foreach ($file in @(Get-ChildItem -LiteralPath $Root -Recurse -File)) {
        $relative = $file.FullName.Substring($Root.Length + 1).Replace("\", "/")
        $result[$relative] = (Get-FileHash -Algorithm SHA256 -LiteralPath $file.FullName).Hash
    }
    return $result
}

function Assert-ReleasePackage {
    $branches = @(
        @{ Id = "GoMSpawnRates"; Source = $modDirectory; Staging = $stagingModDirectory; User = $userModDirectory; Expected = 8 },
        @{ Id = "GoMSpawnRatesGunsOfMarz"; Source = $releaseNewModDirectory; Staging = $stagingNewModDirectory; User = $userNewModDirectory; Expected = 9 }
    )
    foreach ($branch in $branches) {
        $sourceFiles = @(Get-ChildItem -LiteralPath $branch.Source -Recurse -File)
        if ($sourceFiles.Count -ne $branch.Expected) {
            throw "$($branch.Id) expected $($branch.Expected) production files, found $($sourceFiles.Count)"
        }
        $sourceHashes = Get-FileHashList -Root $branch.Source
        foreach ($target in @(
            @{ Name = "project staging"; Root = $branch.Staging },
            @{ Name = "user Workshop"; Root = $branch.User }
        )) {
            if (-not (Test-Path -LiteralPath $target.Root -PathType Container)) {
                throw "$($branch.Id) $($target.Name) missing: $($target.Root)"
            }
            $targetHashes = Get-FileHashList -Root $target.Root
            if ($targetHashes.Count -ne $sourceHashes.Count) {
                throw "$($branch.Id) $($target.Name) file count mismatch"
            }
            foreach ($relative in $sourceHashes.Keys) {
                if (-not $targetHashes.ContainsKey($relative) -or $targetHashes[$relative] -ne $sourceHashes[$relative]) {
                    throw "$($branch.Id) $($target.Name) mismatch: $relative"
                }
            }
        }
    }

    $previewHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $workshopPreview).Hash
    foreach ($copy in @(
        (Join-Path $WorkshopStaging "preview.png"),
        (Join-Path $UserWorkshop "preview.png")
    )) {
        if (-not (Test-Path -LiteralPath $copy -PathType Leaf)) {
            throw "Missing preview.png: $copy"
        }
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $copy).Hash -ne $previewHash) {
            throw "preview.png SHA-256 mismatch vs user-confirmed source: $copy"
        }
    }

    foreach ($root in @($WorkshopStaging, $UserWorkshop)) {
        $topNames = @(Get-ChildItem -LiteralPath $root -Force | ForEach-Object { $_.Name })
        $unexpected = @($topNames | Where-Object { $_ -notin @("Contents", "preview.png", "workshop.txt") })
        if ($unexpected.Count -gt 0) {
            throw "Unexpected top-level entries in $root : $($unexpected -join ', ')"
        }
        foreach ($requiredTop in @("Contents", "preview.png", "workshop.txt")) {
            if (-not (Test-Path -LiteralPath (Join-Path $root $requiredTop))) {
                throw "Missing top-level entry '$requiredTop' in $root"
            }
        }
    }
    $stagingManifestText = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $WorkshopStaging "workshop.txt")
    if ($stagingManifestText -ne (Get-Content -Raw -Encoding UTF8 -LiteralPath $workshopManifest)) {
        throw "Project staging workshop.txt differs from canonical metadata"
    }
    $userManifestText = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $UserWorkshop "workshop.txt")
    if ($userManifestText -notmatch '(?m)^id=3782515299\s*$') {
        throw "User Workshop manifest lost original id=3782515299"
    }
    $normalizedUserManifest = [regex]::Replace($userManifestText, '(?m)^id=3782515299[ \t]*\r?\n', '')
    if ((($normalizedUserManifest -replace "`r`n", "`n").TrimEnd()) -ne (($stagingManifestText -replace "`r`n", "`n").TrimEnd())) {
        throw "User Workshop metadata differs from staging after excluding original id"
    }
    Write-Host "[11/12] Dual-branch release verified: 8 legacy + 9 new files, preview hash, metadata and root layout"
}

function Assert-WorkshopScanner {
    foreach ($branch in @(
        @{ Root = $userModDirectory; Id = "GoMSpawnRates"; Name = $expectedName; Incompatible = "GoMSpawnRatesGunsOfMarz,GunsOfMarz" },
        @{ Root = $userNewModDirectory; Id = "GoMSpawnRatesGunsOfMarz"; Name = $expectedNewName; Incompatible = "GoMSpawnRates,MarzGuns" }
    )) {
        $previousOutputEncoding = [Console]::OutputEncoding
        try {
            [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
            $env:JAVA_TOOL_OPTIONS = "-Dfile.encoding=UTF-8 -Dstdout.encoding=UTF-8"
            $output = & $java.Source "-classpath" "$toolsBin;$projectZomboidJar" "ModInfoCheck" $branch.Root 2>&1
        } finally {
            Remove-Item Env:JAVA_TOOL_OPTIONS -ErrorAction SilentlyContinue
            [Console]::OutputEncoding = $previousOutputEncoding
        }
        $text = ($output | Out-String)
        foreach ($requiredLine in @(
            "selectedVersionDir=42", "id=$($branch.Id)", "name=$($branch.Name)",
            "versionMin=42.16", "incompatible=$($branch.Incompatible)"
        )) {
            if ($text -notmatch [regex]::Escape($requiredLine)) {
                throw "Game mod scanner did not report expected line for $($branch.Id): $requiredLine"
            }
        }
    }
    Write-Host "[12/12] Game mod scanner recognized both Workshop branches and their incompatibilities"
}

Invoke-NewBranchValidation
Sync-NewReleaseBranch
Assert-Manifests
Assert-SandboxOptions
Assert-ClassificationCoverage
Assert-LuaSyntax
Assert-LuaBehavior
Assert-Zip
Assert-CombinedZip
if (-not $SkipInstall) {
    Assert-Install
    Assert-NewInstall
}
if (-not $SkipWorkshop) {
    Assert-ReleaseMetadata
    Sync-WorkshopStaging
    Sync-UserWorkshop
    Assert-ReleasePackage
    Assert-WorkshopScanner
}

$archiveHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $archiveOutput).Hash
$combinedArchiveHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $combinedArchiveOutput).Hash
Write-Host "[12/12] Done. Legacy ZIP SHA-256: $archiveHash"
Write-Host "[12/12] Combined ZIP SHA-256: $combinedArchiveHash"
