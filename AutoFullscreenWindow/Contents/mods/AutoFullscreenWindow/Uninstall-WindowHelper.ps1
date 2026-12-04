param(
    [string]$ZomboidDirectory = (Join-Path $env:USERPROFILE 'Zomboid')
)

$ErrorActionPreference = 'Stop'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$runName = 'ProjectZomboidAutoFullscreenWindow'
$configPath = Join-Path ([System.IO.Path]::GetFullPath($ZomboidDirectory)) 'Lua\AutoFullscreenWindow.ini'

if (Test-Path -LiteralPath $runKey) {
    Remove-ItemProperty -Path $runKey -Name $runName -ErrorAction SilentlyContinue
}

if (Test-Path -LiteralPath (Split-Path -Parent $configPath)) {
    [System.IO.File]::WriteAllText($configPath, "version=1`r`nenabled=false`r`n")
    Start-Sleep -Milliseconds 500
}

Get-Process -Name 'AutoFullscreenWindow.Helper' -ErrorAction SilentlyContinue |
    Stop-Process -Force -ErrorAction SilentlyContinue

Write-Host 'Window helper stopped and removed from startup.'
