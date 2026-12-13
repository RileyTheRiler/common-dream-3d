# Common Dream 3D: production plan

As of December 10, 2026; decisions table updated December 12 to match the route actually used. Living copy: the "Common Dream 3D: production plan" doc in Riley's island game project.

AI agents build the Night Eleven slice of Common Dream in Godot 4 on Riley's PC, with as little hand-holding as possible. Claude builds, ChatGPT makes the 2D art and reviews, and Riley sets direction, approves three gates and plays.

## Decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Game | Common Dream, Night Eleven slice | Its 43 story nodes, bond tracks and dice rules already passed 27,000 test runs in the browser build, so the 3D work adds a world around a story that works. |
| Autonomy | Scripts first, screen control last | Command-line steps run in the background and repeat reliably. Computer use takes over the real mouse on Windows. |
| Builder | Claude Code in the Claude desktop app | Edits the repo, runs Godot and Blender, takes its own screenshots, commits every step. |
| Art | ChatGPT makes concept sheets and portraits | Claude cannot generate images. |
| Engine | Godot 4, latest stable | Free, scriptable, reads .glb and .fbx. |
| Camera | High three-quarter view that follows Isa | Hides rough AI hands and faces; suits a game of talking and choosing. |
| Faces | Painted 2D portraits in the dialogue box | Auto-rigged bodies have no facial animation. |
| Art direction | Stylized, soft, painterly, low detail | AI meshes read better stylized; the dream can drift further from reality. |
| Waking and dream | Same meshes, different light, color grade and shader | Echoes the dream's dice rearrangement and halves asset work. |
| Characters | Local Hunyuan3D-2mv mesh, Blender paint and rig, free Mixamo clips (godot/addons/gamekit/pipeline, data in tools/chars) | Riley set the Meshy cap to zero; this route costs nothing and runs on the 8 GB GPU. |
| Places and props | Godot procedural meshes with painted textures; Hunyuan3D where a prop needs a real shape | Free, fast to change, and matches the Lamplight look. |
| Cleanup | Blender in background mode via Python | Fixes scale, origin and polygon count with no window. |
| Story data | `godot/data/night_eleven.json` plus a GDScript rules engine | One story file for both builds. |

## How the agents work
- Only Claude uses computer use on the PC. ChatGPT works through files, or inside a Windows virtual machine if it ever needs screen control.
- Handoff: ChatGPT saves images to `Common Dream 3D/art/inbox/` (shared Google Drive, synced to the PC). Claude writes screenshots and clips to `review/`; ChatGPT answers in `review/notes.md`.
- TASKS.md is the one queue. Each agent reads it first and updates it last.
- Claude checks every build against the concept sheets before Riley sees it. A nightly scheduled build runs the tests and writes a short report.
- Riley checks in by phone: Claude through Dispatch, ChatGPT through remote control.

## Mesh route by GPU (places and props)

| GPU | Route |
| --- | --- |
| NVIDIA, 16 GB or more | Modly runs shape and texture locally (Hunyuan3D 2.0 needs about 16 GB). |
| NVIDIA, 6 to 15 GB | Modly runs shapes with the smaller Hunyuan3D model; Blender scripts add painted materials. |
| Under 6 GB, or AMD or Intel | The Meshy API makes everything, within the credit cap. |

## Roadmap

Phase 3 runs beside Phases 1 and 2 from day one because it needs no art.

1. **Phase 1: Pipeline test.** ChatGPT makes an Isa concept sheet (front, side, back). Claude sends it through the Meshy API for mesh, rig and idle, walk and talk clips, cleans it with a Blender script, and drops Isa into a grey-box Godot scene with the follow camera.
   - **Gate A:** Isa walks in Godot and looks right to Riley.
2. **Phase 2: Look test.** Claude builds the bakery and renders two or three lighting and palette options plus the dream shader. ChatGPT reviews them against the art bible; Riley picks one. ChatGPT paints the portrait set in that style.
   - **Gate B:** one place already feels like Common Dream.
3. **Phase 3: Story port.** Claude moves the 43 nodes, bond tracks, secrets, dice and endings into `night_eleven.json` and GDScript, then replays 27,000 headless runs. Done when the Godot build matches the browser build's ending rates.
4. **Phase 4: Night Eleven in 3D.** Agents work down the asset list: ChatGPT makes each concept; Claude builds, rigs, places and wires it to its story node. Done when Riley finishes 2 or 3 playthroughs, every ending is reachable, and the saved logs show no errors.
   - **Gate C:** the 3D slice adds enough over the text slice to carry the full arc.
5. **Phase 5: Full arc.** Riley chooses full 3D, a hybrid of 3D places and text scenes, or the text build for days 12 through the sailing vote.

## Assets for the slice (working draft; confirm against the story file in Phase 3)

| Asset | Kind | Budget | Notes |
| --- | --- | --- | --- |
| Isa | Player character | 15k triangles | idle, walk, talk, sit, sleep |
| Delphine, June, Oskar, Rafa, Bram | Islanders | 15k triangles each | idle, talk, sit, sleep; Bram also dozes |
| Tomas | Sleeper in the bakery | 15k triangles | working loop at the oven |
| Matti | Absent character | Portrait only | model only if he appears on screen |
| Island camp at night | Waking place | One scene | bedrolls, fire, tea, dawn light change |
| The bakery | Dream place | One scene | dream grade |
| The Linnet | Dream place | 30k triangles | gangway and stern line as separate parts |
| Props | Small objects | Under 2k triangles each | Page 3, loaves, tea set, lantern, rope |
| Portraits | 2D art | 3 moods per character | calm, strained, open |

Animation clips get renamed on import to plain verbs (idle, walk, talk, sit, sleep) so every character shares one animation script.

## Risks

| Risk | Fallback |
| --- | --- |
| Two agents fight over the screen | Only Claude uses computer use; ChatGPT works through files or a VM |
| An agent changes the wrong files | Separate Windows account, project-only access, a commit after every step |
| Credits run away | Log credits per asset; stop at the cap in DECISION_LOG.md |
| An agent stalls at a login | Riley signs in everywhere during setup; agents message only for these |
| Quality drifts | Claude self-checks, ChatGPT reviews, gates catch the rest |
| A mesh fails Meshy's rigging check | Regenerate from a cleaner A-pose sheet, or rig locally with UniRig (8 GB VRAM) |
| Licensing trouble before Steam | asset_log.csv records every asset's tool and model |
| 2D and 3D stories drift | Story edits happen only in night_eleven.json |
| Scope creep | Nothing past the slice until Gate C |
