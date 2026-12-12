extends Node3D
## Phase 2 look test: the Night Eleven dream bakery on the quay.
## Same room, three lighting and palette options, and the first dream shader.
##
## Controls follow greybox_isa.gd: WASD / arrows to walk, Shift to stroll, T to talk,
## E near the front of the workbench to talk to Tomas. 1/2/3 switch the look, F toggles the dream shader.
##
## User args (after `--`):
##   --look=a|b|c        lighting and palette option (default a)
##   --dream=off         start with the dream shader off (waking grade, for comparison)
##   --demo              Isa walks in from the door to Tomas by herself (used for review clips)
##   --stills=DIR        with --demo, save three stills into DIR (res:// or absolute)
##   --quit=SECONDS      quit after this many seconds (use with --write-movie)

const ISA_SCENE := "res://assets/characters/isa/isa_mixamo_v2.glb"
const DREAM_SHADER := "res://shaders/dream.gdshader"
const WALK_SPEED := 1.35
const TURN_RATE := 8.0
# Higher and further back than the grey box so the room reads (PLAN: high three-quarter view).
const CAM_OFFSET := Vector3(0.0, 3.9, 4.9)
const CAM_LOOK_HEIGHT := 0.8
const WIDE_CAM := Vector3(0.9, 6.6, 8.6)
const WIDE_LOOK := Vector3(-0.2, 0.3, -0.5)
const ROOM_X := 4.5
const ROOM_Z := 3.4
const WALL_H := 3.1
const ISA_START := Vector3(3.55, 0, 1.75)
const TALK_SPOT := Vector2(0.3, -0.42)

# Three looks. Every colour in the room comes from here, so a look is light plus palette.
const LOOKS := {
	"a": {
		"name": "Lamplight",
		"blurb": "Amber lamp and oven against deep teal night. Closest to the prototype.",
		"bg": "#0b161b", "ambient": "#6f9c9c", "ambient_energy": 0.48,
		"wall": "#33504d", "wall_low": "#24393a", "floor": "#6b6759", "wood": "#6b4b3a", "trim": "#9a7358",
		"brick": "#7d5143", "linen": "#d8ccb2", "dough": "#e2c08e", "crust": "#b9773f", "glass": "#22414a",
		"outside": "#ffb46b", "moon": "#8fb4c8", "moon_energy": 0.25,
		"oven": "#ff8848", "oven_energy": 3.2, "lamp": "#ffc287", "lamp_energy": 4.2, "window_energy": 0.0,
		"fog": 0.022, "fog_albedo": "#d9b48a", "fog_emission": "#1a1410",
		"exposure": 1.0, "glow": 0.55, "dust": "#ffd9a8",
		"dream": {"saturation": 1.05, "tint": "#ffcf96", "tint_mix": 0.10, "lift": 0.0,
			"vignette": 0.42, "vignette_color": "#071014", "bloom": 0.30, "paint_radius": 2.0,
			"wobble": 0.004, "edge_blur": 3.0, "grain": 0.03},
	},
	"b": {
		"name": "Moon on the quay",
		"blurb": "Cold blue moonlight through the windows; the oven is the only warmth. Quieter and sadder.",
		"bg": "#060a14", "ambient": "#4a6290", "ambient_energy": 0.26,
		"wall": "#323d57", "wall_low": "#232b40", "floor": "#4f5566", "wood": "#4f4246", "trim": "#7a6b6e",
		"brick": "#5e4a4f", "linen": "#b7bccb", "dough": "#c9c0b0", "crust": "#9c6a45", "glass": "#1c2a44",
		"outside": "#ffcf8a", "moon": "#9db6ff", "moon_energy": 2.4,
		"oven": "#ff7a3c", "oven_energy": 3.6, "lamp": "#ffcf9a", "lamp_energy": 0.9, "window_energy": 0.0,
		"fog": 0.02, "fog_albedo": "#a6b8e6", "fog_emission": "#020309",
		"exposure": 1.05, "glow": 0.5, "dust": "#c9d6ff",
		"dream": {"saturation": 0.85, "tint": "#a9bfff", "tint_mix": 0.12, "lift": 0.0,
			"vignette": 0.65, "vignette_color": "#03060d", "bloom": 0.35, "paint_radius": 2.0,
			"wobble": 0.005, "edge_blur": 3.5, "grain": 0.035},
	},
	"c": {
		"name": "Remembered afternoon",
		"blurb": "High-key, golden and faded, like a happy memory. The edges fade to flour-white, not black.",
		"bg": "#e9dcc6", "ambient": "#f0dcc0", "ambient_energy": 0.5,
		"wall": "#c4ae8f", "wall_low": "#a98f72", "floor": "#a8906f", "wood": "#8c6448", "trim": "#c79b72",
		"brick": "#b07a5c", "linen": "#f3ead8", "dough": "#f0d5a6", "crust": "#c98b4e", "glass": "#f6e3bd",
		"outside": "#fff1d2", "moon": "#ffd59a", "moon_energy": 4.0,
		"oven": "#ff9a52", "oven_energy": 2.2, "lamp": "#ffd8a0", "lamp_energy": 1.6, "window_energy": 2.5,
		"fog": 0.014, "fog_albedo": "#fff0d6", "fog_emission": "#0d0a06",
		"exposure": 0.95, "glow": 0.55, "dust": "#fff6e0",
		"dream": {"saturation": 0.78, "tint": "#ffe2b0", "tint_mix": 0.12, "lift": 0.035,
			"vignette": 0.6, "vignette_color": "#f7eedd", "bloom": 0.45, "paint_radius": 3.0,
			"wobble": 0.006, "edge_blur": 4.0, "grain": 0.025},
	},
}

var look_key := "a"
var P: Dictionary
var isa: Node3D
var anim: AnimationPlayer
var cam: Camera3D
var env: Environment
var dream_rect: ColorRect
var caption: Label
var prompt: Label3D
var oven_light: OmniLight3D
var oven_glow: MeshInstance3D
var tomas_arms: Array[Node3D] = []
var father_arms: Array[Node3D] = []
var father_head: Node3D
var june_shins: Array[Node3D] = []
var materials := {}
var room_root: Node3D
var demo := false
var stills_dir := ""
var quit_after := 0.0
var clock := 0.0
signal conversation_requested
var story_mode := false
var in_dialogue := false
var approaching := false
var knead: SkeletonModifier3D
var dough_piece: Node3D
var talking := 0.0
var shots_taken := 0
# Solid footprints on the floor (x, z, w, d) that Isa walks around.
var blockers: Array[Rect2] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--look="):
			look_key = arg.get_slice("=", 1).to_lower()
		elif arg == "--demo":
			demo = true
		elif arg.begins_with("--stills="):
			stills_dir = arg.get_slice("=", 1)
		elif arg.begins_with("--quit="):
			quit_after = float(arg.get_slice("=", 1))
	if not LOOKS.has(look_key):
		look_key = "a"
	_build_dream_layer()
	_apply_look(look_key)
	if "--dream=off" in OS.get_cmdline_user_args():
		dream_rect.visible = false
	isa = (load(ISA_SCENE) as PackedScene).instantiate()
	add_child(isa)
	isa.global_position = ISA_START
	isa.rotation.y = atan2(-1.0, -0.6)
	anim = _find_anim(isa)
	if anim:
		for clip in ["idle", "walk", "talk"]:
			if anim.has_animation(clip):
				anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			else:
				push_error("missing clip " + clip)
		anim.play("idle")
	cam = Camera3D.new()
	cam.fov = 46.0
	add_child(cam)
	if story_mode:
		caption.text = "THE BAKERY   /   WASD or arrows to move   /   E at the bench"
	if demo or story_mode:
		cam.global_position = WIDE_CAM
		cam.look_at(WIDE_LOOK)
	else:
		cam.global_position = isa.global_position + CAM_OFFSET
		cam.look_at(isa.global_position + Vector3(0, CAM_LOOK_HEIGHT, 0))


# ---------------------------------------------------------------- looks

func _apply_look(key: String) -> void:
	look_key = key
	P = LOOKS[key]
	materials.clear()
	tomas_arms.clear()
	father_arms.clear()
	june_shins.clear()
	blockers.clear()
	if room_root:
		room_root.free()
	room_root = Node3D.new()
	room_root.name = "Room"
	add_child(room_root)
	_build_environment()
	_build_room()
	_build_cast()
	_style_dream()
	if caption:
		caption.text = "NIGHT ELEVEN  /  THE BAKERY ON THE QUAY\nLook %s: %s" % [key.to_upper(), P["name"]]


func _c(name: String) -> Color:
	return Color(P[name])


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = _c("bg")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _c("ambient")
	env.ambient_light_energy = P["ambient_energy"]
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = P["exposure"]
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = P["glow"]
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = P["fog"]
	env.volumetric_fog_albedo = _c("fog_albedo")
	env.volumetric_fog_emission = _c("fog_emission")
	env.volumetric_fog_length = 24.0
	we.environment = env
	room_root.add_child(we)

	# Moon (or afternoon sun) slanting through the north windows.
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-32, 164, 0)
	moon.light_color = _c("moon")
	moon.light_energy = P["moon_energy"]
	moon.light_volumetric_fog_energy = 2.0
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 30.0
	room_root.add_child(moon)

	oven_light = OmniLight3D.new()
	oven_light.position = Vector3(-2.57, 0.75, -1.2)
	oven_light.light_color = _c("oven")
	oven_light.light_energy = P["oven_energy"]
	oven_light.omni_range = 7.5
	oven_light.omni_attenuation = 1.4
	oven_light.shadow_enabled = true
	oven_light.light_volumetric_fog_energy = 1.5
	room_root.add_child(oven_light)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.05, -1.45)
	lamp.light_color = _c("lamp")
	lamp.light_energy = P["lamp_energy"]
	lamp.omni_range = 5.0
	lamp.omni_attenuation = 1.2
	lamp.shadow_enabled = true
	lamp.light_volumetric_fog_energy = 1.2
	room_root.add_child(lamp)

	# Soft fill so the cast never goes to pure black.
	var bounce := OmniLight3D.new()
	bounce.position = Vector3(-2.95, 2.0, 1.1)
	bounce.light_color = oven_light.light_color
	bounce.light_energy = 0.65
	bounce.omni_range = 2.1
	room_root.add_child(bounce)

	var fill := OmniLight3D.new()
	fill.position = Vector3(2.0, 2.6, 2.4)
	fill.light_color = _c("ambient")
	fill.light_energy = 0.7
	fill.omni_range = 7.0
	fill.light_volumetric_fog_energy = 0.0
	room_root.add_child(fill)

	# Look C: daylight pouring in at the windows.
	if false:
		for x in [-0.6, 2.5]:
			var spot := SpotLight3D.new()
			spot.position = Vector3(x, 2.3, -ROOM_Z + 0.2)
			spot.rotation_degrees = Vector3(-42, 0, 0)
			spot.light_color = _c("moon")
			spot.light_energy = P["window_energy"]
			spot.spot_range = 7.0
			spot.spot_angle = 32.0
			spot.light_volumetric_fog_energy = 3.0
			spot.shadow_enabled = true
			room_root.add_child(spot)


func _build_dream_layer() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	dream_rect = ColorRect.new()
	dream_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	dream_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = load(DREAM_SHADER)
	dream_rect.material = sm
	layer.add_child(dream_rect)
	var ui := CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	caption = Label.new()
	caption.position = Vector2(28, 22)
	caption.add_theme_font_size_override("font_size", 17)
	caption.add_theme_color_override("font_color", Color("#ffd29a"))
	caption.add_theme_color_override("font_outline_color", Color("#0b141a"))
	caption.add_theme_constant_override("outline_size", 6)
	ui.add_child(caption)


func _style_dream() -> void:
	var sm := dream_rect.material as ShaderMaterial
	var d: Dictionary = P["dream"]
	for k in d:
		var v = d[k]
		if v is String:
			sm.set_shader_parameter(k, Color(v))
		else:
			sm.set_shader_parameter(k, v)


# ---------------------------------------------------------------- materials and shapes

func _mat(tint: Color, emit: float = 0.0, rough: float = 1.0) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [tint.to_html(), emit, rough]
	if materials.has(key):
		return materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	m.albedo_texture = _paint_noise()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.7, 0.7, 0.7)
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = tint
		m.emission_energy_multiplier = emit
	materials[key] = m
	return m


var _noise_tex: NoiseTexture2D
func _paint_noise() -> NoiseTexture2D:
	# Low-frequency mottling so flat colours read as brushed paint.
	if _noise_tex:
		return _noise_tex
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.012
	n.fractal_octaves = 3
	var g := Gradient.new()
	g.set_color(0, Color(0.80, 0.80, 0.80))
	g.set_color(1, Color(1.0, 1.0, 1.0))
	_noise_tex = NoiseTexture2D.new()
	_noise_tex.width = 512
	_noise_tex.height = 512
	_noise_tex.seamless = true
	_noise_tex.noise = n
	_noise_tex.color_ramp = g
	return _noise_tex


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, pos: Vector3, size: Vector3, tint: Color, emit: float = 0.0) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, pos, _mat(tint, emit))


func _cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, tint: Color, emit: float = 0.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = 20
	return _mesh(parent, c, pos, _mat(tint, emit))


func _blob(parent: Node3D, pos: Vector3, scale: Vector3, tint: Color, emit: float = 0.0) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 20
	s.rings = 10
	var mi := _mesh(parent, s, pos, _mat(tint, emit))
	mi.scale = scale
	return mi


func _block_floor(x: float, z: float, w: float, d: float) -> void:
	blockers.append(Rect2(x - w / 2.0, z - d / 2.0, w, d))


# ---------------------------------------------------------------- the room

func _build_room() -> void:
	var r := room_root
	var floor_col := _c("floor")
	# Floor planks with uneven seams.
	_box(r, Vector3(0, -0.2, 0), Vector3(ROOM_X * 2 + 0.4, 0.4, ROOM_Z * 2 + 0.4), _c("wall_low"))
	for row in 12:
		var z := -ROOM_Z + 0.29 + row * 0.57
		var seam := sin(row * 2.3) * 1.8
		var tone := floor_col.lerp(floor_col.lightened(0.12), float((row * 7) % 11) / 11.0)
		_box(r, Vector3((seam - ROOM_X) / 2.0, 0.0, z), Vector3(seam + ROOM_X - 0.02, 0.04, 0.55), tone)
		_box(r, Vector3((seam + ROOM_X) / 2.0, 0.0, z), Vector3(ROOM_X - seam - 0.02, 0.04, 0.55), tone.darkened(0.06))
	# Back wall (north) and side walls; the camera side is open above a low sill.
	# North wall built around two real window openings, so moonlight (or sun) falls through them.
	var wz := -ROOM_Z - 0.1
	var spans := [[-ROOM_X - 0.2, -1.15], [-0.05, 1.95], [3.05, ROOM_X + 0.2]]
	for sp in spans:
		var w: float = sp[1] - sp[0]
		_box(r, Vector3((sp[0] + sp[1]) / 2.0, WALL_H / 2, wz), Vector3(w, WALL_H, 0.2), _c("wall"))
	for wx in [-0.6, 2.5]:
		_box(r, Vector3(wx, 0.7, wz), Vector3(1.1, 1.4, 0.2), _c("wall"))
		_box(r, Vector3(wx, (2.5 + WALL_H) / 2.0, wz), Vector3(1.1, WALL_H - 2.5, 0.2), _c("wall"))
	# Shadow-only ceiling and south wall: invisible to the camera, but they close the room to the light.
	for sb in [[Vector3(0, WALL_H + 0.1, 0), Vector3(ROOM_X * 2 + 0.6, 0.2, ROOM_Z * 2 + 0.6)],
			[Vector3(0, WALL_H / 2, ROOM_Z + 0.25), Vector3(ROOM_X * 2 + 0.6, WALL_H, 0.2)]]:
		var shade := _box(r, sb[0], sb[1], Color.BLACK)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_box(r, Vector3(-ROOM_X - 0.1, WALL_H / 2, 0), Vector3(0.2, WALL_H, ROOM_Z * 2), _c("wall").darkened(0.08))
	_box(r, Vector3(ROOM_X + 0.1, WALL_H / 2, -1.2), Vector3(0.2, WALL_H, ROOM_Z * 2 - 4.4), _c("wall").darkened(0.12))
	_box(r, Vector3(ROOM_X + 0.1, WALL_H / 2, 3.0), Vector3(0.2, WALL_H, 0.8), _c("wall").darkened(0.12))
	_box(r, Vector3(ROOM_X + 0.1, 2.75, 1.5), Vector3(0.2, 0.7, 2.2), _c("wall").darkened(0.12))
	_box(r, Vector3(0, 0.1, ROOM_Z + 0.05), Vector3(ROOM_X * 2 + 0.4, 0.2, 0.15), _c("wall_low"))
	# Wainscot and rails.
	_box(r, Vector3(0, 0.55, -ROOM_Z + 0.02), Vector3(ROOM_X * 2, 1.1, 0.06), _c("wall_low"))
	_box(r, Vector3(-ROOM_X + 0.02, 0.55, 0), Vector3(0.06, 1.1, ROOM_Z * 2), _c("wall_low"))
	_box(r, Vector3(0, 1.12, -ROOM_Z + 0.06), Vector3(ROOM_X * 2, 0.06, 0.1), _c("trim"))
	_box(r, Vector3(-ROOM_X + 0.06, 1.12, 0), Vector3(0.1, 0.06, ROOM_Z * 2), _c("trim"))
	for x in [-3.0, -0.9, 1.7, 3.8]:
		_box(r, Vector3(x, WALL_H / 2, -ROOM_Z + 0.04), Vector3(0.16, WALL_H, 0.14), _c("wood").darkened(0.2))
	# Ceiling beams along the back, just inside the frame.
	_box(r, Vector3(0, WALL_H - 0.08, -ROOM_Z + 0.3), Vector3(ROOM_X * 2, 0.18, 0.25), _c("wood").darkened(0.25))
	_window(-0.6)
	_window(2.5)
	_door()
	_oven()
	_workbench()
	_shelves()
	_sacks()
	_dust()


func _window(x: float) -> void:
	var r := room_root
	var z := -ROOM_Z - 0.02
	var frame := _c("wood").darkened(0.15)
	_box(r, Vector3(x, 1.95, z), Vector3(0.06, 1.1, 0.1), frame)
	_box(r, Vector3(x, 1.95, z), Vector3(1.1, 0.06, 0.1), frame)
	for dx in [-0.56, 0.56]:
		_box(r, Vector3(x + dx, 1.95, z), Vector3(0.1, 1.2, 0.14), frame)
	_box(r, Vector3(x, 2.52, z), Vector3(1.2, 0.1, 0.14), frame)
	var glass := _box(r, Vector3(x, 1.95, z - 0.03), Vector3(1.1, 1.1, 0.02), _c("glass"), 0.5 if float(P["window_energy"]) > 0.0 else 0.12)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gm := glass.material_override.duplicate() as StandardMaterial3D
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color.a = 0.45
	glass.material_override = gm
	_box(r, Vector3(x, 1.3, z + 0.2), Vector3(1.45, 0.07, 0.3), _c("trim"))
	# Out on the quay: two harbour lamps hanging over black water.
	if float(P["window_energy"]) <= 0.0:
		_blob(r, Vector3(x - 0.2, 2.1, z - 1.6), Vector3(0.09, 0.09, 0.09), _c("outside"), 6.0)
		_blob(r, Vector3(x + 0.35, 1.75, z - 3.0), Vector3(0.06, 0.06, 0.06), _c("outside"), 6.0)


func _door() -> void:
	# Doorway in the east wall; the door stands ajar onto the quay. Tomas keeps looking at it.
	var r := room_root
	var x := ROOM_X + 0.05
	_box(r, Vector3(x - 0.05, 1.2, 0.38), Vector3(0.26, 2.4, 0.12), _c("trim"))
	_box(r, Vector3(x - 0.05, 1.2, 2.62), Vector3(0.26, 2.4, 0.12), _c("trim"))
	_box(r, Vector3(x - 0.05, 2.42, 1.5), Vector3(0.26, 0.12, 2.36), _c("trim"))
	var hinge := Node3D.new()
	hinge.position = Vector3(x, 0, 0.45)
	hinge.rotation.y = deg_to_rad(70) # ajar, swung out onto the quay
	r.add_child(hinge)
	_box(hinge, Vector3(0, 1.17, 0.52), Vector3(0.07, 2.3, 1.04), _c("wood"))
	_box(hinge, Vector3(-0.05, 1.1, 0.9), Vector3(0.05, 0.05, 0.12), _c("trim"))
	# What is outside: night, or white for the remembered afternoon.
	var beyond := _box(r, Vector3(x + 0.6, 1.2, 1.5), Vector3(0.05, 2.4, 2.2), _c("bg").lerp(_c("outside"), 0.08), 0.4)
	beyond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_blob(r, Vector3(x + 0.5, 1.9, 2.1), Vector3(0.08, 0.08, 0.08), _c("outside"), 6.0)
	# Entry mat.
	var mat := _box(r, Vector3(3.55, 0.03, 1.55), Vector3(1.0, 0.02, 1.6), Color("#48354c").lerp(_c("floor"), 0.25))
	mat.rotation.y = 0.04


# Normalized UV regions from the painted orthographic prop sheets.
func _paint_prop(piece: MeshInstance3D, prop: String, region: Rect2) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/concept/props_%s_v1.png" % prop)
	mat.uv1_scale = Vector3(region.size.x, region.size.y, 1)
	mat.uv1_offset = Vector3(region.position.x, region.position.y, 0)
	mat.roughness = 0.92
	piece.material_override = mat


func _oven() -> void:
	var o := Node3D.new()
	o.position = Vector3(-3.25, 0, -2.45)
	o.rotation.y = deg_to_rad(28)
	room_root.add_child(o)
	var hearth := _box(o, Vector3(0, 0.74, 0), Vector3(2.1, 1.48, 1.7), _c("brick"))
	_paint_prop(hearth, "oven", Rect2(0.078, 0.57, 0.105, 0.19))
	var face := _box(o, Vector3(0, 0.74, 0.85), Vector3(2.1, 1.48, 0.02), _c("brick"))
	_paint_prop(face, "oven", Rect2(0.704, 0.214, 0.238, 0.248))
	var slab := _box(o, Vector3(0, 1.53, 0), Vector3(2.25, 0.13, 1.83), _c("trim"))
	_paint_prop(slab, "oven", Rect2(0.14, 0.292, 0.125, 0.038))
	_box(o, Vector3(0, 1.82, -0.25), Vector3(0.55, 0.48, 0.56), _c("brick"))
	_box(o, Vector3(0, 2.08, -0.25), Vector3(0.64, 0.09, 0.64), _c("trim"))
	_box(o, Vector3(0, 0.71, 0.88), Vector3(1.15, 0.74, 0.08), Color("#352221"))
	oven_glow = _box(o, Vector3(0, 0.65, 0.93), Vector3(0.96, 0.39, 0.02), _c("oven"), 0.8)
	var embers := StandardMaterial3D.new()
	embers.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	embers.albedo_color = _c("oven")
	oven_glow.material_override = embers
	for i in 4:
		_blob(o, Vector3(-0.33 + i * 0.22, 0.5, 0.956), Vector3(0.29, 0.13, 0.1), _c("brick").darkened(0.45))
	# Peel leaning on the hearth.
	var peel := Node3D.new()
	peel.position = Vector3(1.15, 0, 0.6)
	peel.rotation_degrees = Vector3(0, 0, 14)
	o.add_child(peel)
	_cyl(peel, Vector3(0, 0.95, 0), 0.025, 0.025, 1.7, _c("trim"))
	_box(peel, Vector3(0, 1.85, 0), Vector3(0.36, 0.42, 0.02), _c("trim"))
	_block_floor(-3.25, -2.45, 2.4, 2.2)


func _loaf(parent: Node3D, pos: Vector3, yaw: float, big: float = 1.0) -> void:
	var l := _blob(parent, pos, Vector3(0.34, 0.15, 0.2) * big, _c("crust"))
	l.rotation.y = yaw
	_paint_prop(l, "loaves", Rect2(0.158, 0.34, 0.135, 0.145))
	for i in 3:
		var s := _box(l, Vector3(-0.22 + i * 0.22, 0.42, 0), Vector3(0.05, 0.06, 0.7), _c("dough").lightened(0.15))
		s.rotation.y = 0.5


func _workbench() -> void:
	var r := room_root
	var b := Node3D.new()
	b.position = Vector3(0, 0, -1.55)
	r.add_child(b)
	_box(b, Vector3(0, 0.45, 0), Vector3(2.9, 0.9, 1.0), _c("wood"))
	_box(b, Vector3(0, 0.94, 0), Vector3(3.1, 0.09, 1.15), _c("trim"))
	var front := _box(b, Vector3(0, 0.45, 0.515), Vector3(2.9, 0.89, 0.04), _c("wood"))
	_paint_prop(front, "workbench", Rect2(0.69, 0.21, 0.289, 0.215))
	var top := _box(b, Vector3(0, 0.985, 0), Vector3(3.09, 0.012, 1.14), _c("trim"))
	_paint_prop(top, "workbench", Rect2(0.69, 0.568, 0.283, 0.22))
	for x in [-0.95, 0.0, 0.95]:
		_box(b, Vector3(x, 0.63, 0.54), Vector3(0.23, 0.09, 0.04), _c("wood").darkened(0.35))
		_box(b, Vector3(x, 0.66, 0.54), Vector3(0.18, 0.04, 0.04), _c("trim"))
	# Floured board, dough under Tomas's hands, the father's loaves.
	var cloth := _box(b, Vector3(-0.1, 1.0, -0.05), Vector3(1.78, 0.02, 0.58), _c("linen"))
	cloth.rotation.y = 0.05
	dough_piece = _blob(b, Vector3(0.35, 1.06, -0.1), Vector3(0.42, 0.14, 0.32), _c("dough"))
	_blob(b, Vector3(-0.7, 1.06, -0.1), Vector3(0.36, 0.13, 0.3), _c("dough"))
	for i in 3:
		_loaf(b, Vector3(-0.52 + i * 0.4, 1.07, 0.35), 0.1 * i)
	# Two loaves set apart, already paid for, tied with string.
	for i in 2:
		_loaf(b, Vector3(1.16, 1.07, -0.18 + i * 0.39), 0.08, 1.05)
		_box(b, Vector3(1.16, 1.074, -0.18 + i * 0.39), Vector3(0.016, 0.16, 0.15), _c("linen").lightened(0.1))
	_cyl(b, Vector3(-1.25, 1.05, 0.15), 0.15, 0.11, 0.13, _c("trim").darkened(0.2))
	_cyl(b, Vector3(-1.25, 1.12, 0.15), 0.12, 0.12, 0.01, _c("linen"))
	# Hanging lamp.
	_cyl(r, Vector3(0, 2.6, -1.45), 0.012, 0.012, 1.0, _c("wood").darkened(0.4))
	var shade := _cyl(r, Vector3(0, 2.12, -1.45), 0.075, 0.32, 0.2, _c("brick"))
	_paint_prop(shade, "lamp", Rect2(0.208, 0.49, 0.232, 0.11))
	_cyl(r, Vector3(0, 2.025, -1.45), 0.329, 0.329, 0.018, _c("trim"))
	_cyl(r, Vector3(0, 2.27, -1.45), 0.055, 0.09, 0.11, _c("brick"))
	_blob(r, Vector3(0, 2.02, -1.45), Vector3(0.12, 0.1, 0.12), _c("lamp"), 8.0)
	_block_floor(0, -1.55, 3.2, 1.25)
	_block_floor(-0.2, -2.3, 2.2, 0.6) # where the bakers stand


func _shelves() -> void:
	# Bread racks along the north wall, right of the windows.
	var r := room_root
	for y in [0.45, 1.05, 1.65]:
		_box(r, Vector3(3.8, y, -ROOM_Z + 0.35), Vector3(1.25, 0.05, 0.5), _c("trim"))
		for i in 4:
			_loaf(r, Vector3(3.35 + i * 0.3, y + 0.09, -ROOM_Z + 0.35), 1.57, 0.75)
	for x in [3.18, 4.42]:
		_box(r, Vector3(x, 1.0, -ROOM_Z + 0.35), Vector3(0.05, 2.0, 0.5), _c("wood").darkened(0.15))
	# Shelf of jars on the west wall.
	_box(r, Vector3(-ROOM_X + 0.25, 1.75, 0.4), Vector3(0.35, 0.05, 1.6), _c("trim"))
	for i in 4:
		_cyl(r, Vector3(-ROOM_X + 0.25, 1.9, -0.2 + i * 0.38), 0.09, 0.09, 0.25 + 0.04 * (i % 2), _c("linen").darkened(0.1 + 0.05 * i))
	_block_floor(3.8, -ROOM_Z + 0.35, 1.4, 0.7)


func _sacks() -> void:
	# Flour sacks in the south-west corner; June sits on the top one.
	var r := room_root
	for s in [Vector3(-3.7, 0.3, 1.5), Vector3(-3.6, 0.3, 2.35), Vector3(-2.95, 0.28, 2.0), Vector3(-3.6, 0.72, 1.9)]:
		var sack := _blob(r, s, Vector3(0.75, 0.6, 0.65), _c("linen").darkened(0.3))
		sack.rotation.y = s.x * 1.3
	_box(r, Vector3(-2.2, 0.22, 2.6), Vector3(0.5, 0.44, 0.5), _c("wood"))
	_cyl(r, Vector3(-2.2, 0.5, 2.6), 0.22, 0.22, 0.12, _c("linen"))
	_block_floor(-3.4, 1.95, 1.6, 1.6)
	_block_floor(-2.2, 2.6, 0.6, 0.6)


func _dust() -> void:
	# Flour in the lamplight.
	var p := GPUParticles3D.new()
	p.amount = 260
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector3(-0.4, 1.6, -1.2)
	p.visibility_aabb = AABB(Vector3(-5, -2, -4), Vector3(10, 5, 8))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(3.2, 1.1, 1.6)
	pm.gravity = Vector3(0, -0.015, 0)
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.08
	pm.direction = Vector3(0.3, 0.2, 0.1)
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_scale = 3.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.011, 0.011)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.albedo_color = Color(_c("dust"), 0.35)
	q.material = qm
	p.draw_pass_1 = q
	room_root.add_child(p)


# ---------------------------------------------------------------- the cast (stand-ins)
# Stylized placeholder figures until the islanders have meshes. Faces are left blank:
# PLAN.md puts faces in the painted portraits.

func _figure(at: Vector3, yaw: float, height: float, shirt: Color, trousers: Color, hair: Color, apron: bool, forearm: Color) -> Dictionary:
	var f := Node3D.new()
	f.position = at
	f.rotation.y = yaw
	room_root.add_child(f)
	var k := height / 1.75
	var skin := Color("#c08f74")
	for side in [-1, 1]:
		_blob(f, Vector3(side * 0.11 * k, 0.42 * k, 0), Vector3(0.16, 0.86, 0.18) * k, trousers)
		_blob(f, Vector3(side * 0.11 * k, 0.04 * k, 0.05 * k), Vector3(0.14, 0.08, 0.26) * k, Color("#2a2426"))
	_blob(f, Vector3(0, 1.12 * k, 0), Vector3(0.44, 0.68, 0.28) * k, shirt)
	if apron:
		_blob(f, Vector3(0, 0.92 * k, 0.07 * k), Vector3(0.4, 0.78, 0.18) * k, _c("linen").darkened(0.12))
	var head := Node3D.new()
	head.position = Vector3(0, 1.58 * k, 0)
	f.add_child(head)
	_blob(head, Vector3(0, 0, 0.01), Vector3(0.22, 0.27, 0.24) * k, skin)
	_blob(head, Vector3(0, 0.07 * k, -0.03 * k), Vector3(0.235, 0.2, 0.25) * k, hair)
	var arms: Array[Node3D] = []
	for side in [-1, 1]:
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.24 * k, 1.36 * k, 0)
		f.add_child(arm)
		_blob(arm, Vector3(0, -0.17 * k, 0), Vector3(0.12, 0.38, 0.13) * k, shirt.darkened(0.08))
		_blob(arm, Vector3(0, -0.42 * k, 0.01), Vector3(0.1, 0.3, 0.11) * k, forearm)
		arms.append(arm)
	return {"root": f, "head": head, "arms": arms}


## Use the imported Mixamo loops when available.

const TOMAS_SCENE := "res://assets/characters/tomas/tomas_mixamo_v1.glb"
const FATHER_SCENE := "res://assets/characters/father/father_mixamo_v1.glb"

func _model(path: String, at: Vector3, yaw: float, clip: String, speed: float) -> Node3D:
	var m := (load(path) as PackedScene).instantiate() as Node3D
	m.position = at
	m.rotation.y = yaw
	room_root.add_child(m)
	var ap := m.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation(clip):
		ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		ap.play(clip, -1, speed)
	return m


func _build_cast() -> void:
	if ResourceLoader.exists(TOMAS_SCENE):
		var baker := _model(TOMAS_SCENE, Vector3(0.35, 0, -2.3), 0.0, "idle", 1.0)
		var skeleton := baker.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		knead = preload("res://scripts/bakery/knead.gd").new()
		knead.dough = dough_piece
		skeleton.add_child(knead)
	else:
		var tomas := _figure(Vector3(0.35, 0, -2.3), 0.0, 1.8, Color("#8f7a64"), Color("#4a4648"), Color("#4b3a30"), true, Color("#c08f74"))
		tomas_arms.assign(tomas["arms"])
	if ResourceLoader.exists(FATHER_SCENE):
		var fm := _model(FATHER_SCENE, Vector3(-0.75, 0, -2.3), 0.25, "idle", 0.8)
		fm.rotation.x = 0.04 # a little stooped
	else:
		var father := _figure(Vector3(-0.75, 0, -2.3), 0.25, 1.66, Color("#8a7a68"), Color("#3d3a3c"), Color("#d8d4cc"), true, Color("#ece4d6"))
		father_arms.assign(father["arms"])
		father_head = father["head"]
		(father["root"] as Node3D).rotation.x = 0.06 # a little stooped
	# June, fifteen, on the flour sacks, watching her father.
	const JUNE_SCENE := "res://assets/characters/june/june_rigged_v1.glb"
	if ResourceLoader.exists(JUNE_SCENE):
		_model(JUNE_SCENE, Vector3(-3.52, 0.29, 1.86), deg_to_rad(145), "sit", 1.0)
	else:
		var june := Node3D.new()
		june.position = Vector3(-3.45, 0.98, 1.95)
		june.rotation.y = deg_to_rad(150)
		room_root.add_child(june)
		var jacket := Color("#7d4f52")
		_blob(june, Vector3(0, 0.3, 0), Vector3(0.36, 0.55, 0.25), jacket)
		var jh := Node3D.new()
		jh.position = Vector3(0, 0.72, 0.02)
		june.add_child(jh)
		_blob(jh, Vector3(0, 0, 0), Vector3(0.2, 0.24, 0.21), Color("#c08f74"))
		_blob(jh, Vector3(0, 0.05, -0.04), Vector3(0.22, 0.2, 0.23), Color("#2e2222"))
		_blob(jh, Vector3(0, -0.08, -0.13), Vector3(0.1, 0.25, 0.08), Color("#2e2222"))
		for side in [-1, 1]:
			_blob(june, Vector3(side * 0.09, 0.04, 0.17), Vector3(0.14, 0.13, 0.36), Color("#3b3c4a"))
			var knee := Node3D.new()
			knee.position = Vector3(side * 0.09, 0.04, 0.34)
			june.add_child(knee)
			_blob(knee, Vector3(0, -0.18, 0), Vector3(0.12, 0.38, 0.13), Color("#3b3c4a"))
			_blob(knee, Vector3(0, -0.38, 0.05), Vector3(0.11, 0.07, 0.2), Color("#2a2426"))
			june_shins.append(knee)
			var arm := _blob(june, Vector3(side * 0.2, 0.25, 0.08), Vector3(0.1, 0.4, 0.12), jacket.darkened(0.1))
			arm.rotation.x = -0.5

	prompt = Label3D.new()
	prompt.text = "[ E ]  Talk to Tomas"
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.no_depth_test = true
	prompt.pixel_size = 0.005
	prompt.font_size = 36
	prompt.outline_size = 12
	prompt.modulate = Color("#ffce97")
	prompt.outline_modulate = Color("#101d26")
	prompt.position = Vector3(0.35, 2.55, -1.1)
	prompt.visible = false
	room_root.add_child(prompt)


# ---------------------------------------------------------------- play

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null


func _unhandled_input(event: InputEvent) -> void:
	if story_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1: _apply_look("a")
			KEY_2: _apply_look("b")
			KEY_3: _apply_look("c")
			KEY_F: dream_rect.visible = not dream_rect.visible
			KEY_E:
				if _near_tomas():
					talking = 3.0


func _near_tomas() -> bool:
	return Vector2(isa.global_position.x, isa.global_position.z).distance_to(TALK_SPOT) < 1.1


func _input_dir() -> Vector3:
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1
	return Vector3(v.x, 0, v.y).normalized()


# Demo: pause at the door, walk in past the sacks, come to the front of the bench, talk.
const DEMO_PATH := [Vector3(3.55, 0, 1.75), Vector3(1.7, 0, 0.75), Vector3(0.3, 0, -0.42)]
const DEMO_START := 2.4
var demo_leg := 1

func _demo_dir() -> Vector3:
	if (not approaching and clock < DEMO_START) or demo_leg >= DEMO_PATH.size():
		return Vector3.ZERO
	var target: Vector3 = DEMO_PATH[demo_leg]
	var to := target - isa.global_position
	to.y = 0
	if to.length() < 0.06:
		demo_leg += 1
		if demo_leg >= DEMO_PATH.size():
			talking = 4.0
			isa.rotation.y = PI # face Tomas across the bench
		return _demo_dir()
	return to.normalized()


func _blocked(p: Vector3) -> bool:
	if absf(p.x) > ROOM_X - 0.3 or p.z < -ROOM_Z + 0.3 or p.z > ROOM_Z - 0.3:
		return true
	for b in blockers:
		if b.grow(0.25).has_point(Vector2(p.x, p.z)):
			return true
	return false


var destination: Vector3 = DEMO_PATH[-1]


func approach_target() -> void:
	# Rejoin the clear route from the doorway even after exploring the room.
	isa.global_position = DEMO_PATH[0]
	demo_leg = 1
	approaching = true


func start_conversation() -> void:
	if in_dialogue or not _near_tomas():
		return
	in_dialogue = true
	approaching = false
	isa.rotation.y = PI
	talking = 3.0
	caption.hide()
	prompt.hide()
	conversation_requested.emit()


func _physics_process(delta: float) -> void:
	clock += delta
	_animate_cast()
	if is_instance_valid(knead):
		knead.phase += delta * (0.7 if talking > 0 or in_dialogue else 3.6)
	if isa == null:
		return
	if not story_mode and Input.is_physical_key_pressed(KEY_T) and talking <= 0.0:
		talking = 3.0
	var dir := Vector3.ZERO
	if not in_dialogue:
		dir = _demo_dir() if demo or approaching else _input_dir()
	if approaching and demo_leg >= DEMO_PATH.size():
		start_conversation()
	var speed := WALK_SPEED * (0.6 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	if dir.length() > 0.01:
		talking = 0.0
		var step := dir * speed * delta
		var p := isa.global_position
		if not _blocked(p + step):
			isa.global_position = p + step
		elif not _blocked(p + Vector3(step.x, 0, 0)):
			isa.global_position = p + Vector3(step.x, 0, 0)
		elif not _blocked(p + Vector3(0, 0, step.z)):
			isa.global_position = p + Vector3(0, 0, step.z)
		var target := atan2(dir.x, dir.z)
		isa.rotation.y = lerp_angle(isa.rotation.y, target, clamp(TURN_RATE * delta, 0.0, 1.0))
		_play("walk", speed / WALK_SPEED)
	elif talking > 0.0:
		talking -= delta
		_play("talk", 1.0)
	else:
		_play("idle", 1.0)
	prompt.visible = not in_dialogue and _near_tomas() and talking <= 0.0 and not demo
	# Follow camera (from greybox_isa.gd). In the demo it holds a wide establishing view first.
	if not ((demo or story_mode) and clock < DEMO_START and dir.is_zero_approx() and not in_dialogue):
		var want := isa.global_position + CAM_OFFSET
		cam.global_position = cam.global_position.lerp(want, clamp(1.6 * delta, 0.0, 1.0))
		var look := isa.global_position + Vector3(0, CAM_LOOK_HEIGHT, 0)
		var cur := cam.global_position + -cam.global_basis.z * 5.0
		cam.look_at(cur.lerp(look, clamp(2.5 * delta, 0.0, 1.0)))
	_capture()
	if quit_after > 0.0 and clock >= quit_after:
		get_tree().quit()


func _animate_cast() -> void:
	# Tomas kneads; his hands slow while Isa talks. The father shapes loaves and nods at his own joke.
	var listening := talking > 0.0
	for i in tomas_arms.size():
		var a := tomas_arms[i]
		var want := -0.55 + sin(clock * 2.6 + i * 1.7) * 0.22
		a.rotation.x = move_toward(a.rotation.x, -0.3 if listening else want, 0.03)
	for i in father_arms.size():
		father_arms[i].rotation.x = -0.75 + sin(clock * 1.9 + i * 2.2) * 0.15
	if father_head:
		father_head.rotation.x = sin(clock * 0.9) * 0.08
	for i in june_shins.size():
		june_shins[i].rotation.x = sin(clock * 2.2 + i * PI) * 0.35
	if oven_light:
		var f := sin(clock * 7.3) * 0.06 + sin(clock * 3.1) * 0.08 + sin(clock * 13.7) * 0.03
		oven_light.light_energy = float(P["oven_energy"]) * (1.0 + f)


func _capture() -> void:
	if stills_dir == "":
		return
	var times := [1.6, 3.9, 8.2]
	if shots_taken >= times.size() or clock < times[shots_taken]:
		return
	shots_taken += 1
	var dir := stills_dir if stills_dir.is_absolute_path() else ProjectSettings.globalize_path(stills_dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var tag := "dream" if dream_rect.visible else "waking"
	var path := dir.path_join("bakery_%s_%s_%d.png" % [look_key, tag, shots_taken])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)


func _play(clip: String, rate: float) -> void:
	if anim == null:
		return
	if anim.current_animation != clip:
		anim.play(clip, 0.25)
	anim.speed_scale = rate
