[CmdletBinding()]
param([string]$WorkshopRoot = (Join-Path $env:USERPROFILE 'Zomboid/Workshop'))
$ErrorActionPreference = 'Stop'
$projectRoot = $PSScriptRoot
$source = Join-Path $projectRoot 'Contents/mods/BasementRoomPartitions'
foreach ($name in @('BasementRoomPartitions-zb2.jar', 'BasementRoomPartitions-zb3.jar')) {
    if (-not (Test-Path -LiteralPath (Join-Path $source "42/media/java/shared/$name"))) {
        throw 'Run build.ps1 before staging (both ZombieBuddy variants are required).'
    }
}
$destination = Join-Path $WorkshopRoot 'BasementRoomPartitions'
$modParent = Join-Path $destination 'Contents/mods'
$settingsPath = Join-Path $destination 'workshop.txt'
$preserved = @{}
if (Test-Path -LiteralPath $settingsPath -PathType Leaf) {
    foreach ($line in [IO.File]::ReadAllLines($settingsPath)) {
        if ($line -match '^(id|visibility)=(.+)$') { $preserved[$Matches[1]] = $Matches[2] }
    }
}
New-Item -ItemType Directory -Force -Path $modParent | Out-Null
Copy-Item -LiteralPath $source -Destination $modParent -Recurse -Force
foreach ($name in @('preview.png','README.md','WORKSHOP_DESCRIPTION.txt')) {
    Copy-Item -LiteralPath (Join-Path $projectRoot $name) -Destination (Join-Path $destination $name) -Force
}
$lines = [Collections.Generic.List[string]]::new()
foreach ($line in [IO.File]::ReadAllLines((Join-Path $projectRoot 'workshop.txt'))) {
    if ($line -match '^(id|visibility)=') {
        $key = $Matches[1]
        if ($preserved.ContainsKey($key)) { $lines.Add($key + '=' + $preserved[$key]); $preserved.Remove($key) }
        elseif ($key -eq 'visibility') { $lines.Add($line) }
    } else { $lines.Add($line) }
}
foreach ($entry in $preserved.GetEnumerator()) { $lines.Add($entry.Key + '=' + $entry.Value) }
[IO.File]::WriteAllLines($settingsPath,$lines,[Text.UTF8Encoding]::new($false))
Write-Output $destination
