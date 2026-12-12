#!/bin/sh
# Make a new Godot game folder from gamekit's starter.
# Usage: sh tools/kit/new_game.sh /c/Users/riley/Documents/my-new-game
set -e
dest="$1"
[ -n "$dest" ] || { echo "usage: new_game.sh DEST"; exit 1; }
[ ! -e "$dest" ] || { echo "$dest already exists"; exit 1; }
here="$(cd "$(dirname "$0")/../.." && pwd)"
kit="$here/godot/addons/gamekit"
mkdir -p "$dest/addons"
cp -r "$kit/starter/." "$dest/"
cp -r "$kit" "$dest/addons/gamekit"
rm -rf "$dest/addons/gamekit/starter"
mkdir -p "$dest/assets"
echo "Made $dest. Open it in Godot 4.8, or tell an AI: read AGENTS.md in $dest."
