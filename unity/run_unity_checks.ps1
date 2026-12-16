# Builds NightEleven.unity, runs Unity 6000.7 EditMode tests (including AssetCheck on all 6 cast glbs),
# and optionally captures RTX 5050 GPU screenshots (-CaptureDir <dir>).
param(
    [string]$CaptureDir = "",
    [string]$UnityExe = ""
)
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrEmpty($UnityExe)) {
    $hubRoot = 'C:\Program Files\Unity\Hub\Editor'
    if (Test-Path $hubRoot) {
        $latest = Get-ChildItem $hubRoot -Directory | Sort-Object Name -Descending | Select-Object -First 1
        if ($latest) { $UnityExe = Join-Path $latest.FullName 'Editor\Unity.exe' }
    }
}
if (-not (Test-Path $UnityExe)) { throw "Unity.exe not found." }

$proj = $PSScriptRoot
$outDir = Join-Path ([System.IO.Path]::GetTempPath()) 'common-dream-unity-checks'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$buildLog = Join-Path $outDir 'build_scene.log'
$p1 = Start-Process -FilePath $UnityExe -ArgumentList @(
    '-batchmode', '-nographics', '-quit',
    '-projectPath', $proj,
    '-executeMethod', 'CommonDream.Editor.CommonDreamSceneBuilder.BuildNightElevenScene',
    '-logFile', $buildLog
) -Wait -PassThru -NoNewWindow
Write-Output "BuildNightElevenScene exit: $($p1.ExitCode)"
if ($p1.ExitCode -ne 0) { exit $p1.ExitCode }

if (-not [string]::IsNullOrEmpty($CaptureDir)) {
    New-Item -ItemType Directory -Force -Path $CaptureDir | Out-Null
    $env:COMMON_DREAM_CAPTURE_DIR = $CaptureDir
    $visLog = Join-Path $CaptureDir 'visual_verify.log'
    $p2 = Start-Process -FilePath $UnityExe -ArgumentList @(
        '-batchmode', '-quit',
        '-projectPath', $proj,
        '-executeMethod', 'CommonDream.Editor.CommonDreamVisualVerify.CaptureQuayShots',
        '-logFile', $visLog
    ) -Wait -PassThru -NoNewWindow
    Write-Output "CaptureQuayShots exit: $($p2.ExitCode)"
    if ($p2.ExitCode -ne 0) { exit $p2.ExitCode }
}

$xmlPath = Join-Path $outDir 'editmode-results.xml'
$testLog = Join-Path $outDir 'editmode.log'
if (Test-Path $xmlPath) { Remove-Item -Force $xmlPath }
$p3 = Start-Process -FilePath $UnityExe -ArgumentList @(
    '-batchmode', '-nographics',
    '-projectPath', $proj,
    '-runTests', '-testPlatform', 'EditMode',
    '-testFilter', 'CommonDream.Tests',
    '-testResults', $xmlPath,
    '-logFile', $testLog
) -Wait -PassThru -NoNewWindow

if (Test-Path $xmlPath) {
    [xml]$xml = Get-Content $xmlPath
    $run = $xml.'test-run'
    Write-Output ("CommonDream EditMode: result={0} total={1} passed={2} failed={3}" -f $run.result, $run.total, $run.passed, $run.failed)
    foreach ($tc in $xml.SelectNodes('//test-case')) {
        Write-Output ("  [{0}] {1}" -f $tc.result, $tc.fullname)
    }
}
exit $p3.ExitCode
