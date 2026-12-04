param([string]$ModsDir = "$env:USERPROFILE\Zomboid\mods")
$ErrorActionPreference = 'Stop'
$source = Join-Path $PSScriptRoot 'Contents/mods/ViewpointZB3Compatibility'
$target = Join-Path $ModsDir 'ViewpointZB3Compatibility'
if (-not (Test-Path -LiteralPath (Join-Path $source '42/media/java/client/ViewpointZB3Compatibility.jar'))) {
    throw '请先构建模组，或使用完整安装包。'
}
New-Item -ItemType Directory -Force $ModsDir | Out-Null
if (Test-Path -LiteralPath $target) {
    $backup = Join-Path $PSScriptRoot ('backups/installed-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff'))
    New-Item -ItemType Directory -Force (Split-Path $backup) | Out-Null
    Copy-Item -LiteralPath $target -Destination $backup -Recurse
}
New-Item -ItemType Directory -Force $target | Out-Null
Get-ChildItem -LiteralPath $source | Copy-Item -Destination $target -Recurse -Force
$enabledFile = Join-Path $ModsDir 'default.txt'
if (Test-Path -LiteralPath $enabledFile) {
    $original = [IO.File]::ReadAllText($enabledFile)
    $fixPattern = '(?m)^[ \t]*mod[ \t]*=[ \t]*ViewpointZB3Compatibility[ \t]*,[ \t]*\r?$'
    $viewpointPattern = '(?m)^[ \t]*mod[ \t]*=[ \t]*Viewpoint[ \t]*,[ \t]*\r?$'
    $fixMatch = [regex]::Match($original, $fixPattern)
    $viewpointMatch = [regex]::Match($original, $viewpointPattern)
    if ($fixMatch.Success -and $viewpointMatch.Success -and $fixMatch.Index -gt $viewpointMatch.Index) {
        $newline = if ($original.Contains("`r`n")) { "`r`n" } else { "`n" }
        $adjusted = [regex]::Replace($original, $fixPattern + '\n?', '')
        $viewpointMatch = [regex]::Match($adjusted, $viewpointPattern)
        $adjusted = $adjusted.Insert($viewpointMatch.Index, "    mod = ViewpointZB3Compatibility,$newline")
        $orderBackup = Join-Path $PSScriptRoot ('backups/default-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.txt')
        New-Item -ItemType Directory -Force (Split-Path $orderBackup) | Out-Null
        Copy-Item -LiteralPath $enabledFile -Destination $orderBackup
        [IO.File]::WriteAllText($enabledFile, $adjusted, [Text.UTF8Encoding]::new($false))
        Write-Output '已备份启用列表，并将已启用的兼容修复移到 Viewpoint 之前。'
    }
}
Write-Output "已安装到 $target。若尚未启用，请启用后确认本修复在 Viewpoint 之前，再完全重启游戏。"
