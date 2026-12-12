# Fourth Sleeper coverage · v0.2

The 27,000 automated replays matched the baseline. They reached the dream version of The Fourth Sleeper but never its waking variant, drift.

The waking route has a strict lower bound of one Spirit. In godot/data/night_eleven.json the start value is five. The fire choice can cost one. A check at the shed and another at the Linnet can each cost one, with only one outcome per check. The unvisited macro prevents repeats. The lean-to and bedside have no loss. Stealing tea at nine can cost one more. Even counting all four losses together leaves one.

The dream floor is one. Dawn and morning are exempt from collapse, and there is no later waking loss. In night_eleven_rules.gd, enter routes to drift only for waking collapse at zero or below.

Riley needs to decide whether the waking variant belongs in slice coverage or a waking choice should carry an additional cost. Keep v0.2 unchanged pending that decision. Automated coverage does not count as a human read.
