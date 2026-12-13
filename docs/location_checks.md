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

Pim, the sleepers, Ilse and the unnamed extras now use islander meshes (see islander builds). At the bedside Isa kneels at the sleeper's chest and lays a hand on the quilt over their hands. When Delphine gives a dose she crosses to Isa and hands over a twist of tea, which ends in Isa's hand (checked by `--tea`). The walk suite now includes the quay with Ilse. The apron scene shows the tin and pocket while Delphine kneels. June sits with Mixamo's Sitting Idle at the bakery and the fire (june_mixamo_v1.glb, built with godot/addons/gamekit/pipeline/mixamo_sit.py). The Blender rig june_rigged_v1.glb remains as the fallback.

## Gangway

The gangway stages the dream line from the story file: Matti talks to the clerk (Rafa, holding the list) at the foot of the gangway while Grace waits and her two children climb aboard. At this location the Linnet lies 2.9 m further along the quay, with its own bollard, so the group stands between lamp posts. Matti is built from his turnaround. Grace and the children are temporary repaints until concept art arrives. The walk suite covers it as `gangway`.

## Days 12–14 · 3D continuation

At the end of Said Aloud, What Did He Say?, She Asked You or Turning Hours, choose **Continue to Day 12**. The two sleeper endings stay terminal. WASD or arrows walk, E opens the encounter at the ring, and the approach button also walks there. Numbers select dialogue actions. The Day 14 replay buttons restore the Night Eleven rules.

Run from the repo root with the Godot console executable in $g.

```powershell
foreach ($route in 'scout', 'crossing', 'broken_vote') {
    & $g --path godot --windowed --resolution 1152x648 --fixed-fps 15 -s res://tests/arc_walk.gd -- $route
    if ($LASTEXITCODE) { throw "Arc walk failed on $route" }
}
```

The fixture enters a Night Eleven ending directly, checks all six menus, then presses the UI buttons through the vote and back to setup. The broken vote fixture sets Spirit to one just before the last watch cost. The separate 4,096-run rules test builds actual prior states. These are automated checks, with no human playtest log. The scout run saves stage and UI captures to review/arc.

New sets cover the school hall, cliff path, dream beach and vote. The radio, bedside, supper and watch adapt island sets. Femi and the Okonjo children use individual rigs. See `docs/islander_builds.md` for the family checks. The ending descriptions play over the vote location.
