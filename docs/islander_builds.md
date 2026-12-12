## Local islander builds

Run from the repository root. The four inbox turnarounds (Delphine, Bram, Rafa, Oskar) are three-view sheets with right-facing profiles. The scripts use the installed Hunyuan3D-2mv checkpoint, Python environment and Blender. Only the final rig and its imported textures belong in the game. Working files and comparison renders stay under tools/chars/.build.

```powershell
$env:HY3DGEN_MODELS = "$HOME/Tools/hy3d-models"
$env:HF_HUB_OFFLINE = "1"
$py = "$HOME/Tools/hy3d-venv/Scripts/python.exe"
$g = "$HOME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
foreach ($name in "delphine","bram","rafa","oskar") {
    & $py -I tools/chars/make_mesh.py "godot/assets/concept/${name}_sheet_v1.png" "tools/chars/.build/$name" $name --side-faces right
    if ($LASTEXITCODE) { throw "Shape failed for $name" }
    & $py -I tools/chars/finish_cast.py $name
    if ($LASTEXITCODE) { throw "Blender failed for $name" }
}
& $g --path godot --headless --import
& $g --path godot --windowed --resolution 900x680 --fixed-fps 30 --script res://tests/cast.gd -- Delphine Bram Rafa Oskar
```

Compare the front, profile and painted views against the sheets. Inspect shoulders, apron, hair and feet in the clip stills. Use the location tests for the final camera distance, lighting and seat height.

## Sleepers and background islanders

`tools/chars/make_sleeper.py` poses a rig on its back with the hands folded on the chest, drapes a patchwork quilt over a copy of the body without arms using Blender cloth, then deletes body geometry the quilt hides. The quilt is a separate `Quilt` node whose origin sits on the mattress top, so Godot scales it on Y for breathing. Generated imports set `meshes/generate_lods=false`, because automatic LODs tore the thin quilt shell.

`tools/chars/make_variant.py` repaints the cloth and hair of a local rig while keeping skin, skeleton and clips. It produces the six anonymous crowd islanders and Ilse.

```sh
sh tools/chars/sleeper_review.sh godot/assets/characters/tomas/tomas_mixamo_v1.glb tomas 385955
sh tools/chars/sleeper_review.sh godot/assets/characters/crowd/ilse_v1.glb ilse 4a596b
sh tools/chars/sleeper_review.sh godot/assets/characters/delphine/delphine_rigged_v1.glb grace 924839 --tint 5d4a3a
sh tools/chars/sleeper_review.sh godot/assets/characters/june/june_rigged_v1.glb june 535474
sh tools/chars/sleeper_review.sh godot/assets/characters/isa/isa_mixamo_v2.glb pim 884c35 --tint 7a5a3c --scale 0.88 --bed 0.18 1.93
blender -b --factory-startup -P tools/chars/make_variant.py -- godot/assets/characters/rafa/rafa_rigged_v1.glb godot/assets/characters/crowd/ilse_v1.glb 334452 773b21
```

Ilse, Grace and Pim have no concept sheets yet. Their bodies are repaints of Rafa, Delphine and Isa and should be replaced once ChatGPT supplies turnarounds.
