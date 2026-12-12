extends SceneTree
## Windowed visual inspection of each imported rig and its clips.
const Shore := preload("res://scripts/locations/shore.gd")

func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	for role in OS.get_cmdline_user_args():
		var stage := Shore.new()
		stage.location = "eight" if role == "Bram" else "shed"
		root.add_child(stage)
		stage.isa.hide()
		stage.caption.hide()
		stage.marker.hide()
		if stage.has_node(role):
			stage.get_node(role).hide()
		var actor := stage._extra(Vector3(0,0,1.75),false,role)
		actor.rotation.y = 0
		var player := actor.find_child("AnimationPlayer",true,false) as AnimationPlayer
		assert(player != null)
		var stool := stage.group(actor,Vector3.ZERO)
		stage.rod(stool,Vector3(-0.38,0.21,0),Vector3(0.38,0.21,0),0.21,stage.WOOD)
		stage.cam.position = Vector3(0,1.27,4.74)
		stage.cam.look_at(Vector3(0,0.94,1.75))
		stage.set_physics_process(false)
		var clips := ["idle","talk","sit","walk"]
		if role == "Bram":
			clips.append("conduct")
		for clip in clips:
			assert(player.has_animation(clip))
			for prop in actor.find_children("*","BoneAttachment3D",true,false):
				prop.visible = clip == "conduct"
			player.play(clip)
			player.seek(0.46,true)
			player.pause()
			stool.visible = clip == "sit"
			actor.rotation.y = 0.92 if clip in ["sit","walk"] else 0.0
			actor.get_child(0).position.y = Shore.seat_offset(role) if clip == "sit" else 0.0
			await process_frame
			await RenderingServer.frame_post_draw
			var output: String = "res://../tools/chars/.build/shore_"+role+"_"+clip+".png"
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(output).simplify_path())
		print("PASS ",role," ",clips)
		stage.queue_free()
		await process_frame
	quit()
