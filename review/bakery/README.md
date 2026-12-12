# Gate B look test: the dream bakery

Night Eleven's bakery on the quay, built in Godot 4.8 (`godot/scenes/bakery_look.tscn`), in three lighting and palette options with the first dream shader on. Pick one for Gate B.

| Look | Name | Idea |
| --- | --- | --- |
| A | Lamplight | Amber lamp and oven against deep teal night. Closest to the prototype. |
| B | Moon on the quay | Cold moonlight through the windows; the oven is the only warmth. Quieter and sadder. |
| C | Remembered afternoon | High-key, golden and faded, like a happy memory; the edges fade to flour-white instead of black. |

- `bakery_looks_sheet.png`: all three side by side (rows A, B, C; columns: wide view, walking in, talking to Tomas).
- `bakery_a.avi`, `bakery_b.avi`, `bakery_c.avi`: 10.5-second clips at 1280x720, 60 fps (MJPEG). Isa pauses at the door, walks in, and talks to Tomas.
- `bakery_<look>_dream_<1-3>.png`: the stills at full size.
- `bakery_a_waking_<1-3>.png`: look A with the dream shader off, to show what the shader does.

## The dream shader (`godot/shaders/dream.gdshader`)

A full-screen pass over the 3D view. The middle stays sharp and readable; toward the edges the image softens, drifts like heat haze, picks up a colour fringe and fades into the look's vignette colour, so the room seems to lose its corners the way a remembered room does. A small Kuwahara filter flattens surfaces into brush-like patches, a slow breathing zoom keeps it alive, and each look sets its own tint, saturation, bloom and fade colour. Waking scenes would use the same meshes without it.

## What is placeholder

Tomas, his father and June are faceless stand-in figures until they get meshes (faces live in the portraits). Isa is `isa_mixamo_v2.glb`. All room geometry is built in script from primitives with a painted-noise texture; no generated meshes yet.

## Play it

```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" --path godot scenes/bakery_look.tscn
```

WASD or arrows to walk, Shift to stroll, E at the front of the workbench (or T anywhere) to talk. 1, 2, 3 switch looks; F toggles the dream shader.

## How these were made and checked

Rendered windowed with `--write-movie` and `-- --look=<a|b|c> --demo --stills=<dir> --quit=10.5`; the waking stills used `--dream=off`. The contact sheet comes from `godot/tools/contact_sheet.gd`. Each render log was free of errors and warnings. I looked at every still: the first pass of A was too dark and lost June and the door, and B and C washed out because moonlight came over the open front of the room. The north wall now has real window openings, and a shadow-only ceiling and front wall close the room to the light, so B and C get window patches on the floor instead.
