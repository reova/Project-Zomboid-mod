param(
    [string]$GameDir = 'E:\Steam\steamapps\common\ProjectZomboid',
    [string]$ViewpointJar = 'E:\Steam\steamapps\workshop\content\108600\3809306528\mods\Viewpoint\42\media\java\client\Viewpoint.jar',
    [string]$FollowingJar = '$env:USERPROFILE\Zomboid\Workshop\BasementRoomPartitions\Contents\mods\BasementRoomPartitions\42\media\java\shared\BasementRoomPartitions-zb3.jar'
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$jdk = 'C:\Program Files\Java\jdk-25.0.3\bin'
$core = Join-Path $GameDir 'ZombieBuddy.jar'
$gameJar = Join-Path $GameDir 'projectzomboid.jar'
$before = (Get-FileHash -LiteralPath $core).Hash
$classes = Join-Path $root 'build/classes'
$tests = Join-Path $root 'build/test-classes'
$modJar = Join-Path $root 'Contents/mods/ViewpointZB3Compatibility/42/media/java/client/ViewpointZB3Compatibility.jar'
New-Item -ItemType Directory -Force $classes,$tests,(Split-Path $modJar) | Out-Null
$sources = @(Get-ChildItem -LiteralPath (Join-Path $root 'java/src/main/java') -Recurse -Filter *.java | ForEach-Object FullName)
& "$jdk/javac.exe" --release 17 -encoding UTF-8 -cp $core -d $classes $sources
if ($LASTEXITCODE) { throw 'Main compilation failed' }
& "$jdk/jar.exe" --create --file $modJar -C $classes .
if ($LASTEXITCODE) { throw 'Mod packaging failed' }
$testSources = @(Get-ChildItem -LiteralPath (Join-Path $root 'java/src/test/java') -Recurse -Filter *.java | ForEach-Object FullName)
& "$jdk/javac.exe" --release 17 -encoding UTF-8 -cp "$core;$gameJar" -d $tests $testSources
if ($LASTEXITCODE) { throw 'Test compilation failed' }
$manifest = Join-Path $root 'build/test-agent.mf'
Set-Content -LiteralPath $manifest -Value "Premain-Class: local.vpcompat.tests.TestAgent`nCan-Retransform-Classes: true`n" -Encoding ascii
$agent = Join-Path $root 'build/test-agent.jar'
& "$jdk/jar.exe" --create --file $agent --manifest $manifest -C $tests local/vpcompat/tests/TestAgent.class
if ($LASTEXITCODE) { throw 'Test agent packaging failed' }
foreach ($mode in @('baseline','unsupported','fixed')) {
    & (Join-Path $GameDir 'jre64/bin/java.exe') --enable-native-access=ALL-UNNAMED --add-exports=java.base/jdk.internal.misc=ALL-UNNAMED "-javaagent:$agent" "-Djava.library.path=$GameDir" -ea -cp "$tests;$core;$gameJar;$GameDir" local.vpcompat.tests.CompatibilityRegression $mode $modJar $ViewpointJar $FollowingJar 2>&1 | Tee-Object -FilePath (Join-Path $root "build/$mode.log")
    if ($LASTEXITCODE) { throw "$mode regression failed" }
}
if ((Get-FileHash -LiteralPath $core).Hash -ne $before) { throw 'Core was modified' }
Write-Output 'PASS: official core unchanged'
$archive = Join-Path $root 'build/ViewpointZB3Compatibility-1.0.0.zip'
Compress-Archive -LiteralPath (Join-Path $root 'Contents'),(Join-Path $root 'README.md'),(Join-Path $root 'install.ps1'),(Join-Path $root 'licenses') -DestinationPath $archive -Force
Write-Output "Package: $archive"

