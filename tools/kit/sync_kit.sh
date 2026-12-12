#!/bin/sh
# Copy the kit from this repo into the standalone gamekit repo (default ../gamekit) and commit there.
# Usage: sh tools/kit/sync_kit.sh [KIT_REPO] "commit message"
set -e
here="$(cd "$(dirname "$0")/../.." && pwd)"
dest="${1:-$here/../gamekit}"
msg="${2:-Sync from common-dream-3d $(git -C "$here" rev-parse --short HEAD)}"
[ -d "$dest/.git" ] || { echo "$dest is not a git repo"; exit 1; }
find "$dest" -mindepth 1 -maxdepth 1 ! -name .git ! -name .gitattributes ! -name .gitignore ! -name new_game.sh -exec rm -rf {} +
cp -r "$here/godot/addons/gamekit/." "$dest/"
cp "$here/tools/kit/new_game_standalone.sh" "$dest/new_game.sh"
git -C "$dest" add -A
git -C "$dest" diff --cached --quiet || git -C "$dest" commit -qm "$msg"
git -C "$dest" log --oneline -1
