[CmdletBinding()]
param([string]$GameRoot = 'E:\Steam\steamapps\common\ProjectZomboid')
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$run = Join-Path $root ('build/run-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$classes = Join-Path $run 'classes'
$tests = Join-Path $run 'tests'
$mod = Join-Path $root 'Contents/mods/ForceIndoorArea'
$output = Join-Path $mod '42/media/java/shared/ForceIndoorArea.jar'
$cp = (Join-Path $GameRoot 'projectzomboid.jar') + ';' + (Join-Path $GameRoot 'ZombieBuddy.jar')
New-Item -ItemType Directory -Force -Path $classes,$tests,(Split-Path -Parent $output) | Out-Null
$sources = @(Get-ChildItem -LiteralPath (Join-Path $root 'java/src/main/java') -Recurse -File -Filter '*.java')
& javac --release 17 -encoding UTF-8 -g -classpath $cp -d $classes @($sources.FullName)
if ($LASTEXITCODE -ne 0) { throw 'Compilation failed' }
$testSources = @(Get-ChildItem -LiteralPath (Join-Path $root 'java/src/test/java') -Recurse -File -Filter '*.java')
& javac --release 17 -encoding UTF-8 -classpath "$classes;$cp" -d $tests @($testSources.FullName)
if ($LASTEXITCODE -ne 0) { throw 'Test compilation failed' }
$candidate = Join-Path $run 'patch-candidate.jar'
& jar --create --file $candidate -C $classes .
if ($LASTEXITCODE -ne 0) { throw 'Candidate packaging failed' }
Push-Location -LiteralPath $GameRoot
try {
    & java -classpath "$tests;$classes;$cp" local.forceindoor.TestMain $root
    if ($LASTEXITCODE -ne 0) { throw 'Native tests failed' }
    & java '-XX:+EnableDynamicAgentLoading' '-Djdk.attach.allowAttachSelf=true' -classpath "$tests;$cp" local.forceindoor.RegistrationCheck $candidate
    if ($LASTEXITCODE -ne 0) { throw 'Registration loader tests failed' }
    & java '-XX:+EnableDynamicAgentLoading' '-Djdk.attach.allowAttachSelf=true' -classpath "$tests;$cp" local.forceindoor.RegistrationCheck $candidate 'first-use'
    if ($LASTEXITCODE -ne 0) { throw 'First-use registration tests failed' }
} finally { Pop-Location }
$toolClasses = Join-Path $run 'tools'
New-Item -ItemType Directory -Force -Path $toolClasses | Out-Null
& javac -encoding UTF-8 -classpath $cp -d $toolClasses (Join-Path $root '../tools/LuaSyntaxCheck.java') (Join-Path $root '../tools/LuaTestRunner.java')
if ($LASTEXITCODE -ne 0) { throw 'Lua test runner compilation failed' }
$lua = @(Get-ChildItem -LiteralPath (Join-Path $mod '42/media/lua') -Recurse -File -Filter '*.lua')
$translations = @(Get-ChildItem -LiteralPath (Join-Path $mod '42/media/lua/shared/Translate') -Recurse -File -Filter '*.txt')
& java -classpath "$toolClasses;$cp" LuaSyntaxCheck @($lua.FullName) @($translations.FullName)
if ($LASTEXITCODE -ne 0) { throw 'Lua syntax failed' }
Push-Location -LiteralPath $GameRoot
try {
    & java -classpath "$toolClasses;$cp" LuaTestRunner (Join-Path $root 'tests/test_state.lua')
    if ($LASTEXITCODE -ne 0) { throw 'Lua behavior tests failed' }
} finally { Pop-Location }
& jar --create --file $output -C $classes .
if ($LASTEXITCODE -ne 0) { throw 'Packaging failed' }
$package = Join-Path $run 'package'
New-Item -ItemType Directory -Force -Path $package | Out-Null
Copy-Item -LiteralPath $mod -Destination $package -Recurse -Force
Copy-Item -LiteralPath (Join-Path $root 'README.md') -Destination $package
Compress-Archive -Path "$package/*" -DestinationPath (Join-Path $root 'ForceIndoorArea-B42.zip') -Force
Write-Output "Built: $output"
