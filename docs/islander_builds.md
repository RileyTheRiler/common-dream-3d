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
