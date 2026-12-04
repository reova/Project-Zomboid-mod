@echo off
setlocal
title LightRainLoader Installer
echo Starting LightRainLoader installer...
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Launcher.ps1" -Uninstall %*
if errorlevel 1 (
  echo Installation did not complete. See the message above.
  pause
)
