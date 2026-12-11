# Runs the Night Eleven v0.1 browser build headless in Microsoft Edge and writes the baseline.
#   powershell -File tools/baseline/run_baseline.ps1            # all 27,000 runs -> godot/tests/baseline/
#   powershell -File tools/baseline/run_baseline.ps1 -Run 123   # one run's full transcript -> tools/baseline/.build/run_123.txt
param([int]$Run = -1)
$ErrorActionPreference = 'Stop'
$repo = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$ref = Join-Path $repo 'reference\night_eleven_v0.1.html'
$expected = 'E86E99F7119A6A67090DF459B2EB0CF58D3C24D1E72D29C99C83075C0BB99630'
$actual = (Get-FileHash $ref -Algorithm SHA256).Hash
if ($actual -ne $expected) { throw "reference/night_eleven_v0.1.html changed (SHA-256 $actual)" }

# The first <script> block is the DOM-free story and rules core.
$text = [IO.File]::ReadAllText($ref, [Text.Encoding]::UTF8)
$start = $text.IndexOf('<script>') + 8
$core = $text.Substring($start, $text.IndexOf('</script>', $start) - $start)
$harness = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'harness.js'), [Text.Encoding]::UTF8)

$build = Join-Path $PSScriptRoot '.build'
New-Item -ItemType Directory -Force $build | Out-Null
$page = "<!DOCTYPE html><html><head><meta charset=`"utf-8`"></head><body><pre id=`"out`"></pre><script>$core</script><script>$harness</script></body></html>"
$html = Join-Path $build 'harness.html'
[IO.File]::WriteAllText($html, $page, (New-Object Text.UTF8Encoding $false))

$edge = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
$url = ([Uri]$html).AbsoluteUri + $(if ($Run -ge 0) { "?run=$Run" } else { '' })
$dump = Join-Path $build 'dump.html'
$edgeArgs = @('--headless=new', '--disable-gpu', '--no-first-run', '--no-default-browser-check', '--disable-extensions',
  "--user-data-dir=$build\profile", '--virtual-time-budget=600000', '--dump-dom', $url)
$p = Start-Process -FilePath $edge -ArgumentList $edgeArgs -RedirectStandardOutput $dump -RedirectStandardError (Join-Path $build 'edge.err') -NoNewWindow -PassThru -Wait
$dom = [IO.File]::ReadAllText($dump, [Text.Encoding]::UTF8)
$m = [regex]::Match($dom, '<pre id="out">([\s\S]*?)</pre>')
if (-not $m.Success -or $m.Groups[1].Value.Length -eq 0) { throw "Edge produced no output (exit $($p.ExitCode)); see $build" }
# Edge writes the dump with CRLF line ends; the runs themselves use LF.
$body = [Net.WebUtility]::HtmlDecode($m.Groups[1].Value) -replace "`r", ""

if ($Run -ge 0) {
  $f = Join-Path $build "run_$Run.txt"; [IO.File]::WriteAllText($f, $body, (New-Object Text.UTF8Encoding $false)); "wrote $f"; return
}
$outDir = Join-Path $repo 'godot\tests\baseline'
New-Item -ItemType Directory -Force $outDir | Out-Null
$csv = Join-Path $outDir 'night_eleven_v0.1_runs.csv'
[IO.File]::WriteAllText($csv, $body + "`n", (New-Object Text.UTF8Encoding $false))
"wrote $csv"
$body -split "`n" | Where-Object { $_ -like '#*' }
