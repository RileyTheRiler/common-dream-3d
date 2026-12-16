# Compiles Common Dream's NightElevenRules + Days12To14Rules against GameKit.Core and runs all 27,000 + 4,096 replays.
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
$sources += (Join-Path $PSScriptRoot 'ReplayCheck\Program.cs')

$csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
& $csc /nologo /optimize+ /warnaserror /out:$outExe $sources
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

& $outExe $repoRoot $Limit
exit $LASTEXITCODE
