extends SceneTree
## Check family members in real sets. Test output never goes to the playtest log.
const Shore := preload("res://scripts/locations/shore.gd")
const Stage := preload("res://scripts/locations/arc_stage.gd")
const CHILDREN := ["OkonjoGirl", "OkonjoBoy"]
const FAMILY := ["Femi", "OkonjoGirl", "OkonjoBoy"]


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var folder := ProjectSettings.globalize_path("res://../review/okonjo").simplify_path()
	DirAccess.make_dir_recursive_absolute(folder)
	for key in ["gangway", "eight", "cliff", "assembly"]:
		var stage := Stage.new() if key in Stage.SETS else Shore.new()
		stage.location = key
		if key == "eight":
			stage.encounter = "day12_bedside"
		root.add_child(stage)
		var expected: Array = {"gangway": CHILDREN, "eight": FAMILY, "cliff": ["Femi"], "assembly": FAMILY}[key]
		for role in expected:
			var actor := stage.get_node_or_null(role) as Node3D
			if not actor or not actor.scale.is_equal_approx(Vector3.ONE):
				return fail("Missing or scaled role %s in %s" % [role, key])
			if actor.get_child(0).scene_file_path != Shore.CAST[role]:
				return fail("Incorrect model for " + role)
			var player := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
			for clip in ["idle", "talk", "walk", "sit"]:
				if not player or not player.has_animation(clip):
					return fail("Missing %s for %s" % [clip, role])
		stage.approach_target()
		for frame in 320:
			await physics_frame
			if stage.in_dialogue:
				break
		if not stage.in_dialogue:
			return fail("Could not approach " + key)
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(folder.path_join(key+".png")) != OK:
			return fail("Cannot capture " + key)
		print("PASS ", key, " ",expected)
		stage.queue_free()
		await process_frame
	quit()


func fail(reason: String) -> void:
	push_error(reason)
	quit(1)
