extends "res://walking_scene.gd"

const UI := preload("res://dialogue.gd")
const WATER := preload("res://quay_water.gdshader")
const INK := Color("#141d28")
const GOLD := Color("#d8ad52")
const STONE := Color("#58535a")
const BOLLARD := Vector3(2.35, 0, 1.25)
const SPAWN := Vector3(-4.9, 0, -1.4)
const HALF_LENGTH := 6.8
const WATER_EDGE := 1.65
const MARKET_EDGE := -3.35


func _ready() -> void:
	bind_controls()
	build_lighting()
	build_quay()
	build_market()
	build_water()
	build_isa(SPAWN)
	build_interface()


func _physics_process(delta: float) -> void:
	move_isa(delta)


func build_lighting() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = INK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a9a4c4")
	environment.ambient_light_energy = 0.55
	world.environment = environment
	add_child(world)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 10.5
	add_child(camera)
	camera.position = Vector3(7.1, 11.5, 15.4)
	camera.look_at(Vector3(0.2, 0, 0.8))

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-45, -33, 0)
	moon.light_color = Color("#a9abcd")
	moon.light_energy = 0.63
	moon.shadow_enabled = true
	add_child(moon)


func build_quay() -> void:
	var mid := (MARKET_EDGE + WATER_EDGE) / 2.0
	block(self, Vector3(0, -0.54, mid), Vector3(13.6, 1.03, 5.0), STONE.darkened(0.33))
	var random := RandomNumberGenerator.new()
	random.seed = 240
	for row in 5:
		for column in 13:
			var x := -6.27 + column * 1.045
			var z := MARKET_EDGE + 0.48 + row * 0.925
			var tint := STONE.lerp(PLUM, random.randf_range(0.0, 0.52))
			block(self, Vector3(x, -0.035, z), Vector3(1.015, 0.07, 0.897), tint)
	for index in 17:
		var x := -6.4 + 0.8 * index
		block(self, Vector3(x, 0.045, WATER_EDGE - 0.12), Vector3(0.778, 0.09, 0.24), STONE.lightened(0.15))
	for level in 4:
		var at := Vector3(-2.85, -0.15 - level * 0.21, WATER_EDGE + 0.21 + level * 0.43)
		var tread := Vector3(2.45, 0.94 - level * 0.21, 0.43)
		block(self, at - Vector3.UP * tread.y / 2.0, tread, STONE)
		block(self, at + Vector3(0, -0.035, 0.185), Vector3(2.45, 0.07, 0.06), STONE.lightened(0.12))

	var edge := StaticBody3D.new()
	edge.name = "QuayBoundaries"
	add_child(edge)
	boundary(edge, Vector3(0, 0.8, WATER_EDGE + 0.10), Vector3(14, 1.6, 0.2))
	boundary(edge, Vector3(0, 0.8, MARKET_EDGE - 0.10), Vector3(14, 1.6, 0.2))
	for side: int in [-1, 1]:
		var x := side * (HALF_LENGTH - 0.12)
		block(self, Vector3(x, 0.23, mid), Vector3(0.24, 0.46, 5.0), STONE.lightened(0.08), true)

	build_bollard(BOLLARD)
	build_bollard(Vector3(-5.46, 0, 1.25))
	for x in [-4.04, -1.66]:
		cylinder(self, Vector3(x, 0.31, 1.42), 0.054, 0.076, 0.62, PLUM.darkened(0.42))
	for side in [-1, 1]:
		var chain := block(self, Vector3(-2.85 + side * 0.59, 0.45, 1.42),
			Vector3(1.22, 0.026, 0.026), STONE.darkened(0.28))
		chain.rotation.z = side * 0.12


func boundary(body: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	collider(body, at, shape)


func build_bollard(at: Vector3) -> void:
	var iron := PLUM.darkened(0.54)
	cylinder(self, at + Vector3.UP * 0.06, 0.34, 0.38, 0.12, iron)
	cylinder(self, at + Vector3.UP * 0.37, 0.184, 0.233, 0.66, iron)
	cylinder(self, at + Vector3.UP * 0.72, 0.275, 0.252, 0.13, iron.lightened(0.08))
	var highlight := block(self, at + Vector3(0.13, 0.45, 0.145), Vector3(0.029, 0.25, 0.02), Color("#8e776f"))
	highlight.rotation.z = -0.07
	var body := StaticBody3D.new()
	add_child(body)
	var shape := CylinderShape3D.new()
	shape.radius = 0.35
	shape.height = 0.81
	collider(body, at + Vector3.UP * 0.405, shape)


func build_market() -> void:
	var timber := Color("#302832")
	block(self, Vector3(0, 1.45, -4.24), Vector3(13.6, 2.9, 1.76), STONE.darkened(0.36))
	block(self, Vector3(0, 2.98, -4.07), Vector3(13.9, 0.23, 2.24), timber)
	for bay: float in [-4.85, -1.62, 1.62, 4.85]:
		block(self, Vector3(bay, 1.38, -3.31), Vector3(2.71, 2.29, 0.12), timber)
		for slat in 8:
			var x := bay - 1.12 + slat * 0.32
			var tint := PLUM.darkened(0.27 + 0.09 * (slat % 3))
			block(self, Vector3(x, 1.37, -3.22), Vector3(0.30, 2.12, 0.06), tint)
		block(self, Vector3(bay, 0.36, -3.10), Vector3(2.86, 0.14, 0.22), STONE.darkened(0.22))
	for at in [Vector3(5.24, 0.31, -2.58), Vector3(4.42, 0.24, -2.79), Vector3(-5.74, 0.26, -2.69)]:
		block(self, at, Vector3(0.67, at.y * 2.0, 0.67), WOOD.darkened(0.18), true)
		for offset in [-0.22, 0.22]:
			block(self, at + Vector3(offset, 0, 0.344), Vector3(0.064, at.y * 2.0, 0.03), EDGE.darkened(0.32))

	var post := Vector3(BOLLARD.x, 0, 0.66)
	cylinder(self, post + Vector3.UP * 1.43, 0.043, 0.077, 2.86, timber)
	var post_body := StaticBody3D.new()
	add_child(post_body)
	boundary(post_body, post + Vector3.UP * 1.4, Vector3(0.15, 2.8, 0.15))
	block(self, post + Vector3(0, 2.78, 0.32), Vector3(0.076, 0.076, 0.72), timber)
	var lantern := post + Vector3(0, 2.62, 0.62)
	block(self, lantern + Vector3.UP * 0.12, Vector3(0.34, 0.08, 0.31), timber)
	block(self, lantern, Vector3(0.24, 0.17, 0.22), GOLD.lightened(0.37), false, true)
	block(self, lantern - Vector3.UP * 0.11, Vector3(0.30, 0.06, 0.28), timber)
	lamp(lantern - Vector3.UP * 0.2, GOLD, 3.7, 6.4)
	lamp(Vector3(-4.6, 2.37, -3.0), GOLD, 1.05, 4.25)


func build_water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	var water := mesh_at(self, Vector3(0, -0.96, 0), plane, DEEP)
	var surface := ShaderMaterial.new()
	surface.shader = WATER
	surface.set_shader_parameter("reflection_origin", Vector2(BOLLARD.x, BOLLARD.z))
	water.material_override = surface


func build_interface() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var ui := UI.new()
	var panel := PanelContainer.new()
	canvas.add_child(panel)
	panel.position = Vector2(32, 30)
	panel.add_theme_stylebox_override("panel", ui.box_style(INK, Color("#60556a"), 16, 10))
	var copy := VBoxContainer.new()
	panel.add_child(copy)
	copy.add_child(ui.make_label("NIGHT ELEVEN  /  FISHMARKET QUAY", 19, GOLD))
	copy.add_child(ui.make_label("WASD / arrows  ·  Walk the quay", 16, LINEN))
	ui.free()
