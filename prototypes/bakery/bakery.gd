extends "res://walking_scene.gd"

const Dialogue = preload("res://dialogue.gd")
const MARK := Vector3(0.0, 0.025, -0.52)
const TALK_AREA := Rect2(-1.58, -1.12, 3.16, 1.72)
const RESTING_ARM_ANGLE := -1.50
const LISTENING_YAW_LIMIT := PI / 6.0
var tomas: Node3D
var tomas_head: Node3D
var listening_yaw := 0.0
var dialogue: CanvasLayer
var prompt: Label3D
var marker: MeshInstance3D
var clock := 0.0
var arriving := false


func _ready() -> void:
	bind_controls()
	build_room()
	build_cast()
	dialogue = Dialogue.new()
	add_child(dialogue)
	refresh_prompt()


func _physics_process(delta: float) -> void:
	clock += delta
	for index in tomas_arms.size():
		var arm := tomas_arms[index]
		if dialogue.active:
			arm.rotation.x = move_toward(arm.rotation.x, RESTING_ARM_ANGLE, delta * 1.8)
		else:
			arm.rotation.x = -0.91 + sin(clock * 2.8 + index * 1.5) * 0.10
	if dialogue.active:
		tomas_head.rotation.y = rotate_toward(tomas_head.rotation.y, listening_yaw, delta * 2.8)
		return
	if arriving:
		return
	move_isa(delta)
	refresh_prompt()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("talk") and not arriving and not dialogue.active and can_talk():
		isa.velocity = Vector3.ZERO
		var toward_isa := isa.position - tomas.position
		isa_model.rotation.y = atan2(-toward_isa.x, -toward_isa.z)
		listening_yaw = clampf(atan2(toward_isa.x, toward_isa.z), -LISTENING_YAW_LIMIT, LISTENING_YAW_LIMIT)
		for leg in isa_legs:
			leg.rotation.x = 0.0
		dialogue.begin()
		refresh_prompt()
		get_viewport().set_input_as_handled()


func can_talk() -> bool:
	return TALK_AREA.has_point(Vector2(isa.position.x, isa.position.z))


func refresh_prompt() -> void:
	prompt.visible = not dialogue.active and can_talk()
	marker.visible = not dialogue.active
	marker.material_override = material(AMBER if prompt.visible else Color("#b78b5e"), true)


func build_room() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#101c22")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#94b8b7")
	environment.ambient_light_energy = 0.53
	world.environment = environment
	add_child(world)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.05
	add_child(camera)
	camera.position = Vector3(7.2, 9.5, 12.6)
	camera.look_at(Vector3(0, 0.65, -0.55))
	var wash := DirectionalLight3D.new()
	wash.rotation_degrees = Vector3(-55, -38, 0)
	wash.light_color = Color("#d2ddda")
	wash.light_energy = 0.81
	wash.shadow_enabled = true
	add_child(wash)

	block(self, Vector3(0, -0.24, 0), Vector3(10.9, 0.41, 8.15), DEEP)
	for row in 13:
		var z := -3.72 + row * 0.62
		var seam := 0.45 + sin(row * 2.3) * 1.42
		var tone := Color("#576662").lerp(Color("#858478"), float((row * 7) % 11) / 13.0)
		block(self, Vector3((seam - 5.34) / 2, -0.071, z), Vector3(seam + 5.31, 0.13, 0.596), tone)
		block(self, Vector3((seam + 5.34) / 2, -0.071, z), Vector3(5.31 - seam, 0.13, 0.596), tone.darkened(0.07))
	# The two open faces are cut away above the skirting for the fixed camera.
	block(self, Vector3(0, 1.43, -3.98), Vector3(10.9, 2.86, 0.20), TEAL, true)
	block(self, Vector3(-5.35, 1.43, 0), Vector3(0.20, 2.86, 8.0), TEAL.darkened(0.10), true)
	block(self, Vector3(0, 0.08, 3.94), Vector3(10.85, 0.16, 0.16), DEEP, true)
	block(self, Vector3(5.34, 0.08, 0), Vector3(0.16, 0.16, 8.0), DEEP, true)
	for y in [0.16, 0.93, 2.78]:
		block(self, Vector3(0, y, -3.84), Vector3(10.8, 0.10, 0.15), DEEP)
		block(self, Vector3(-5.21, y, 0), Vector3(0.15, 0.10, 7.93), DEEP)
	for x in [-5.19, -2.35, 0.91, 4.95]:
		block(self, Vector3(x, 1.45, -3.82), Vector3(0.16, 2.9, 0.22), DEEP)
	window(-1.25)
	window(2.28)
	oven()
	workbench()
	pantry()
	var entry_mat := block(self, Vector3(2.45, 0.006, 2.54), Vector3(2.0, 0.02, 1.11), PLUM)
	entry_mat.rotation.y = -0.085
	for x in [-0.89, 0.89]:
		block(entry_mat, Vector3(x, 0.012, 0), Vector3(0.045, 0.012, 1.10), EDGE)


func window(x: float) -> void:
	block(self, Vector3(x, 1.91, -3.804), Vector3(1.27, 1.13, 0.10), DEEP)
	for dx in [-0.28, 0.28]:
		for dy in [-0.23, 0.23]:
			block(self, Vector3(x + dx, 1.91 + dy, -3.738), Vector3(0.51, 0.42, 0.03), Color("#5b7e80"), false, true)
	block(self, Vector3(x, 1.32, -3.68), Vector3(1.42, 0.085, 0.30), EDGE)


func oven() -> void:
	block(self, Vector3(-3.67, 0.91, -2.95), Vector3(2.45, 1.82, 1.64), Color("#53505a"), true)
	block(self, Vector3(-3.67, 1.80, -2.97), Vector3(2.56, 0.17, 1.70), Color("#77716e"))
	block(self, Vector3(-3.67, 2.28, -3.20), Vector3(1.22, 0.91, 0.88), Color("#53505a"))
	block(self, Vector3(-3.67, 0.91, -2.10), Vector3(1.45, 1.04, 0.12), DEEP)
	block(self, Vector3(-3.67, 0.86, -2.031), Vector3(1.11, 0.48, 0.03), Color("#291e26"))
	block(self, Vector3(-3.67, 0.72, -2.008), Vector3(0.94, 0.095, 0.025), Color("#cd7147"), false, true)
	block(self, Vector3(-3.67, 1.22, -1.99), Vector3(0.38, 0.064, 0.07), EDGE)
	for x in [-4.51, -2.83]:
		for y in [0.35, 0.67, 0.99, 1.31]:
			block(self, Vector3(x, y, -2.115), Vector3(0.33, 0.026, 0.025), DEEP)
	lamp(Vector3(-3.66, 0.91, -1.86), Color("#e88a57"), 1.20, 3.0)


func workbench() -> void:
	block(self, Vector3(0, 0.48, -1.69), Vector3(2.78, 0.96, 0.98), WOOD, true)
	block(self, Vector3(0, 0.12, -1.19), Vector3(2.70, 0.13, 0.05), DEEP)
	for x in [-0.89, 0.0, 0.89]:
		block(self, Vector3(x, 0.48, -1.185), Vector3(0.81, 0.52, 0.05), WOOD.darkened(0.14))
		block(self, Vector3(x, 0.64, -1.146), Vector3(0.20, 0.039, 0.061), EDGE)
	block(self, Vector3(0, 0.99, -1.69), Vector3(2.99, 0.13, 1.13), EDGE)
	block(self, Vector3(0, 1.004, -1.114), Vector3(1.14, 0.035, 0.018), AMBER, false, true)
	var cloth := block(self, Vector3(0.14, 1.06, -1.68), Vector3(1.54, 0.025, 0.73), LINEN.darkened(0.16))
	cloth.rotation.y = 0.08
	oval(self, Vector3(-0.34, 1.14, -1.68), Vector3(0.52, 0.24, 0.42), Color("#c3a079"))
	oval(self, Vector3(0.38, 1.15, -1.73), Vector3(0.66, 0.27, 0.50), Color("#c9a782"))
	for x in [-0.04, 0.11]:
		block(self, Vector3(x + 0.4, 1.276, -1.73), Vector3(0.031, 0.008, 0.16), LINEN)
	pot(Vector3(-1.05, 1.06, -1.59), DEEP, 0.16, 0.13)
	block(self, Vector3(0, 2.81, -1.73), Vector3(0.035, 1.01, 0.035), DEEP)
	cylinder(self, Vector3(0, 2.37, -1.73), 0.13, 0.27, 0.18, Color("#674435"))
	cylinder(self, Vector3(0, 2.27, -1.73), 0.17, 0.17, 0.044, AMBER, true)
	lamp(Vector3(0, 2.20, -1.66), Color("#ffc389"), 0.98, 5.5)


func pantry() -> void:
	block(self, Vector3(3.88, 0.42, -2.99), Vector3(1.92, 0.84, 1.31), WOOD, true)
	block(self, Vector3(3.88, 0.86, -2.99), Vector3(2.04, 0.09, 1.39), EDGE)
	for x in [3.24, 3.73, 4.36]:
		pot(Vector3(x, 0.91, -2.94), TEAL.lightened(0.14), 0.18, 0.30)
		block(self, Vector3(x, 1.23, -2.94), Vector3(0.34, 0.057, 0.34), EDGE)
	for y in [1.43, 2.07]:
		block(self, Vector3(3.86, y, -3.56), Vector3(2.27, 0.093, 0.53), EDGE)
		for column in 4:
			pot(Vector3(3.09 + column * 0.51, y + 0.045, -3.52), LINEN if column == 2 else WOOD, 0.13, 0.18 + 0.027 * column)
	for z in [-0.51, 0.38]:
		block(self, Vector3(-4.72, 0.38, z), Vector3(0.82, 0.76, 0.79), WOOD, true)
		for y in [0.16, 0.37, 0.58]:
			block(self, Vector3(-4.30, y, z), Vector3(0.025, 0.036, 0.76), EDGE)
		oval(self, Vector3(-4.74, 0.91, z), Vector3(0.53, 0.61, 0.57), LINEN.darkened(0.20))
	block(self, Vector3(-2.68, 0.20, 1.09), Vector3(0.45, 0.40, 0.50), WOOD, true)
	cylinder(self, Vector3(-2.68, 0.43, 1.09), 0.32, 0.32, 0.09, EDGE)


func build_cast() -> void:
	build_isa(Vector3(2.6, 0, 2.5))

	tomas = Node3D.new()
	add_child(tomas)
	tomas.position = Vector3(0, 0, -2.53)
	tomas_head = make_person(tomas, true)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.248
	ring.outer_radius = 0.279
	marker = MeshInstance3D.new()
	marker.mesh = ring
	add_child(marker)
	marker.position = MARK
	marker.scale.x = 1.4
	prompt = Label3D.new()
	prompt.text = "[ E ]  Talk to Tomas"
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.no_depth_test = true
	prompt.pixel_size = 0.0051
	prompt.font_size = 38
	prompt.outline_size = 12
	prompt.modulate = Color("#ffce97")
	prompt.outline_modulate = DEEP
	add_child(prompt)
	prompt.position = Vector3(0, 2.78, 0)


func pot(at: Vector3, tint: Color, radius: float, height: float) -> void:
	cylinder(self, at + Vector3.UP * height / 2, radius, radius * 0.72, height, tint)
	cylinder(self, at + Vector3.UP * height, radius * 1.05, radius * 1.05, 0.042, tint.lightened(0.12))
	cylinder(self, at + Vector3.UP * (height + 0.022), radius * 0.77, radius * 0.77, 0.006, DEEP)
