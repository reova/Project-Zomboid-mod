$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$modNotesRoot = Split-Path -Parent $PSScriptRoot
$modNotesCover = Join-Path $modNotesRoot 'cover.png'
$modNotesVersion = Join-Path $modNotesRoot 'Contents\mods\ModPersonalNotes\42'
$modNotesImage = [System.Drawing.Image]::FromFile($modNotesCover)
try {
    if ($modNotesImage.Width -ne $modNotesImage.Height) { throw 'Cover must be square.' }
    $modNotesBitmap = [System.Drawing.Bitmap]::new(256, 256)
    $modNotesGraphics = [System.Drawing.Graphics]::FromImage($modNotesBitmap)
    try {
        $modNotesGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $modNotesGraphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $modNotesGraphics.DrawImage($modNotesImage, 0, 0, 256, 256)
        $modNotesBitmap.Save((Join-Path $modNotesRoot 'preview.png'), [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $modNotesGraphics.Dispose()
        $modNotesBitmap.Dispose()
    }
    Copy-Item -LiteralPath $modNotesCover -Destination (Join-Path $modNotesVersion 'poster.png')
    Copy-Item -LiteralPath (Join-Path $modNotesRoot 'preview.png') -Destination (Join-Path $modNotesVersion 'icon.png')
    Write-Output ('Cover exported: {0}x{1}; Workshop preview and icon: 256x256' -f $modNotesImage.Width, $modNotesImage.Height)
} finally {
    $modNotesImage.Dispose()
}
