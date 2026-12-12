# night_eleven.json format

`godot/data/night_eleven.json` is the single source of story truth for Night Eleven. It holds every line of text, every branch, every effect and every number. `godot/scripts/story/night_eleven_rules.gd` reads it and plays it exactly like the v0.1 browser build. Change story and rules in the JSON only.

## Top level

| Key | What it holds |
| --- | --- |
| `stats`, `stat_covers`, `sizes`, `mirror` | The six stats, what each covers, the die sizes and the dream mirror (d20 becomes d4 and so on). |
| `difficulty`, `difficulty_order` | Challenge die per difficulty (Easy d6 to Dire d12). |
| `strengths` | The four strengths with their numbers. |
| `default_dice`, `default_settings` | Isa's starting dice and the default rule settings (`ties`, `explode`, `cap`). |
| `rules` | Starting state, clamps (spirit, bonds, momentum, vow, bennies), exploding dice, spends, check gains, the low-Spirit collapse and the start node. |
| `secrets`, `people`, `places`, `dream_places`, `frags` | Secrets (with the stat each disguises as), bonds and lends, places, and memory fragments. |
| `tables` | Lookup text used by generated choices, such as the evening place choices and caller suffixes. |
| `macros` | Named rules shared by several nodes, such as who offers to call you (`caller_offers`), whether Tomas will come (`tomas_willing`), and the dawn difficulty (`return_diff`). |
| `effect_macros` | Named effect lists, such as `give_tea`. |
| `nodes` | The 43 story nodes, keyed by id. |

## Expressions

Conditions and computed values are short expressions in Godot's expression syntax, such as `has('knowsCode') and bond('Delphine') >= 3`. They can read these state values directly: `spirit`, `momentum`, `tokens`, `bennies`, `vow`, `tea`, `hasTea`, `hour`, `caller`, `follow`, `dreaming`, `visited`, `dreamVisits`, `woke`, `lastLabel`, and `it` inside a generated choice.

Helper functions: `has(flag)`, `has_flag(flag)` (set at all, even to false), `flag(flag)`, `bond(person)`, `held(secret)`, `held_count()`, `told(secret)`, `frag(id)`, `table(name, key)`, `keys(name)`, `pick(cond, a, b)`, `join(list, sep)`, `compact(list)`, `without(list, x)`, `without_all(list, other)`, `concat(a, b)`, `difficulty_name(i)`, `loudest()`, and `m(macro, a)` to call a macro.

Text can embed expressions as `{{expression}}`, for example `Day 11 · {{hour}}:00 p.m. · The net shed`.

## Values

Wherever a value is expected (`next`, `diff`, effect arguments), use a literal, `{"expr": "..."}`, `{"macro": "name"}` or `{"if": "cond", "then": value, "else": value}`.

## Paragraph lists

`text`, `reply` and check result `t` are lists of paragraphs. Each item is one of:

- a string template;
- `{"if": "cond", "t": item, "else": item}`, where `else` is optional and either side can nest;
- `{"parts": [items], "prefix": "...", "sep": " ", "suffix": "...", "always": false}`, which joins the parts that apply into one paragraph and is left out when none apply unless `always` is true;
- `{"expr": "..."}`.

## Nodes

| Key | Meaning |
| --- | --- |
| `scene` | Scene heading template. Logged as `== heading ==`. |
| `with` | Who is present (used for lends). Kept from the previous node when absent. |
| `enter` | Effects run on entry, before any text. |
| `flip` | Show the dream dice arrangement on first entry into the dream. |
| `text`, `voices`, `quiet`, `argue` | Narration, stat and secret voices (`{"stat", "min", "t"}` or `{"secret", "t"}`), the d4 quiet voice per stat, and an argument note. |
| `choices` | A list of choices, or `{"cases": [{"if", "choices"}, ...]}` where the first matching case wins. |
| `check` | `name`, `closed`, `vow` (stats whose strong hits mark the vow), `options`, optional `secret_opt`, `results` keyed by stat or `any`, and `next`. |
| `progress` | The vow progress roll: `name`, `results`, `next`. |
| `ending`, `name`, `growth` | Ending nodes. |

A choice has `t`, optional `if`, `secret`, `fx`, `reply` and `next`. `{"foreach": "expr", ...}` generates one choice per item, with the item available as `it`.

A check option has `stat`, `diff`, `label`, and optionally `if`, `who` (a lend from that person), `hands`, `sleeper` and `extra` (`{"if", "n", "why"}`).

## Effects

Effects are lists like `["bond", "Delphine", 2]`:

`spirit n`, `bond who n`, `mom n`, `mark n`, `flag key [value]`, `frag id`, `token`, `take secret`, `tell secret`, `promise to what`, `settle to kept`, `set var value`, `add var n`, `push var value`, `push_all var list`, `floor var n`, `if cond [then] [else]`, `do effect_macro`.

## Checking a change

After any edit, run both:

```powershell
powershell -File tools/baseline/audit_text.ps1
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path godot -s res://tests/replay.gd
```

The replay compares 27,000 seeded runs with the browser baseline. A deliberate story change will make runs differ from v0.1; record the change in DECISION_LOG.md and regenerate the baseline from the new reference build rather than editing the baseline by hand.

## Days 12–14 continuation

The provisional arc in `godot/data/days_12_14.json` uses the December 8 development draft (sections on the Linnet dispute and radio), the December 12 decision log and the Lamplight references. Compare the scene order and new dialogue with the linked Phase 5 outline when accessible. The playable 3D handoff and its windowed tests are documented in `docs/location_checks.md`.

Instantiate `res://scripts/story/days_12_14.gd` separately and pass the completed Night Eleven state to `continue_from(previous)`. An empty result means the ending stays final. Otherwise use the returned state's view and the new instance's choose, roll and accept methods. The snapshot preserves the old transcript, bonds, fragments, secrets and promises. The previous ending is available as `flag('night_eleven_ending')`.

The vote is the only non-ending node subject to collapse. The last watch is awake so Spirit can reach zero despite the dream floor. Keep the exemption list in sync when adding scenes. Run `godot --headless --path godot -s res://tests/days_12_14.gd` for a focused check. The test obtains real engine states, varies starting Spirit for boundary coverage and checks all nodes, both June outcomes, all roll grades and all vote endings. The sample counts do not estimate player probabilities.
