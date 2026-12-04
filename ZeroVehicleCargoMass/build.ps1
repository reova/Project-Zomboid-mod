[CmdletBinding()]
param(
    [string]$GameRoot = "E:\Steam\steamapps\common\ProjectZomboid",
    [switch]$SkipTests,
    [string]$ZombieBuddyJar = '',
    [switch]$Sign,
    [ValidateSet('stable','beta')][string]$Variant = 'beta'
)

$ErrorActionPreference = "Stop"

$projectRoot = $PSScriptRoot
$buildRoot = Join-Path $projectRoot "build"
$mainClasses = Join-Path $buildRoot "classes\main"
$testClasses = Join-Path $buildRoot "classes\test"
$packageRoot = Join-Path $buildRoot "package\ZeroVehicleCargoMass"
$modRoot = Join-Path $projectRoot "Contents\mods\ZeroVehicleCargoMass"
$jarName = if ($Variant -eq 'beta') { 'ZeroVehicleCargoMass-beta.jar' } else { 'ZeroVehicleCargoMass.jar' }
$jarOutput = Join-Path $modRoot "42\media\java\shared\$jarName"
$archiveOutput = Join-Path $projectRoot "ZeroVehicleCargoMass-B42.20.zip"
$projectZomboidJar = Join-Path $GameRoot "projectzomboid.jar"
if (-not $ZombieBuddyJar) { $ZombieBuddyJar = Join-Path $GameRoot "ZombieBuddy.jar" }

foreach ($required in @(
    $projectZomboidJar,
    $zombieBuddyJar,
    (Join-Path $modRoot "common\mod.info"),
    (Join-Path $modRoot "42\mod.info"),
    (Join-Path $projectRoot "README.md"),
    (Join-Path $projectRoot "WORKSHOP_DESCRIPTION.txt")
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required input not found: $required"
    }
}

$javac = Get-Command javac -ErrorAction Stop
$java = Get-Command java -ErrorAction Stop
$jar = Get-Command jar -ErrorAction Stop
$javap = Get-Command javap -ErrorAction Stop

if (Test-Path -LiteralPath $buildRoot) {
    $resolvedProject = [IO.Path]::GetFullPath($projectRoot).TrimEnd(
        [IO.Path]::DirectorySeparatorChar,
        [IO.Path]::AltDirectorySeparatorChar)
    $resolvedBuild = [IO.Path]::GetFullPath($buildRoot)
    $expectedPrefix = $resolvedProject + [IO.Path]::DirectorySeparatorChar
    if (-not $resolvedBuild.StartsWith(
        $expectedPrefix,
        [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to clean build path outside project: $resolvedBuild"
    }
    Remove-Item -LiteralPath $resolvedBuild -Recurse -Force
}

New-Item -ItemType Directory -Path @(
    $mainClasses,
    $testClasses,
    (Split-Path -Parent $jarOutput)
) -Force | Out-Null

if (Test-Path -LiteralPath $jarOutput -PathType Leaf) {
    Remove-Item -LiteralPath $jarOutput -Force
}
if (Test-Path -LiteralPath "$jarOutput.zbs") {
    Remove-Item -LiteralPath "$jarOutput.zbs" -Force
}

$classpath = "$projectZomboidJar;$zombieBuddyJar"
$sourceRoot = Join-Path $projectRoot 'java\src'
if ($Variant -eq 'stable') {
    $generatedRoot = Join-Path $buildRoot 'generated-src'
    foreach ($file in Get-ChildItem -LiteralPath $sourceRoot -Recurse -Filter '*.java' -File) {
        $relative = $file.FullName.Substring($sourceRoot.Length).TrimStart('\')
        $destination = Join-Path $generatedRoot $relative
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        $content = [IO.File]::ReadAllText($file.FullName).Replace('import me.zed_0xff.zombie_buddy.annotations.Patch;', 'import me.zed_0xff.zombie_buddy.Patch;')
        [IO.File]::WriteAllText($destination, $content, [Text.UTF8Encoding]::new($false))
    }
    $sourceRoot = $generatedRoot
}
$mainSources = @(
    Get-ChildItem -LiteralPath (Join-Path $sourceRoot "main\java") `
        -Recurse -Filter "*.java" -File
)
if ($mainSources.Count -eq 0) {
    throw "No Java main sources found"
}

$mainArgs = @(
    "--release", "17",
    "-encoding", "UTF-8",
    "-g",
    "-parameters",
    "-classpath", $classpath,
    "-d", $mainClasses
)
$mainArgs += @($mainSources.FullName)
& $javac.Source @mainArgs
if ($LASTEXITCODE -ne 0) {
    throw "Java main compilation failed with exit code $LASTEXITCODE"
}

& $jar.Source "--create" "--file" $jarOutput "-C" $mainClasses "."
if ($LASTEXITCODE -ne 0) {
    throw "Java patch JAR creation failed with exit code $LASTEXITCODE"
}

function Assert-TextContains {
    param(
        [Parameter(Mandatory)] [string]$Text,
        [Parameter(Mandatory)] [string]$Needle,
        [Parameter(Mandatory)] [string]$Message
    )
    if (-not $Text.Contains($Needle)) {
        throw $Message
    }
}

$baseVehicleBytecode = (& $javap.Source `
    "-classpath" $projectZomboidJar `
    "-c" "-p" "zombie.vehicles.BaseVehicle") -join "`n"
if ($LASTEXITCODE -ne 0) {
    throw "Could not inspect the installed BaseVehicle bytecode"
}

$methodMatch = [regex]::Match(
    $baseVehicleBytecode,
    '(?ms)^  public void updateTotalMass\(\);\r?\n    Code:\r?\n.*?(?=^  (?:public|private|protected) )')
if (-not $methodMatch.Success) {
    throw "Installed BaseVehicle.updateTotalMass() bytecode was not found"
}
$vanillaMassMethod = $methodMatch.Value
Assert-TextContains $vanillaMassMethod "ItemContainer.getCapacityWeight" `
    "Installed updateTotalMass no longer reads container cargo weight; review the patch"
Assert-TextContains $vanillaMassMethod "InventoryItem.getWeight" `
    "Installed updateTotalMass no longer reads installed part weight; review the patch"
Assert-TextContains $vanillaMassMethod "Bullet.setVehicleMass" `
    "Installed updateTotalMass no longer updates Bullet mass; review the patch"

$runtimeBytecode = (& $javap.Source `
    "-classpath" "$mainClasses;$classpath" `
    "-c" "-p" "com.yuruichang.zerovehiclecargomass.VehicleMassRuntime") -join "`n"
if ($LASTEXITCODE -ne 0) {
    throw "Could not inspect the compiled replacement bytecode"
}
foreach ($requiredCall in @(
    "VehiclePart.getInventoryItem",
    "InventoryItem.getWeight",
    "BaseVehicle.getInitialMass",
    "BaseVehicle.setMass",
    "Bullet.setVehicleMass"
)) {
    Assert-TextContains $runtimeBytecode $requiredCall `
        "Compiled replacement is missing required call: $requiredCall"
}
if ($runtimeBytecode.Contains("ItemContainer") -or
        $runtimeBytecode.Contains("getCapacityWeight")) {
    throw "Compiled replacement unexpectedly accesses vehicle container cargo"
}

if (-not $SkipTests) {
    $testSources = @(
        Get-ChildItem -LiteralPath (Join-Path $sourceRoot "test\java") `
            -Recurse -Filter "*.java" -File
    )
    if ($testSources.Count -eq 0) {
        throw "No Java test sources found"
    }

    $testArgs = @(
        "--release", "17",
        "-encoding", "UTF-8",
        "-classpath", "$mainClasses;$classpath",
        "-d", $testClasses
    )
    $testArgs += @($testSources.FullName)
    & $javac.Source @testArgs
    if ($LASTEXITCODE -ne 0) {
        throw "Java test compilation failed with exit code $LASTEXITCODE"
    }

    $runtimeClasspath = "$testClasses;$mainClasses;$classpath"
    & $java.Source "-ea" "-classpath" $runtimeClasspath `
        "com.yuruichang.zerovehiclecargomass.ModLogicTests"
    if ($LASTEXITCODE -ne 0) {
        throw "Mass policy tests failed with exit code $LASTEXITCODE"
    }

    & $java.Source "-ea" "-Djdk.attach.allowAttachSelf=true" `
        "-classpath" $runtimeClasspath `
        "com.yuruichang.zerovehiclecargomass.ZombieBuddyAdviceCompatibilityTests"
    if ($LASTEXITCODE -ne 0) {
        throw "ZombieBuddy advice compatibility tests failed with exit code $LASTEXITCODE"
    }

    & $java.Source "-ea" "-classpath" $runtimeClasspath `
        "com.yuruichang.zerovehiclecargomass.ZombieBuddyModInfoTests" `
        $modRoot
    if ($LASTEXITCODE -ne 0) {
        throw "ZombieBuddy mod.info tests failed with exit code $LASTEXITCODE"
    }
}

if ($Sign) {
    & (Join-Path $projectRoot 'sign.ps1') -Variant $Variant
    if (-not (Test-Path -LiteralPath "$jarOutput.zbs")) { throw 'Signed release is missing its signature' }
    & $java.Source '-classpath' $zombieBuddyJar (Join-Path $projectRoot 'tests\VerifyReleaseSignature.java') $jarOutput
    if ($LASTEXITCODE -ne 0) { throw 'ZombieBuddy author signature verification failed' }
    if (-not $SkipTests) {
        $signedClasspath = "$testClasses;$jarOutput;$classpath"
        & $java.Source '-ea' '-classpath' $signedClasspath 'com.yuruichang.zerovehiclecargomass.ModLogicTests'
        if ($LASTEXITCODE -ne 0) { throw 'Signed JAR logic tests failed' }
        & $java.Source '-ea' '-Djdk.attach.allowAttachSelf=true' '-classpath' $signedClasspath 'com.yuruichang.zerovehiclecargomass.ZombieBuddyAdviceCompatibilityTests'
        if ($LASTEXITCODE -ne 0) { throw 'Signed JAR injection tests failed' }
    }
}

New-Item -ItemType Directory -Path $packageRoot -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $modRoot "42"), (Join-Path $modRoot "common") `
    -Destination $packageRoot -Recurse -Force
Copy-Item -LiteralPath (Join-Path $projectRoot "README.md") `
    -Destination $packageRoot -Force
Copy-Item -LiteralPath (Join-Path $projectRoot "WORKSHOP_DESCRIPTION.txt") `
    -Destination $packageRoot -Force
Copy-Item -LiteralPath (Join-Path $projectRoot "THIRD_PARTY_NOTICES.md") `
    -Destination $packageRoot -Force

if (-not $SkipTests) {
    & $java.Source "-ea" "-classpath" $runtimeClasspath `
        "com.yuruichang.zerovehiclecargomass.ZombieBuddyModInfoTests" $packageRoot
    if ($LASTEXITCODE -ne 0) { throw "Packaged local mod root failed validation" }
}

Compress-Archive -LiteralPath $packageRoot `
    -DestinationPath $archiveOutput -CompressionLevel Optimal -Force

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($archiveOutput)
try {
    $entryNames = @($zip.Entries | ForEach-Object FullName)
    $requiredEntry = "ZeroVehicleCargoMass/42/media/java/shared/$jarName"
    if ($entryNames -notcontains $requiredEntry) {
        throw "Package is missing the shared Java patch JAR: $requiredEntry"
    }
    if ($Sign -and $entryNames -notcontains "$requiredEntry.zbs") {
        throw 'Signed installation ZIP is missing the signature sidecar'
    }
    foreach ($metadataEntry in @('ZeroVehicleCargoMass/42/mod.info', 'ZeroVehicleCargoMass/common/mod.info')) {
        if ($entryNames -notcontains $metadataEntry) { throw "Missing local mod metadata: $metadataEntry" }
    }
    if ($entryNames -match '^ZeroVehicleCargoMass/Contents/') {
        throw "Local installation ZIP must not contain the Workshop Contents wrapper"
    }
} finally {
    $zip.Dispose()
}

$jarHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $jarOutput).Hash
$archiveHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $archiveOutput).Hash
Write-Host "Java patch JAR: $jarOutput"
Write-Host "JAR SHA-256: $jarHash"
Write-Host "Package: $archiveOutput"
Write-Host "Package SHA-256: $archiveHash"
if ($Sign) { Write-Host 'Signed release includes the matching .jar.zbs sidecar.' }
else { Write-Warning 'Unsigned development build; use -Sign for release.' }
