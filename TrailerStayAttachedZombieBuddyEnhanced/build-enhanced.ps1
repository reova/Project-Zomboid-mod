[CmdletBinding()]
param(
    [string]$GameRoot = 'E:\Steam\steamapps\common\ProjectZomboid',
    [string]$StableFramework = (Join-Path $PSScriptRoot '..\backups\ZombieBuddy-before-beta-20261007\stable-workshop-mod\libs\ZombieBuddy.jar'),
    [string]$BetaFramework = (Join-Path $GameRoot 'ZombieBuddy.jar'),
    [switch]$SkipTests,
    [switch]$SkipSigning = $true
)
$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$buildRoot = Join-Path $projectRoot 'build'
$modRoot = Join-Path $projectRoot 'Contents\mods\TrailerStayAttachedZombieBuddyEnhanced'
$javaOutput = Join-Path $modRoot '42\media\java\client'
$archiveOutput = Join-Path $projectRoot 'TrailerStayAttachedZombieBuddyEnhanced-B42.20.zip'
$preview = Join-Path $projectRoot 'Workshop\preview.png'
$gameJar = Join-Path $GameRoot 'projectzomboid.jar'
foreach ($required in @($StableFramework, $BetaFramework, $gameJar, $preview)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) { throw "Required file missing: $required" }
}
if ((Get-FileHash -LiteralPath $preview).Hash -ne 'CC2DC067DBC9F3305DBC44D2C2763CEBCD01EDD5CA399B2E628F3F4F0D07F2A1') {
    throw 'Canonical Workshop preview changed unexpectedly'
}
$javac = (Get-Command javac -ErrorAction Stop).Source
$jar = (Get-Command jar -ErrorAction Stop).Source
$java = (Get-Command java -ErrorAction Stop).Source
if (Test-Path -LiteralPath $buildRoot) {
    $resolvedBuild = [IO.Path]::GetFullPath($buildRoot)
    $resolvedProject = [IO.Path]::GetFullPath($projectRoot).TrimEnd('\')
    if (-not $resolvedBuild.StartsWith($resolvedProject + '\', [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Build directory is outside project'
    }
    Remove-Item -LiteralPath $resolvedBuild -Recurse -Force
}
New-Item -ItemType Directory -Path $javaOutput -Force | Out-Null
$variants = @(
    @{Name='stable'; Framework=$StableFramework; Jar='TrailerStayAttachedZombieBuddyEnhanced.jar'},
    @{Name='beta'; Framework=$BetaFramework; Jar='TrailerStayAttachedZombieBuddyEnhanced-beta.jar'}
)
# Both variants share the physics implementation; only the annotation namespace differs.
foreach ($variant in $variants) {
    $channel = $variant.Name
    $variantRoot = Join-Path $buildRoot $channel
    $sourceRoot = Join-Path $variantRoot 'src'
    $classes = Join-Path $variantRoot 'classes'
    $tests = Join-Path $variantRoot 'tests'
    New-Item -ItemType Directory -Path $sourceRoot, $classes, $tests -Force | Out-Null
    $originalSources = Join-Path $projectRoot 'java\src'
    foreach ($source in Get-ChildItem -LiteralPath $originalSources -Filter '*.java' -Recurse -File) {
        $destination = Join-Path $sourceRoot ([IO.Path]::GetRelativePath($originalSources, $source.FullName))
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        $text = [IO.File]::ReadAllText($source.FullName)
        if ($channel -eq 'stable') {
            $text = $text.Replace('import me.zed_0xff.zombie_buddy.annotations.Patch;', 'import me.zed_0xff.zombie_buddy.Patch;')
        }
        [IO.File]::WriteAllText($destination, $text, [Text.UTF8Encoding]::new($false))
    }
    $classpath = "$gameJar;$($variant.Framework)"
    $mainSources = @(Get-ChildItem (Join-Path $sourceRoot 'main') -Filter '*.java' -Recurse -File)
    & $javac --release 17 -encoding UTF-8 -classpath $classpath -d $classes @($mainSources.FullName)
    if ($LASTEXITCODE -ne 0) { throw "$channel compilation failed" }
    $jarPath = Join-Path $javaOutput $variant.Jar
    & $jar --create --file $jarPath -C $classes .
    if ($LASTEXITCODE -ne 0) { throw "$channel temporary JAR failed" }
    if (Test-Path -LiteralPath "$jarPath.zbs") { Remove-Item -LiteralPath "$jarPath.zbs" -Force }
    if (-not $SkipTests) {
        $testSources = @(Get-ChildItem (Join-Path $sourceRoot 'test') -Filter '*.java' -Recurse -File)
        & $javac --release 17 -encoding UTF-8 -classpath "$classes;$classpath" -d $tests @($testSources.FullName)
        if ($LASTEXITCODE -ne 0) { throw "$channel test compilation failed" }
    }
}
foreach ($variant in $variants) {
    $channel = $variant.Name
    $classes = Join-Path $buildRoot "$channel\classes"
    $tests = Join-Path $buildRoot "$channel\tests"
    $classpath = "$tests;$classes;$gameJar;$($variant.Framework)"
    if (-not $SkipTests) {
        foreach ($test in @('ModLogicTests', 'ZombieBuddyAdviceCompatibilityTests', 'ZombieBuddyModInfoTests')) {
            Write-Host "Testing $channel / $test"
            & $java -ea '-Djdk.attach.allowAttachSelf=true' -classpath $classpath "com.yuruichang.trailerstayattachedzb.$test" $projectRoot $channel
            if ($LASTEXITCODE -ne 0) { throw "$channel / $test failed" }
        }
    }
    if (-not $SkipSigning) {
        & (Join-Path $projectRoot 'sign-enhanced.ps1') -JarName $variant.Jar -ClassesDirectory "build/$channel/classes"
        if ($LASTEXITCODE -ne 0) { throw "$channel signing failed" }
    }
}
$packageRoot = Join-Path $buildRoot 'package\TrailerStayAttachedZombieBuddyEnhanced'
New-Item -ItemType Directory -Path $packageRoot -Force | Out-Null
foreach ($name in @('Contents', 'README.md', 'SIGNING.md', 'TrailerStayAttachedZombieBuddyEnhanced-WORKSHOP.txt')) {
    Copy-Item -LiteralPath (Join-Path $projectRoot $name) -Destination $packageRoot -Recurse -Force
}
Copy-Item -LiteralPath $preview -Destination (Join-Path $packageRoot 'preview.png') -Force
Compress-Archive -Path $packageRoot -DestinationPath $archiveOutput -CompressionLevel Optimal -Force
Get-ChildItem -LiteralPath $javaOutput -File | Get-FileHash -Algorithm SHA256
Get-FileHash -LiteralPath $archiveOutput -Algorithm SHA256
