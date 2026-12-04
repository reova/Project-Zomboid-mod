[CmdletBinding()]
param(
    [string]$GameRoot = 'E:\Steam\steamapps\common\ProjectZomboid',
    [switch]$Uninstall
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $GameRoot).Path
if (-not (Test-Path -LiteralPath (Join-Path $root 'projectzomboid.jar'))) { throw 'Not a Project Zomboid installation.' }
if (Get-Process -Name ProjectZomboid64,ProjectZomboid64ShowConsole -ErrorAction SilentlyContinue) {
    throw 'Close Project Zomboid before installing or uninstalling.'
}
$utf8 = [Text.UTF8Encoding]::new($false)
$agentName = 'LightRainLoader.jar'
$argument = '-javaagent:LightRainLoader.jar'
$installedJar = Join-Path $root $agentName
$sourceJar = Join-Path $PSScriptRoot $agentName
$statePath = Join-Path $root 'LightRainLoader-install-state.json'
$names = @('ProjectZomboid64.json','ProjectZomboid64.bat','ProjectZomboid64ShowConsole.bat','ProjectZomboidOpenGLDebug64.bat')
$originals = @{}
$state = $null
if (Test-Path -LiteralPath $statePath) {
    $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
    if ($state.schema -ne 1) { throw 'Unsupported installation state.' }
    foreach ($item in $state.originals.PSObject.Properties) {
        if ($item.Name -notin $names) { throw 'Invalid backup filename.' }
        $originals[$item.Name] = [string]$item.Value
    }
}
if ($Uninstall -and $null -eq $state) { throw 'No managed LightRainLoader installation found.' }
if (-not $Uninstall) {
    if (-not (Test-Path -LiteralPath $sourceJar)) { throw 'Keep the installer beside LightRainLoader.jar.' }
    if ((Test-Path -LiteralPath $installedJar) -and $null -eq $state) { throw 'An unmanaged LightRainLoader.jar already exists; inspect it before installing.' }
}

# Prepare and validate every launcher BEFORE touching any file.
$writes = @{}
$before = @{}
foreach ($name in $names) {
    $path = Join-Path $root $name
    if (-not (Test-Path -LiteralPath $path)) { continue }
    $bytes = [IO.File]::ReadAllBytes($path)
    $before[$name] = [Convert]::ToBase64String($bytes)
    if (-not $originals.ContainsKey($name)) { $originals[$name] = $before[$name] }
    $text = [IO.File]::ReadAllText($path)
    if ($name.EndsWith('.json')) {
        $json = $text | ConvertFrom-Json
        if ($null -eq $json.vmArgs) { throw "Missing vmArgs in $name" }
        $json.vmArgs = @($json.vmArgs | Where-Object { $_ -ne $argument })
        if (-not $Uninstall) { $json.vmArgs += $argument }
        $updated = ($json | ConvertTo-Json -Depth 100) + "`r`n"
    } else {
        $updated = $text.Replace(' ' + $argument, '')
        if (-not $Uninstall) {
            $pattern = '(?im)^("\.\\jre64\\bin\\java\.exe")(?=\s)'
            if (-not [regex]::IsMatch($updated, $pattern)) { throw "Unrecognized launch command in $name; nothing changed." }
            $updated = [regex]::Replace($updated, $pattern, ('$1 ' + $argument))
        }
    }
    # If nobody edited a launcher since install, restore its exact original bytes.
    if ($Uninstall -and $state.installedHashes.PSObject.Properties[$name] -and
        (Get-FileHash -LiteralPath $path).Hash -eq $state.installedHashes.$name) {
        $writes[$name] = [Convert]::FromBase64String($originals[$name])
    } else { $writes[$name] = $utf8.GetBytes($updated) }
}
if (-not $writes.ContainsKey('ProjectZomboid64.json')) { throw 'Main Windows launcher configuration is missing.' }
$oldJar = if (Test-Path -LiteralPath $installedJar) { [IO.File]::ReadAllBytes($installedJar) } else { $null }
$oldState = if (Test-Path -LiteralPath $statePath) { [IO.File]::ReadAllBytes($statePath) } else { $null }
try {
    if (-not $Uninstall) { [IO.File]::WriteAllBytes($installedJar, [IO.File]::ReadAllBytes($sourceJar)) }
    foreach ($name in $writes.Keys) { [IO.File]::WriteAllBytes((Join-Path $root $name), $writes[$name]) }
    if ($Uninstall) {
        if (Test-Path -LiteralPath $installedJar) {
            if ((Get-FileHash -LiteralPath $installedJar).Hash -eq $state.jarHash) {
                Remove-Item -LiteralPath $installedJar -Force
            } else { Write-Warning 'JAR changed since install; kept the file, but removed its launch arguments.' }
        }
        Remove-Item -LiteralPath $statePath -Force
        Write-Host 'LightRainLoader uninstalled. Other Java agents and settings preserved.'
    } else {
        $hashes = @{}
        foreach ($name in $writes.Keys) { $hashes[$name] = (Get-FileHash -LiteralPath (Join-Path $root $name)).Hash }
        $data = @{ schema=1; originals=$originals; installedHashes=$hashes; jarHash=(Get-FileHash -LiteralPath $installedJar).Hash }
        [IO.File]::WriteAllText($statePath, ($data | ConvertTo-Json -Depth 10), $utf8)
        Write-Host 'LightRainLoader installed. Start the game normally; no in-game mod or ZombieBuddy needed.'
    }
} catch {
    foreach ($name in $before.Keys) { [IO.File]::WriteAllBytes((Join-Path $root $name), [Convert]::FromBase64String($before[$name])) }
    if ($null -ne $oldJar) { [IO.File]::WriteAllBytes($installedJar, $oldJar) }
    elseif (Test-Path -LiteralPath $installedJar) { Remove-Item -LiteralPath $installedJar -Force }
    if ($null -ne $oldState) { [IO.File]::WriteAllBytes($statePath, $oldState) }
    elseif (Test-Path -LiteralPath $statePath) { Remove-Item -LiteralPath $statePath -Force }
    throw
}
