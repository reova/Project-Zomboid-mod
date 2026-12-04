[CmdletBinding()]
param(
    [string]$GameRoot = "E:\Steam\steamapps\common\ProjectZomboid",
    [switch]$SkipTests,
    [switch]$SkipSigning,
    [switch]$SkipWorkshopSync

)

$ErrorActionPreference = "Stop"

$projectRoot = $PSScriptRoot
$buildRoot = Join-Path $projectRoot "build"
$mainClasses = Join-Path $buildRoot "classes\main"
$testClasses = Join-Path $buildRoot "classes\test"
$packageRoot = Join-Path $buildRoot "package\RainMute"
$modRoot = Join-Path $projectRoot "Contents\mods\RainMute"
$jarOutput = Join-Path $modRoot "42\media\java\client\RainMute.jar"
$signatureOutput = "$jarOutput.zbs"
$archiveOutput = Join-Path $projectRoot "RainMute-B42.20.zip"
$projectZomboidJar = Join-Path $GameRoot "projectzomboid.jar"
$zombieBuddyJar = Join-Path $GameRoot "ZombieBuddy.jar"
$toolsRoot = Join-Path (Split-Path -Parent $projectRoot) "tools"
$workshopText = Join-Path $projectRoot "workshop.txt"
$previewSource = Join-Path $projectRoot "assets\workshop-preview.png"

foreach ($required in @($projectZomboidJar, $zombieBuddyJar)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required compile dependency not found: $required"
    }
}

$javac = Get-Command javac -ErrorAction Stop
$jar = Get-Command jar -ErrorAction Stop
$java = Get-Command java -ErrorAction Stop

if (Test-Path -LiteralPath $buildRoot) {
    $resolvedProject = [IO.Path]::GetFullPath($projectRoot).TrimEnd([IO.Path]::DirectorySeparatorChar)
    $resolvedBuild = [IO.Path]::GetFullPath($buildRoot)
    if (-not $resolvedBuild.StartsWith($resolvedProject + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to clean build path outside project: $resolvedBuild"
    }
    Remove-Item -LiteralPath $resolvedBuild -Recurse -Force
}

New-Item -ItemType Directory -Path $mainClasses, $testClasses, (Split-Path -Parent $jarOutput) -Force | Out-Null

foreach ($staleRelease in @($jarOutput, $signatureOutput)) {
    if (Test-Path -LiteralPath $staleRelease -PathType Leaf) {
        Remove-Item -LiteralPath $staleRelease -Force
    }
}

$classpath = "$projectZomboidJar;$zombieBuddyJar"
$mainSources = @(Get-ChildItem -LiteralPath (Join-Path $projectRoot "java\src\main\java") -Recurse -Filter "*.java" -File)
if ($mainSources.Count -eq 0) {
    throw "No Java main sources found"
}

$mainArgs = @("--release", "17", "-encoding", "UTF-8", "-classpath", $classpath, "-d", $mainClasses)
$mainArgs += @($mainSources.FullName)
& $javac.Source @mainArgs
if ($LASTEXITCODE -ne 0) {
    throw "Java main compilation failed with exit code $LASTEXITCODE"
}

& $jar.Source "--create" "--file" $jarOutput "-C" $mainClasses "."
if ($LASTEXITCODE -ne 0) {
    throw "JAR packaging failed with exit code $LASTEXITCODE"
}

if (-not $SkipTests) {
    $testSources = @(Get-ChildItem -LiteralPath (Join-Path $projectRoot "java\src\test\java") -Recurse -Filter "*.java" -File)
    if ($testSources.Count -eq 0) {
        throw "No Java test sources found"
    }

    $testArgs = @("--release", "17", "-encoding", "UTF-8", "-classpath", "$mainClasses;$classpath", "-d", $testClasses)
    $testArgs += @($testSources.FullName)
    & $javac.Source @testArgs
    if ($LASTEXITCODE -ne 0) {
        throw "Java test compilation failed with exit code $LASTEXITCODE"
    }

    & $java.Source "-ea" "-classpath" "$testClasses;$mainClasses;$classpath" "com.yuruichang.rainmute.RainMuteLogicTests"
    if ($LASTEXITCODE -ne 0) {
        throw "Java logic tests failed with exit code $LASTEXITCODE"
    }

    $luaSyntaxCheck = Join-Path $toolsRoot "bin\LuaSyntaxCheck.class"
    $luaSyntaxRoot = Join-Path $toolsRoot "bin"
    if (Test-Path -LiteralPath $luaSyntaxCheck -PathType Leaf) {
        $luaFiles = @(Get-ChildItem -LiteralPath $modRoot -Recurse -Filter "*.lua" -File)
        foreach ($luaFile in $luaFiles) {
            & $java.Source "-classpath" "$luaSyntaxRoot;$projectZomboidJar" "LuaSyntaxCheck" $luaFile.FullName
            if ($LASTEXITCODE -ne 0) {
                throw "Lua syntax check failed: $($luaFile.FullName)"
            }
        }
    }

    $luaTestRunner = Join-Path $toolsRoot "bin\LuaTestRunner.class"
    if (Test-Path -LiteralPath $luaTestRunner -PathType Leaf) {
        Push-Location -LiteralPath $GameRoot
        try {
            & $java.Source "-classpath" "$luaSyntaxRoot;$projectZomboidJar" "LuaTestRunner" (Join-Path $projectRoot "tests\options_behavior.lua")
            if ($LASTEXITCODE -ne 0) {
                throw "Lua options behavior test failed"
            }
        } finally {
            Pop-Location
        }
    }

    $requiredModInfoFields = @(
        "id=RainMuteB4220",
        "modversion=1.0.0",
        "versionMin=42.20",
        'require=\ZombieBuddy',
        "javaJarFile=",
        "javaPkgName=com.yuruichang.rainmute",
        "ZBVersionMin=2.3.2"
    )
    $modInfo42 = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $modRoot "42\mod.info")
    $modInfoCommon = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $modRoot "common\mod.info")
    foreach ($field in $requiredModInfoFields) {
        if (-not $modInfo42.Contains($field) -or -not $modInfoCommon.Contains($field)) {
            throw "mod.info missing required field: $field"
        }
    }
    if (-not $modInfo42.Contains("javaJarFile=media/java/client/RainMute.jar") -or
            -not $modInfoCommon.Contains("javaJarFile=../42/media/java/client/RainMute.jar")) {
        throw "mod.info javaJarFile paths are inconsistent between version layers"
    }

    $modInfoCheck = Join-Path $toolsRoot "bin\ModInfoCheck.class"
    if (Test-Path -LiteralPath $modInfoCheck -PathType Leaf) {
        $previousOutputEncoding = [Console]::OutputEncoding
        try {
            [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
            $output = & $java.Source "-classpath" "$luaSyntaxRoot;$projectZomboidJar" "ModInfoCheck" $modRoot 2>&1
        } finally {
            [Console]::OutputEncoding = $previousOutputEncoding
        }
        $text = ($output | Out-String)
        foreach ($requiredLine in @(
            "selectedVersionDir=42",
            "id=RainMuteB4220",
            "name=Rain Sound Mute - B42.20",
            "versionMin=42.20"
        )) {
            if ($text -notmatch [regex]::Escape($requiredLine)) {
                throw "Game mod scanner did not report expected line: $requiredLine"
            }
        }
        $discoveredLine = @($output | Where-Object { $_ -match '^discovered=' })
        Write-Host "Game mod scanner OK ($($discoveredLine -join ';'))"
    }

    $translationFiles = @(Get-ChildItem -LiteralPath (Join-Path $modRoot "common\media\lua\shared\Translate") -Recurse -Filter "*.json" -File)
    foreach ($translationFile in $translationFiles) {
        Get-Content -Raw -Encoding UTF8 -LiteralPath $translationFile.FullName | ConvertFrom-Json | Out-Null
    }
}

if (-not $SkipSigning) {
    & (Join-Path $projectRoot "sign-rain-mute.ps1")
    if ($LASTEXITCODE -ne 0) {
        throw "ZombieBuddy signing failed with exit code $LASTEXITCODE"
    }
    if (-not (Test-Path -LiteralPath $signatureOutput -PathType Leaf)) {
        throw "ZombieBuddy signature sidecar was not created: $signatureOutput"
    }
}

New-Item -ItemType Directory -Path $packageRoot -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $projectRoot "Contents") -Destination $packageRoot -Recurse -Force
Copy-Item -LiteralPath (Join-Path $projectRoot "README.md") -Destination $packageRoot -Force
Copy-Item -LiteralPath (Join-Path $projectRoot "SIGNING.md") -Destination $packageRoot -Force

Compress-Archive -Path $packageRoot -DestinationPath $archiveOutput -CompressionLevel Optimal -Force

function Sync-WorkshopStaging {
    param([Parameter(Mandatory = $true)][string]$Target)

    $resolvedTarget = [IO.Path]::GetFullPath($Target)
    if ([string]::IsNullOrWhiteSpace($resolvedTarget) -or $resolvedTarget.Length -lt 10) {
        throw "Unsafe Workshop staging target: $Target"
    }

    New-Item -ItemType Directory -Path $resolvedTarget -Force | Out-Null
    Copy-Item -LiteralPath $workshopText -Destination (Join-Path $resolvedTarget "workshop.txt") -Force
    Copy-Item -LiteralPath $previewSource -Destination (Join-Path $resolvedTarget "preview.png") -Force
    Copy-Item -LiteralPath (Join-Path $projectRoot "Contents") -Destination $resolvedTarget -Recurse -Force
}

if (-not $SkipWorkshopSync) {
    Sync-WorkshopStaging -Target (Join-Path $projectRoot "WorkshopStaging\RainMute")
    Sync-WorkshopStaging -Target (Join-Path ([Environment]::GetFolderPath("UserProfile")) "Zomboid\Workshop\RainMute")
    Write-Host "Workshop staging synced (project mirror + user Workshop)"
}
$jarHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $jarOutput).Hash
$archiveHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $archiveOutput).Hash
Write-Host "Java bridge JAR: $jarOutput"
Write-Host "JAR SHA-256: $jarHash"
if (-not $SkipSigning) {
    $signatureHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $signatureOutput).Hash
    Write-Host "ZombieBuddy signature: $signatureOutput"
    Write-Host "Signature SHA-256: $signatureHash"
}
Write-Host "Package: $archiveOutput"
Write-Host "Package SHA-256: $archiveHash"
