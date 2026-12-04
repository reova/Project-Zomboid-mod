param(
    [string]$ZomboidDirectory = (Join-Path $env:USERPROFILE 'Zomboid')
)

$ErrorActionPreference = 'Stop'
$helperPath = Join-Path $PSScriptRoot 'helper\AutoFullscreenWindow.Helper.exe'
$resolvedHelperPath = (Resolve-Path -LiteralPath $helperPath).Path
$resolvedZomboidDirectory = [System.IO.Path]::GetFullPath($ZomboidDirectory)
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$runName = 'ProjectZomboidAutoFullscreenWindow'
$runCommand = '"' + $resolvedHelperPath + '" --zomboid-dir "' + $resolvedZomboidDirectory + '"'

New-Item -Path $runKey -Force | Out-Null
Set-ItemProperty -Path $runKey -Name $runName -Value $runCommand

Get-Process -Name 'AutoFullscreenWindow.Helper' -ErrorAction SilentlyContinue |
    Stop-Process -Force -ErrorAction SilentlyContinue

Start-Process -FilePath $resolvedHelperPath `
    -ArgumentList @('--zomboid-dir', ('"' + $resolvedZomboidDirectory + '"')) `
    -WindowStyle Hidden

Write-Host 'Window helper installed and started for the current user.'
