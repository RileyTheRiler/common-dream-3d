# Checks that every string literal in the browser build's story core appears verbatim in
# godot/data/night_eleven.json, so a typo on a rarely played branch can't hide from the replay.
#   powershell -File tools/baseline/audit_text.ps1
$ErrorActionPreference = 'Stop'
$repo = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$u = New-Object Text.UTF8Encoding $false
$html = [IO.File]::ReadAllText((Join-Path $repo 'reference\night_eleven_v0.1.html'), $u)
$start = $html.IndexOf('<script>') + 8
$core = $html.Substring($start, $html.IndexOf('</script>', $start) - $start)
# Story text starts at the STORY table and ends before the controller.
$core = $core.Substring($core.IndexOf('const STORY'), $core.IndexOf('// ---------- controller') - $core.IndexOf('const STORY'))
$json = [IO.File]::ReadAllText((Join-Path $repo 'godot\data\night_eleven.json'), $u)
$n = 0; $miss = @()
foreach ($m in [regex]::Matches($core, "'((?:[^'\\]|\\.)*)'")) {
  $s = $m.Groups[1].Value -replace "\\'", "'"
  if ($s.Length -lt 4) { continue }
  $n++
  if (-not $json.Contains($s.Replace('\', '\\').Replace('"', '\"'))) { $miss += $s }
}
"Checked $n story string literals; missing from night_eleven.json: $($miss.Count)"
$miss | Sort-Object -Unique
if ($miss.Count) { exit 1 }
