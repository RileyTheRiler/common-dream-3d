# Bakery prototype (archived, frozen)

This is the first playable Common Dream 3D prototype, archived on 2026-12-11 from the OneDrive folder `Documents\ChatGPT\Common Dream 3D\bakery`. That OneDrive copy is **retired**: it is kept untouched as a backup, but this archive is the copy of record, so open and reference this one. Keep it as a **mood and controls reference** for the Night Eleven slice. Do not edit, extend or fix it. New work goes in `godot/`.

## What it is for

- **Mood:** the island fire at night, the Linnet's deck, the dream bakery with Tomas at the workbench, the soft high three-quarter camera.
- **Controls:** WASD or arrow keys to walk, E to interact, and the dialogue keys listed below. The Godot build should keep these hand positions.
- **Not story truth.** Its six-line bakery exchange in `dialogue.json` (Isa picks "stay" or "go") is a placeholder. The canonical encounter is in `godot/data/night_eleven.json`: Tomas says "You're the one who left early," and the choice to stay belongs to Tomas.

## How to open it

1. Run Godot 4.8 (the copy on this PC is `Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe`).
2. In the Project Manager choose **Import**, pick `prototypes/bakery/project.godot`, and open it. The first open rebuilds the `.godot/` cache, which git ignores.
3. Press F5. The main scene is `island_fire.tscn`. To open a scene directly, run `bakery.tscn`, `linnet_deck.tscn` or `fishmarket_quay.tscn` with F6.

From a shell:

```powershell
& "$env:USERPROFILE\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" --path prototypes/bakery
```

## Routes and controls

- **Direct route:** walk to the fire seat and press E. Isa sits, the screen fades, and she arrives on the bakery entry mat. Walk to the front edge of Tomas's workbench and press E to talk.
- **Linnet route:** press E at the mooring post on the island landing to board. Walk to the bow fitting and press E to look out at the weather, then return to the stern and press E at the tiller to disembark.
- **Dialogue:** E, Enter or Space activates Continue, a reply or Replay. W and S or the arrow keys select replies.

## What was archived

Everything in the original folder except `.godot/` (editor and import cache, plus throwaway verification scripts and captures that lived inside it): 37 files, including all scripts, scenes, shaders, `.uid` files, the six Isa and Tomas portraits with their `.import` settings, `dialogue.json` and `project.godot`. `HANDOFF.md` is the prototype's playtest log, copied unchanged as an archival record.

## How the archive was checked

- SHA-256 of every archived file matched its OneDrive original (37 of 37), and `HANDOFF.md` matched.
- `Godot --headless --path prototypes/bakery --import` finished cleanly, and all four scenes ran headless for 120 to 300 frames with no errors or warnings.
- Windowed renders of `island_fire.tscn` and `bakery.tscn` are in `review/prototype_bakery/`.

The HTML click-through previews of the Isa and Tomas encounter (v1 to v7) and the dialogue mockup are kept with the reference material in `reference/previews/`.
