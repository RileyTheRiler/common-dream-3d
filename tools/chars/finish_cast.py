"""Build one Common Dream character with the kit's pipeline (godot/addons/gamekit/pipeline).
Run with hy3d-venv Python from the repo root, after make_mesh has run (or pass --mesh to run it).
Holds only Common Dream's data: heights and per-character flags."""
import argparse
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "godot/addons/gamekit/pipeline"))
from build_character import build  # noqa: E402

HEIGHT = {"femi": 1.87, "okonjo_girl": 1.34, "okonjo_boy": 1.17,
          "delphine": 1.67, "bram": 1.76, "rafa": 1.64, "oskar": 1.8, "matti": 1.78,
          "ilse": 1.66, "grace": 1.70, "pim": 1.25,
          "alto": 1.62, "apprentice": 1.72, "bass": 1.85, "diver": 1.80, "fisher": 1.70, "mender": 1.52}
PAINT = {"femi": ["--occluded-torso"]}
RIG = {"okonjo_girl": ["--child", "--long-coat"], "okonjo_boy": ["--child"], "bram": ["--conduct"]}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("name", choices=HEIGHT)
    parser.add_argument("--sheet", help="turnaround sheet; default reuses the sheet views already cut in the work folder")
    parser.add_argument("--mesh", action="store_true", help="run Hunyuan again (needs --sheet)")
    parser.add_argument("--out", help="output .glb; default godot/assets/characters/NAME/NAME_rigged_v1.glb")
    parser.add_argument("--blender")
    a = parser.parse_args()
    work = Path("tools/chars/.build", a.name)
    concept = Path("godot/assets/concept")
    sheet = a.sheet or str(next((p for p in (concept / f"{a.name}_sheet_v1.png", concept / f"extra_{a.name}_sheet_v1.png")
                                 if p.is_file()), concept / f"{a.name}_sheet_v1.png"))
    out = a.out or f"godot/assets/characters/{a.name}/{a.name}_rigged_v1.glb"
    build(sheet, work, out, HEIGHT[a.name], no_mesh=not a.mesh, paint=PAINT.get(a.name, []),
          rig=RIG.get(a.name, []), blender=a.blender, name=a.name)
