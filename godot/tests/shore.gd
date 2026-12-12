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
		if key == "fire":
			scene.isa.position = Vector3(-3.1,0,1.95)
		scene.approach_target()
		assert(scene.path.size() > 1)
		for point in scene.path:
			assert(scene._clear(point))
		await create_timer(3.6).timeout
		assert(scene.in_dialogue)
		if key == "dream":
			scene.leaving = true
			await create_timer(0.4).timeout
			assert(not scene.boat.gangway.visible and not scene.tether.visible)
			assert(scene.boat.position.z > 0.2)
		print("PASS ", key)
		scene.queue_free()
		await process_frame
	quit()
