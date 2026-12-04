[CmdletBinding()]
param(
    [string]$GameRoot = 'E:\Steam\steamapps\common\ProjectZomboid',
    [switch]$Uninstall,
    [switch]$NoDialog
)
$ErrorActionPreference = 'Stop'
$operation = if ($Uninstall) { '卸载' } else { '安装' }
$logRoot = Join-Path $env:LOCALAPPDATA 'LightRainLoader'
$logPath = Join-Path $logRoot ('installer-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.log')
$transcribing = $false
$failed = $false
try {
    if (-not $NoDialog) { Add-Type -AssemblyName System.Windows.Forms }
    New-Item -ItemType Directory -Path $logRoot -Force | Out-Null
    Start-Transcript -Path $logPath -Force | Out-Null
    $transcribing = $true
    $package = $PSScriptRoot
    if (-not (Test-Path -LiteralPath (Join-Path $package 'LightRainLoader.jar'))) {
        $package = Join-Path $package 'dist'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $package 'LightRainLoader.jar'))) {
        throw '找不到加载器文件。请先完整解压安装包，再双击 Install.cmd。'
    }
    if (-not (Test-Path -LiteralPath (Join-Path $GameRoot 'projectzomboid.jar'))) {
        if ($NoDialog) { throw '找不到游戏目录。' }
        $picker = New-Object System.Windows.Forms.FolderBrowserDialog
        $picker.Description = '请选择 Project Zomboid 游戏安装目录（包含 projectzomboid.jar）'
        $picker.ShowNewFolderButton = $false
        try {
            if ($picker.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
                throw '已取消，未修改游戏文件。'
            }
            $GameRoot = $picker.SelectedPath
        } finally { $picker.Dispose() }
    }
    & (Join-Path $package 'Install-LightRain.ps1') -GameRoot $GameRoot -Uninstall:$Uninstall
    $message = if ($Uninstall) {
        "雨声加载器已卸载。`n如需切换到 ZombieBuddy 方式，现在可在游戏内启用对应模组。"
    } else {
        "雨声加载器已安装成功。`n正常启动游戏即可。请停用游戏内的始终小雨声 ZombieBuddy 版，无需安装 ZombieBuddy。"
    }
    $message += "`n`n游戏目录：$GameRoot`n安装日志：$logPath"
    Write-Host $message
    if (-not $NoDialog) {
        [void][System.Windows.Forms.MessageBox]::Show($message, "始终小雨声 — $operation 完成", 'OK', 'Information')
    }
} catch {
    $failed = $true
    $message = "$operation 未完成：`n$($_.Exception.Message)`n`n请完整解压安装包，并退出游戏后重试。`n日志：$logPath"
    Write-Host $message -ForegroundColor Red
    if (-not $NoDialog) {
        try { [void][System.Windows.Forms.MessageBox]::Show($message, "始终小雨声 — $operation 失败", 'OK', 'Error') }
        catch { Write-Host '无法显示提示框，请查看此窗口中的错误。' }
    }
} finally {
    if ($transcribing) { Stop-Transcript | Out-Null }
}
if ($failed) { exit 1 }
exit 0
