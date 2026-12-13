#!/bin/sh
# usage: sleeper_review.sh RIG OUTNAME QUILTHEX [extra args]; writes glb and $TEMP/sl/OUTNAME.png
B=/c/Users/riley/Tools/blender-5.3.1-windows-x64/blender.exe
rig=$1; name=$2; hex=$3; shift 3
$B -b --factory-startup --python-exit-code 1 -P godot/addons/gamekit/pipeline/make_sleeper.py -- "$rig" "godot/assets/characters/sleepers/sleeper_${name}_v1.glb" "$hex" "$@" 2>&1 | grep -i "error\|SLEEPER\|Traceback\|line "
$B -b --factory-startup -P godot/addons/gamekit/pipeline/render_sleeper.py -- "godot/assets/characters/sleepers/sleeper_${name}_v1.glb" "$TEMP/sl/${name}.png" >/dev/null 2>&1
