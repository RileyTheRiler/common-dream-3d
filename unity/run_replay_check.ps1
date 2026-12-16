# Compiles Common Dream's story code (rules, setup, stage routing) against GameKit.Core, runs all 27,000 + 4,096 replays,
# then the deterministic Arrange Isa setup and stage-routing checks.
param(
    [int]$Limit = 27000,
    [string]$GameKitDir = 'C:\Users\riley\Documents\gamekit'
)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path ([System.IO.Path]::GetTempPath()) 'common-dream-replay-check'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$outExe = Join-Path $outDir 'common_dream_replay.exe'

$sources = @(Get-ChildItem (Join-Path $GameKitDir 'unity\Packages\com.riley.gamekit\Runtime\Core\*.cs') | ForEach-Object { $_.FullName })
$sources += @(Get-ChildItem (Join-Path $PSScriptRoot 'Assets\Scripts\Story\*.cs') | ForEach-Object { $_.FullName })
$sources += @(Get-ChildItem (Join-Path $PSScriptRoot 'ReplayCheck\*.cs') | ForEach-Object { $_.FullName })

$csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $csc /nologo /optimize+ /warnaserror /out:$outExe $sources
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& $outExe $repoRoot $Limit
exit $LASTEXITCODE
