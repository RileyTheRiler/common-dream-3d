extends SceneTree
const Shore := preload("res://scripts/locations/shore.gd")
var preview: Node3D
var current := 0

func show_room(index: int):
	if preview:
		root.remove_child(preview)
		preview.queue_free()
	current = wrapi(index,0,Shore.INTERIORS.size())
	preview = Shore.new()
	preview.location = Shore.INTERIORS[current]
	preview.caller = "Oskar"
	root.add_child(preview)
	root.title = Shore.PLACE[preview.location] + "   |   Tab: next room    Space: approach    R: restart"


func _input(event):
	if preview and event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB: show_room(current+1)
			KEY_R: show_room(current)
			KEY_SPACE: preview.approach_target()
			KEY_E: preview.start_conversation()


func _initialize():
	run.call_deferred()

func run():
	if "--preview" in OS.get_cmdline_user_args():
		show_room(0)
		return
	for key in ["shed","eight","leanto","watch","watchDawn","side","hand","fire","linnet","dream","morning","dawn"]:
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
		if key in scene.INTERIORS:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(path.replace(".png","_close.png"))
		if key == "dream":
			scene.leaving = true
			await create_timer(0.4).timeout
			assert(not scene.boat.gangway.visible and not scene.tether.visible)
			assert(scene.boat.position.z > 0.2)
		print("PASS ", key)
		scene.queue_free()
		await process_frame
	quit()
