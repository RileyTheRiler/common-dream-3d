# Tests

## Story replay (`replay.gd`)

Replays 27,000 seeded runs of Night Eleven through the GDScript rules engine and compares each one with the same run of the v0.1 browser build.

- `baseline/night_eleven_v0.1_runs.csv` is the browser side, made by `tools/baseline/run_baseline.ps1` (headless Edge running the reference build's own story core with `tools/baseline/harness.js`).
- `baseline/night_eleven_v0.2_runs.csv` is what the test now compares against: v0.1 with the text-only story fixes of 2026-12-11 (a tea hint at 7 p.m., a corrected ending line, reactions at Ilse's bedside). It was written with `-- --write=PATH`, and before it replaced v0.1 it was checked to match v0.1 in ending, steps, spends and final state for all 27,000 runs; only the transcript hashes changed. Make a new baseline the same way after any future text-only change, and say in the commit what was checked.
- `baseline/night_eleven_v0.4_runs.csv` (current) is v0.3 plus the text-only story upgrades Riley chose on 2026-12-12 (vow line, rules board, Pim, white ship, Rafa, What Did He Say). Checked against v0.3 the same way: only transcript hashes changed.
- `baseline/night_eleven_v0.3_runs.csv` is v0.2 with the seven text-only consistency fixes of 2026-12-12 listed in docs/story_review_night_eleven.md. Before it replaced v0.2 it was checked to match v0.2 in ending, steps, spends and final state for all 27,000 runs; only transcript hashes changed.
- The runs cover three player policies (random, honest, hider) under three rule settings (default; ties to the player; single explosions with a token cap of 3), 3,000 runs each.
  - **random** picks every choice, check option, secret option and spend at random, with randomized dice and strengths.
  - **honest** never takes a secret-marked choice and never takes the secret option at a check; it picks the check option with the best die minus challenge and spends until the roll is a strong hit.
  - **hider** always keeps a held secret when the choice is offered and otherwise plays like honest.
- A run matches when its ending, step count, spend count, final state (spirit, vow, momentum, tokens, bennies, bonds, secrets told, memories, number of rolls) and the SHA-256 of its whole transcript are identical.
- `reports/replay_report.md` is the latest result, with ending rates per policy and setting and the nodes no run reached.

The reference README's baseline (87% Said Aloud for honest play) came from a harness whose policies were not saved with the build, so those rates can't be reproduced exactly. These policies are new, and the comparison is run for run rather than by rates, which is a stricter test.

Run it:

```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path godot -s res://tests/replay.gd
```

Add `-- --run=N` to print one run's full transcript, or `-- --limit=N` to compare only the first N runs. The browser side of one run: `powershell -File tools/baseline/run_baseline.ps1 -Run N`.
