# Night Eleven location checks

Run from the repository root using the local Godot 4.8 console executable in $g.

- Run `& $g --path godot --windowed --resolution 1160x720 --fixed-fps 30 --script res://tests/replay.gd -- --ui-coverage` to exercise the location transitions and compare whole transcripts with the saved v0.2 hashes.
- Run `& $g --path godot --windowed --resolution 1100x680 --fixed-fps 30 --script res://tests/shore.gd` to check twelve walks and the stern line, gangway and departure. Review the images in tools/chars/.build/.
- Run `& $g --headless --path godot --script res://tests/replay.gd` for the independent 27,000-run rules comparison.

On 2026-12-11, UI routes 0, 8, 13, 20 and 46 reached Turning Hours, She Asked You, Said Aloud, What Did He Say? and The Fourth Sleeper respectively. All five transcript hashes matched. The UI routes together entered fire, linnet, pim, night, morning, dream, gangway, bakery, berth, dawn and quay. The waking drift variant remains unreachable by design decision. These checks use synthetic input and provide no human playtest evidence.

## Shed and lean-to pass

The expanded windowed suite matched runs 0, 2, 8, 13, 20, 26 and 46. It covers all five endings and eighteen location keys including shed, eight, leanto, watch, watchDawn, side and hand. The separate walk test checks each new destination and saves both approach and conversation views. Selected stills are in review/shore. The island and harbor share the Linnet model. Boarding removes the gangway and stern line, and dawn shows the empty quay.

For a visual preview append `-- --preview` to the shore.gd command. Tab cycles the seven new setups, Space walks to the ring and R restarts the room. This bypasses the story and writes no playtest log. The caller shown in preview is Oskar. Normal play uses the chosen caller.

Figures use interim geometry and looped gestures. Bedside framing is shared across sleeper choices. The tea sequence uses the same staging for both branches. June uses the Blender seated rig in the bakery. The Mixamo web preview reached Talking on June but no clip was downloaded.
