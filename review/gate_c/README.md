# Gate C candidate: Night Eleven in 3D (2026-12-12)

For Riley's review. This is synthetic: an automated, unlogged tour, not playtest evidence.

- `night_eleven_tour_v2.mp4`: 75 s, 1280x720, 30 fps. Rendered windowed in Godot 4.8 with
  `--write-movie` and `--fixed-fps 30`, then encoded to H.264 by Blender 5.3.1.
- `gate_c_01..13_*.png`: one still per place, in story order: fire, tea in the net shed,
  kneeling at Grace's bed, keeping watch, holding a hand, the Linnet, the quay, the gangway,
  the dream quay, the bakery, first light at the bedside, dawn, morning.
- `contact_sheet.png`: all thirteen stills on one page.

Made with `godot/tests/gate_c_tour.gd`. Usage is in that file's header. It never starts a
logged run. The render log had no errors or warnings.

Checked on the same commit: replay 27,000/27,000; UI coverage of ten routes, all five endings,
18 locations and three encounters; walks 14/14; beds 3/3; tea 3/3; visits 7/7; bakery_story.

Known gaps:
- The children are scaled repaints. The background crowd mixes the six Lamplight extras with four repaints.
- The side paint on the new models still smears a little on the arms.
- The waking drift node stays unreachable, by Riley's choice.
