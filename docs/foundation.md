# Foundation: gamekit under Common Dream

Riley's priority (2026-12-12): every system built for Common Dream should also be the start of his
next game. Godot stays the engine. The reusable layer is a Godot addon, `godot/addons/gamekit/`,
with Common Dream as its first game on top.

## The split

| Layer | Holds | Lives in |
| --- | --- | --- |
| Kit | Story runner core, dialogue box, location staging, pose modifiers, set-piece builders, test harness, character pipeline | `godot/addons/gamekit/`, `tools/` |
| Game rules | Common Dream's dice, Spirit, bonds, secrets, vow, endings | `godot/scripts/story/` as a rules module the runner loads |
| Game content | Story JSON, places, cast, palette, art, portraits | `godot/data/`, `godot/scripts/locations/`, `godot/assets/` |

The kit never names a Common Dream character, place or rule. A new game copies the addon and the
tools, adds its own story file and rules module, and gets dialogue, walking, staging and tests on day one.

## Order of moves

Each move is one commit. It is kept only if the 27,000-run replay and the windowed checks
(`sh tools/checks/run_checks.sh --replay`) still pass.

1. Already generic: seeded random numbers and the pose modifiers (done 2026-12-12).
2. Story runner core: node graph, choices, conditions, the expression and template language, effect dispatch (done 2026-12-12: `addons/gamekit/story/story_runner.gd`; `night_eleven_rules.gd` extends it). Entering nodes and endings now run in the kit too.
3. Dialogue box and portraits (2026-12-12). `addons/gamekit/ui/dialogue_box.gd` handles speaker slots, numbered buttons, keyboard selection, focus and fades. Common Dream selects mood portraits by story node. The starter also uses the box.
4. Location staging: walk-to-mark pathing, approach and talk camera, kneel and reach staging, crowd extras from a list of models. Walking is done (2026-12-12: `addons/gamekit/staging/walk_area.gd`; shore.gd uses it). Camera shots and follow are done (`camera_moves.gd`). Next: the bakery scene onto walk_area.
5. Set-piece builders: box, post, rod and light helpers, with the palette passed in by the game. (done 2026-12-12: `addons/gamekit/staging/set_builder.gd`; Common Dream keeps its palette in `scripts/locations/set_pieces.gd`).
6. Test harness: seeded replay against a baseline CSV, UI route coverage, windowed captures. Seeded coverage runs are done (2026-12-12: `addons/gamekit/testing/story_walk.gd`; `tests/kit_walk.gd` runs Night Eleven through it). The browser-baseline replay stays Common Dream's own.
7. Character pipeline: done. The scripts live in `godot/addons/gamekit/pipeline` with `build_character.py` as the one command; `tools/chars/finish_cast.py` keeps only Common Dream's heights and flags.

8. Starter project and new-game script (done 2026-12-12: `addons/gamekit/starter/`, `tools/kit/new_game.sh`, checked by making a game in a scratch folder: kit test PASS, starter renders windowed). A standalone kit repo waits on Riley.

## Full 3D arc on the kit

Days 12 to 14 are built as kit users: new places are location scenes on the staging layer, and new
story nodes go through the same runner and tests. Outline for Riley's review:
https://claude.ai/artifact/2NuePCihoS2B3YVUU3cY8v

### Tardis verification, December 12, 2026

Compared the embedded kit before 99bf299 against gamekit main a92a23e. All 50 embedded files matched, so there were no local edits to port. Compared the installed kit against draft PR 1 (kit-audit-1, 2f47064). All 56 shared files match by Git blob, including the story engine. Only two generated test .uid files are local to the game. The standalone repository retains .gitattributes, .gitignore and new_game.sh. No master files changed.

After the decision audit, reran Godot 4.8 headless on tests/replay.gd against v0.5 with this PR engine. 27,000 identical, zero mismatches and zero engine errors. See godot/tests/reports/replay_report.md. Merge awaits Riley.
