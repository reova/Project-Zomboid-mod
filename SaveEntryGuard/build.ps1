[CmdletBinding()]
param(
    [string]$GameRoot = 'E:\Steam\steamapps\common\ProjectZomboid',
    [string]$StableZombieBuddy = (Join-Path $PSScriptRoot '../backups/ZombieBuddy-before-beta-20261007/ZombieBuddy.jar')
)
$ErrorActionPreference = 'Stop'
$run = Join-Path $PSScriptRoot ('build/' + [Guid]::NewGuid().ToString('N'))
$classes = Join-Path $run 'classes'
$tests = Join-Path $run 'tests'
$mod = Join-Path $PSScriptRoot 'Contents/mods/SaveEntryGuard'
$output = Join-Path $mod '42/media/java/shared/SaveEntryGuard.jar'
$game = Join-Path $GameRoot 'projectzomboid.jar'
New-Item -ItemType Directory -Force -Path $classes,$tests,(Split-Path -Parent $output) | Out-Null
$sources = @((Get-ChildItem "$PSScriptRoot/java/src/main/java" -Recurse -File -Filter '*.java').FullName)
& javac --release 17 -encoding UTF-8 -classpath "$game;$StableZombieBuddy" -d $classes @sources
if ($LASTEXITCODE -ne 0) { throw 'Compilation failed' }
& jar --create --file $output -C $classes .
if ($LASTEXITCODE -ne 0) { throw 'Packaging failed' }
$testSources = @((Get-ChildItem "$PSScriptRoot/java/src/test/java" -Recurse -File -Filter '*.java').FullName)
& javac --release 17 -encoding UTF-8 -classpath "$game;$StableZombieBuddy" -d $tests @testSources
if ($LASTEXITCODE -ne 0) { throw 'Test compilation failed' }
Push-Location -LiteralPath $GameRoot
try {
    foreach ($mode in @('baseline','stable','stable-loaded','modern','modern-loaded')) {
        $buddy = if ($mode.StartsWith('modern')) { Join-Path $GameRoot 'ZombieBuddy.jar' } else { $StableZombieBuddy }
        $cp = "$tests;$game;$buddy"
        if (-not $mode.StartsWith('modern')) { $cp += ";$output" }
        & java -Xverify:all '-XX:+EnableDynamicAgentLoading' '-Djdk.attach.allowAttachSelf=true' -classpath $cp local.saveguard.tests.Regression $mode $output
        if ($LASTEXITCODE -ne 0) { throw "Regression failed: $mode" }
    }
} finally { Pop-Location }
$package = Join-Path $run 'package'
New-Item -ItemType Directory -Force -Path $package | Out-Null
Copy-Item -LiteralPath $mod -Destination $package -Recurse
Copy-Item -LiteralPath "$PSScriptRoot/安装与测试说明.txt" -Destination $package
Compress-Archive -Path "$package/*" -DestinationPath "$PSScriptRoot/SaveEntryGuard-B42.21-Test.zip" -Force
Get-FileHash -LiteralPath $output -Algorithm SHA256
