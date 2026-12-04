[CmdletBinding()]
param(
    [string]$GameRoot = 'E:\Steam\steamapps\common\ProjectZomboid',
    [string]$StableZombieBuddyJar = '',
    [string]$ModernZombieBuddyJar = ''
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$run = Join-Path $root ('build/run-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$mod = Join-Path $root 'Contents/mods/BasementRoomPartitions'
$jarDir = Join-Path $mod '42/media/java/shared'
$gameJar = Join-Path $GameRoot 'projectzomboid.jar'
if (-not $StableZombieBuddyJar) {
    $StableZombieBuddyJar = Join-Path (Split-Path -Parent $root) 'backups/ZombieBuddy-before-beta-20261007/stable-workshop-mod/libs/ZombieBuddy.jar'
}
if (-not $ModernZombieBuddyJar) { $ModernZombieBuddyJar = Join-Path $GameRoot 'ZombieBuddy.jar' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Read-ZombieBuddyVersion([string]$Path) {
    $archive = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $reader = [IO.StreamReader]::new($archive.GetEntry('META-INF/MANIFEST.MF').Open())
        try { $manifest = $reader.ReadToEnd() } finally { $reader.Dispose() }
        $match = [regex]::Match($manifest, '(?m)^Implementation-Version:\s*([^\r\n]+)')
        if (-not $match.Success) { throw "Missing ZombieBuddy version: $Path" }
        return $match.Groups[1].Value.Trim()
    } finally { $archive.Dispose() }
}
foreach ($required in @($gameJar, $StableZombieBuddyJar, $ModernZombieBuddyJar)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Missing build dependency: $required" }
}
$stableVersion = Read-ZombieBuddyVersion $StableZombieBuddyJar
$modernVersion = Read-ZombieBuddyVersion $ModernZombieBuddyJar
if ($stableVersion -ne '2.3.4') { throw "Stable build requires ZombieBuddy 2.3.4; found $stableVersion" }
if ($modernVersion -notmatch '^3\.') { throw "Modern build requires ZombieBuddy 3.x; found $modernVersion" }
$variants = @(
    @{ Key = 'zb2'; Target = '2.3.4'; Jar = $StableZombieBuddyJar; CompileVersion = $stableVersion },
    @{ Key = 'zb3'; Target = '3.0.0'; Jar = $ModernZombieBuddyJar; CompileVersion = $modernVersion }
)
$sources = @(Get-ChildItem -LiteralPath (Join-Path $root 'java/src/main/java') -Recurse -File -Filter '*.java')
$testSources = @(Get-ChildItem -LiteralPath (Join-Path $root 'java/src/test/java') -Recurse -File -Filter '*.java')
New-Item -ItemType Directory -Force -Path $jarDir | Out-Null
foreach ($variant in $variants) {
    $stage = Join-Path $run $variant.Key
    $classes = Join-Path $stage 'classes'
    $tests = Join-Path $stage 'tests'
    New-Item -ItemType Directory -Force -Path $classes,$tests | Out-Null
    $generated = Join-Path $stage 'BuildInfo.java'
    [IO.File]::WriteAllText($generated,
        ('package local.basementrooms; final class BuildInfo { static final String TARGET_API = "' + $variant.Target + '"; }'),
        [Text.UTF8Encoding]::new($false))
    $cp = "$gameJar;$($variant.Jar)"
    & javac --release 17 -encoding UTF-8 -g -classpath $cp -d $classes @($sources.FullName) $generated
    if ($LASTEXITCODE -ne 0) { throw "$($variant.Key) compilation failed" }
    $manifestPath = Join-Path $stage 'MANIFEST.MF'
    [IO.File]::WriteAllText($manifestPath,
        "Manifest-Version: 1.0`nImplementation-Title: Basement Room Partitions`nImplementation-Version: 1.0.2`nZombieBuddy-Target-API: $($variant.Target)`nZombieBuddy-Compile-Version: $($variant.CompileVersion)`n`n",
        [Text.UTF8Encoding]::new($false))
    $output = Join-Path $jarDir ("BasementRoomPartitions-$($variant.Key).jar")
    & jar --create --file $output --manifest $manifestPath -C $classes .
    if ($LASTEXITCODE -ne 0) { throw "$($variant.Key) packaging failed" }
    & javac --release 17 -encoding UTF-8 -classpath "$output;$cp" -d $tests @($testSources.FullName)
    if ($LASTEXITCODE -ne 0) { throw "$($variant.Key) test compilation failed" }
    $variant.Tests = $tests
    Push-Location -LiteralPath $GameRoot
    try {
        & java -classpath "$tests;$output;$cp" local.basementrooms.TestMain $root
        if ($LASTEXITCODE -ne 0) { throw "$($variant.Key) behavior tests failed" }
    } finally { Pop-Location }
    Write-Output "Built $($variant.Key) against ZombieBuddy $($variant.CompileVersion)"
}
foreach ($variant in $variants) {
    $output = Join-Path $jarDir ("BasementRoomPartitions-$($variant.Key).jar")
    & java -classpath "$($variant.Tests);$output;$gameJar;$($variant.Jar)" local.basementrooms.MetadataTest $mod $variant.Key
    if ($LASTEXITCODE -ne 0) { throw "$($variant.Key) loader selection tests failed" }
}
# Retire the previous single-JAR output after both replacements have passed tests.
foreach ($name in @('BasementRoomPartitions.jar', 'BasementRoomPartitions.jar.zbs')) {
    $legacy = Join-Path $jarDir $name
    if (Test-Path -LiteralPath $legacy -PathType Leaf) {
        $backup = Join-Path $root 'backups/1.0.0'
        New-Item -ItemType Directory -Force -Path $backup | Out-Null
        Copy-Item -LiteralPath $legacy -Destination $backup -Force
        Remove-Item -LiteralPath $legacy -Force
    }
}
$package = Join-Path $run 'package'
$stagingPackage = Join-Path $package 'BasementRoomPartitions'
$modParent = Join-Path $stagingPackage 'Contents/mods'
New-Item -ItemType Directory -Force -Path $modParent | Out-Null
Copy-Item -LiteralPath $mod -Destination $modParent -Recurse -Force
foreach ($name in @('README.md','WORKSHOP_DESCRIPTION.txt','workshop.txt','preview.png')) {
    Copy-Item -LiteralPath (Join-Path $root $name) -Destination (Join-Path $stagingPackage $name) -Force
}
Compress-Archive -Path "$package/*" -DestinationPath (Join-Path $root 'BasementRoomPartitions-1.0.2.zip') -Force
Write-Output 'Built BasementRoomPartitions-1.0.2.zip (ZombieBuddy 2.x + 3.x)'
