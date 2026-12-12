# Night Eleven location checks

Run from the repository root using the local Godot 4.8 console executable in $g.

- Run `& $g --path godot --windowed --resolution 1160x720 --fixed-fps 30 --script res://tests/replay.gd -- --ui-coverage` to exercise the location transitions and compare whole transcripts with the saved v0.2 hashes.
- Run `& $g --path godot --windowed --resolution 1100x680 --fixed-fps 30 --script res://tests/shore.gd` to check five walks and the stern line, gangway and departure. Review the images in tools/chars/.build/.
- Run `& $g --headless --path godot --script res://tests/replay.gd` for the independent 27,000-run rules comparison.

On 2026-12-11, UI routes 0, 8, 13, 20 and 46 reached Turning Hours, She Asked You, Said Aloud, What Did He Say? and The Fourth Sleeper respectively. All five transcript hashes matched. The UI routes together entered fire, linnet, pim, night, morning, dream, gangway, bakery, berth, dawn and quay. The waking drift variant remains unreachable by design decision. These checks use synthetic input and provide no human playtest evidence.

Review limitations include crowd stand-ins, the temporary June seated rig and text-only scenes such as the net shed interior. The island and harbor share the Linnet model. Boarding removes the gangway and stern line, and dawn shows the empty quay.
