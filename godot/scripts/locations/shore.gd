extends "res://scripts/locations/set_pieces.gd"
const Boat := preload("res://scripts/locations/linnet.gd")
const ISA := preload("res://assets/characters/isa/isa_mixamo_v2.glb")
signal conversation_requested
var caller := ""
var encounter := ""
var has_tea := false
var tea_lid: Node3D
var dose: Node3D
var location := "dream"
var in_dialogue := false
var path: PackedVector3Array
var marker: MeshInstance3D
const INTERIORS := ["shed","eight","watch","watchDawn","side","hand","leanto"]
const PLACE := {
	"shed":"The net shed", "eight":"The bedside evening", "watch":"Keeping watch",
	"watchDawn":"First light in the shed", "hand":"The night caller", "side":"Beside Tomas", "leanto":"Rafa's lean-to",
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
	at_camp = location in INTERIORS or location in ["fire","night","morning","pim"]
	shore = at_camp or location == "linnet"
	morning = location in ["morning","dawn","watchDawn"]
	_environment()
	if location in INTERIORS:
		_shelter()
	elif shore:
		_beach()
	else:
		_quay()
	if not at_camp and location != "dawn":
		boat = Boat.new()
		add_child(boat)
		boat.build(shore)
		base_position = Vector3(4.3,-0.6,-0.6) if shore else Vector3(4.72,-0.87,BERTH_SHIFT if location == "gangway" else 0.0)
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
	cam.fov = 42 if location in INTERIORS else 47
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
	if location in INTERIORS and location != "leanto":
		return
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
		destination = Vector3(-0.4,0,1.8)
	if location == "dawn":
		destination = Vector3(0.63,0,-1)
	if location == "gangway":
		_gangway_scene()

	if location == "quay":
		_extra(Vector3(-0.85,0,0.7),false,"Ilse").rotation.y = 0
		obstacles.append(Rect2(-1.3,0.2,0.9,1))
	if not morning:
		for i in 35:
			var x := random.randf_range(-2.42,0.91)
			var z := random.randf_range(-17,-5.1)
			_extra(Vector3(x,0,z),false)


const CAST := {
	"Delphine":"res://assets/characters/delphine/delphine_rigged_v1.glb",
	"Bram":"res://assets/characters/bram/bram_rigged_v1.glb",
	"Rafa":"res://assets/characters/rafa/rafa_rigged_v1.glb",
	"Oskar":"res://assets/characters/oskar/oskar_rigged_v1.glb",
	"Ilse":"res://assets/characters/ilse/ilse_rigged_v1.glb",
	"Grace":"res://assets/characters/grace/grace_rigged_v1.glb",
	"Pim":"res://assets/characters/pim/pim_rigged_v1.glb",
	"Matti":"res://assets/characters/matti/matti_rigged_v1.glb",
	"Alto":"res://assets/characters/alto/alto_rigged_v1.glb",
	"Apprentice":"res://assets/characters/apprentice/apprentice_rigged_v1.glb",
	"Bass":"res://assets/characters/bass/bass_rigged_v1.glb",
	"Diver":"res://assets/characters/diver/diver_rigged_v1.glb",
	"Fisher":"res://assets/characters/fisher/fisher_rigged_v1.glb",
	"Mender":"res://assets/characters/mender/mender_rigged_v1.glb"
}
# Background islanders: the six Lamplight extras built from their sheets, plus four of the repaints for variety.
const CROWD := ["alto/alto_rigged_v1","apprentice/apprentice_rigged_v1","bass/bass_rigged_v1",
	"diver/diver_rigged_v1","fisher/fisher_rigged_v1","mender/mender_rigged_v1",
	"crowd/crowd_a_v1","crowd/crowd_b_v1","crowd/crowd_c_v1","crowd/crowd_d_v1"]

func _islander(person: Node3D, role: String, seated: bool) -> void:
	var scene := load(CAST[role]) as PackedScene
	var model := scene.instantiate() as Node3D
	person.add_child(model)
	person.name = role
	var animation := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var clip := "sit" if seated else "talk"
	if seated:
		model.position.y = -0.38
		rod(person,Vector3(-0.38,0.21,0),Vector3(0.38,0.21,0),0.21,WOOD)
	elif role == "Bram" and location == "eight":
		clip = "conduct"
		var sk := model.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
		var grip := BoneAttachment3D.new()
		sk.add_child(grip)
		grip.bone_name = "RightHand"
		rod(grip,Vector3(0,0.06,-0.07),Vector3(0,0.06,0.27),0.014,WOOD)
		round_piece(grip,Vector3(0,0.06,0.28),Vector3(0.08,0.04,0.12),BRASS)
	animation.play(clip,-1,0.94)
	if seated:
		animation.seek(random.randf_range(0,2.9),true)


func _extra(pos: Vector3, seated: bool, role := "") -> Node3D:
	var person := group(self,pos)
	person.rotation.y = atan2(-0.4-pos.x, -pos.z) if seated else random.randf_range(-PI,PI)
	if role in CAST:
		_islander(person,role,seated)
		return person
	var model := (load("res://assets/characters/%s.glb" % CROWD[random.randi_range(0,CROWD.size()-1)]) as PackedScene).instantiate() as Node3D
	person.add_child(model)
	if seated:
		model.position.y = -0.38
		rod(person,Vector3(-0.38,0.21,0),Vector3(0.38,0.21,0),0.21,WOOD)
	var animation := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var clip := "sit" if seated else ("talk" if random.randf() < 0.35 else "idle")
	animation.play(clip,-1,random.randf_range(0.82,1.08))
	animation.seek(random.randf_range(0,2.5),true)
	return person


func _gangway_scene() -> void:
	# Matti asks the clerk to board Grace's family in his place while her children climb past.
	var z := BERTH_SHIFT
	destination = Vector3(-0.95,0,-1.15+z)
	var matti := _extra(Vector3(0.3,0,-3.05+z),false,"Matti")
	matti.rotation.y = -2.2
	var clerk := _extra(Vector3(-0.55,0,-3.35+z),false,"Rafa")
	clerk.rotation.y = 1.0
	var list := group(clerk,Vector3(0.05,1.02,0.3))
	box(list,Vector3.ZERO,Vector3(0.24,0.012,0.32),LINEN)
	for i in 6:
		box(list,Vector3(0,0.008,-0.11+i*0.045),Vector3(0.17,0.002,0.008),DARK)
	list.rotation.x = -0.5
	var grace := _extra(Vector3(-0.05,0,-1.7+z),false,"Grace")
	grace.rotation.y = PI/2
	grace.find_child("AnimationPlayer",true,false).play("idle")
	# Grace's children: temporary small islanders until their concept art arrives.
	for i in 2:
		var x := 0.95+i*0.55
		var child := group(self,Vector3(x,0.01+0.171*(x-0.52),-2.1+z+(i-0.5)*0.24))
		child.rotation.y = PI/2
		var kid := (load("res://assets/characters/crowd/child_%s_v1.glb" % ["a","b"][i]) as PackedScene).instantiate()
		child.add_child(kid)
		kid.find_child("AnimationPlayer",true,false).play("walk",-1,0.45)
	obstacles.append(Rect2(-1.0,-3.8+z,1.8,1.2))
	obstacles.append(Rect2(-0.45,-2.1+z,0.8,0.8))


# At the gangway the Linnet lies further along the quay so the scene sits between lamp posts.
const BERTH_SHIFT := 2.9

func _line() -> void:
	var shift := BERTH_SHIFT if location == "gangway" else 0.0
	tether = group(self,Vector3(0,0,shift))
	if shift > 0:
		post(tether,Vector3(1.29,0.31,-3.7),0.19,0.62,DARK)
		post(tether,Vector3(1.29,0.61,-3.7),0.25,0.13,BRASS)
		obstacles.append(Rect2(0.88,-3.7+shift-0.42,0.82,0.84))
	tether.name = "SternLine"
	var prev := Vector3(1.29,0.48,-3.7)
	for i in range(1,13):
		var t := i/12.0
		var end := Vector3(1.29+2.24*t,0.48-0.36*sin(PI*t),-3.7+0.36*t)
		rod(tether,prev,end,0.036,Color("#dfaa61"))
		prev = end
	light(tether,Vector3(1.67,1.55,-3.95),GOLD,1.25,3.2)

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
	firelight.shadow_enabled = location != "pim"
	for i in range(2,6):
		var bed := group(self,Vector3(-3.05+i*0.83,0,-4.58))
		bed.rotation.y = random.randf_range(-0.16,0.16)
		if location == "pim" and i == 3:
			_pim(bed)
			continue
		box(bed,Vector3(0,0.09,0),Vector3(0.75,0.18,1.96),[TEAL,WOOD,LINEN][i%3])
		rod(bed,Vector3(-0.42,0.24,-0.77),Vector3(0.42,0.24,-0.77),0.17,LINEN)
	if location == "pim":
		destination = Vector3(-0.66,0,-2.97)
	for x in [-2.26,1.38]:
		rod(self,Vector3(x,0.2,-1.39),Vector3(x,0.2,0.96),0.22,WOOD)
		obstacles.append(Rect2(x-0.45,-1.6,0.9,2.85))
	var chest := group(self,Vector3(-1.86,0,1.95))
	box(chest,Vector3(0,0.29,0),Vector3(0.81,0.58,0.62),WOOD)
	box(chest,Vector3(0,0.58,0),Vector3(0.88,0.06,0.68),BRASS)
	obstacles.append(Rect2(-2.56,1.36,1.4,1.18))
	_tea_tin(chest,Vector3(-0.14,0.8,0),1.0)
	post(chest,Vector3(0.22,0.7,0),0.086,0.18,LINEN)
	post(chest,Vector3(0.22,0.793,0),0.077,0.009,DARK)
	if location == "fire":
		var june := preload("res://assets/characters/june/june_mixamo_v1.glb").instantiate()
		add_child(june)
		june.position = Vector3(-2.26,0.06,0.46)
		june.rotation.y = PI/2
		june.find_child("AnimationPlayer",true,false).play("sit")
		for i in 9:
			var pos := Vector3(-2.26,0,-1.14+i*0.78) if i < 2 else Vector3(1.38,0,-1.14+(i-2)*0.81)
			if i >= 5:
				pos = Vector3(-1.69+(i-5)*0.84,0,-2.04)
			_extra(pos,true,["Delphine","Bram","Oskar","Rafa","","","","",""][i])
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
	if location == "linnet":
		_engine_visit()
	if location == "pim":
		isa.rotation.y = PI
		cam.position = Vector3(-2.15,2.18,-1.24)
		cam.look_at(Vector3(-0.65,0.45,-4.18))
	if location in INTERIORS:
		cam.position = Vector3(-1.9,3.25,5.35)
		cam.look_at(Vector3(-0.24,0.82,-1.25))
	if encounter in ["teaAsk","teaSteal"]:
		cam.position = Vector3(-0.46,2.24,2.65)
		cam.look_at(Vector3(-2.03,0.76,-0.94))
		if encounter == "teaAsk" and has_tea:
			var lift := tea_lid.create_tween().set_trans(Tween.TRANS_SINE)
			lift.tween_property(tea_lid,"position:y",0.52,0.32)
			lift.tween_property(tea_lid,"position:x",0.36,0.26)
			lift.tween_property(tea_lid,"position:y",-0.17,0.3)
			lift.tween_callback(_hand_dose)
	caption.hide()
	marker.hide()
	player.play("idle",0.18)
	if location == "watchDawn":
		kneel_by("June")
	conversation_requested.emit()

func _grip(actor: Node3D) -> BoneAttachment3D:
	var sk := actor.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var grip := BoneAttachment3D.new()
	sk.add_child(grip)
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("RightHand"):
			grip.bone_idx = i
			break
	return grip


func _reach(actor: Node3D) -> Node:
	var arm := preload("res://addons/gamekit/staging/reach.gd").new()
	actor.find_children("*","Skeleton3D",true,false)[0].add_child(arm)
	return arm


func _hand_dose() -> void:
	# Delphine scoops a twist of tea from the tin, crosses to Isa and puts it in her palm.
	var delphine := get_node_or_null("Delphine") as Node3D
	if delphine == null:
		return
	var anim := delphine.find_child("AnimationPlayer",true,false) as AnimationPlayer
	var hers := _grip(delphine)
	dose = group(hers,Vector3(0,0.07,0.03))
	dose.name = "Dose"
	round_piece(dose,Vector3.ZERO,Vector3(0.1,0.07,0.1),LINEN.lightened(0.1))
	rod(dose,Vector3(0,0.03,0),Vector3(0,0.1,0),0.016,LINEN.darkened(0.12))
	# Meet across the camera's view so the hands read in profile, not behind Isa.
	var across := cam.global_basis.x
	across.y = 0
	var spot := isa.position + across.normalized()*0.72
	var face := spot.direction_to(isa.position)
	var turn := isa.create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_property(isa,"rotation:y",atan2(-face.x,-face.z),0.5)
	var walk := delphine.create_tween().set_trans(Tween.TRANS_SINE)
	walk.tween_callback(anim.play.bind("walk",0.2))
	walk.tween_property(delphine,"rotation:y",atan2(face.x,face.z),0.25)
	walk.tween_property(delphine,"position",spot,delphine.position.distance_to(spot)/1.1)
	walk.tween_callback(anim.play.bind("idle",0.2))
	var give := _reach(delphine)
	var take := _reach(isa)
	var meet := (spot + isa.position)*0.5 + Vector3.UP*1.0
	give.target = meet
	take.target = meet + Vector3.UP*0.02
	walk.tween_property(give,"weight",1.0,0.55)
	walk.parallel().tween_property(take,"weight",1.0,0.6)
	walk.tween_callback(func():
		dose.reparent(_grip(isa),false)
		dose.position = Vector3(0,0.07,0.03))
	walk.tween_interval(0.25)
	walk.tween_property(give,"weight",0.0,0.6)
	walk.parallel().tween_property(take,"weight",0.35,0.7)
	walk.tween_callback(anim.play.bind("talk",0.3))


func kneel_by(sleeper: String) -> void:
	var bed := get_node_or_null(NodePath(sleeper)) as Node3D
	if location not in ["eight","watchDawn"] or bed == null or isa.has_meta("kneeling"):
		return
	# Kneel at the sleeper's side, level with the chest; June's right side is Tomas's bed.
	var side := -1.0 if sleeper == "June" else 1.0
	var spot := Vector3(bed.position.x+side*0.64,0,bed.position.z-0.36)
	var pose := preload("res://addons/gamekit/staging/kneel_pose.gd").new()
	isa.set_meta("kneeling",true)
	isa.find_children("*","Skeleton3D",true,false)[0].add_child(pose)
	var touch := _reach(isa)
	touch.target = bed.to_global(Vector3(side*0.1,0.36,-0.42))
	var toward := isa.position.direction_to(spot)
	isa.rotation.y = atan2(toward.x,toward.z)
	player.play("walk",0.15)
	var move := isa.create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(isa,"position",spot,isa.position.distance_to(spot)/2.0)
	move.tween_callback(player.play.bind("idle",0.16))
	move.tween_property(isa,"rotation:y",-side*PI/2,0.3)
	move.tween_property(pose,"weight",1.0,0.54)
	move.parallel().tween_property(isa,"position:y",-0.44,0.54)
	# Then a hand on the quilt over the sleeper's hands.
	move.tween_property(touch,"weight",0.9,0.8)
	var view := Vector3(bed.position.x+side*0.3,0.4,spot.z-0.05)
	# Bram conducts just right of Grace's bed, so frame her from the left.
	var offset := Vector3(-0.7 if sleeper == "Grace" else side*0.5,1.85,2.6)
	var camera_move := cam.create_tween().set_trans(Tween.TRANS_SINE)
	camera_move.tween_property(cam,"position",view+offset,1.25)
	camera_move.parallel().tween_property(cam,"rotation",Basis.looking_at(-offset).get_euler(),1.25)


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
		var intensity := 0.32 if morning or encounter == "nine" else 1.0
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

func _shelter() -> void:
	var lean := location == "leanto"
	limits = Rect2(-3.4,-0.3,5.45,5.3)
	destination = Vector3(-0.4,0,0.45)
	for i in 36:
		box(self,Vector3(0,-0.07,6.6-i*0.32),Vector3(13,0.14,0.314),WOOD.darkened(random.randf_range(0.05,0.38)))
	if not lean:
		box(self,Vector3(0,5.5,-3.92),Vector3(13,5.2,0.19),DARK)
		for side in [-1,1]:
			box(self,Vector3(side*5.15,3.4,0.5),Vector3(0.18,7,9),WOOD.darkened(0.45))
			for z in [-3.6,-1.1,1.4,3.9]:
				box(self,Vector3(side*4.95,2.7,z),Vector3(0.23,5.4,0.23),DARK)
			for i in 3:
				var barrel := group(self,Vector3(side*(4.26-0.48*(i%2)),0,1.4+i*0.86))
				post(barrel,Vector3.UP*0.49,0.43,0.98,WOOD)
				for h in [0.14,0.84]:
					post(barrel,Vector3.UP*h,0.45,0.09,DARK)
				for j in 5:
					var coil := TorusMesh.new()
					coil.inner_radius = 0.26-j*0.017
					coil.outer_radius = 0.327-j*0.017
					piece(barrel,coil,Vector3.UP*(1.0+0.05*j),BRASS)
	else:
		var canvas := box(self,Vector3(0,3.76,-2.7),Vector3(8.6,0.1,3.2),TEAL)
		canvas.rotation.x = -0.21
	light(self,Vector3(-2,2.6,3.7),Color("#99d5e8"),1.8,5)
	for i in 40:
		var x := -6.4+i*0.32
		if lean and absf(x)>2.8:
			continue
		var plank := WOOD.darkened(random.randf_range(0.18,0.48))
		box(self,Vector3(x,0.66,-4),Vector3(0.313,1.32,0.14),plank)
		if absf(x)<1.1:
			box(self,Vector3(x,2.1,-4.1),Vector3(0.32,1.6,0.1),GOLD if morning else Color("#6396a6"),0.33 if morning else 0.22)
		else:
			box(self,Vector3(x,2.96,-4),Vector3(0.313,3.28,0.14),plank)
	for x in [-3.9,-1.14,1.14,3.9]:
		box(self,Vector3(x,2.25,-3.8),Vector3(0.18,4.5,0.24),DARK)
	for y in [1.32,2.85,3.65]:
		box(self,Vector3(0,y,-3.83),Vector3(12,0.14,0.22),DARK)
	for side in [-1,1]:
		for i in 13:
			for direction in [-1,1]:
				var x: float = side*(1.25+i*0.26)
				var length := minf(1.98,(12-i if direction==1 else i)*0.46)
				if length>0:
					rod(self,Vector3(x,3.52,-3.49),Vector3(x+side*direction*length*0.55,3.52-length,-3.42),0.013,BRASS)
		for i in 8:
			round_piece(self,Vector3(side*(1.25+i*0.44),3.52,-3.48),Vector3.ONE*0.13,LINEN)
	var lamp := group(self,Vector3(-0.45,2.67,-1.65))
	post(lamp,Vector3.UP,0.021,2,DARK)
	post(lamp,Vector3.ZERO,0.47,0.24,BRASS,0.09)
	post(lamp,Vector3.DOWN*0.19,0.114,0.21,GOLD,0.114,5)
	light(lamp,Vector3.DOWN*0.39,GOLD,2.2 if location=="watch" else 6.7,6)
	light(self,Vector3(0,1.9,-3.25),GOLD if morning else Color("#92d6ec"),1.55 if morning else 1.1,5)
	if not lean:
		_rules_door()
	if lean:
		_extra(Vector3(-0.45,0,-1.6),false,"Rafa").rotation.y = 0
		box(self,Vector3(-0.4,0.8,-0.77),Vector3(2.5,0.12,0.82),WOOD)
		for x in [-1.42,0.62]:
			box(self,Vector3(x,0.39,-0.77),Vector3(0.14,0.78,0.67),DARK)
		box(self,Vector3(-0.4,0.88,-0.77),Vector3(1,0.03,0.72),TEAL)
		box(self,Vector3(-0.4,0.9,-0.77),Vector3(0.46,0.02,0.61),LINEN)
		for i in 11:
			box(self,Vector3(-0.42,0.914,-1+i*0.042),Vector3(random.randf_range(0.17,0.35),0.005,0.009),DARK)
		obstacles.append(Rect2(-1.92,-1.5,3,1.45))
		return
	for i in 3:
		_sleeper(Vector3(-1.8+i*1.8,0,-1.8),i)
	if encounter == "teaSteal":
		_apron()
		return
	if location == "hand":
		_extra(Vector3(-1.2,0,-0.2),true,caller).rotation.y = 0.55
	elif location in ["watch","watchDawn","side"]:
		_sleeper(Vector3(-2.55,0,-1.8),3)
		destination.x = -1.8
	else:
		_extra(Vector3(-2.83,0,-1.28),location=="eight","Delphine").rotation.y = 1.1
		post(self,Vector3(-2.22,0.24,-0.86),0.21,0.48,WOOD)
		post(self,Vector3(-2.105,0.463,-0.86),0.29,0.036,WOOD)
		_tea_tin(self,Vector3(-2.22,0.614,-0.86),0.7)
		if location=="eight":
			_extra(Vector3(3.45,0,-2.35),false,"Bram").rotation.y = -1.25
			# Bram's choir: four voices that can't agree on a key.
			for i in 4:
				_extra(Vector3(3.36,0,0.25+i*0.86),false,["Alto","Bass","Apprentice","Mender"][i]).rotation.y = -2.45
		else:
			destination.x = -2.2


func _rules_door() -> void:
	# The shed door with Bram's chalked camp rules (night_eleven.json, "eight").
	var door := group(self,Vector3(2.52,0,-3.66))
	door.name = "RulesDoor"
	box(door,Vector3(0,1.03,0),Vector3(1.06,2.06,0.06),WOOD.darkened(0.5))
	for x in [-0.36,0,0.36]:
		box(door,Vector3(x,1.03,0.035),Vector3(0.012,2.0,0.012),DARK)
	for y in [0.3,1.75]:
		box(door,Vector3(0,y,0.04),Vector3(1.0,0.09,0.03),WOOD.darkened(0.3))
	post(door,Vector3(0.46,0.95,0.07),0.03,0.05,BRASS)
	var chalk := Label3D.new()
	chalk.text = "CAMP RULES\n\n1. NOBODY GOES IN\nWITHOUT A CALLER\n2. HOLD A SLEEPER'S HAND,\nARRIVE WHERE THEY ARE\n3. SAY THEIR NAME WHEN\nTHE SUN CLEARS THE WATER\n4. TURN THEM EVERY\nTWO HOURS\n5. THE DREAM TAKES WHAT\nYOU NEVER SAID ALOUD"
	chalk.position = Vector3(0.02,1.12,0.075)
	chalk.font_size = 34
	chalk.outline_size = 0
	chalk.pixel_size = 0.00175
	chalk.line_spacing = -2
	chalk.modulate = Color(0.93,0.92,0.86,0.82)
	chalk.shaded = true
	chalk.double_sided = false
	chalk.rotation.z = -0.025
	door.add_child(chalk)

const SLEEPERS := {
	"Tomas":"res://assets/characters/sleepers/sleeper_tomas_v1.glb",
	"Ilse":"res://assets/characters/sleepers/sleeper_ilse_v1.glb",
	"Grace":"res://assets/characters/sleepers/sleeper_grace_v1.glb",
	"June":"res://assets/characters/sleepers/sleeper_june_v1.glb",
	"Pim":"res://assets/characters/sleepers/sleeper_pim_v1.glb"
}

func _asleep(bed: Node3D, who: String, pace: float) -> void:
	# Posed islander under a cloth-simulated quilt (tools/chars/make_sleeper.py).
	var body := (load(SLEEPERS[who]) as PackedScene).instantiate() as Node3D
	bed.add_child(body)
	var quilt := body.find_child("Quilt",true,false) as MeshInstance3D
	var breath := quilt.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	breath.tween_property(quilt,"scale:y",1.045,pace)
	breath.tween_property(quilt,"scale:y",1.0,pace*1.2)


func _sleeper(at: Vector3, index: int) -> void:
	var bed := group(self,at)
	bed.name = ["Tomas","Ilse","Grace","June"][index]
	box(bed,Vector3(0,0.045,0),Vector3(0.75,0.09,1.95),LINEN)
	round_piece(bed,Vector3(0,0.11,-0.76),Vector3(0.6,0.13,0.38),LINEN.lightened(0.08))
	_asleep(bed,bed.name,1.75+index*0.15)


func _tea_tin(parent: Node3D, at: Vector3, size: float) -> void:
	var container := group(parent,at)
	container.scale = Vector3.ONE*size
	var tin := post(container,Vector3.ZERO,0.15,0.38,TEAL)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = preload("res://assets/concept/props_tea_tin_v1.png")
	paint.uv1_scale = Vector3(0.26,0.49,1)
	paint.uv1_offset = Vector3(0.13,0.39,0)
	tin.material_override = paint
	post(container,Vector3.UP*0.182,0.154,0.024,BRASS)
	post(container,Vector3.UP*0.196,0.132,0.008,DARK)
	for i in 17:
		var leaf := box(container,Vector3(sin(i*4.1)*0.08,0.205,cos(i*1.86)*0.08),Vector3(0.038,0.012,0.014),WOOD.lightened(0.14))
		leaf.rotation.y = i*2.4
	tea_lid = post(container,Vector3.UP*0.212,0.16,0.04,BRASS)


func _apron() -> void:
	destination.x = -2.36
	var hook := group(self,Vector3(-2.69,0,-0.78))
	box(hook,Vector3(0,0.86,0),Vector3(0.11,1.72,0.12),WOOD)
	rod(hook,Vector3(0,1.49,0),Vector3(0,1.53,0.23),0.022,DARK)
	for side in [-1,1]:
		rod(hook,Vector3(side*0.21,1.14,0.16),Vector3(0,1.54,0.16),0.021,LINEN)
	for i in 11:
		var fold := box(hook,Vector3((i-5)*0.047,0.82,0.16+sin(i*1.75)*0.014),Vector3(0.061,0.68,0.044),LINEN.darkened(0.045*(i%3)))
		fold.rotation.z = (i-5)*0.016
	_tea_tin(hook,Vector3(0,0.9,0.27),0.6)
	box(hook,Vector3(0,0.77,0.37),Vector3(0.27,0.29,0.032),LINEN.darkened(0.14))
	light(hook,Vector3(0,1.34,0.6),GOLD,0.52,1.6)
	var delphine := _extra(Vector3(-0.72,0,-1.76),false,"Delphine")
	delphine.rotation.y = 1.72
	delphine.position.y = -0.46
	delphine.get_child(0).rotation.x = 0.14
	delphine.set_meta("kneeling",true)
	var pose := preload("res://addons/gamekit/staging/kneel_pose.gd").new()
	pose.weight = 1.0
	delphine.find_children("*","Skeleton3D",true,false)[0].add_child(pose)
	delphine.find_child("AnimationPlayer",true,false).play("idle")

func _engine_visit() -> void:
	# Cut from the beach to the aft deck, keeping the beached boat's list.
	var mechanic := _extra(Vector3.ZERO,false,"Oskar")
	mechanic.global_transform = boat.global_transform * Transform3D(Basis(Vector3.UP,1.94),Vector3(-0.74,1.04,-2.51))
	isa.global_transform = boat.global_transform * Transform3D(Basis(Vector3.UP,-0.49),Vector3(0.36,1.04,-3.56))
	var sk := isa.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var hold := preload("res://addons/gamekit/staging/hold_prop.gd").new()
	hold.target = boat.engine
	sk.add_child(hold)
	var grip := BoneAttachment3D.new()
	sk.add_child(grip)
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("RightHand"):
			grip.bone_idx = i
			break
	var torch := group(grip,Vector3(0,0.064,0))
	rod(torch,Vector3(0,-0.08,0),Vector3(0,0.14,0),0.032,DARK)
	post(torch,Vector3.UP*0.14,0.035,0.06,BRASS,0.055)
	post(torch,Vector3.UP*0.175,0.05,0.012,GOLD,0.05,3.0)
	light(boat,Vector3(0,1.96,-2.95),GOLD,1.65,3.4)
	cam.global_position = boat.to_global(Vector3(1.35,3.81,-6.62))
	cam.look_at(boat.to_global(Vector3(-0.09,1.77,-2.5)))


func _pim(bed: Node3D) -> void:
	bed.name = "Pim"
	box(bed,Vector3(0,0.09,0),Vector3(0.76,0.18,1.93),TEAL)
	round_piece(bed,Vector3(0,0.2,-0.72),Vector3(0.6,0.13,0.4),LINEN)
	_asleep(bed,"Pim",1.06)
	# Shells he holds, tipped out onto the quilt beside his hand.
	for i in 5:
		var shell := round_piece(bed,Vector3(0.2+0.05*sin(i*2.3),0.46+0.012*i,-0.28+i*0.045),Vector3(0.055,0.022,0.07),LINEN.lightened(0.05*(i%2)))
		shell.rotation.y = i*1.3
	light(bed,Vector3(-0.34,1.02,-0.36),GOLD,1.45,2.64)
