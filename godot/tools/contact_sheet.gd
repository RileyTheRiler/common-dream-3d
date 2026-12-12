extends SceneTree
## Tile the bakery look-test stills into one comparison sheet (no Python needed).
## godot --headless --path godot -s res://tools/contact_sheet.gd -- <stills dir> <out.png> [tag]
## Rows are looks a, b, c; columns are the three stills of each walk-in.

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var src: String = args[0]
	var out: String = args[1]
	var tag: String = args[2] if args.size() > 2 else "dream"
	var w := 640
	var h := 360
	var looks: Array[String] = []
	for l in ["a", "b", "c"]:
		if FileAccess.file_exists(src.path_join("bakery_%s_%s_1.png" % [l, tag])):
			looks.append(l)
	var sheet := Image.create(w * 3, h * looks.size(), false, Image.FORMAT_RGB8)
	sheet.fill(Color("#0a0e12"))
	for r in looks.size():
		for c in 3:
			var f := src.path_join("bakery_%s_%s_%d.png" % [looks[r], tag, c + 1])
			if not FileAccess.file_exists(f):
				continue
			var img := Image.load_from_file(f)
			img.convert(Image.FORMAT_RGB8)
			img.resize(w, h, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(c * w, r * h))
	sheet.save_png(out)
	print("wrote ", out)
	quit()
