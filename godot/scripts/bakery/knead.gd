extends SkeletonModifier3D
## Two-bone reach over the Mixamo idle. Targets are in bakery coordinates.
var phase := 0.0
var arms := []
var dough: Node3D

func _ready() -> void:
	var sk := get_skeleton()
	for side in ["Left", "Right"]:
		var chain := []
		for part in ["Arm", "ForeArm", "Hand", "HandIndex1"]:
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).ends_with(side + part):
					chain.append(i)
					break
		if chain.size() == 4:
			arms.append(chain)
	if arms.size() != 2:
		push_error("Tomas needs both Mixamo hand chains")


func _aim(sk: Skeleton3D, bone: int, tip: int, target: Vector3) -> void:
	var pose := sk.get_bone_global_pose(bone)
	var from := sk.get_bone_global_pose(tip).origin - pose.origin
	pose.basis = Basis(Quaternion(from.normalized(), (target - pose.origin).normalized())) * pose.basis
	sk.set_bone_global_pose(bone, pose)


func _process_modification() -> void:
	var sk := get_skeleton()
	var press := 0.5 - 0.5 * cos(phase)
	if is_instance_valid(dough):
		dough.scale = Vector3(0.42 + 0.04 * press, 0.14 - 0.03 * press, 0.32 + 0.025 * press)
		dough.position.y = 1.06 - 0.015 * press
	for chain in arms:
		var shoulder := sk.get_bone_global_pose(chain[0]).origin
		var elbow := sk.get_bone_global_pose(chain[1]).origin
		var wrist := sk.get_bone_global_pose(chain[2]).origin
		var side := signf(sk.to_global(shoulder).x - 0.35)
		var goal := sk.to_local(Vector3(0.35 + side * 0.095, 1.21 - 0.068 * press, -1.83 + 0.06 * sin(phase)))
		var a := shoulder.distance_to(elbow)
		var b := elbow.distance_to(wrist)
		var axis := shoulder.direction_to(goal)
		var d := clampf(shoulder.distance_to(goal), absf(a - b) + 0.0001, a + b - 0.0001)
		var along := (a*a + d*d - b*b) / (2.0*d)
		var pole := sk.global_basis.inverse() * Vector3(side * 0.8, -1, -0.6)
		var bend := pole.slide(axis).normalized() * sqrt(maxf(0, a*a - along*along))
		_aim(sk, chain[0], chain[1], shoulder + axis * along + bend)
		_aim(sk, chain[1], chain[2], goal)
		var palm := sk.global_basis.inverse() * Vector3(-side * 0.18, -0.22, 1)
		_aim(sk, chain[2], chain[3], sk.get_bone_global_pose(chain[2]).origin + palm)
