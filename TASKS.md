# Tasks

One line per task. Status is one of: todo, doing, waiting (say on what), done. Read this first and update it last. Finished tasks are archived in docs/tasks_done.md.

## Phase 5: Full arc (Gate D approved by Riley, 2026-12-12)
- [x] Builder · done · Draft days_12_14.json and continuation runner from the development draft and decisions, with 4,096 passing replay tests
- [x] Builder · done · Connect four Night Eleven endings to eight 3D locations through the Day 14 vote. Windowed checks cover all three outcomes (review/arc).
- [ ] Builder · todo · Reconcile the playable draft with the linked Phase 5 outline when accessible
- [x] Builder · done · Round 3 textures on the hall, cliff and dream shore; Femi portraits; Gate D tour in review/gate_d
- [x] Builder · done · Round 4 in the game: title, chapter and ending cards, textured choices, Spirit meter, Matti portrait (review/round4)
- [x] Builder · done · Round 4 beach vote illustration and 3D dawn, walk icons, radio and child portraits, night badges and berth clock. The pause panel asset stays available for a future menu.
- [x] Builder · done · Tardis, Dec 12, Godot 4.8. sh tools/checks/run_checks.sh --replay passed. Night Eleven v0.5 matched 27,000/27,000 with zero engine errors. All 4,096 continuations, kit runner, kit walk, UI coverage (five endings), 14 walks, 3 beds, 3 tea, 7 visits and bakery passed. Windowed lamplight_screens and arc_walk (scout) passed. Captures in review/round4 and review/arc.
- [x] Builder · done · Story review items A (tea one bond point sooner, baseline v0.5) and F (Bram's "rest easy" choice on Day 12)
- [x] Builder · done · Character pipeline in the kit; Common Dream runs on gamekit 0.2.0 (PR 1 branch); the gamekit repo is the master copy
- [ ] Riley · todo · Play days 12 to 14 at least once (Continue to Day 12 after a non-sleeper ending)
- [x] Builder · done · Move the camera helpers, node flow, dialogue box and seeded story walks into gamekit (docs/foundation.md)

## Open from earlier phases
- [ ] Riley · todo · Play Night Eleven to one ending in Godot before further development (only Riley's own play counts as playtest evidence; earlier click-throughs were smoke tests)
- [x] Builder · done · Replace Femi and both child rigs from the Lamplight turnarounds. Four scene checks and all twelve character clip checks passed (review/okonjo).

## Setup (Riley, optional)
- [ ] Riley · todo · Separate Windows account for the agents
- [ ] Riley · todo · Windows never sleeps while plugged in
- [x] Riley · done · GitHub works from the PC: the gamekit repo pushes (common-dream-3d main is still unpushed)

## Playtest readiness · December 13, 2026
- [x] Builder · done · Fixed the hidden setup button, preset widths and Rules label. Windowed lamplight_screens passed in this checkout at 1280×720. Captures in review/readiness.
- [x] Builder · done · Separate staged Windows project in the shared folder passed run_checks.sh --replay (27,000 identical, zero errors, 4,096 continuations and all five reachable endings). Final setup tests passed at 960×540, 1280×720 and 1920×1080. Installed package reached Said Aloud automatically. See Night Eleven Report.md in the shared folder. The staged project includes saves, journal and music beyond this checkout. Preserve it when rebuilding.
