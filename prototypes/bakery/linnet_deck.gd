extends "res://walking_scene.gd"

const UI := preload("res://dialogue.gd")
const REFLECTION := preload("res://linnet_reflection.gdshader")
const CONTACT_SHADOW := preload("res://linnet_contact_shadow.gdshader")
const ISLAND_PATH := "res://island_fire.tscn"
const SPAWN := Vector3(-3.6, 0, 0.12)
const BOW_FITTING := Vector3(4.50, 0, 0)
const LOOK_TURN_SPEED := 8.0
const WATER_HEIGHT := -0.87
const HULL_DEPTH := 1.03
const HULL_TAPER := Vector3(0.93, 1.0, 0.69)
const HEMP := Color("#ab937d")
# Each station stores the distance along the keel and the half-beam.
const STATIONS := [
	Vector2(-5.6, 0.82), Vector2(-4.95, 1.42), Vector2(-3.65, 1.75),
	Vector2(-1.75, 1.92), Vector2(0.55, 1.87), Vector2(2.55, 1.59),
	Vector2(4.15, 1.09), Vector2(5.24, 0.49), Vector2(5.8, 0.06)
]

var disembark_prompt: Label3D
var stern_cue: MeshInstance3D
var bow_prompt: Label3D
var bow_cue: MeshInstance3D
var bow_observation: PanelContainer


func _ready() -> void:
	bind_controls()
	build_view()
	build_harbor()
	build_hull()
	build_fittings()
	build_deck_details()
	build_isa(SPAWN)
	build_interface()
	update_prompts()


func _physics_process(delta: float) -> void:
	move_isa(delta)
	update_prompts()
	if bow_observation.visible and isa.velocity.is_zero_approx():
		isa_model.rotation.y = rotate_toward(isa_model.rotation.y, PI / 2.0, LOOK_TURN_SPEED * delta)


func update_prompts() -> void:
	disembark_prompt.visible = near_stern()
	stern_cue.visible = disembark_prompt.visible
	bow_cue.visible = near_bow()
	if not bow_cue.visible:
		bow_observation.hide()
	bow_prompt.visible = bow_cue.visible and not bow_observation.visible


func near_stern() -> bool:
	return isa.position.distance_to(SPAWN) < 0.95


func near_bow() -> bool:
	return isa.position.distance_to(BOW_FITTING) < 1.15


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("talk"):
		return
	if near_bow() and not bow_observation.visible:
		get_viewport().set_input_as_handled()
		show_bow_observation()
		return
	if not near_stern():
		return
	get_viewport().set_input_as_handled()
	# Load at runtime because the island already preloads the Linnet.
	var island := (load(ISLAND_PATH) as PackedScene).instantiate()
	island.returning_from_linnet = true
	get_tree().change_scene_to_node(island)


func show_bow_observation() -> void:
	bow_prompt.hide()
	bow_observation.show()


func build_view() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = DEEP
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b7b2bf")
	environment.ambient_light_energy = 0.66
	world.environment = environment
	add_child(world)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.6
	add_child(camera)
	camera.position = Vector3(5.6, 10.5, 13.8)
	camera.look_at(Vector3(0, -0.28, 0))

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-42, -32, 0)
	light.light_color = Color("#e1c5ae")
	light.light_energy = 0.88
	light.shadow_enabled = true
	add_child(light)


func build_harbor() -> void:
	var water := PlaneMesh.new()
	water.size = Vector2(60, 60)
	mesh_at(self, Vector3(0, WATER_HEIGHT, 0), water, DEEP, true)

	var random := RandomNumberGenerator.new()
	random.seed = 74
	for index in 52:
		var at := Vector3(random.randf_range(-11, 11), WATER_HEIGHT + 0.005, random.randf_range(-7, 7))
		var tint := DEEP.lerp(TEAL if index % 3 == 0 else PLUM, random.randf_range(0.10, 0.35))
		block(self, at, Vector3(random.randf_range(0.36, 2.3), 0.002, 0.026), tint, false, true)


func build_hull() -> void:
	var outline := PackedVector3Array()
	for station: Vector2 in STATIONS:
		outline.append(Vector3(station.x, 0, station.y))
	outline.append(Vector3(STATIONS[-1].x, 0, -STATIONS[-1].y))
	for index in range(STATIONS.size() - 2, -1, -1):
		var station: Vector2 = STATIONS[index]
		outline.append(Vector3(station.x, 0, -station.y))

	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in outline.size():
		var a := outline[index]
		var b := outline[(index + 1) % outline.size()]
		deck.add_vertex(Vector3.ZERO)
		deck.add_vertex(b)
		deck.add_vertex(a)
	deck.generate_normals()
	mesh_at(self, Vector3.ZERO, deck.commit(), WOOD.darkened(0.24))

	var grain := SurfaceTool.new()
	grain.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 9:
		var fraction := -1.0 + row * 2.0 / 9.0
		var boards := SurfaceTool.new()
		boards.begin(Mesh.PRIMITIVE_TRIANGLES)
		for index in STATIONS.size() - 1:
			var a: Vector2 = STATIONS[index]
			var b: Vector2 = STATIONS[index + 1]
			var near := fraction + 0.01
			var far := fraction + 2.0 / 9.0 - 0.01
			add_quad(boards, Vector3(a.x, 0, a.y * near), Vector3(b.x, 0, b.y * near),
				Vector3(b.x, 0, b.y * far), Vector3(a.x, 0, a.y * far))
		boards.generate_normals()
		var tint := WOOD.lerp(EDGE, 0.24 + (row * 7 % 5) * 0.085)
		mesh_at(self, Vector3.UP * 0.006, boards.commit(), tint)

		# One worn streak per board, with gaps staggered across the deck.
		var station := 2 + (row * 5 % 4)
		var a: Vector2 = STATIONS[station]
		var b: Vector2 = STATIONS[station + 1]
		var across := fraction + 0.07 + (row % 3) * 0.024
		for fragment in [Vector2(0.10, 0.38), Vector2(0.44, 0.90)]:
			var start := a.lerp(b, fragment.x)
			var end := a.lerp(b, fragment.y)
			var middle := start.lerp(end, 0.42)
			add_quad(grain, Vector3(start.x, 0, start.y * across),
				Vector3(middle.x, 0, middle.y * across - 0.017),
				Vector3(end.x, 0, end.y * across),
				Vector3(middle.x, 0, middle.y * across + 0.017))
	grain.generate_normals()
	mesh_at(self, Vector3.UP * 0.009, grain.commit(), WOOD.lerp(EDGE, 0.59))

	# Boot pivots where Isa steps around the bench and braces beside the bow fitting.
	var scuff_tint := EDGE.lerp(WOOD, 0.14)
	add_worn_patch(self, Vector3(-4.24, 0.010, 0.33), Vector3(0.24, 0, 0.08), 0.093, scuff_tint)
	add_worn_patch(self, Vector3(-4.11, 0.010, 0.26), Vector3(0.15, 0, 0.01), 0.036, scuff_tint)
	add_worn_patch(self, Vector3(4.13, 0.010, -0.46), Vector3(0.22, 0, 0.062), 0.082, scuff_tint)

	var topsides := SurfaceTool.new()
	topsides.begin(Mesh.PRIMITIVE_TRIANGLES)
	var waterline := SurfaceTool.new()
	waterline.begin(Mesh.PRIMITIVE_TRIANGLES)
	var below_waterline := SurfaceTool.new()
	below_waterline.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sheen := SurfaceTool.new()
	sheen.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rails := StaticBody3D.new()
	rails.name = "GunwaleBoundaries"
	add_child(rails)
	var rail_tint := LINEN.darkened(0.29)
	var rail_wear := rail_tint.lerp(LINEN, 0.43)
	for index in outline.size():
		var a := outline[index]
		var b := outline[(index + 1) % outline.size()]
		var line_top := WATER_HEIGHT + 0.16
		var line_bottom := WATER_HEIGHT + 0.085
		add_quad(topsides, a, b, hull_at(b, line_top), hull_at(a, line_top))
		add_quad(waterline, hull_at(a, line_top), hull_at(b, line_top),
			hull_at(b, line_bottom), hull_at(a, line_bottom))
		add_quad(below_waterline, hull_at(a, line_bottom), hull_at(b, line_bottom),
			hull_at(b, -HULL_DEPTH), hull_at(a, -HULL_DEPTH))

		var inner_a := hull_at(a, WATER_HEIGHT) + Vector3.UP * 0.009
		var inner_b := hull_at(b, WATER_HEIGHT) + Vector3.UP * 0.009
		var spread := Vector3(0.24, 0.0, 0.64)
		var outer_a := inner_a + Vector3(a.x / 5.8, 0.0, a.z / 1.92) * spread
		var outer_b := inner_b + Vector3(b.x / 5.8, 0.0, b.z / 1.92) * spread
		var reflection_vertices := [inner_a, inner_b, outer_b, inner_a, outer_b, outer_a]
		var distances_from_hull := [0.0, 0.0, 1.0, 0.0, 1.0, 1.0]
		for vertex in reflection_vertices.size():
			sheen.set_uv(Vector2(0.0, distances_from_hull[vertex]))
			sheen.add_vertex(reflection_vertices[vertex])
		var cap := beam(a + Vector3.UP * 0.19, b + Vector3.UP * 0.19,
			0.36, 0.14, TEAL)
		var gunwale := beam(a + Vector3.UP * 0.39, b + Vector3.UP * 0.39, 0.08, 0.16, rail_tint)
		if index in [1, 4, 15]:
			# Short handholds near the stern seat and the broad part of the deck.
			add_worn_patch(gunwale, Vector3(-0.09, 0.041, -0.018),
				Vector3.RIGHT * 0.30, 0.085, rail_wear)
		beam(a - Vector3.UP * 0.075, b - Vector3.UP * 0.075, 0.055, 0.15, TEAL.lightened(0.16))
		var shape := BoxShape3D.new()
		shape.size = Vector3(a.distance_to(b) + 0.10, 1.6, 0.14)
		collider(rails, cap.position + Vector3.UP * 0.61, shape)
		rails.get_child(-1).rotation.y = cap.rotation.y
	topsides.generate_normals()
	mesh_at(self, Vector3.ZERO, topsides.commit(), TEAL.darkened(0.15))
	waterline.generate_normals()
	mesh_at(self, Vector3.ZERO, waterline.commit(), TEAL.lerp(LINEN, 0.21))
	below_waterline.generate_normals()
	mesh_at(self, Vector3.ZERO, below_waterline.commit(), TEAL.lerp(DEEP, 0.45))
	var reflection := mesh_at(self, Vector3.ZERO, sheen.commit(), DEEP)
	var reflection_material := ShaderMaterial.new()
	reflection_material.shader = REFLECTION
	reflection.material_override = reflection_material


func hull_at(point: Vector3, height: float) -> Vector3:
	return point.lerp(point * HULL_TAPER + Vector3.DOWN * HULL_DEPTH, -height / HULL_DEPTH)


func add_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for point in [a, b, c, a, c, d]:
		surface.add_vertex(point)


func beam(a: Vector3, b: Vector3, height: float, width: float, tint: Color) -> MeshInstance3D:
	var offset := b - a
	var part := block(self, (a + b) * 0.5, Vector3(offset.length() + 0.025, height, width), tint)
	part.rotation.y = atan2(-offset.z, offset.x)
	return part


func build_fittings() -> void:
	var bench := WOOD.darkened(0.16)
	add_contact_shadow(Vector3(-4.84, 0.0085, 0), Vector2(0.70, 2.65))
	block(self, Vector3(-4.84, 0.22, 0), Vector3(0.48, 0.44, 2.36), bench, true)
	var seat := block(self, Vector3(-4.84, 0.45, 0), Vector3(0.61, 0.12, 2.49), EDGE, true)
	var seat_wear := EDGE.lerp(LINEN, 0.18)
	add_worn_patch(seat, Vector3(0.22, 0.061, -0.30), Vector3.BACK * 0.72, 0.065, seat_wear)
	add_worn_patch(seat, Vector3(0.25, 0.061, 0.46), Vector3.BACK * 0.43, 0.043, seat_wear)
	add_stern_rope()
	add_contact_shadow(Vector3(-5.27, 0.0085, 0), Vector2(0.36, 0.37), false, 0.72)
	cylinder(self, Vector3(-5.27, 0.44, 0), 0.085, 0.12, 0.88, PLUM)
	var steering := StaticBody3D.new()
	steering.name = "SteeringFitting"
	add_child(steering)
	var post := CylinderShape3D.new()
	post.radius = 0.12
	post.height = 0.88
	collider(steering, Vector3(-5.27, 0.44, 0), post)
	var tiller := block(self, Vector3(-4.92, 0.83, 0), Vector3(0.86, 0.12, 0.14), EDGE)
	tiller.rotation.z = -0.14
	var handle := BoxShape3D.new()
	handle.size = (tiller.mesh as BoxMesh).size
	collider(steering, tiller.position, handle)
	steering.get_child(-1).rotation = tiller.rotation
	add_worn_patch(tiller, Vector3(0.27, 0.061, 0), Vector3.RIGHT * 0.27, 0.087, EDGE.lerp(LINEN, 0.29))
	stern_cue = block(tiller, Vector3(0.34, 0.067, 0.035), Vector3(0.13, 0.008, 0.026), AMBER, false, true)

	add_contact_shadow(BOW_FITTING + Vector3.UP * 0.0085, Vector2(0.51, 0.80))
	block(self, BOW_FITTING + Vector3.UP * 0.14, Vector3(0.33, 0.28, 0.58), WOOD.darkened(0.3), true)
	var fitting_tint := PLUM.darkened(0.42)
	var fitting := block(self, BOW_FITTING + Vector3.UP * 0.31, Vector3(0.15, 0.11, 0.77), fitting_tint, true)
	bow_cue = block(fitting, Vector3(0, 0.059, 0.27), Vector3(0.12, 0.008, 0.032), AMBER, false, true)
	var rope_wear := fitting_tint.lerp(LINEN, 0.28)
	add_worn_patch(fitting, Vector3(0, 0.056, 0.06), Vector3.RIGHT * 0.144, 0.12, rope_wear)
	# A fainter stroke on the grain beside the spot polished by the rope.
	add_worn_patch(fitting, Vector3(0.033, 0.056, 0.16), Vector3.BACK * 0.15, 0.018,
		fitting_tint.lerp(LINEN, 0.13))

	# A loose coil stowed forward of the fitting, clear of its deck-side approach.
	add_rope_coil(Vector3(4.88, 0.006, -0.08), 1.0)
	add_rope_end(PackedVector3Array([
		Vector3(4.98, 0.056, -0.165), Vector3(5.07, 0.031, -0.22),
		Vector3(5.15, 0.024, -0.25), Vector3(5.22, 0.024, -0.22)
	]))


func build_deck_details() -> void:
	# A flush locker lid along the side, with the pull recessed into the wood.
	var lid := Vector3(-1.30, 0.010, -1.11)
	block(self, lid, Vector3(0.85, 0.010, 0.57), WOOD.darkened(0.32))
	var lid_board := block(self, lid + Vector3.UP * 0.005,
		Vector3(0.80, 0.010, 0.52), WOOD.lerp(EDGE, 0.37))
	block(self, lid + Vector3(0.24, 0.011, 0), Vector3(0.14, 0.004, 0.055), PLUM.darkened(0.38))
	add_worn_patch(lid_board, Vector3(0.08, 0.006, 0.12),
		Vector3.RIGHT * 0.39, 0.032, EDGE.lerp(LINEN, 0.12))

	# A cloth-wrapped fender hangs outside the rail, where it takes the quay's rub.
	var fender := Vector3(1.11, -0.19, 1.86)
	oval(self, fender, Vector3(0.19, 0.47, 0.20), LINEN.darkened(0.28))
	cylinder(self, fender + Vector3.UP * 0.13, 0.084, 0.086, 0.046, HEMP.darkened(0.22))
	var lashing := CylinderMesh.new()
	lashing.top_radius = 0.017
	lashing.bottom_radius = 0.017
	lashing.height = 1.0
	lashing.radial_segments = 8
	add_rope_segment(lashing, fender + Vector3.UP * 0.19, Vector3(1.11, 0.42, 1.84), HEMP)
	add_rope_segment(lashing, Vector3(1.11, 0.42, 1.84), Vector3(1.11, 0.42, 1.72), HEMP)


func add_contact_shadow(at: Vector3, size: Vector2, ring_contact: bool = false,
		strength: float = 1.0) -> MeshInstance3D:
	var shadow_plane := PlaneMesh.new()
	shadow_plane.size = size
	var shadow_material := ShaderMaterial.new()
	shadow_material.shader = CONTACT_SHADOW
	shadow_material.set_shader_parameter("ring_contact", ring_contact)
	shadow_material.set_shader_parameter("strength", strength)
	var contact := mesh_at(self, at, shadow_plane, DEEP)
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact.material_override = shadow_material
	return contact


func add_rope_coil(at: Vector3, size: float) -> void:
	add_contact_shadow(at + Vector3.UP * 0.003, Vector2(0.38, 0.43) * size, true)

	var rope_loop := TorusMesh.new()
	rope_loop.inner_radius = 0.132
	rope_loop.outer_radius = 0.174
	rope_loop.rings = 24
	rope_loop.ring_segments = 8
	var lower_loop := mesh_at(self, at + Vector3.UP * 0.023 * size, rope_loop, HEMP.darkened(0.15))
	lower_loop.scale = Vector3(0.88, 1.0, 1.0) * size
	var upper_loop := mesh_at(self, at + Vector3(0.02, 0.051, 0.018) * size, rope_loop, HEMP)
	upper_loop.scale = Vector3(0.78, 1.0, 0.91) * size


func add_stern_rope() -> void:
	add_rope_coil(Vector3(-4.43, 0.006, -1.31), 0.78)
	# The outer turn drops to the deck and curls back along the gunwale.
	add_rope_end(PackedVector3Array([
		Vector3(-4.36, 0.048, -1.40), Vector3(-4.27, 0.030, -1.43),
		Vector3(-4.17, 0.024, -1.41), Vector3(-4.10, 0.024, -1.35)
	]))


func add_rope_end(tail: PackedVector3Array) -> void:
	var strand := CylinderMesh.new()
	strand.top_radius = 0.015
	strand.bottom_radius = 0.015
	strand.height = 1.0
	strand.radial_segments = 8
	strand.rings = 0
	for index in tail.size() - 1:
		add_rope_segment(strand, tail[index], tail[index + 1], HEMP)

	var bend := SphereMesh.new()
	bend.radius = strand.top_radius
	bend.height = bend.radius * 2.0
	bend.radial_segments = 8
	bend.rings = 4
	for index in range(1, tail.size() - 1):
		mesh_at(self, tail[index], bend, HEMP)

	var tip := tail[-1]
	var resting_end := tip - tail[1]
	var shadow_center := tail[1].lerp(tip, 0.5)
	shadow_center.y = 0.0085
	var tail_shadow := add_contact_shadow(shadow_center, Vector2(resting_end.length() + 0.065, 0.09),
		false, 0.42)
	tail_shadow.rotation.y = atan2(-resting_end.z, resting_end.x)

	var along := (tip - tail[-2]).normalized()
	var across := along.cross(Vector3.UP)
	var fiber := CylinderMesh.new()
	fiber.bottom_radius = 0.0055
	fiber.top_radius = 0.0018
	fiber.height = 1.0
	fiber.radial_segments = 5
	fiber.rings = 0
	# Keep the split ends irregular and close to the deck.
	var exposed_hemp := HEMP.lerp(LINEN, 0.17)
	add_rope_segment(fiber, tip - across * 0.006, tip + along * 0.052 - across * 0.019, exposed_hemp)
	add_rope_segment(fiber, tip + Vector3.UP * 0.006, tip + along * 0.068, HEMP)
	add_rope_segment(fiber, tip + across * 0.007, tip + along * 0.034 + across * 0.022, exposed_hemp)


func add_rope_segment(mesh: CylinderMesh, start: Vector3, end: Vector3, tint: Color) -> void:
	var segment := end - start
	var part := mesh_at(self, (start + end) * 0.5, mesh, tint)
	part.quaternion = Quaternion(Vector3.UP, segment.normalized())
	part.scale.y = segment.length() + 0.01


func add_worn_patch(parent: Node3D, center: Vector3, length: Vector3, width: float, tint: Color) -> void:
	var half_width := length.normalized().cross(Vector3.UP) * width * 0.5
	var wear := SurfaceTool.new()
	wear.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_quad(wear, -length * 0.5, -length * 0.23 - half_width,
		length * 0.5, length * 0.27 + half_width)
	wear.generate_normals()
	mesh_at(parent, center, wear.commit(), tint)


func build_interface() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var ui := UI.new()
	var panel := PanelContainer.new()
	canvas.add_child(panel)
	panel.position = Vector2(32, 30)
	panel.add_theme_stylebox_override("panel", ui.box_style(DEEP, TEAL.lightened(0.16), 16, 10))
	var copy := VBoxContainer.new()
	panel.add_child(copy)
	copy.add_child(ui.make_label("NIGHT ELEVEN  /  LINNET", 19, AMBER))
	copy.add_child(ui.make_label("WASD / arrows  ·  Walk the deck", 16, LINEN))

	var caption := CenterContainer.new()
	canvas.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -100
	caption.offset_bottom = -32
	bow_observation = PanelContainer.new()
	caption.add_child(bow_observation)
	bow_observation.add_theme_stylebox_override("panel", ui.box_style(DEEP, TEAL.lightened(0.16), 16, 10))
	bow_observation.add_child(ui.make_label("The wind’s gone. The water hasn’t settled yet.", 21, LINEN))
	bow_observation.hide()
	ui.free()
	disembark_prompt = interaction_prompt("[ E ]  Disembark", SPAWN + Vector3.UP * 2.1)
	bow_prompt = interaction_prompt("[ E ]  Look out", BOW_FITTING + Vector3.UP * 2.75)
