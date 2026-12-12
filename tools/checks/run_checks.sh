#!/bin/sh
# All windowed Godot checks in one go (about 6 minutes). Add --replay for the 27,000-run
# story replay (headless, about 5 more minutes); run that whenever night_eleven.json changes.
# Usage, from Git Bash: sh tools/checks/run_checks.sh [--replay]
cd "$(dirname "$0")/../.." || exit 1
G="${GODOT:-$HOME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
o=tools/chars/.build/check
mkdir -p tools/chars/.build
if [ "$1" = "--replay" ]; then
  echo "== replay"; timeout 900 "$G" --headless --path godot -s res://tests/replay.gd > $o.replay.log 2>&1
  grep "Identical\|Mismatched\|engine errors" $o.replay.log
  echo "== days 12-14"
  "$G" --headless --path godot -s res://tests/days_12_14.gd > $o.days.log 2>&1 || { cat $o.days.log; exit 1; }
  grep "PASS" $o.days.log
fi
echo "== kit"; timeout 900 "$G" --headless --path godot -s res://addons/gamekit/tests/story_runner_test.gd > $o.kit.log 2>&1; grep "PASS\|FAIL" $o.kit.log
echo "== kit walk"; timeout 900 "$G" --headless --path godot -s res://tests/kit_walk.gd > $o.kitwalk.log 2>&1; grep "PASS\|FAIL" $o.kitwalk.log
echo "== ui"; timeout 900 "$G" --path godot --resolution 1280x720 -s res://tests/replay.gd -- --ui-coverage > $o.ui.log 2>&1; grep "PASS UI coverage\|ERROR" $o.ui.log
echo "== walks"; timeout 900 "$G" --path godot --resolution 1280x720 -s res://tests/shore.gd > $o.walk.log 2>&1; echo "$(grep -c PASS $o.walk.log) passed"; grep FAIL $o.walk.log
for f in --beds --tea --visits; do
  echo "== $f"; timeout 900 "$G" --path godot --resolution 1280x720 -s res://tests/shore.gd -- $f > $o$f.log 2>&1; echo "$(grep -c PASS $o$f.log) passed"; grep FAIL $o$f.log
done
echo "== bakery"; timeout 900 "$G" --path godot --resolution 1280x720 -s res://tests/bakery_story.gd > $o.bakery.log 2>&1; grep "PASS\|FAIL" $o.bakery.log
echo "== engine errors in:"; grep -l "SCRIPT ERROR\|ERROR:" $o*.log
echo DONE
