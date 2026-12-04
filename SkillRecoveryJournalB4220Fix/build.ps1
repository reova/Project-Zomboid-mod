param([string]$GameDirectory = 'E:/steam/steamapps/common/ProjectZomboid')
$ErrorActionPreference = 'Stop'
$project = $PSScriptRoot
$game = (Resolve-Path -LiteralPath $GameDirectory).Path
$jar = Join-Path $game 'projectzomboid.jar'
$tests = Join-Path $project 'tests'
$bin = Join-Path $tests 'bin'
& javac -encoding UTF-8 -cp $jar -d $bin (Join-Path $tests 'SRJFixTests.java')
if ($LASTEXITCODE -ne 0) { throw 'Test compilation failed.' }
Push-Location -LiteralPath $game
try {
    $classPath = $bin + [IO.Path]::PathSeparator + $jar
    & java '-Dfile.encoding=UTF-8' '-Dstdout.encoding=UTF-8' '-Dstderr.encoding=UTF-8' -cp $classPath SRJFixTests $tests 2>&1 |
        Tee-Object -FilePath (Join-Path $tests 'results.txt')
    if ($LASTEXITCODE -ne 0) { throw 'Tests failed; package was not rebuilt.' }
} finally { Pop-Location }
$items = @('Contents', 'README.md', 'CHANGELOG.md', 'SkillRecoveryJournalB4220Fix-WORKSHOP.txt') |
    ForEach-Object { Join-Path $project $_ }
$zip = Join-Path $project 'SkillRecoveryJournalB4220Fix-B42.20.zip'
Compress-Archive -LiteralPath $items -DestinationPath $zip -Force
& python (Join-Path $tests 'check_package.py')
if ($LASTEXITCODE -ne 0) { throw 'Package verification failed.' }
Get-FileHash -Algorithm SHA256 -LiteralPath $zip
