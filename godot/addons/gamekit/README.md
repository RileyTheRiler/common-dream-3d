# gamekit

The reusable layer under Common Dream: systems any of Riley's Godot games can start from.
Nothing in this folder names a Common Dream character, place or rule. Game content lives
outside `addons/` and uses the kit.

| Folder | What it holds | Status |
| --- | --- | --- |
| `story/` | Seeded random numbers (Mulberry32, matches the browser build bit for bit) | moved |
| `staging/` | Pose modifiers on Mixamo-style rigs: `reach.gd` (two-bone IK to a point), `kneel_pose.gd`, `hold_prop.gd` | moved |

Planned moves, each kept only if the 27,000-run replay and the windowed checks still pass:
the story runner core (nodes, choices, conditions, templates, effects), the dialogue box and
portraits, location staging (walk-to, approach, talk camera, fades), set-piece builders, the
character pipeline in `tools/`, and the test harness. See `docs/foundation.md`.
