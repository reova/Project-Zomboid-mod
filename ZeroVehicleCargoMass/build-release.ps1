[CmdletBinding()]
param(
    [string]$StableBuddyJar = (Join-Path $PSScriptRoot '..\backups\ZombieBuddy-before-beta-20261007\stable-workshop-mod\libs\ZombieBuddy.jar'),
    [string]$BetaBuddyJar = 'E:\Steam\steamapps\workshop\content\108600\3812624292\mods\ZombieBuddy\libs\ZombieBuddy.jar'
)
$ErrorActionPreference = 'Stop'
foreach ($inputJar in @($StableBuddyJar, $BetaBuddyJar)) {
    if (-not (Test-Path -LiteralPath $inputJar)) { throw "Missing framework: $inputJar" }
}
& (Join-Path $PSScriptRoot 'build.ps1') -Variant beta -ZombieBuddyJar $BetaBuddyJar
& (Join-Path $PSScriptRoot 'build.ps1') -Variant stable -ZombieBuddyJar $StableBuddyJar
$shared = Join-Path $PSScriptRoot 'build\package\ZeroVehicleCargoMass\42\media\java\shared'
foreach ($name in @('ZeroVehicleCargoMass.jar','ZeroVehicleCargoMass-beta.jar')) {
    if (-not (Test-Path -LiteralPath (Join-Path $shared $name))) {
        throw "Dual release missing JAR: $name"
    }
}
Write-Host 'Dual stable/beta unsigned release complete.'
