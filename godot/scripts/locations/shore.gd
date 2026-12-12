extends "res://scripts/locations/set_pieces.gd"
const Boat := preload("res://scripts/locations/linnet.gd")
const ISA := preload("res://assets/characters/isa/isa_mixamo_v2.glb")
signal conversation_requested
var location := "dream"
var in_dialogue := false
var path: PackedVector3Array
var marker: MeshInstance3D
const PLACE := {
	"fire":"The beach fire", "pim":"The bedrolls", "morning":"Morning at the fire",
	"night":"The island camp", "linnet":"The Linnet at the inlet", "dream":"Fishmarket Quay",
	"quay":"Fishmarket Quay", "gangway":"The gangway", "berth":"The Linnet’s berth",
	"dawn":"First light on the quay"
}
var destination := Vector3(0,0,-1.8)
var isa: Node3D
var player: AnimationPlayer
var boat: Node3D
var tether: Node3D
var cam: Camera3D
var caption: Label
var firelight: OmniLight3D
var flames := []
var elapsed := 0.0
var shore := false
var morning := false
var at_camp := false
var leaving := false
var base_position: Vector3
var limits := Rect2(-3.5,-4.4,4.65,9.4)
var obstacles: Array[Rect2] = []

func _ready() -> void:
	random.seed = 1140
	at_camp = location in ["fire","night","morning","pim"]
	shore = at_camp or location == "linnet"
	morning = location in ["morning","dawn"]
	_environment()
	if shore:
		_beach()
	else:
		_quay()
	if not at_camp and location != "dawn":
		boat = Boat.new()
		add_child(boat)
		boat.build(shore)
		base_position = Vector3(4.3,-0.6,-0.6) if shore else Vector3(4.72,-0.87,0)
		boat.position = base_position
		if shore:
			boat.rotation.y = -0.77
			boat.rotation.z = 0.065
			destination = Vector3(0.0,0,0.3)
			obstacles.append(Rect2(0.5,0.35,1.3,3.0))
		else:
			_line()
	isa = ISA.instantiate()
	add_child(isa)
	isa.position = Vector3(-0.4,0,4.35)
	isa.rotation.y = PI
	player = isa.find_child("AnimationPlayer",true,false)
	player.play("idle")
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 47
	cam.position = Vector3(-2.6,4.9,11.15)
	cam.look_at(Vector3(0.2 if at_camp else 1.1,1.0,-0.55))
	var layer := CanvasLayer.new()
	add_child(layer)
	if not shore:
		var grade := ColorRect.new()
		grade.set_anchors_preset(Control.PRESET_FULL_RECT)
		grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shader := ShaderMaterial.new()
		shader.shader = preload("res://shaders/dream.gdshader")
		shader.set_shader_parameter("paint_radius",1.0)
		grade.material = shader
		layer.add_child(grade)
	caption = Label.new()
	caption.position = Vector2(26,20)
	caption.add_theme_font_size_override("font_size",17)
	caption.add_theme_color_override("font_color",Color("#ffe1a6"))
	caption.add_theme_constant_override("outline_size",5)
	caption.add_theme_color_override("font_outline_color",Color("#101d26"))
	layer.add_child(caption)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.35
	ring.outer_radius = 0.386
	ring.rings = 32
	ring.ring_segments = 6
	marker = piece(self,ring,destination + Vector3.UP*0.045,GOLD,1.35)


func _environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#a59889") if morning else Color("#203e46")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e9d3b4") if morning else Color("#91b6bc")
	env.ambient_light_energy = 0.52 if morning else 0.26
	env.fog_enabled = true
	env.fog_light_color = Color("#e3bf9e") if morning else Color("#33515a")
	env.fog_density = 0.011 if morning else 0.021
	env.fog_sky_affect = 0.65
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-36,-42,0)
	moon.light_color = Color("#ffdba8") if morning else Color("#a7c0d1")
	moon.light_energy = 0.76 if morning else 0.35
	moon.shadow_enabled = true
	add_child(moon)
	var sea := PlaneMesh.new()
	sea.size = Vector2(100,100)
	sea.subdivide_width = 160
	sea.subdivide_depth = 160
	var water := piece(self, sea, Vector3(0,-0.87,0),TEAL)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/harbor_water.gdshader")
	mat.set_shader_parameter("dawn",float(morning))
	water.material_override = mat
	for i in 23:
		var h := random.randf_range(3,9)
		round_piece(self,Vector3(-40+i*4,-1,-random.randf_range(22,30)),Vector3(14,h,12),Color("#253d40"))

func _quay() -> void:
	box(self,Vector3(-2.8,-0.69,-7),Vector3(8.9,1.26,31),Color("#3b3839"))
	var stones := MultiMesh.new()
	stones.transform_format = MultiMesh.TRANSFORM_3D
	stones.use_colors = true
	var paver := BoxMesh.new()
	paver.size = Vector3(0.89,0.1,0.52)
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.roughness = 0.26
	paver.material = stone
	stones.mesh = paver
	stones.instance_count = 11*56
	for i in stones.instance_count:
		var row := i / 11
		var pos := Vector3(1.07 - (i%11)*0.9 - (row%2)*0.41,-0.05,7.7-row*0.535)
		stones.set_instance_transform(i,Transform3D(Basis.IDENTITY,pos))
		stones.set_instance_color(i,Color("#665354").darkened(random.randf_range(0.0,0.36)))
	var paving := MultiMeshInstance3D.new()
	paving.multimesh = stones
	add_child(paving)
	for i in 24:
		box(self,Vector3(1.48,0.02,7.2-i*1.18),Vector3(0.36,0.19,1.16),Color("#76675a"))
	for i in 6:
		var z := 4.5-i*4.7
		var h := random.randf_range(3.5,5.8)
		box(self,Vector3(-7.1,h/2,z),Vector3(5,h,4.66),Color("#554746"))
		box(self,Vector3(-6.9,h,z),Vector3(5.8,0.24,4.75),DARK)
		box(self,Vector3(-4.52,1.28,z),Vector3(0.18,2.56,1.64),WOOD)
		for j in [-1,1]:
			box(self,Vector3(-4.48,1.68,z+j*1.61),Vector3(0.08,1.17,0.94),GOLD,0.6)
			box(self,Vector3(-4.42,1.68,z+j*1.61),Vector3(0.07,1.18,0.06),DARK)
		var awning := box(self,Vector3(-4.01,2.86,z),Vector3(1.7,0.15,4.48),TEAL)
		awning.rotation.z = -0.29
		for j in 3:
			box(self,Vector3(-3.96,0.32,z+1-j*0.74),Vector3(0.66,0.64,0.7),WOOD.lightened(j*0.055))
	for z in [2.6,-4.4,-11.4,-18.4]:
		var pole := group(self,Vector3(-2.91,0,z))
		post(pole,Vector3(0,1.94,0),0.084,3.88,DARK,0.055)
		rod(pole,Vector3(0,3.79,0),Vector3(1,3.79,0),0.05,DARK)
		rod(pole,Vector3(0,3.18,0),Vector3(0.58,3.79,0),0.037,DARK)
		post(pole,Vector3(1,3.68,0),0.38,0.22,BRASS,0.09)
		round_piece(pole,Vector3(1,3.56,0),Vector3(0.39,0.22,0.39),GOLD,5.0)
		light(pole,Vector3(1,3.25,0),GOLD,0.32 if morning else 2.85,5.9)
		obstacles.append(Rect2(-3.21,z-0.32,0.64,0.64))
	for z in [-8,-3.7,2.8,6]:
		post(self,Vector3(1.29,0.31,z),0.19,0.62,DARK)
		post(self,Vector3(1.29,0.61,z),0.25,0.13,BRASS)
		obstacles.append(Rect2(0.88,z-0.42,0.82,0.84))
	for i in 7:
		box(self,Vector3(0,0.08*i,5.55+i*0.34),Vector3(2.72,0.15,0.35),Color("#685959"))
	limits.position.x = -3.22
	if location == "quay":
		destination = Vector3(-0.85,0,-2.4)
	if location == "dawn":
		destination = Vector3(0.63,0,-1)

	if not morning:
		for i in 35:
			var x := random.randf_range(-2.42,0.91)
			var z := random.randf_range(-17,-5.1)
			_extra(Vector3(x,0,z),false)


# Background figures for blocking. Named speakers still use their portraits.
func _extra(pos: Vector3, seated: bool) -> void:
	var person := group(self,pos)
	person.rotation.y = atan2(-0.4-pos.x, -pos.z) if seated else random.randf_range(-PI,PI)
	var coat: Color = [TEAL,WOOD,Color("#63536a"),Color("#9c6649"),Color("#a69a78")][random.randi_range(0,4)]
	var skin: Color = [Color("#9e6347"),Color("#c88e64"),Color("#664235")][random.randi_range(0,2)]
	var hip := 0.5 if seated else 0.84
	if seated:
		rod(person, Vector3(-0.38,0.2,0),Vector3(0.38,0.2,0),0.2,WOOD)
	post(person,Vector3(0,hip+0.24,0),0.23,0.58,coat,0.206)
	round_piece(person,Vector3(0,hip+0.49,0),Vector3(0.48,0.24,0.41),coat)
	round_piece(person,Vector3(0,hip+0.71,0.04),Vector3(0.283,0.352,0.31),skin)
	round_piece(person,Vector3(0,hip+0.793,-0.012),Vector3(0.312,0.276,0.328),DARK)
	for side in [-1,1]:
		var knee := Vector3(0.122*side,0.42,0.38 if seated else 0.03)
		rod(person,Vector3(0.11*side,hip,0),knee,0.096,DARK)
		rod(person,knee,knee+Vector3(0,-0.39,0.04),0.086,DARK)
		rod(person,Vector3(0.21*side,hip+0.45,0),Vector3(0.23*side,hip+0.05,0.29 if seated else 0.1),0.078,coat)


func _line() -> void:
	tether = group(self,Vector3.ZERO)
	tether.name = "SternLine"
	var prev := Vector3(1.29,0.48,-3.7)
	for i in range(1,13):
		var t := i/12.0
		var end := Vector3(1.29+2.24*t,0.48-0.36*sin(PI*t),-3.7+0.36*t)
		rod(tether,prev,end,0.036,Color("#dfaa61"))
		prev = end
	light(self,Vector3(1.67,1.55,-3.95),GOLD,1.25,3.2)

func _beach() -> void:
	box(self,Vector3(-6,-0.55,0),Vector3(16,1.1,17),Color("#776050"))
	for i in 22:
		round_piece(self,Vector3(2.0,-0.52,i*0.8-8),Vector3(1.5,1.04,1.4),Color("#887251"))
	# Tidal stones, a weathered net shed and scrub frame the inlet.
	for i in 72:
		var r := random.randf_range(0.1,0.78)
		var z := random.randf_range(-8,7)
		var x := random.randf_range(1.98,2.65)
		if not at_camp and z < 3:
			continue
		round_piece(self,Vector3(x,-0.22,z),Vector3(r*1.35,r,r),Color("#594c45").lightened(random.randf_range(0,0.16)))
	for i in 88:
		var x := random.randf_range(-10,1.2)
		var z := random.randf_range(-12,-7)
		var scale_y := random.randf_range(1.1,4.0)
		round_piece(self,Vector3(x,-0.4,z),Vector3(2,scale_y,2.3),Color("#283f39").lightened(random.randf_range(0,0.09)))
	for i in 54:
		var x := random.randf_range(-4.8,1.85)
		var z := random.randf_range(-5.6,5.4)
		round_piece(self,Vector3(x,0.003,z),Vector3(random.randf_range(0.05,0.27),0.019,0.058),Color("#605044"))
	var shed := group(self,Vector3(-5.5,0,-4.63))
	shed.rotation.y = 0.52
	box(shed,Vector3(0,1.35,0),Vector3(4.6,2.7,3.6),WOOD)
	for side in [-1,1]:
		var roof := box(shed,Vector3(side*1.24,3.09,0),Vector3(2.83,0.18,4.35),TEAL)
		roof.rotation.z = -side*0.39
		post(shed,Vector3(side*1.95,1.37,2.03),0.1,2.74,DARK)
		box(shed,Vector3(side*1.34,1.55,1.83),Vector3(0.78,0.76,0.08),GOLD,1.1)
		box(shed,Vector3(side*1.34,1.55,1.9),Vector3(0.06,0.76,0.06),DARK)
	box(shed,Vector3(0,1.12,1.84),Vector3(1.29,2.24,0.09),DARK)
	light(shed,Vector3(0,2.4,2.42),GOLD,1.85,4.0)
	if not at_camp:
		return
	destination = Vector3(-0.4,0,1.2)
	var pit := group(self,Vector3(-0.4,0,-0.18))
	obstacles.append(Rect2(-1.54,-1.32,2.28,2.28))
	for i in 13:
		var a := i*TAU/13.0
		round_piece(pit,Vector3(cos(a)*0.81,0.13,sin(a)*0.81),Vector3(0.46,0.32,0.43),DARK.lightened(random.randf_range(0,0.16)))
	for i in 5:
		var a := i*TAU/5.0
		rod(pit,Vector3(cos(a)*0.65,0.1,sin(a)*0.65),Vector3(-0.1,0.56,0),0.11,WOOD)
		var flame := post(pit,Vector3(cos(a)*0.25,0.4,sin(a)*0.25),0.21,1,Color("#ff6f23"),0.01,2.7)
		flames.append(flame)
	firelight = light(pit,Vector3(0,0.95,0),Color("#ff903e"),5,7)
	firelight.shadow_enabled = true
	for i in 6:
		var bed := group(self,Vector3(-3.05+i*0.83,0,-4.58))
		bed.rotation.y = random.randf_range(-0.16,0.16)
		box(bed,Vector3(0,0.09,0),Vector3(0.75,0.18,1.96),[TEAL,WOOD,LINEN][i%3])
		rod(bed,Vector3(-0.42,0.24,-0.77),Vector3(0.42,0.24,-0.77),0.17,LINEN)
	for x in [-2.26,1.38]:
		rod(self,Vector3(x,0.2,-1.39),Vector3(x,0.2,0.96),0.22,WOOD)
		obstacles.append(Rect2(x-0.45,-1.6,0.9,2.85))
	var chest := group(self,Vector3(-1.86,0,1.95))
	box(chest,Vector3(0,0.29,0),Vector3(0.81,0.58,0.62),WOOD)
	box(chest,Vector3(0,0.58,0),Vector3(0.88,0.06,0.68),BRASS)
	obstacles.append(Rect2(-2.56,1.36,1.4,1.18))
	var tin := post(chest,Vector3(-0.14,0.8,0),0.15,0.38,TEAL)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = preload("res://assets/concept/props_tea_tin_v1.png")
	paint.uv1_scale = Vector3(0.26,0.49,1)
	paint.uv1_offset = Vector3(0.13,0.39,0)
	tin.material_override = paint
	post(chest,Vector3(-0.14,1,0),0.16,0.04,BRASS)
	post(chest,Vector3(0.22,0.7,0),0.086,0.18,LINEN)
	post(chest,Vector3(0.22,0.793,0),0.077,0.009,DARK)
	if location == "fire":
		var june := preload("res://assets/characters/june/june_rigged_v1.glb").instantiate()
		add_child(june)
		june.position = Vector3(-2.26,-0.27,0.46)
		june.rotation.y = PI/2
		june.find_child("AnimationPlayer",true,false).play("sit")
		for i in 9:
			var pos := Vector3(-2.26,0,-1.14+i*0.78) if i < 2 else Vector3(1.38,0,-1.14+(i-2)*0.81)
			if i >= 5:
				pos = Vector3(-1.69+(i-5)*0.84,0,-2.04)
			_extra(pos,true)
		obstacles.append(Rect2(-2.16,-2.54,3.65,1.02))
	limits.position.y = -3.0
	limits.end = Vector2(1.62,5.0)

func approach_target() -> void:
	# Build a small clearance grid only when the player asks for a walk.
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-20,-25,32,53)
	grid.cell_size = Vector2.ONE * 0.2
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var start := Vector2i((Vector2(isa.position.x,isa.position.z)/0.2).round())
	var end := Vector2i((Vector2(destination.x,destination.z)/0.2).round())
	for x in range(grid.region.position.x,grid.region.end.x):
		for z in range(grid.region.position.y,grid.region.end.y):
			var id := Vector2i(x,z)
			if id != start and id != end and not _clear(Vector3(x*0.2,0,z*0.2)):
				grid.set_point_solid(id)
	path.clear()
	for point in grid.get_point_path(start,end):
		path.append(Vector3(point.x,0,point.y))
	path.append(destination)


func start_conversation() -> void:
	if in_dialogue or isa.position.distance_to(destination) > 0.94:
		return
	in_dialogue = true
	caption.hide()
	marker.hide()
	player.play("idle",0.18)
	conversation_requested.emit()

func _clear(p: Vector3) -> bool:
	var flat := Vector2(p.x,p.z)
	if not limits.has_point(flat):
		return false
	for rect in obstacles:
		if rect.has_point(flat):
			return false
	return true

func _physics_process(delta: float) -> void:
	elapsed += delta
	if boat and not shore:
		boat.position.y = base_position.y + sin(elapsed*1.3)*0.036
		boat.rotation.z = 0.012*sin(elapsed*0.88)
		if leaving:
			boat.gangway.hide()
			tether.hide()
			boat.position.z = move_toward(boat.position.z,13.0,delta*1.05)
			boat.position.x += delta*0.42
	if firelight:
		var intensity := 0.32 if morning else 1.0
		firelight.light_energy = intensity*(4.7+0.4*sin(elapsed*9)+0.28*sin(elapsed*14))
		for i in flames.size():
			var f: Node3D = flames[i]
			f.scale.y = intensity*(0.7+0.21*sin(elapsed*6+i)+0.09*sin(elapsed*15+i*3))
			f.position.y = 0.18+f.scale.y*0.5
			f.rotation.z = 0.18*sin(elapsed*4+i)
	if in_dialogue:
		return
	var dir := Vector3.ZERO
	if not path.is_empty():
		while not path.is_empty() and isa.position.distance_to(path[0]) < 0.055:
			path.remove_at(0)
		if path.is_empty():
			start_conversation()
			return
		dir = isa.position.direction_to(path[0])
	else:
		for pair in [[KEY_W,KEY_UP,Vector3.FORWARD],[KEY_S,KEY_DOWN,Vector3.BACK],[KEY_A,KEY_LEFT,Vector3.LEFT],[KEY_D,KEY_RIGHT,Vector3.RIGHT]]:
			if Input.is_physical_key_pressed(pair[0]) or Input.is_physical_key_pressed(pair[1]):
				dir += pair[2]
		dir = dir.normalized()
	if dir.length_squared() > 0.01:
		var step := dir * delta * 2.0
		if not path.is_empty() or _clear(isa.position + step):
			isa.position += step
		elif _clear(isa.position + Vector3(step.x,0,0)):
			isa.position.x += step.x
		elif _clear(isa.position + Vector3(0,0,step.z)):
			isa.position.z += step.z
		isa.rotation.y = lerp_angle(isa.rotation.y,atan2(dir.x,dir.z),minf(1,delta*9))
		if player.current_animation != "walk":
			player.play("walk",0.2)
	elif player.current_animation != "idle":
		player.play("idle",0.2)
	marker.scale = Vector3.ONE * (1.0 + 0.045 * sin(elapsed*3))
	var near := isa.position.distance_to(destination) < 0.94
	caption.text = PLACE[location] + "    /    " + ("E to continue" if near else "Walk to the ring with WASD or arrows")
	var aim := isa.position*0.58 + Vector3(0.1 if at_camp else 1.0,0.85,-0.85)
	var weight := minf(1,delta*1.9)
	cam.position = cam.position.lerp(aim+Vector3(-2.9,4.25,8.15),weight)
	cam.look_at((-cam.global_basis.z*8.9+cam.position).lerp(aim,weight))
