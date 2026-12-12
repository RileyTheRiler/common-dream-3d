extends SceneTree
const Shore := preload("res://scripts/locations/shore.gd")
func _initialize():
	run.call_deferred()

func run():
	for key in ["fire","linnet","dream","morning","dawn"]:
		var scene = Shore.new()
		scene.location = key
		root.add_child(scene)
		await create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		var path := ProjectSettings.globalize_path("res://../tools/chars/.build/shore_" + key + ".png").simplify_path()
		root.get_texture().get_image().save_png(path)
		scene.approach_target()
		await create_timer(3.6).timeout
		assert(scene.in_dialogue)
		print("PASS ", key)
		scene.queue_free()
		await process_frame
	quit()
