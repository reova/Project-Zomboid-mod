$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$uiPath = Join-Path $projectRoot 'Contents\mods\CustomSandboxSettingsShare\42\media\lua\client\CustomSandboxSettingsShare\UI.lua'
$cnPath = Join-Path $projectRoot 'Contents\mods\CustomSandboxSettingsShare\common\media\lua\shared\Translate\CN\UI.json'
$enPath = Join-Path $projectRoot 'Contents\mods\CustomSandboxSettingsShare\common\media\lua\shared\Translate\EN\UI.json'
$ui = Get-Content -Raw -Encoding UTF8 -LiteralPath $uiPath

if ($ui -match 'Clipboard\.setClipboard|copyToClipboard|function\s+Mod\.ShareWindow:onCopy') {
    throw 'Export UI must never write directly to the game clipboard.'
}
if ($ui -notmatch 'ISTextEntryBox:new\(self\.shareString') {
    throw 'Export UI must display the complete share string in a selectable text box.'
}
if ($ui -notmatch 'setSelectable\(true\)' -or $ui -notmatch 'setEditable\(true\)') {
    throw 'Export text box must accept keyboard focus and selection.'
}
if ($ui -notmatch 'self\.entry:focus\(\)' -or $ui -notmatch 'self\.entry:selectAll\(\)') {
    throw 'Export UI must focus and select the complete string without clipboard access.'
}
if ($ui -notmatch 'UI_CSSS_BackupPath' -or $ui -notmatch 'UI_CSSS_SelectAll') {
    throw 'Export UI must use a separate backup-path row and Select All button.'
}
if ($ui -notmatch 'getFileWriter\(EXPORT_FILENAME, true, false\)') {
    throw 'Export UI must preserve the safe text-file fallback.'
}

foreach ($translationPath in @($cnPath, $enPath)) {
    $translations = Get-Content -Raw -Encoding UTF8 -LiteralPath $translationPath | ConvertFrom-Json
    if (-not $translations.UI_CSSS_ManualCopy -or -not $translations.UI_CSSS_BackupSaved -or
            -not $translations.UI_CSSS_BackupPath -or -not $translations.UI_CSSS_SelectAll) {
        throw "Manual-copy guidance is missing from $translationPath"
    }
}

Write-Host 'CustomSandboxSettingsShare UI contract tests passed.'
