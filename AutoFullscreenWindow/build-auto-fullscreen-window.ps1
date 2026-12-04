$ErrorActionPreference = 'Stop'

$compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$source = Join-Path $PSScriptRoot 'AutoFullscreenWindow.Helper\Program.cs'
$helperDirectory = Join-Path $PSScriptRoot 'Contents\mods\AutoFullscreenWindow\helper'
$helper = Join-Path $helperDirectory 'AutoFullscreenWindow.Helper.exe'
$modDirectory = Join-Path $PSScriptRoot 'Contents\mods\AutoFullscreenWindow'
$archive = Join-Path $PSScriptRoot 'AutoFullscreenWindow-B42.zip'

if (-not (Test-Path -LiteralPath $compiler)) {
    throw 'The Windows .NET Framework x64 C# compiler was not found.'
}

New-Item -ItemType Directory -Path $helperDirectory -Force | Out-Null
& $compiler /nologo /target:winexe /platform:x64 /optimize+ "/out:$helper" $source
if ($LASTEXITCODE -ne 0) {
    throw "Helper compilation failed with exit code $LASTEXITCODE."
}

Compress-Archive -LiteralPath $modDirectory -DestinationPath $archive -CompressionLevel Optimal -Force

Write-Host "Built: $archive"
