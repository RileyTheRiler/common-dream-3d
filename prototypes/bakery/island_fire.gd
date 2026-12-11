extends "res://walking_scene.gd"

const BAKERY := preload("res://bakery.tscn")
const LINNET := preload("res://linnet_deck.tscn")
const UI := preload("res://dialogue.gd")
const FIRE := Vector3(-0.85, 0, -0.95)
const SEAT := Vector3(0.23, 0, 0.93)
const FIRE_BENCH := SEAT + Vector3(-0.43, 0.24, -0.55)
const SHORE_RADIUS := Vector2(6.65, 4.55)
const INK := Color("#101d26")
const BOARDING := Vector3(4.70, 0, 2.45)
const LANDING_SPAWN := Vector3(4.32, 0, 2.45)
const DISTANT_BOARDING_TINT := Color("#a77d55")

var returning_from_linnet := false
var firelight: OmniLight3D
var flames: Array[MeshInstance3D]
var embers: Array[MeshInstance3D]
var prompt: Label3D
var boarding_prompt: Label3D
var boarding_cue: MeshInstance3D
var instructions: PanelContainer
var elapsed := 0.0
var dreaming := false


func _ready() -> void:
	bind_controls()
	build_island()
	build_fire()
	build_landing()
	build_isa(LANDING_SPAWN if returning_from_linnet else Vector3(3.30, 0, 2.95))
	build_interface()
	update_prompts()


func _physics_process(delta: float) -> void:
	elapsed += delta
	firelight.light_energy = 4.1 + sin(elapsed * 7.0) * 0.30 + sin(elapsed * 13.0) * 0.14
	for index in flames.size():
		flames[index].scale.y = 1.0 + sin(elapsed * 9.0 + index * 2.3) * 0.18
		flames[index].rotation.z = sin(elapsed * 5.0 + index) * 0.15
	for index in embers.size():
		var rise := fposmod(elapsed * 0.61 + float(index) / embers.size(), 1.0)
		embers[index].position = FIRE + Vector3(
			sin(index * 2.6 + elapsed) * rise * 0.55,
			0.55 + rise * 1.55,
			cos(index * 2.6 + elapsed) * rise * 0.40
		)
		embers[index].scale = Vector3.ONE * sin(rise * PI)
	if dreaming:
		return
	move_isa(delta, keep_isa_on_shore)
	update_prompts()


func keep_isa_on_shore() -> void:
	var shore := Vector2(isa.position.x / SHORE_RADIUS.x, isa.position.z / SHORE_RADIUS.y)
	if shore.length_squared() > 0.91:
		shore = shore.normalized() * sqrt(0.91)
		isa.position = Vector3(shore.x * SHORE_RADIUS.x, 0, shore.y * SHORE_RADIUS.y)


func update_prompts() -> void:
	prompt.visible = near_seat()
	boarding_prompt.visible = near_landing()
	boarding_cue.material_override = material(AMBER if boarding_prompt.visible else DISTANT_BOARDING_TINT, true)


func near_seat() -> bool:
	return isa.position.distance_to(SEAT) < 1.08


func near_landing() -> bool:
	return isa.position.distance_to(BOARDING) < 1.0


func _unhandled_input(event: InputEvent) -> void:
	if dreaming or not event.is_action_pressed("talk"):
		return
	if near_seat():
		get_viewport().set_input_as_handled()
		enter_dream()
	elif near_landing():
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_packed(LINNET)


func enter_dream() -> void:
	dreaming = true
	prompt.hide()
	instructions.hide()
	isa.velocity = Vector3.ZERO
	# The pose moves the model only. The bench and walking collider stay in place.
	var toward := FIRE - FIRE_BENCH
	var yaw := isa_model.rotation.y
	var seated_yaw := yaw + angle_difference(yaw, atan2(toward.x, toward.z))
	var settle := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	settle.tween_property(isa_model, "global_position", FIRE_BENCH + Vector3(0, -0.40, 0.04), 0.36)
	settle.tween_property(isa_model, "rotation:y", seated_yaw, 0.36)
	for leg in isa_legs:
		settle.tween_property(leg, "rotation:x", deg_to_rad(-35.0), 0.36)
	settle.chain().tween_interval(0.20)
	await settle.finished

	# The curtain belongs to the tree so it can cover both sides of the cut.
	var tree := get_tree()
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	tree.root.add_child(overlay)
	var curtain := ColorRect.new()
	overlay.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color = Color(INK.r, INK.g, INK.b, 0)
	var close := overlay.create_tween().set_trans(Tween.TRANS_SINE)
	close.tween_property(curtain, "color:a", 1.0, 0.55)
	await close.finished
	var bakery := BAKERY.instantiate()
	bakery.arriving = true
	var open := overlay.create_tween().set_trans(Tween.TRANS_SINE)
	open.tween_callback(tree.change_scene_to_node.bind(bakery))
	open.tween_interval(0.13)
	open.tween_property(curtain, "color:a", 0.0, 0.55)
	open.tween_callback(func(): bakery.arriving = false)
	open.tween_callback(overlay.queue_free)


func build_island() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = INK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#9cbcc7")
	environment.ambient_light_energy = 0.51
	world.environment = environment
	add_child(world)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 12.4
	add_child(camera)
	camera.position = Vector3(7.2, 9.5, 12.6)
	camera.look_at(Vector3(0, 0, -0.35))
	var dusk := DirectionalLight3D.new()
	dusk.rotation_degrees = Vector3(-42, -124, 0)
	dusk.light_color = Color("#93b4ca")
	dusk.light_energy = 0.67
	dusk.shadow_enabled = true
	add_child(dusk)

	block(self, Vector3(0, -0.64, 0), Vector3(75, 0.1, 75), DEEP)
	land_shelf(Vector3(0, -0.29, 0), Vector2(7.04, 4.85), 0.55, Color("#636564"))
	land_shelf(Vector3(0, -0.115, 0), SHORE_RADIUS, 0.23, Color("#4b5b51"))
	var clearing := CylinderMesh.new()
	clearing.top_radius = 1.0
	clearing.bottom_radius = 1.0
	clearing.height = 0.018
	clearing.radial_segments = 20
	mesh_at(self, Vector3(0.15, 0.001, 0.16), clearing, Color("#6e6251")).scale = Vector3(3.30, 1, 2.32)

	var random := RandomNumberGenerator.new()
	random.seed = 11
	for index in 58:
		var at := Vector3(random.randf_range(-14, 14), -0.583, random.randf_range(-10, 10))
		if Vector2(at.x / 7.25, at.z / 5.1).length_squared() > 1.0:
			var tint := DEEP.lerp(Color("#415b65"), random.randf_range(0.23, 0.64))
			block(self, at, Vector3(random.randf_range(0.45, 2.4), 0.008, 0.026), tint)

	for at in [
		Vector3(-5.10, 0, -1.50), Vector3(-4.75, 0, -2.90), Vector3(-3.58, 0, -3.30),
		Vector3(-2.52, 0, -3.72), Vector3(-1.32, 0, -3.46), Vector3(0, 0, -4.02),
		Vector3(1.10, 0, -3.75), Vector3(2.18, 0, -3.63), Vector3(3.46, 0, -2.95),
		Vector3(4.72, 0, -2.13)
	]:
		var height := random.randf_range(2.0, 3.55)
		cylinder(self, at + Vector3.UP * height * 0.45, 0.09, 0.18, height * 0.9, Color("#413e40"))
		var trunk := StaticBody3D.new()
		add_child(trunk)
		var shape := CylinderShape3D.new()
		shape.radius = 0.19
		shape.height = 1.6
		collider(trunk, at + Vector3.UP * 0.8, shape)
		for tier in 3:
			var radius := height * (0.30 - tier * 0.057)
			var green := TEAL.lerp(Color("#22383d"), random.randf_range(0.14, 0.55))
			var center: Vector3 = at + Vector3.UP * height * (0.49 + tier * 0.19)
			var foliage := cylinder(self, center, 0.08, radius, height * 0.48, green)
			# Keep Isa outside the foliage without changing the canopy silhouette.
			collider(trunk, center, foliage.mesh.create_convex_shape())

	for index in 24:
		var angle := TAU * index / 24.0
		var rock := Vector3(cos(angle) * 6.45, -0.10, sin(angle) * 4.35)
		var size := Vector3(random.randf_range(0.42, 1.0), random.randf_range(0.24, 0.49), 0.47)
		if absf(rock.z - BOARDING.z) < 0.65 and rock.x > BOARDING.x:
			continue
		oval(self, rock, size, Color("#55515b"))


func land_shelf(at: Vector3, radii: Vector2, depth: float, tint: Color) -> void:
	var shelf := CylinderMesh.new()
	shelf.top_radius = 1.0
	shelf.bottom_radius = 0.93
	shelf.height = depth
	shelf.radial_segments = 30
	mesh_at(self, at, shelf, tint).scale = Vector3(radii.x, 1, radii.y)


func build_landing() -> void:
	# Weathered boards lead to a mooring post at the water's edge.
	for index in 8:
		block(self, BOARDING + Vector3(0.16 + index * 0.19, -0.025, 0),
			Vector3(0.181, 0.10, 0.84), WOOD.lerp(EDGE, 0.16 + (index % 3) * 0.12))
	for side in [-1.0, 1.0]:
		block(self, BOARDING + Vector3(1.12, -0.29, side * 0.33),
			Vector3(0.14, 0.67, 0.14), WOOD.darkened(0.20))
	var post := BOARDING + Vector3(0.40, 0.25, -0.42)
	block(self, post, Vector3(0.17, 0.50, 0.17), PLUM)
	block(self, post + Vector3(0, 0.16, 0.09), Vector3(0.19, 0.06, 0.05), LINEN.darkened(0.38))
	boarding_cue = block(self, post + Vector3(0, 0.22, 0.086),
		Vector3(0.15, 0.024, 0.014), DISTANT_BOARDING_TINT, false, true)


func build_fire() -> void:
	var hearth := StaticBody3D.new()
	add_child(hearth)
	var shape := CylinderShape3D.new()
	shape.radius = 0.60
	shape.height = 0.8
	collider(hearth, FIRE + Vector3.UP * 0.4, shape)
	cylinder(self, FIRE + Vector3.UP * 0.04, 0.58, 0.58, 0.08, Color("#332b2c"))
	for index in 9:
		var angle := index * TAU / 9.0
		var stone := FIRE + Vector3(cos(angle) * 0.58, 0.092, sin(angle) * 0.58)
		oval(self, stone, Vector3(0.33, 0.23 + 0.05 * sin(index * 2.3), 0.29), Color("#82736b"))
	for angle in [-0.6, 0.82]:
		var log := block(self, FIRE + Vector3.UP * 0.14, Vector3(0.78, 0.16, 0.15), Color("#584036"))
		log.rotation.y = angle

	for index in 5:
		var angle := index * TAU / 5.0
		var tongue := SphereMesh.new()
		tongue.radial_segments = 8
		tongue.rings = 5
		tongue.radius = 0.13
		tongue.height = 0.46 + 0.12 * sin(index * 2.4)
		var at := FIRE + Vector3(cos(angle) * 0.13, 0.43 + 0.03 * index, sin(angle) * 0.13)
		var tint := Color("#ffd298") if index % 2 == 0 else Color("#e58b45")
		flames.append(mesh_at(self, at, tongue, tint, true))
	var spark := SphereMesh.new()
	spark.radius = 0.022
	spark.height = 0.044
	spark.radial_segments = 6
	spark.rings = 3
	for index in 7:
		embers.append(mesh_at(self, FIRE, spark, AMBER, true))

	firelight = OmniLight3D.new()
	firelight.light_color = Color("#ffc184")
	firelight.omni_range = 5.3
	firelight.omni_attenuation = 1.55
	firelight.shadow_enabled = false
	add_child(firelight)
	firelight.position = FIRE + Vector3.UP * 0.74

	var bench := FIRE_BENCH
	block(self, bench, Vector3(1.24, 0.22, 0.42), WOOD, true)
	for offset in [-0.42, 0.42]:
		block(self, bench + Vector3(offset, -0.153, 0), Vector3(0.18, 0.20, 0.32), DEEP)
	block(self, bench + Vector3(0, 0.031, 0.215), Vector3(0.68, 0.024, 0.015), AMBER, false, true)
	var other_bench := block(self, Vector3(-2.55, 0.19, -0.57), Vector3(0.45, 0.37, 1.38), WOOD, true)
	block(other_bench, Vector3(0.04, 0.21, 0.19), Vector3(0.46, 0.05, 0.55), PLUM)


func build_interface() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var ui := UI.new()
	instructions = PanelContainer.new()
	canvas.add_child(instructions)
	instructions.position = Vector2(32, 30)
	instructions.add_theme_stylebox_override("panel", ui.box_style(INK, Color("#516760"), 16, 10))
	var copy := VBoxContainer.new()
	instructions.add_child(copy)
	copy.add_child(ui.make_label("NIGHT ELEVEN  /  ISLAND FIRE", 19, AMBER))
	copy.add_child(ui.make_label("WASD / arrows  ·  Fire seat or shoreline landing", 16, LINEN))
	ui.free()

	prompt = interaction_prompt("[ E ]  Sit by the fire", SEAT + Vector3.UP * 2.75)
	boarding_prompt = interaction_prompt("[ E ]  Board the Linnet", BOARDING + Vector3.UP * 2.1)
