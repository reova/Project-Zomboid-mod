[CmdletBinding()]
param(
    [string]$GameRoot = 'E:\Steam\steamapps\common\ProjectZomboid',
    [switch]$SkipSigning
)
$ErrorActionPreference = 'Stop'
$project = $PSScriptRoot
$build = Join-Path $project 'build'
$classes = Join-Path $build 'classes/main'
$tests = Join-Path $build 'classes/test'
$mod = Join-Path $project 'Contents/mods/RainVolumeControl'
$jar = Join-Path $mod '42/media/java/client/RainVolumeControl.jar'
$classpath = "$GameRoot\projectzomboid.jar;$GameRoot\ZombieBuddy.jar"
foreach ($dependency in $classpath.Split(';')) {
    if (-not (Test-Path -LiteralPath $dependency)) { throw "Missing dependency: $dependency" }
}
# Exact project-owned build directory; never merge stale classes into a release.
if (Test-Path -LiteralPath $build) {
    if ([IO.Path]::GetFullPath($build) -ne [IO.Path]::GetFullPath((Join-Path $project 'build'))) { throw 'Invalid build path' }
    Remove-Item -LiteralPath $build -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $classes,$tests,(Split-Path $jar) | Out-Null
$sources = @(Get-ChildItem -LiteralPath "$project/java/src/main/java" -Filter '*.java' -Recurse -File).FullName
& javac --release 17 -encoding UTF-8 -classpath $classpath -d $classes @sources
if ($LASTEXITCODE -ne 0) { throw 'Compilation failed' }
& jar --create --file $jar -C $classes .
if ($LASTEXITCODE -ne 0) { throw 'JAR packaging failed' }
if (Test-Path -LiteralPath "$jar.zbs") { Remove-Item -LiteralPath "$jar.zbs" -Force }
$testSources = @(Get-ChildItem -LiteralPath "$project/java/src/test/java" -Filter '*.java' -Recurse -File).FullName
& javac --release 17 -encoding UTF-8 -classpath "$classes;$classpath" -d $tests @testSources
if ($LASTEXITCODE -ne 0) { throw 'Test compilation failed' }
& java -ea '-Djdk.attach.allowAttachSelf=true' -classpath "$tests;$classes;$classpath" com.yuruichang.rainvolumecontrol.LightRainTests $project
if ($LASTEXITCODE -ne 0) { throw 'LightRain tests failed' }
$syntaxRoot = Join-Path (Split-Path $project) 'tools/bin'
& java -classpath "$syntaxRoot;$GameRoot/projectzomboid.jar" LuaSyntaxCheck "$mod/42/media/lua/client/LightRain_Status.lua"
if ($LASTEXITCODE -ne 0) { throw 'Lua syntax validation failed' }
if (-not $SkipSigning) {
    & "$project/sign-rain-volume.ps1"
    if (-not (Test-Path -LiteralPath "$jar.zbs")) { throw 'Signature missing' }
}
$package = Join-Path $build 'package/RainVolumeControl'
New-Item -ItemType Directory -Force -Path $package | Out-Null
Copy-Item -LiteralPath "$project/Contents" -Destination $package -Recurse
Copy-Item -LiteralPath "$project/README.md" -Destination $package
Compress-Archive -Path $package -DestinationPath "$project/RainVolumeControl-B42.20.zip" -Force
Write-Host "Built Always Light Rain 2.0.0: $project/RainVolumeControl-B42.20.zip"
