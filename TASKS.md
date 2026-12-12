# Tasks

One line per task. Status is one of: todo, doing, waiting (say on what), done. Read this first and update it last.

## Setup (Riley)
- [ ] Riley · todo · Separate Windows account for the agents
- [ ] Riley · todo · Claude desktop app + Git for Windows; computer use on; Claude in Chrome (Git 2.56.1 installed by Claude with winget at Riley's request, 2026-12-11)
- [ ] Riley · todo · ChatGPT desktop app
- [ ] Riley · todo · Meshy Pro; API key saved as MESHY_API_KEY
- [ ] Riley · todo · GitHub sign-in on the PC; Google Drive for desktop with a "Common Dream 3D" folder
- [ ] Riley · todo · Windows never sleeps while plugged in
- [x] Riley · done · Meshy credit cap: zero, no spending (recorded 2026-12-11)

## Phase 0: Prototype archive (Claude)
- [x] Claude · done · Archive the OneDrive bakery prototype in prototypes/bakery/ (frozen; mood and controls reference) and the HTML previews in reference/previews/
- [x] Claude · done · Retire the synced OneDrive copy of the prototype (kept untouched as a backup; the repo archive is the copy of record)

## Phase 3: Story port (Claude)
- [x] Claude · done · Commit the Night Eleven v0.1 browser build to reference/ as the behavioral reference
- [x] Claude · done · Extract story nodes, bonds, secrets, dice rules and endings into godot/data/night_eleven.json (format: docs/night_eleven_format.md)
- [x] Claude · done · GDScript rules engine matching the browser build (godot/scripts/story/night_eleven_rules.gd)
- [x] Claude · done · Headless replay of 27,000 runs: all 27,000 identical to the browser build run for run, transcripts included (godot/tests/reports/replay_report.md)
- [x] Claude · done · Dialogue box with portrait slots; playtest log saved to a file (scenes/night_eleven_play.tscn, the main scene; logs in playtests/)
- [ ] Riley · todo · Play Night Eleven to an ending in Godot (only Riley's own play counts as playtest evidence)

## Phase 1: Pipeline test (Claude + ChatGPT)
- [ ] Claude · doing · Check the GPU with nvidia-smi (done: RTX 5050 Laptop, 8 GB; route recorded); Godot 4.8 present; Blender installed by Riley; Modly not yet installed
- [x] ChatGPT · done · One-page art bible (Lamplight, docs/art_bible_lamplight.md) and eight Lamplight portraits wired into the dialogue box
- [x] ChatGPT · done · Isa concept sheet (take A v2, in godot/assets/concept/)
- [x] Claude · done · Isa through a free local pipeline (no Meshy): mesh, paint, Mixamo rig with idle/walk/talk done (isa_mixamo_v1.glb; Blender fallback rig isa_rigged_v1.glb kept)
- [x] Claude · done · Blender cleanup script (tools/isa/); Godot grey-box scene with follow camera (scenes/greybox_isa.tscn)
- [x] Claude · done · Screenshots vs concept sheet; Gate A clip v3 sent (review/isa/isa_gate_a_v3.avi: Mixamo rig, cleaner face and hands, darker room)

## Phase 2: Look test (Claude + ChatGPT)
- [x] Claude · done · Dream bakery scene in Godot with Isa, follow camera and stand-in Tomas/father/June (scenes/bakery_look.tscn)
- [x] Claude · done · Three lighting and palette options (A Lamplight, B Moon on the quay, C Remembered afternoon) and the first dream shader; stills, clips and contact sheet in review/bakery/
- [x] ChatGPT · done · Review review/bakery/ against the art bible (in review/notes.md)
- [x] Riley · done · Gate B: picked look A, Lamplight (2026-12-12)

## Gate A (Riley)
- [x] Riley · done · Approve Isa in Godot (approved 2026-12-11, clip v3)

## Phase 4: Night Eleven in 3D
- [x] Builder · done · Three approved text fixes and v0.2 baseline verified in 27,000 automated runs with zero mismatches or engine errors.
- [x] Builder · done · Five additional speakers wired, three turnarounds modeled and painted, five prop and two quay references imported and logged.
- [x] Builder · done · Mixamo idle/walk/talk on Tomas and father. June seated on sacks with temporary Blender sit loop. Windowed still in review/chars/bakery_cast_v1.png.
- [x] Builder · done · June's Mixamo Sitting Idle exported and integrated at the bakery and the fire (june_mixamo_v1.glb). Checked bakery_story.gd, seven visits and 13 walks (2026-12-12).
- [x] Riley · done · Retain Spirit balance and document waking drift as unreachable (docs/drift_coverage.md).
- [x] Builder · done · Bakery exploration, Reach Tomas roll, choice and return to dreamPick. Tested windowed with tests/bakery_story.gd. Use -- --preview for an isolated, unlogged visit.
- [x] Builder · done · Tomas kneading loop and first painted prop pass (oven, lamp, loaves and bench). Verified windowed captures and 27,000 matching replays.
- [x] Builder · done · First playable camp, tea tin, inlet, Fishmarket Quay, gangway, Linnet departure and dawn. Windowed UI routes matched all five ending transcripts (docs/location_checks.md). Full replay passed 27,000/27,000.
- [x] Builder · done · Added net shed, choir, lean-to, watch, first light and both caller approaches. Reviewed seven room setups, 12 walks, 18 UI location keys, five matching endings and 27,000 matching rules runs. See docs/location_checks.md.
- [x] Builder · done · Delphine, Bram, Rafa and Oskar modeled from inbox sheets and rigged locally. Reviewed seventeen clips including Bram conducting. See docs/islander_builds.md.
- [x] Builder · done · Staged three bedside choices, tea refusal, dose and theft, caller models, dawn kneel, Pim and Oskar on deck. Ten automated UI routes and all 27,000 rules replays matched. Eleven setups in the unlogged preview (docs/location_checks.md).
- [x] Builder · done · Sleepers, Pim, Ilse and the background cast now use islander meshes (cloth-simulated quilts, repainted crowd rigs). Bedside hand contact and the tea dose handoff are animated. 27,000 replays, ten UI routes, 13 walks, beds, tea and visits passed (2026-12-12).
- [x] Builder · done · Matti modeled from his turnaround; gangway staged with Matti, the clerk, Grace and her children. Fade-in between places. 14 walks, ten UI routes, beds, tea and visits passed (2026-12-12).
- [x] ChatGPT · done · Lamplight art pass: turnarounds for Ilse, Grace and Pim, faces, lighting studies and storyboards (art/lamplight).
- [x] Builder · done · Ilse, Grace and Pim built from their sheets and rigged locally; sleepers rebuilt; camp rules chalked on the shed door. Replay 27,000/27,000, ten UI routes, 14 walks, beds, tea and visits passed (2026-12-12).
- [x] Builder · done · Six background islanders built from art/lamplight/09_extras; they form the choir and the quay crowd (2026-12-12).
- [ ] Builder · todo · Grace's children are still scaled repaints (no turnaround sheet yet)
- [x] Builder · done · Gate C candidate: 13 stills and a 75 s windowed tour (v2) in review/gate_c (2026-12-12)

## Gate C (Riley)
- [x] Riley · done · Approved the Night Eleven slice from review/gate_c tour v2 (approved 2026-12-12)
- [ ] Riley · waiting · Two or three full reads of the integrated slice. Both prior click-throughs were smoke tests only.
