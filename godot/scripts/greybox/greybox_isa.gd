extends Node3D
## Grey-box test for Gate A: Isa walks around a plain room with a follow camera.
## WASD / arrows to walk, Shift to stroll slower, T to play the talk clip.
## Run with `-- --demo` to have Isa walk a fixed loop by herself (used for the Gate A clip).

const ISA_SCENE := "res://assets/characters/isa/isa_mixamo_v2.glb" # fallback: isa_rigged_v1.glb
const WALK_SPEED := 1.35 # m/s, an unhurried walk
const TURN_RATE := 8.0
const CAM_OFFSET := Vector3(0.0, 1.9, 3.6)
const CAM_LOOK_HEIGHT := 1.2

var isa: Node3D
var anim: AnimationPlayer
var cam: Camera3D
var demo := false
var demo_time := 0.0
var talking := 0.0


func _ready() -> void:
	demo = "--demo" in OS.get_cmdline_user_args()
	_build_room()
	isa = (load(ISA_SCENE) as PackedScene).instantiate()
	add_child(isa)
	anim = _find_anim(isa)
	if anim == null:
		push_error("Isa has no AnimationPlayer")
	else:
		# Blender names them idle-loop etc.; Godot's importer strips -loop and marks them looping.
		for clip in ["idle", "walk", "talk"]:
			if anim.has_animation(clip):
				anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			else:
				push_error("missing clip " + clip)
		anim.play("idle")
	cam = Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.global_position = CAM_OFFSET
	cam.look_at(Vector3(0, CAM_LOOK_HEIGHT, 0))


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null


func _build_room() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.38, 0.43)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.66)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	add_child(sun)
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.32, 0.32, 0.34)
	_box(Vector3(0, -0.05, 0), Vector3(20, 0.1, 20), grey)
	var block := StandardMaterial3D.new()
	block.albedo_color = Color(0.45, 0.45, 0.47)
	_box(Vector3(-3, 0.5, -3), Vector3(1.2, 1.0, 1.2), block) # counter-height block
	_box(Vector3(3.5, 1.25, -2), Vector3(0.6, 2.5, 3.0), block) # wall piece
	_box(Vector3(0, 0.45, 4), Vector3(2.0, 0.9, 0.5), block) # bench
	_box(Vector3(-4, 1.0, 2), Vector3(0.3, 2.0, 0.3), block) # post


func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	add_child(m)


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


func _demo_dir(delta: float) -> Vector3:
	# Stand, walk a slow figure through the room, stop and talk, walk back.
	demo_time += delta
	var t := demo_time
	if t < 2.0:
		return Vector3.ZERO
	if t < 9.0:
		var a := (t - 2.0) * 0.55
		return Vector3(sin(a), 0, -cos(a)).normalized()
	if t < 12.0:
		if talking <= 0.0:
			talking = 3.0
		return Vector3.ZERO
	if t < 17.0:
		var a2 := (t - 12.0) * 0.6 + PI
		return Vector3(sin(a2), 0, -cos(a2)).normalized()
	return Vector3.ZERO


func _physics_process(delta: float) -> void:
	if isa == null:
		return
	if Input.is_physical_key_pressed(KEY_T) and talking <= 0.0:
		talking = 3.0
	var dir := _demo_dir(delta) if demo else _input_dir()
	var speed := WALK_SPEED * (0.6 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	if dir.length() > 0.01:
		talking = 0.0
		isa.global_position += dir * speed * delta
		# The model faces +Z, so its yaw is atan2(x, z) of the walk direction.
		var target := atan2(dir.x, dir.z)
		isa.rotation.y = lerp_angle(isa.rotation.y, target, clamp(TURN_RATE * delta, 0.0, 1.0))
		_play("walk", speed / WALK_SPEED)
	elif talking > 0.0:
		talking -= delta
		_play("talk", 1.0)
	else:
		_play("idle", 1.0)
	# Follow camera: trail behind and above, smoothed.
	var want := isa.global_position + CAM_OFFSET
	cam.global_position = cam.global_position.lerp(want, clamp(3.0 * delta, 0.0, 1.0))
	cam.look_at(isa.global_position + Vector3(0, CAM_LOOK_HEIGHT, 0))


func _play(clip: String, rate: float) -> void:
	if anim == null:
		return
	if anim.current_animation != clip:
		anim.play(clip, 0.25)
	anim.speed_scale = rate
