extends "res://scripts/locations/shore.gd"
## Days 12–14 share the island's movement, actor rigs and interaction ring.
const SETS := {"hall":"Merrow school hall", "cliff":"The cliff path",
	"pale":"Pim’s shore", "assembly":"The sailing vote"}
var vessel: Node3D
var foam: Node3D
var waterline := 0.0


func custom_stage() -> bool:
	return true


func place_title() -> String:
	return SETS[location]


func _environment() -> void:
	var inside := location == "hall"
	var fever := location == "pale"
	var dawn := location == "assembly"
	var sky := Color("#db9373") if fever else (Color("#d99a7c") if dawn else Color("#b7babc"))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = TEAL if inside else sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#96bcc6") if inside else (Color("#c9a6a0") if dawn else Color("#e5d9ce"))
	env.ambient_light_energy = 0.32 if inside else 0.65
	env.fog_enabled = true
	env.fog_density = 0.012 if inside else (0.026 if fever else 0.008)
	env.fog_light_color = Color("#244651") if inside else sky
	env.glow_enabled = true
	env.tonemap_exposure = 0.56 if fever else 0.94
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	# The vote is at first light: a low sun over the water at the left, as in the round 5 landing.
	sun.rotation_degrees = Vector3(-11,-118,0) if dawn else Vector3(-29,-50,0)
	sun.light_color = Color("#91bada") if inside else (Color("#ffb27a") if dawn else Color("#ffd59b"))
	sun.light_energy = 0.27 if inside else 1.05
	sun.shadow_enabled = true
	add_child(sun)


func _beach() -> void:
	destination = Vector3(-0.4,0,-1.8)
	area.limits = Rect2(-1.25,-2.25,2.45,7.3)
	if location == "hall":
		_school()
		return
	waterline = {"cliff":-9.0, "pale":-0.13, "assembly":-0.65}[location]
	var sea := PlaneMesh.new()
	sea.size = Vector2(160,160)
	sea.subdivide_width = 180
	sea.subdivide_depth = 180
	var water := piece(self,sea,Vector3(0,waterline,0),TEAL)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/harbor_water.gdshader")
	material.set_shader_parameter("dawn",1.0)
	water.material_override = material
	if location == "pale":
		_dream_beach()
		return
	for layer in 3:
		_headland(layer)
	vessel = Boat.new()
	add_child(vessel)
	vessel.build(false)
	vessel.gangway.hide()
	vessel.rotation.y = 1.12
	vessel.scale = Vector3.ONE*0.72
	if location == "cliff":
		vessel.position = Vector3(-15,waterline,-8)
		_cliffs()
	else:
		vessel.position = Vector3(3,waterline,-10)
		_vote()


func _headland(layer: int) -> void:
	var ridge := SurfaceTool.new()
	ridge.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 81:
		var x := i*1.6-72
		var z := -23.0-layer*13+3.0*sin(x*0.17+layer)
		var height := 4.0+layer*2.2+2.0*sin(x*0.23+layer*3.1)+random.randf_range(-0.52,0.52)
		height *= smoothstep(0.0,16.0,absf(x+5.0-layer*4.0))
		ridge.set_normal(Vector3(0,0.6,0.8))
		ridge.add_vertex(Vector3(x,waterline-0.8,z))
		ridge.add_vertex(Vector3(x,waterline+height,z-3.0))
	piece(self,ridge.commit(),Vector3.ZERO,TEAL.lightened(layer*0.12))


## Lamplight round 3 tiles (art/lamplight/round3/05_tiles), projected in world space so any box tiles evenly.
var _tiles := {}

func _tile(mi: MeshInstance3D, file: String, metres: float, tint := Color.WHITE) -> MeshInstance3D:
	var key := file + tint.to_html()
	if not _tiles.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load("res://assets/textures/round3/%s.png" % file)
		mat.albedo_color = tint
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3.ONE / metres
		mat.roughness = 0.92
		_tiles[key] = mat
	mi.material_override = _tiles[key]
	return mi


func _school() -> void:
	area.limits = Rect2(-0.93,-2.9,1.86,8.0)
	_tile(box(self,Vector3(0,-0.08,1.4),Vector3(13,0.16,12.8),WOOD),"floorboards",1.6,Color("#a89a92"))
	_tile(box(self,Vector3(0,3,-5.2),Vector3(13,6,0.2),Color("#63514a")),"plaster",2.4,Color("#8f7f78"))
	for i in 5:
		var x := -5.6+i*1.52
		box(self,Vector3(x,2.5,-5.05),Vector3(1.4,3.1,0.06),Color("#204854"),0.5)
		for y in [1.0,2.4,4.0]:
			box(self,Vector3(x,y,-4.97),Vector3(1.5,0.08,0.12),DARK)
		box(self,Vector3(x,2.5,-4.96),Vector3(0.06,3,0.12),DARK)
		for j in 4:
			box(self,Vector3(x+random.randf_range(-0.6,0.6),random.randf_range(1.4,1.7),-4.94),Vector3(0.055,0.05,0.02),GOLD,1.3)
	for x in [-6.0,-3.3,-0.3,4.25,6.0]:
		box(self,Vector3(x,2.9,-4.78),Vector3(0.16,5.8,0.24),DARK)
		rod(self,Vector3(x,3.6,-4.7),Vector3(x+1.6,5.4,-4.7),0.1,WOOD)
	for i in 17:
		box(self,Vector3(-5.8+i*0.72,0.5,-4.85),Vector3(0.7,1.0,0.1),WOOD.darkened(0.28))
	for side in [-1,1]:
		_tile(box(self,Vector3(6.3*side,2.8,0),Vector3(0.2,5.6,14),TEAL),"plaster",2.4,Color("#4f7f80"))
		for i in 6:
			var bench := group(self,Vector3(side*3.15,0,-1.6+i*1.3))
			box(bench,Vector3(0,0.47,0),Vector3(4.1,0.11,0.49),WOOD.lightened(0.14))
			for x in [-1.7,1.7]:
				box(bench,Vector3(x,0.22,0),Vector3(0.14,0.45,0.38),WOOD)
			box(bench,Vector3(0,0.22,0),Vector3(3.5,0.09,0.08),DARK)
	var board := group(self,Vector3(2.1,2.2,-4.91))
	box(board,Vector3.ZERO,Vector3(2.8,2.25,0.12),WOOD)
	box(board,Vector3(0,0,0.07),Vector3(2.62,2.08,0.04),DARK)
	box(board,Vector3(0,0,0.11),Vector3(0.86,1.36,0.02),LINEN)
	for i in 17:
		box(board,Vector3(-0.04,0.52-i*0.066,0.13),Vector3(random.randf_range(0.38,0.62),0.012,0.01),WOOD)
	round_piece(board,Vector3(0,0.63,0.15),Vector3.ONE*0.055,BRASS)
	box(self,Vector3(2,0.83,-4.4),Vector3(3.1,0.14,0.8),WOOD)
	for x in [0.65,3.35]:
		box(self,Vector3(x,0.4,-4.4),Vector3(0.16,0.8,0.6),DARK)
	var lamp := group(self,Vector3(1.24,0.92,-4.25))
	post(lamp,Vector3(0,0.09,0),0.18,0.18,BRASS,0.1)
	round_piece(lamp,Vector3(0,0.35,0),Vector3(0.21,0.4,0.21),GOLD,5)
	post(lamp,Vector3(0,0.57,0),0.13,0.06,BRASS)
	light(lamp,Vector3(0,0.55,0.28),GOLD,6,7)
	_slate()
	_extra(Vector3(-1.6,0,-1.6),true,"Matti").rotation.y = 1.2


## The school slate, chalked with the day of the vote.
func _slate() -> void:
	var slate := group(self,Vector3(-2.3,1.25,-4.3))
	box(slate,Vector3.ZERO,Vector3(2.5,1.5,0.1),WOOD)
	box(slate,Vector3(0,0,0.06),Vector3(2.32,1.32,0.03),Color("#2b3532"))
	box(slate,Vector3(0,-0.8,0.12),Vector3(2.5,0.06,0.16),WOOD)
	for x in [-1.0,1.0]:
		rod(slate,Vector3(x,0.9,-0.05),Vector3(x*1.05,-1.25,0.35),0.035,WOOD)
		rod(slate,Vector3(x,0.9,-0.08),Vector3(x*1.05,-1.25,-0.5),0.03,WOOD.darkened(0.2))
	var chalk := Label3D.new()
	chalk.text = "THURSDAY\nAt first light"
	chalk.pixel_size = 0.0055
	chalk.modulate = Color("#e9e2d2")
	chalk.outline_size = 0
	chalk.position = Vector3(0,0.12,0.085)
	slate.add_child(chalk)
	for i in 3:
		box(slate,Vector3(-0.9+i*0.06,-0.74,0.17),Vector3(0.05,0.018,0.018),Color("#efe9dc"))


func _dream_beach() -> void:
	var sand := Color("#e3c5b1")
	_tile(box(self,Vector3(0,-0.35,7),Vector3(60,0.7,22),sand),"wet_sand",4.0,Color(1.45,1.3,1.25))
	foam = group(self,Vector3(0,0,-4))
	for i in 65:
		round_piece(foam,Vector3(i*0.48-15,0,0.18*sin(i*0.42)),Vector3(1.6,0.05,random.randf_range(0.34,0.68)),Color("#ffe8c7"),0.38)
	for i in 35:
		var edge := Vector3(i*0.6-10,0.004,random.randf_range(-3.9,-3.62))
		round_piece(self,edge,Vector3(1.8,0.012,random.randf_range(0.65,1.2)),Color("#c39881"))
	for i in 66:
		var p := Vector3(random.randf_range(-6,6),0.03,random.randf_range(-3.6,5))
		if i < 16:
			p = Vector3(i%8*0.24-1.4,0.03,-2.65-0.55*floori(i/8.0))
		var shell := group(self,p)
		shell.rotation.y = random.randf_range(-PI,PI)
		for rib in 5:
			var angle := (rib-2)*0.33
			round_piece(shell,Vector3(sin(angle)*0.06,0,cos(angle)*0.06),Vector3(0.062,0.072,0.18),
				Color("#f5b594").lightened(0.07*rib)).rotation.y = angle
	_extra(Vector3(0.65,0,-2.8),true,"Pim").rotation.y = -0.6
	round_piece(self,Vector3(-6,1.6,-23),Vector3.ONE*3.1,Color("#ffb275"),3)
	light(self,Vector3(-3,1,-5),Color("#ff9859"),2,10)


func _cliffs() -> void:
	area.limits = Rect2(-1.0,-2.5,1.94,7.6)
	_tile(box(self,Vector3(5,-5,3),Vector3(13,10,20),Color("#635748")),"cliff",3.0,Color("#b8a898"))
	var trail := SurfaceTool.new()
	trail.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 40:
		var z := i*0.4-6.5
		for side in [-1,1]:
			trail.set_normal(Vector3.UP)
			trail.add_vertex(Vector3(0.13*sin(z)+side*random.randf_range(0.83,1.12),0.012,z))
		for side in [-1,1]:
			var x: float = side*random.randf_range(1.25,1.6)
			_tile(round_piece(self,Vector3(x,-1.98,z),Vector3(1.4,4.1,1.6),Color("#55504b")),"cliff",2.0,Color("#a39588"))
			for j in 6:
				var root := Vector3(x+random.randf_range(-0.13,0.13),0.04,z+random.randf_range(-0.2,0.2))
				rod(self,root,root+Vector3(-0.26,random.randf_range(0.15,0.48),0.07),0.009,BRASS.lightened(random.randf_range(0,0.3)))
	piece(self,trail.commit(),Vector3.ZERO,Color("#97775b"))
	_scatter(1.25)
	for i in 26:
		round_piece(self,Vector3(random.randf_range(2.4,6),0,random.randf_range(-7,9)),Vector3(3,random.randf_range(1,4),3),TEAL.darkened(0.38))
	_extra(Vector3(0.32,0,-3.1),false,"Femi").rotation.y = -0.52


func _scatter(width: float, near := -4.0) -> void:
	for i in 180:
		var at := Vector3(random.randf_range(-width,width),0.017,random.randf_range(near,6))
		var size := random.randf_range(0.04,0.24)
		var stone := round_piece(self,at,Vector3(size,0.02+size*0.12,size*0.58),WOOD.lightened(random.randf_range(0.12,0.38)))
		stone.rotation.y = random.randf_range(-PI,PI)


## The sailing vote at first light, staged from the Lamplight round 5 landing (round5/04_places/landing.png):
## a plank landing off the beach, the Linnet moored along its right edge, the fuel key on an
## upturned bucket, a caged lantern, and pots, barrels and nets at the left edge.
func _vote() -> void:
	_scatter(7.0,-1.3)
	box(self,Vector3(0,-0.5,6.1),Vector3(24,1,15),Color("#957e68"))
	# The landing: wet boards from the sand out over the water, on pilings.
	_tile(box(self,Vector3(0,-0.06,-4.4),Vector3(7.6,0.14,6.4),WOOD),"floorboards",1.0,Color("#857a72"))
	for i in 9:
		for side in [-3.75, 3.75]:
			post(self,Vector3(side,-0.9,-1.4-i*0.75),0.13,1.4 if i % 2 == 0 else 1.1,DARK.lightened(0.15))
	for i in 10:
		post(self,Vector3(-3.6+i*0.8,-0.9,-7.55),0.13,1.25,DARK.lightened(0.15))
	rod(self,Vector3(-3.75,0.45,-1.4),Vector3(-3.75,0.45,-7.4),0.035,WOOD.darkened(0.2))
	# The Linnet alongside, held by a line to a mooring post.
	vessel.position = Vector3(5.5,waterline,-5.2)
	vessel.rotation.y = 0.0
	vessel.scale = Vector3.ONE*0.78
	post(self,Vector3(3.45,0.3,-2.2),0.17,0.75,WOOD)
	rod(self,Vector3(3.45,0.62,-2.2),Vector3(4.7,1.05,-2.9),0.03,LINEN.darkened(0.25))
	# Caged lantern on a pole at the boat, lit against the dawn.
	post(self,Vector3(3.45,0.9,-5.8),0.05,1.9,WOOD)
	box(self,Vector3(3.45,1.95,-5.8),Vector3(0.16,0.24,0.16),GOLD,2.4)
	light(self,Vector3(3.45,1.95,-5.65),Color("#ffb75e"),1.4,4.5)
	# Pots, barrels and nets at the left edge.
	for i in 4:
		box(self,Vector3(-3.2+(i%2)*0.55,0.2+(i/2)*0.42,-6.6+(i%2)*0.2),Vector3(0.5,0.4,0.5),Color("#7a5a3e"))
	for i in 3:
		post(self,Vector3(-3.25,0.3,-3.6-i*0.62),0.24,0.6,WOOD.lightened(0.12),0.21)
	round_piece(self,Vector3(-3.1,0.1,-1.9),Vector3(1.0,0.22,0.8),Color("#6e6249"))
	var people := ["Delphine","Oskar","Rafa","Bram","Pim"]
	for i in people.size():
		var at := Vector3((i-2)*1.25,0,-3.75+abs(i-2)*0.68)
		_extra(at,false,people[i]).rotation.y = atan2(-at.x,-1.4-at.z)
	_extra(Vector3(2.6,0,-1.9),false,"Femi").rotation.y = -1.4
	for i in OKONJO_CHILDREN.size():
		var child := _extra(Vector3(1.9+i*0.57,0,-1.2),false,OKONJO_CHILDREN[i])
		child.rotation.y = -1.95
		child.find_child("AnimationPlayer",true,false).play("idle")
	# The fuel key on the upturned bucket: dull galvanized steel, rust at the rim, brass key teeth left.
	post(self,Vector3(0,0.2,-2.86),0.25,0.4,Color("#6c6c66"),0.2)
	post(self,Vector3(0,0.015,-2.86),0.265,0.03,Color("#7a4a2c"))
	box(self,Vector3(0.03,0.41,-2.86),Vector3(0.2,0.025,0.03),GOLD,1.2)
	round_piece(self,Vector3(0.16,0.415,-2.86),Vector3(0.09,0.02,0.07),GOLD,1.2)
	box(self,Vector3(-0.07,0.41,-2.84),Vector3(0.03,0.025,0.03),GOLD,1.2)


func _follow_isa(delta: float) -> void:
	if location == "cliff":
		CameraMoves.follow(cam,isa.position*0.62+Vector3(-2.3,-1.6,-1.6),Vector3(4.0,7.6,7.4),delta)
	elif location == "pale":
		CameraMoves.follow(cam,isa.position*0.64+Vector3(0,0.55,-1.7),Vector3(-1.4,2.2,5.9),delta)
	else:
		CameraMoves.follow(cam,isa.position*0.55+Vector3(0,0.94,-1.5),Vector3(-0.6,3.2,8.3),delta)


func _physics_process(delta: float) -> void:
	super(delta)
	if vessel:
		vessel.position.y = waterline + 0.055*sin(elapsed*1.4)
		vessel.rotation.z = 0.025*sin(elapsed*1.2)
	if foam:
		foam.position.z = -4.0+0.28*sin(elapsed*1.4)
