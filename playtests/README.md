# Playtest logs

Every run of Night Eleven in Godot (`godot/scenes/night_eleven_play.tscn`, the project's main scene) writes one log here, named `night_eleven_<date>_<time>.txt`. The log is rewritten after every step, so a run that is abandoned midway still leaves its log, with the ending marked as in progress.

Each log has a header (rules, Isa's dice, strengths, ending, spends, bonds, secrets, promises, and the dice seed) followed by the full transcript in the same format the replay test checks.

Only Riley's own runs count as playtest evidence. Automated smoke tests (`-- --auto=N`) write to Godot's user folder instead, and their header says AUTO.
