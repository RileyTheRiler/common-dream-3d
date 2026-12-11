extends Node3D

const DEEP := Color("#182d35")
const TEAL := Color("#385955")
const LINEN := Color("#c1b8a3")
const AMBER := Color("#e7a45d")
const PLUM := Color("#48354c")
const WOOD := Color("#63483b")
const EDGE := Color("#97715a")
const SPEED := 3.1

var materials: Dictionary
var isa: CharacterBody3D
var isa_model: Node3D
var isa_legs: Array[Node3D]
var tomas_arms: Array[Node3D]
var camera: Camera3D
var stride := 0.0


func bind_controls() -> void:
	for binding in [
		["north", [KEY_W, KEY_UP]], ["south", [KEY_S, KEY_DOWN]],
		["west", [KEY_A, KEY_LEFT]], ["east", [KEY_D, KEY_RIGHT]],
		["talk", [KEY_E]]
	]:
		if InputMap.has_action(binding[0]):
			continue
		InputMap.add_action(binding[0])
		for key in binding[1]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(binding[0], event)


func build_isa(start: Vector3) -> void:
	isa = CharacterBody3D.new()
	isa.name = "Isa"
	isa.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(isa)
	isa.position = start
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.24
	capsule.height = 1.45
	collider(isa, Vector3(0, 0.75, 0), capsule)
	isa_model = Node3D.new()
	isa.add_child(isa_model)
	isa_model.rotation.y = PI
	make_person(isa_model, false)

func move_isa(delta: float, constrain_position: Callable = Callable()) -> void:
	var input := Input.get_vector("west", "east", "north", "south")
	var right := camera.global_basis.x
	var back := camera.global_basis.z.slide(Vector3.UP).normalized()
	var direction := right * input.x + back * input.y
	var previous_position := isa.position
	isa.velocity = direction * SPEED
	isa.move_and_slide()
	var distance := isa.get_real_velocity().length() * delta
	if constrain_position.is_valid():
		constrain_position.call()
		distance = previous_position.distance_to(isa.position)
	if direction.length_squared() > 0.01:
		var yaw := atan2(direction.x, direction.z)
		isa_model.rotation.y = lerp_angle(isa_model.rotation.y, yaw, minf(delta * 14.0, 1.0))
	if direction.length_squared() > 0.01 and distance > 0.001:
		stride += distance * 5.0
		isa_legs[0].rotation.x = sin(stride) * 0.48
		isa_legs[1].rotation.x = -isa_legs[0].rotation.x
	else:
		for leg in isa_legs:
			leg.rotation.x = move_toward(leg.rotation.x, 0.0, delta * 7.0)


func interaction_prompt(copy: String, at: Vector3) -> Label3D:
	var prompt := Label3D.new()
	add_child(prompt)
	prompt.text = copy
	prompt.position = at
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.no_depth_test = true
	prompt.pixel_size = 0.0068
	prompt.font_size = 38
	prompt.outline_size = 12
	prompt.modulate = Color("#ffce97")
	prompt.outline_modulate = Color("#101d26")
	prompt.hide()
	return prompt


func make_person(model: Node3D, baker: bool) -> Node3D:
	var coat := Color("#78685a") if baker else Color("#2b504d")
	var trousers := Color("#454749") if baker else PLUM.darkened(0.16)
	var skin := Color("#ab7962") if baker else Color("#bc8a72")
	var hair := Color("#61524a") if baker else Color("#352629")
	var width := 0.47 if baker else 0.40
	for side in [-1, 1]:
		var leg := Node3D.new()
		model.add_child(leg)
		leg.position = Vector3(side * width * 0.23, 0.55, 0)
		oval(leg, Vector3(0, -0.23, 0), Vector3(0.17, 0.53, 0.19), trousers)
		block(leg, Vector3(0, -0.49, 0.047), Vector3(0.171, 0.12, 0.245), DEEP)
		if not baker:
			isa_legs.append(leg)
		var arm := Node3D.new()
		model.add_child(arm)
		arm.position = Vector3(side * width * 0.55, 1.08, 0)
		oval(arm, Vector3(0, -0.17, 0), Vector3(0.16, 0.42, 0.17), coat.darkened(0.08))
		oval(arm, Vector3(0, -0.38, 0.018), Vector3(0.125, 0.16, 0.13), skin)
		if baker:
			tomas_arms.append(arm)
	oval(model, Vector3(0, 0.88, 0), Vector3(width, 0.71, 0.31), coat)
	var head := Node3D.new()
	model.add_child(head)
	head.position.y = 1.39
	oval(head, Vector3(0, 0, 0.024), Vector3(0.31, 0.36, 0.30), skin)
	oval(head, Vector3(0, 0.10, -0.031), Vector3(0.324, 0.22, 0.30), hair)
	if baker:
		block(model, Vector3(0, 0.88, 0.147), Vector3(0.29, 0.48, 0.048), LINEN.darkened(0.18))
		block(model, Vector3(0, 0.67, 0.17), Vector3(0.36, 0.059, 0.045), WOOD)
	else:
		oval(head, Vector3(0, -0.02, -0.158), Vector3(0.19, 0.21, 0.17), hair)
		cylinder(model, Vector3(0, 1.17, 0), 0.176, 0.168, 0.124, Color("#a26d52"))
	return head


func material(tint: Color, unlit: bool = false) -> StandardMaterial3D:
	var key := Vector2i(tint.to_rgba32(), int(unlit))
	if not materials.has(key):
		var surface := StandardMaterial3D.new()
		surface.albedo_color = tint
		surface.roughness = 1.0
		if unlit:
			surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials[key] = surface
	return materials[key]


func mesh_at(parent: Node3D, at: Vector3, mesh: Mesh, tint: Color, unlit: bool = false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material(tint, unlit)
	parent.add_child(part)
	part.position = at
	return part


func block(parent: Node3D, at: Vector3, size: Vector3, tint: Color, solid: bool = false, unlit: bool = false) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	if solid:
		var body := StaticBody3D.new()
		add_child(body)
		var shape := BoxShape3D.new()
		shape.size = size
		collider(body, at, shape)
	return mesh_at(parent, at, box, tint, unlit)


func collider(body: CollisionObject3D, at: Vector3, shape: Shape3D) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	collision.position = at


func oval(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 14
	sphere.rings = 8
	mesh_at(parent, at, sphere, tint).scale = size


func cylinder(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, tint: Color, unlit: bool = false) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = 16
	return mesh_at(parent, at, shape, tint, unlit)


func lamp(at: Vector3, tint: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	add_child(light)
	light.position = at
