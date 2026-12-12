# Night Eleven location checks

Run from the repository root using the local Godot 4.8 console executable in $g.

- Run `& $g --path godot --windowed --resolution 1160x720 --fixed-fps 30 --script res://tests/replay.gd -- --ui-coverage` to exercise the location transitions and compare whole transcripts with the saved v0.2 hashes.
- Run `& $g --path godot --windowed --resolution 1100x680 --fixed-fps 30 --script res://tests/shore.gd` to check twelve walks and the stern line, gangway and departure. Review the images in tools/chars/.build/.
- Run `& $g --headless --path godot --script res://tests/replay.gd` for the independent 27,000-run rules comparison.

On 2026-12-11, UI routes 0, 8, 13, 20 and 46 reached Turning Hours, She Asked You, Said Aloud, What Did He Say? and The Fourth Sleeper respectively. All five transcript hashes matched. The UI routes together entered fire, linnet, pim, night, morning, dream, gangway, bakery, berth, dawn and quay. The waking drift variant remains unreachable by design decision. These checks use synthetic input and provide no human playtest evidence.

## Shed and lean-to pass

The expanded windowed suite matched runs 0, 2, 8, 13, 20, 26 and 46. It covers all five endings and eighteen location keys including shed, eight, leanto, watch, watchDawn, side and hand. The separate walk test checks each new destination and saves both approach and conversation views. Selected stills are in review/shore. The island and harbor share the Linnet model. Boarding removes the gangway and stern line, and dawn shows the empty quay.

## Islander and bedside checks

The latest UI run covered 0, 1, 2, 5, 7, 8, 13, 20, 26 and 46. The suite requires all five endings and all eighteen location keys, plus teaAsk, teaSteal and bedsideWords. A mismatch in the tea state or a missing kneel fails the run. These checks do not produce human playtest logs. The separate rules report covers 27,000 matching v0.2 replays.

Append one of these argument pairs to the windowed shore.gd command above.

| Arguments | Check |
| --- | --- |
| `-- --beds` | Isa reaches the chosen bed and kneels. Captures Tomas, Ilse and Grace. |
| `-- --tea` | Walk to Delphine for a dose or refusal, or to the apron. Verify the lid moves only for a dose. |
| `-- --visits` | Capture the engine, Pim, June at dawn, choir, lean-to, caller and fire. |
| `-- --preview` | Unlogged room viewer. Tab cycles twelve setups, Space approaches and R restarts. T opens the apron scene and Y the offered dose. After approaching the choir, 1, 2 and 3 choose Tomas, Ilse and Grace. Restart between beds. |

The preview uses Oskar for the caller. Normal play uses the story choice. See [islander builds](islander_builds.md) for the clip checks. All four local rigs have 14,500 triangles. Bram has a fifth conducting animation. Oskar's initial rig stretched his boots during gestures, so the final bind restricts vertices below the knee to the shin and foot. Reviewed the corrected walk, seated and talking poses in Godot.

Pim, the sleepers, Ilse and the unnamed extras now use islander meshes (see islander builds). At the bedside Isa kneels at the sleeper's chest and lays a hand on the quilt over their hands. When Delphine gives a dose she crosses to Isa and hands over a twist of tea, which ends in Isa's hand (checked by `--tea`). The walk suite now includes the quay with Ilse. The apron scene shows the tin and pocket while Delphine kneels. June sits with Mixamo's Sitting Idle at the bakery and the fire (june_mixamo_v1.glb, built with tools/isa/mixamo_sit.py). The Blender rig june_rigged_v1.glb remains as the fallback.

## Gangway

The gangway stages the dream line from the story file: Matti talks to the clerk (Rafa, holding the list) at the foot of the gangway while Grace waits and her two children climb aboard. At this location the Linnet lies 2.9 m further along the quay, with its own bollard, so the group stands between lamp posts. Matti is built from his turnaround. Grace and the children are temporary repaints until concept art arrives. The walk suite covers it as `gangway`.
