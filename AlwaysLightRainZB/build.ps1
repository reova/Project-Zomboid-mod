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
$mod = Join-Path $project 'Contents/mods/AlwaysLightRainZB'
$jar = Join-Path $mod '42/media/java/client/AlwaysLightRainZB.jar'
$classpath = "$GameRoot\projectzomboid.jar;$GameRoot\ZombieBuddy.jar"
$standaloneDist = Join-Path (Split-Path $project) 'LightRainLoader/dist'
$standaloneJar = Join-Path $standaloneDist 'LightRainLoader.jar'
foreach ($required in @('LightRainLoader.jar','Install.cmd','Uninstall.cmd','Launcher.ps1','Install-LightRain.ps1','README.md')) {
    if (-not (Test-Path -LiteralPath (Join-Path $standaloneDist $required))) { throw "Build standalone package first: $required" }
}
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
& java -ea '-Djdk.attach.allowAttachSelf=true' -classpath "$tests;$classes;$classpath" com.yuruichang.alwayslightrainzb.LightRainTests $project
if ($LASTEXITCODE -ne 0) { throw 'LightRain tests failed' }
& java -classpath "$tests;$classes;$classpath" com.yuruichang.alwayslightrainzb.ModeSelectionTests absent
if ($LASTEXITCODE -ne 0) { throw 'Standalone-absent fallback failed' }
& "$GameRoot/jre64/bin/java.exe" "-javaagent:$standaloneJar" -classpath "$tests;$classes;$standaloneJar;$classpath" com.yuruichang.alwayslightrainzb.ModeSelectionTests active
if ($LASTEXITCODE -ne 0) { throw 'Active standalone exclusion failed' }
& "$GameRoot/jre64/bin/java.exe" "-javaagent:$standaloneJar=invalid" -classpath "$tests;$classes;$standaloneJar;$classpath" com.yuruichang.alwayslightrainzb.ModeSelectionTests disabled
if ($LASTEXITCODE -ne 0) { throw 'Disabled standalone fallback failed' }
$syntaxRoot = Join-Path (Split-Path $project) 'tools/bin'
& java -classpath "$syntaxRoot;$GameRoot/projectzomboid.jar" LuaSyntaxCheck "$mod/42/media/lua/client/LightRain_Status.lua"
if ($LASTEXITCODE -ne 0) { throw 'Lua syntax validation failed' }
if (-not $SkipSigning) {
    & "$project/sign-rain-volume.ps1"
    if (-not (Test-Path -LiteralPath "$jar.zbs")) { throw 'Signature missing' }
}
$package = Join-Path $build 'package/AlwaysLightRainZB'
$standaloneBundle = Join-Path $mod 'Standalone'
New-Item -ItemType Directory -Force -Path $standaloneBundle | Out-Null
foreach ($name in @('LightRainLoader.jar','Install.cmd','Uninstall.cmd','Launcher.ps1','Install-LightRain.ps1','README.md')) {
    Copy-Item -LiteralPath (Join-Path $standaloneDist $name) -Destination $standaloneBundle -Force
    if ((Get-FileHash -LiteralPath (Join-Path $standaloneDist $name)).Hash -ne (Get-FileHash -LiteralPath (Join-Path $standaloneBundle $name)).Hash) { throw 'Standalone bundle mismatch' }
}
New-Item -ItemType Directory -Force -Path $package | Out-Null
Copy-Item -LiteralPath "$project/Contents" -Destination $package -Recurse
Copy-Item -LiteralPath "$project/README.md" -Destination $package
Compress-Archive -Path $package -DestinationPath "$project/AlwaysLightRainZB-B42.20.zip" -Force
Write-Host "Built Rain and Wind 20% 1.3.0: $project/AlwaysLightRainZB-B42.20.zip"
$workshop = Join-Path $project 'Workshop/AlwaysLightRainZB'
if (Test-Path -LiteralPath $workshop) {
    $expected = [IO.Path]::GetFullPath((Join-Path $project 'Workshop/AlwaysLightRainZB'))
    if ([IO.Path]::GetFullPath($workshop) -ne $expected -or -not $expected.StartsWith([IO.Path]::GetFullPath($project) + [IO.Path]::DirectorySeparatorChar)) { throw 'Unsafe staging path' }
    Remove-Item -LiteralPath $workshop -Recurse -Force
}
New-Item -ItemType Directory -Path $workshop -Force | Out-Null
Copy-Item -LiteralPath "$project/Contents" -Destination $workshop -Recurse
Copy-Item -LiteralPath "$project/workshop.txt" -Destination $workshop
Copy-Item -LiteralPath "$project/assets/preview.png" -Destination "$workshop/preview.png"
foreach ($required in @('workshop.txt','preview.png','Contents/mods/AlwaysLightRainZB/42/mod.info','Contents/mods/AlwaysLightRainZB/common/mod.info','Contents/mods/AlwaysLightRainZB/42/media/java/client/AlwaysLightRainZB.jar')) {
    if (-not (Test-Path -LiteralPath (Join-Path $workshop $required))) { throw "Missing Workshop file: $required" }
}
& java -classpath "$tests;$classes;$classpath" com.yuruichang.alwayslightrainzb.WorkshopLayoutTests $workshop
if ($LASTEXITCODE -ne 0) { throw 'Workshop layout validation failed' }
Compress-Archive -LiteralPath $workshop -DestinationPath "$project/AlwaysLightRainZB-Workshop.zip" -Force
Write-Host "Workshop upload directory: $workshop"
