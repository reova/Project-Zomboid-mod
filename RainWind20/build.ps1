[CmdletBinding()]
param(
    [string]$GameRoot = 'E:\Steam\steamapps\common\ProjectZomboid',
    [string]$StableZombieBuddyJar = (Join-Path $PSScriptRoot '../backups/ZombieBuddy-before-beta-20261007/ZombieBuddy.jar')
)
$ErrorActionPreference = 'Stop'
$project = $PSScriptRoot
$build = Join-Path $project 'build'
$classes = Join-Path $build 'classes/main'
$tests = Join-Path $build 'classes/test'
$mod = Join-Path $project 'Contents/mods/RainWind20'
$jar = Join-Path $mod '42/media/java/client/RainWind20Beta.jar'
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
$stableClasses = Join-Path $build 'classes/stable'
$stableTests = Join-Path $build 'classes/stable-test'
$stableSources = Join-Path $build 'stable-source'
$stableClasspath = "$GameRoot/projectzomboid.jar;$StableZombieBuddyJar"
if (-not (Test-Path -LiteralPath $StableZombieBuddyJar)) { throw 'Stable ZombieBuddy build dependency missing' }
New-Item -ItemType Directory -Force -Path $stableClasses,$stableTests,$stableSources | Out-Null
# The weather logic is shared; only the framework annotation namespace differs.
foreach ($file in Get-ChildItem -LiteralPath "$project/java/src/main/java" -Filter '*.java' -Recurse -File) {
    $text = [IO.File]::ReadAllText($file.FullName).Replace('me.zed_0xff.zombie_buddy.annotations.Patch','me.zed_0xff.zombie_buddy.Patch')
    [IO.File]::WriteAllText((Join-Path $stableSources $file.Name), $text, [Text.UTF8Encoding]::new($false))
}
$stableFiles = @(Get-ChildItem -LiteralPath $stableSources -Filter '*.java' -File).FullName
& javac --release 17 -encoding UTF-8 -classpath $stableClasspath -d $stableClasses @stableFiles
if ($LASTEXITCODE -ne 0) { throw 'Stable compilation failed' }
& jar --create --file "$mod/42/media/java/client/RainWind20.jar" -C $stableClasses .
if ($LASTEXITCODE -ne 0) { throw 'Stable JAR packaging failed' }
$stableTestFiles = @((Get-ChildItem -LiteralPath "$project/java/src/test-stable/java" -Filter '*.java' -Recurse -File).FullName)
$stableTestFiles += "$project/java/src/test/java/verification/AudioTarget.java"
$stableTestFiles += "$project/java/src/test/java/com/yuruichang/alwayslightrainzb/ModeSelectionTests.java"
& javac --release 17 -encoding UTF-8 -classpath "$stableClasses;$stableClasspath" -d $stableTests @stableTestFiles
if ($LASTEXITCODE -ne 0) { throw 'Stable test compilation failed' }
& java -ea '-Djdk.attach.allowAttachSelf=true' -classpath "$stableTests;$stableClasses;$stableClasspath" com.yuruichang.alwayslightrainzb.LightRainTests $project
if ($LASTEXITCODE -ne 0) { throw 'Stable runtime tests failed' }
foreach ($mode in @('absent','active','disabled')) {
    $vm = @()
    if ($mode -eq 'active') { $vm += "-javaagent:$standaloneJar" }
    if ($mode -eq 'disabled') { $vm += "-javaagent:${standaloneJar}=invalid" }
    & "$GameRoot/jre64/bin/java.exe" @vm -classpath "$stableTests;$stableClasses;$standaloneJar;$stableClasspath" com.yuruichang.alwayslightrainzb.ModeSelectionTests $mode
    if ($LASTEXITCODE -ne 0) { throw "Stable mode test failed: $mode" }
}
$sources = @(Get-ChildItem -LiteralPath "$project/java/src/main/java" -Filter '*.java' -Recurse -File).FullName
& javac --release 17 -encoding UTF-8 -classpath $classpath -d $classes @sources
if ($LASTEXITCODE -ne 0) { throw 'Compilation failed' }
& jar --create --file $jar -C $classes .
if ($LASTEXITCODE -ne 0) { throw 'JAR packaging failed' }
if (Test-Path -LiteralPath "$jar.zbs") { Remove-Item -LiteralPath "$jar.zbs" -Force }
$testSources = @(Get-ChildItem -LiteralPath "$project/java/src/test/java" -Filter '*.java' -Recurse -File).FullName
& javac --release 17 -encoding UTF-8 -classpath "$classes;$classpath" -d $tests @testSources
if ($LASTEXITCODE -ne 0) { throw 'Test compilation failed' }
& java -ea '-Djdk.attach.allowAttachSelf=true' -classpath "$tests;$classpath" com.yuruichang.alwayslightrainzb.LightRainTests $project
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
$package = Join-Path $build 'package/RainWind20'
$standaloneBundle = Join-Path $mod 'Standalone'
New-Item -ItemType Directory -Force -Path $standaloneBundle | Out-Null
foreach ($name in @('LightRainLoader.jar','Install.cmd','Uninstall.cmd','Launcher.ps1','Install-LightRain.ps1','README.md')) {
    Copy-Item -LiteralPath (Join-Path $standaloneDist $name) -Destination $standaloneBundle -Force
    if ((Get-FileHash -LiteralPath (Join-Path $standaloneDist $name)).Hash -ne (Get-FileHash -LiteralPath (Join-Path $standaloneBundle $name)).Hash) { throw 'Standalone bundle mismatch' }
}
New-Item -ItemType Directory -Force -Path $package | Out-Null
Copy-Item -LiteralPath "$project/Contents" -Destination $package -Recurse
Copy-Item -LiteralPath "$project/README.md" -Destination $package
Compress-Archive -Path $package -DestinationPath "$project/RainWind20-B42.20.zip" -Force
Write-Host "Built Rain and Wind 20% 1.4.0: $project/RainWind20-B42.20.zip"
$workshop = Join-Path $project 'Workshop/RainWind20'
if (Test-Path -LiteralPath $workshop) {
    $expected = [IO.Path]::GetFullPath((Join-Path $project 'Workshop/RainWind20'))
    if ([IO.Path]::GetFullPath($workshop) -ne $expected -or -not $expected.StartsWith([IO.Path]::GetFullPath($project) + [IO.Path]::DirectorySeparatorChar)) { throw 'Unsafe staging path' }
    Remove-Item -LiteralPath $workshop -Recurse -Force
}
New-Item -ItemType Directory -Path $workshop -Force | Out-Null
Copy-Item -LiteralPath "$project/Contents" -Destination $workshop -Recurse
Copy-Item -LiteralPath "$project/workshop.txt" -Destination $workshop
Copy-Item -LiteralPath "$project/assets/preview.png" -Destination "$workshop/preview.png"
foreach ($required in @('workshop.txt','preview.png','Contents/mods/RainWind20/42/mod.info','Contents/mods/RainWind20/common/mod.info','Contents/mods/RainWind20/42/media/java/client/RainWind20.jar')) {
    if (-not (Test-Path -LiteralPath (Join-Path $workshop $required))) { throw "Missing Workshop file: $required" }
}
& java -classpath "$tests;$classes;$classpath" com.yuruichang.alwayslightrainzb.WorkshopLayoutTests $workshop
if ($LASTEXITCODE -ne 0) { throw 'Workshop layout validation failed' }
Compress-Archive -LiteralPath $workshop -DestinationPath "$project/RainWind20-Workshop.zip" -Force
Write-Host "Workshop upload directory: $workshop"
