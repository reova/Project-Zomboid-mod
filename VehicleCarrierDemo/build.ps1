param([string]$GameDir='E:\Steam\steamapps\common\ProjectZomboid',[switch]$Install)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$root=$PSScriptRoot
$gameJar=Join-Path $GameDir 'projectzomboid.jar'
$java=Join-Path $GameDir 'jre64/bin/java.exe'
$dist=Join-Path $root 'dist'
$classes=Join-Path $root 'build/classes'
New-Item -ItemType Directory -Force $dist,$classes | Out-Null
function Run([string]$exe,[string[]]$params) {
    & $exe @params
    if($LASTEXITCODE -ne 0) { throw "Validation failed: $exe ($LASTEXITCODE)" }
}
Run 'python' @((Join-Path $root 'tools/build_supplied_assets.py'))
Run 'python' @((Join-Path $root 'tools/localize.py'))
Run 'python' @((Join-Path $root 'tools/check_parts.py'),$GameDir)
$sources=@(Get-ChildItem (Join-Path $root 'tests') -Filter '*.java' | ForEach-Object FullName)
$sharedTools=Join-Path (Split-Path $root) 'tools'
$sources += (Join-Path $sharedTools 'LuaSyntaxCheck.java'),(Join-Path $sharedTools 'LuaTestRunner.java')
Run 'javac' (@('-encoding','UTF-8','-cp',$gameJar,'-d',$classes)+$sources)
$cp="$classes;$gameJar"
$media=Join-Path $root 'Contents/mods/Flatbed Recovery Truck/42/media'
$validation=Join-Path $dist 'validation.log'
Push-Location $GameDir
try {
    $output = & $java '--enable-native-access=ALL-UNNAMED' '-cp' $cp 'AssetProbe' $media '--physics' 2>&1
    $code=$LASTEXITCODE
    $output | Set-Content -LiteralPath $validation -Encoding utf8
    if($code -ne 0 -or ($output -match 'Exception|ERROR:|AssertionError')) { throw 'Asset/native validation failed; see dist/validation.log' }
    $output | Write-Output
    Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,'FuelProbe',$media)
    Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,'DrivingProbe',$media)
    Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,'CollisionProbe',$media)
    Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,'RenderProbe',$media)
    Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,'MaterialProbe',$media)
    Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,'WinchProbe',$media)
    Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,'WinchRenderProbe',$media)
    Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,'ShaderProbe',$media)
    $ground = & $java '--enable-native-access=ALL-UNNAMED' '-cp' $cp 'GroundProbe' $media 2>&1
    $groundCode=$LASTEXITCODE
    $ground | Add-Content -LiteralPath $validation -Encoding utf8
    if($groundCode -ne 0 -or ($ground -match 'Exception|ERROR:|AssertionError')) { throw 'Ground driving regression failed' }
    $ground | Write-Output
    foreach($test in @('ApiProbe')) { Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,$test,(Join-Path $media 'lua/shared/VCD/OnFoot.lua')) }
    Run $java @('--enable-native-access=ALL-UNNAMED','-cp',$cp,'StorageProbe',(Join-Path $media 'lua/shared/VCD/Storage.lua'))
    foreach($test in @('cargo_door_compat_test.lua','mechanics_lifetime_test.lua','interaction_test.lua','notice_test.lua','spawn_test.lua','debug_compat_test.lua','cargo_model_test.lua','mechanics_test.lua','support_test.lua','motion_test.lua','ramp_test.lua','walk_test.lua','storage_test.lua','flow_test.lua','cabin_test.lua','radial_test.lua')) { Run $java @('-cp',$cp,'LuaTestRunner',(Join-Path $root "tests/$test")) }
    $lua=@(Get-ChildItem (Join-Path $media 'lua') -Recurse -Filter '*.lua' | ForEach-Object FullName)
    Run $java (@('-cp',$cp,'LuaSyntaxCheck')+$lua)
    Run $java @('-cp',$cp,'ModProbe',(Join-Path $root 'Contents/mods/Flatbed Recovery Truck'))
} finally { Pop-Location }
'PASS: Lua API exposure, 4101 motion checks, 727 flow checks, 408 walking checks, 7998 rigid flatbed checks, 32 storage checks, 23 cabin checks, 12 radial checks, 300 native rope moves, 404 native winch poses, 3 cable orientation checks, native render transforms, native table serialization, Lua syntax, mod metadata. No graphical playtest.' | Add-Content -LiteralPath $validation -Encoding utf8
$mod=Join-Path $root 'Contents/mods/Flatbed Recovery Truck'
if($Install) {
    $target=Join-Path $env:USERPROFILE 'Zomboid/mods/Flatbed Recovery Truck'
    if(Test-Path $target) {
        $backup=Join-Path $root ('backups/install-'+(Get-Date -Format 'yyyyMMdd-HHmmss'))
        New-Item -ItemType Directory -Force $backup | Out-Null
        Copy-Item -LiteralPath $target -Destination $backup -Recurse
    }
    New-Item -ItemType Directory -Force $target | Out-Null
    Copy-Item -Path (Join-Path $mod '*') -Destination $target -Recurse -Force
    foreach($file in Get-ChildItem $mod -Recurse -File) {
        $relative=$file.FullName.Substring($mod.Length+1)
        if((Get-FileHash $file.FullName).Hash -ne (Get-FileHash (Join-Path $target $relative)).Hash) { throw "Install hash mismatch: $relative" }
    }
    Write-Output "Installed: $target"
}
Copy-Item (Join-Path $root 'README.md') $dist -Force
Compress-Archive -LiteralPath $mod,(Join-Path $dist 'README.md') -DestinationPath (Join-Path $dist 'Flatbed Recovery Truck-1.0.0.zip') -Force
Get-FileHash (Join-Path $dist 'Flatbed Recovery Truck-1.0.0.zip') | Format-List
