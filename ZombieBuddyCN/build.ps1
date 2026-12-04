[CmdletBinding()]
param(
    [switch]$SkipPackage,
    [string]$StableWorkshopRoot,
    [string]$BetaWorkshopRoot
)

$ErrorActionPreference = "Stop"
$ProjectRoot = $PSScriptRoot
$modRoot = Join-Path $ProjectRoot "Contents\mods\ZombieBuddyCN"
$gameDir = "E:\Steam\steamapps\common\ProjectZomboid"
$projectZomboidJar = Join-Path $gameDir "projectzomboid.jar"
if ([string]::IsNullOrWhiteSpace($StableWorkshopRoot)) {
    $StableWorkshopRoot = "E:\Steam\steamapps\workshop\content\108600\3619862853\mods\ZombieBuddy"
    if (-not (Test-Path -LiteralPath $StableWorkshopRoot -PathType Container)) {
        $StableWorkshopRoot = Join-Path (Split-Path -Parent $ProjectRoot) `
            "backups\ZombieBuddy-before-beta-20261007\stable-workshop-mod"
    }
}
if ([string]::IsNullOrWhiteSpace($BetaWorkshopRoot)) {
    $BetaWorkshopRoot = "E:\Steam\steamapps\workshop\content\108600\3812624292\mods\ZombieBuddy"
}
$supportedTargets = @(
    [pscustomobject]@{
        Label = "ZombieBuddy 2.3.4"
        WorkshopId = "3619862853"
        Version = "2.3.4"
        Root = $StableWorkshopRoot
        Jar = Join-Path $StableWorkshopRoot "libs\ZombieBuddy.jar"
    },
    [pscustomobject]@{
        Label = "ZombieBuddy 3.0.0-beta1"
        WorkshopId = "3812624292"
        Version = "3.0.0-beta1"
        Root = $BetaWorkshopRoot
        Jar = Join-Path $BetaWorkshopRoot "libs\ZombieBuddy.jar"
    }
)

foreach ($cmd in @("python", "javac", "jar", "java")) {
    if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
        throw "Required tool not found: $cmd"
    }
}

function Invoke-Checked {
    param([scriptblock]$Body, [string]$What)
    Write-Host "== $What"
    & $Body
    if ($LASTEXITCODE -ne 0) {
        throw "$What failed with exit code $LASTEXITCODE"
    }
}

function Convert-ToGradlePath {
    param([string]$Path)
    return [IO.Path]::GetFullPath($Path).Replace("\", "/")
}

if (-not (Test-Path -LiteralPath $projectZomboidJar -PathType Leaf)) {
    throw "Project Zomboid JAR not found: $projectZomboidJar"
}

$originalHashes = @{}
foreach ($target in $supportedTargets) {
    if (-not (Test-Path -LiteralPath $target.Jar -PathType Leaf)) {
        throw "$($target.Label) JAR not found: $($target.Jar)"
    }
    $actualVersion = (Get-Content -Raw -LiteralPath (Join-Path $target.Root "java\VERSION")).Trim()
    if ($actualVersion -ne $target.Version) {
        throw "$($target.Label) version mismatch: expected $($target.Version), found $actualVersion"
    }
    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $target.Jar).Hash
    $originalHashes[$target.WorkshopId] = $hash
    Write-Host "$($target.Label) original JAR SHA-256 (must not change): $hash"
}

# 1. Lua translation validation against the union of both supported releases.
Invoke-Checked {
    python (Join-Path $ProjectRoot "tools\check_lua_translations.py") `
        $ProjectRoot $StableWorkshopRoot $BetaWorkshopRoot
} "validate CN Lua translations for ZombieBuddy 2.3.4 + 3.0.0-beta1"

# 2. Locate the official signing wrapper.
$gradleWrapper = Join-Path $env:LOCALAPPDATA "ZombieBuddySigningTools\zb-gradle-plugin\gradlew.bat"
if (-not (Test-Path -LiteralPath $gradleWrapper -PathType Leaf)) {
    $git = Get-Command git -ErrorAction Stop
    New-Item -ItemType Directory -Path (Split-Path -Parent $gradleWrapper) -Force | Out-Null
    & $git.Source clone --depth 1 https://github.com/zed-0xff/zb-gradle-plugin.git (Split-Path -Parent $gradleWrapper)
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to obtain the official ZombieBuddy Gradle signing wrapper"
    }
}

$pzJarArg = "-PprojectZomboidJar=$(Convert-ToGradlePath $projectZomboidJar)"
$localBuildDir = Join-Path $env:LOCALAPPDATA "ZombieBuddyCN\build-cache"
$buildDirArg = "-PzbBuildDir=$(Convert-ToGradlePath $localBuildDir)"

# 3. Compile and run the full suite independently against both real framework JARs.
foreach ($target in $supportedTargets) {
    $zbJarArg = "-PzbJar=$(Convert-ToGradlePath $target.Jar)"
    $workshopArg = "-PzbWorkshopRoot=$(Convert-ToGradlePath $target.Root)"
    Invoke-Checked {
        & $gradleWrapper --no-daemon -p $ProjectRoot $buildDirArg $zbJarArg $pzJarArg $workshopArg cleanTest runTests
    } "test matrix: $($target.Label)"
}

# 4. Produce the final release JAR against the lowest supported API (2.3.4).
$stableJarArg = "-PzbJar=$(Convert-ToGradlePath $supportedTargets[0].Jar)"
$stableWorkshopArg = "-PzbWorkshopRoot=$(Convert-ToGradlePath $supportedTargets[0].Root)"
Invoke-Checked {
    & $gradleWrapper --no-daemon --rerun-tasks -p $ProjectRoot `
        $buildDirArg $stableJarArg $pzJarArg $stableWorkshopArg signJarZBS
} "final stable-baseline build + official ZBS signature"

$jarOutput = Join-Path $modRoot "libs\ZombieBuddyCN.jar"
$signatureOutput = "$jarOutput.zbs"
if (-not (Test-Path -LiteralPath $jarOutput -PathType Leaf) -or
        -not (Test-Path -LiteralPath $signatureOutput -PathType Leaf)) {
    throw "Signing did not produce both the JAR and its .zbs sidecar"
}

# 5. Independent cryptographic verification (never prints private key material).
Invoke-Checked {
    & (Join-Path $ProjectRoot "verify-signature.ps1") -ProjectRoot $ProjectRoot
} "independent signature verification"

# 6. Ensure neither upstream framework JAR was modified.
foreach ($target in $supportedTargets) {
    $afterHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $target.Jar).Hash
    if ($afterHash -ne $originalHashes[$target.WorkshopId]) {
        throw "$($target.Label) JAR changed during the build - aborting"
    }
    Write-Host "$($target.Label) JAR unchanged: $afterHash"
}

# 7. Generate the mapping doc and package the distribution.
Invoke-Checked {
    python (Join-Path $ProjectRoot "tools\gen_mapping_doc.py") $ProjectRoot
} "generate translation mapping doc"

if (-not $SkipPackage) {
    $distDir = Join-Path $ProjectRoot "build\dist"
    New-Item -ItemType Directory -Path $distDir -Force | Out-Null
    $staging = Join-Path $distDir "ZombieBuddyCN"
    if (Test-Path -LiteralPath $staging) {
        Remove-Item -LiteralPath $staging -Recurse -Force
    }
    New-Item -ItemType Directory -Path $staging -Force | Out-Null
    Copy-Item -Path (Join-Path $modRoot "*") -Destination $staging -Recurse -Force
    Copy-Item -LiteralPath (Join-Path $ProjectRoot "README.md") -Destination $staging -Force
    Copy-Item -LiteralPath (Join-Path $ProjectRoot "LICENSE") -Destination $staging -Force
    Copy-Item -LiteralPath (Join-Path $ProjectRoot "NOTICE.md") -Destination $staging -Force
    Copy-Item -LiteralPath (Join-Path $ProjectRoot "docs") -Destination $staging -Recurse -Force

    $zip = Join-Path $distDir "ZombieBuddyCN-1.1.2.zip"
    if (Test-Path -LiteralPath $zip) {
        Remove-Item -LiteralPath $zip -Force
    }
    Compress-Archive -Path $staging -DestinationPath $zip -CompressionLevel Optimal

    # Assert the ZIP layout: directly installable mod root (no double nesting).
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead($zip)
    try {
        $entries = $archive.Entries | ForEach-Object { $_.FullName }
        foreach ($required in @(
                "ZombieBuddyCN/41/mod.info",
                "ZombieBuddyCN/42/mod.info",
                "ZombieBuddyCN/common/media/lua/shared/Translate/CN/UI.json",
                "ZombieBuddyCN/libs/ZombieBuddyCN.jar",
                "ZombieBuddyCN/libs/ZombieBuddyCN.jar.zbs",
                "ZombieBuddyCN/README.md",
                "ZombieBuddyCN/docs/翻译映射.md")) {
            if ($entries -notcontains $required) {
                throw "ZIP layout assertion failed: missing $required"
            }
        }
        if (($entries | Where-Object { $_ -like "ZombieBuddyCN/ZombieBuddyCN/*" }).Count -gt 0) {
            throw "ZIP layout assertion failed: double-nested ZombieBuddyCN/ZombieBuddyCN/ found"
        }
        Write-Host "ZIP structure OK: single-level ZombieBuddyCN/ root with 41,42,common,libs ($($entries.Count) entries)"
    } finally {
        $archive.Dispose()
    }

    $jarHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $jarOutput).Hash
    $zbsHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $signatureOutput).Hash
    $zipHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash
    $report = [ordered]@{
        mod = "ZombieBuddyCN"
        version = "1.1.2"
        supported_zombiebuddy = @("2.3.4", "3.0.0-beta1")
        jar = $jarOutput
        jar_sha256 = $jarHash.ToLowerInvariant()
        zbs = $signatureOutput
        zbs_sha256 = $zbsHash.ToLowerInvariant()
        zip = $zip
        zip_sha256 = $zipHash.ToLowerInvariant()
        upstream_zombiebuddy_jars = @{
            stable_3619862853 = $originalHashes["3619862853"].ToLowerInvariant()
            beta_3812624292 = $originalHashes["3812624292"].ToLowerInvariant()
        }
        built_at_utc = (Get-Date).ToUniversalTime().ToString("o")
    }
    $report | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $distDir "report.json") -Encoding UTF8
    Write-Host "Package: $zip"
    Write-Host "Package SHA-256: $zipHash"
    Write-Host "Report: $(Join-Path $distDir 'report.json')"
}
Write-Host "BUILD OK"
