"""Finish a local make_mesh.py build. Run with hy3d-venv Python from repo root."""
import argparse
from pathlib import Path
import subprocess
import sys
from PIL import Image

HEIGHT = {"delphine": 1.67, "bram": 1.76, "rafa": 1.64, "oskar": 1.8, "matti": 1.78}


def finish(name, blender):
    work = Path("tools/chars/.build", name).resolve()
    output = Path("godot/assets/characters", name).resolve()
    output.mkdir(parents=True, exist_ok=True)
    views = [work / f"sheet_{side}.png" for side in ("front", "side", "back")]
    # All four inbox profiles face right. Normalize once before side projection.
    record = work / "profile_mirrored.txt"
    mirrored = record.read_text().strip() == "True"
    if not mirrored:
        with Image.open(views[1]) as profile:
            views[1] = work / "profile_left.png"
            profile.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(views[1])
    subprocess.run([sys.executable, "-I", "tools/isa/fill_views.py", *views], check=True)
    front, side, back = [v.with_name(v.stem + "_fill.png") for v in views]

    def stage(script, target, *args):
        subprocess.run([blender, "-b", "--factory-startup", "-t", "4",
                        "--python-exit-code", "1", "-P", f"tools/isa/{script}.py",
                        "--", *args], check=True)
        if not target.is_file():
            raise RuntimeError(f"{script} did not produce {target}")

    mesh = work / f"{name}_clean.glb"
    paint = work / f"{name}_paint.glb"
    rig = output / f"{name}_rigged_v1.glb"
    stage("cleanup_mesh", mesh, work / f"{name}_raw_mv.glb", mesh, work,
          "14500", str(HEIGHT[name]))
    stage("paint_from_sheet", paint, mesh, front, side, side, back, paint, work, "1024")
    stage("autorig", rig, paint, rig, work, "--sit", *(["--conduct"] if name == "bram" else []))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("name", choices=HEIGHT)
    parser.add_argument("--blender", default=Path.home() / "Tools/blender-5.3.1-windows-x64/blender.exe")
    args = parser.parse_args()
    finish(args.name, args.blender)
