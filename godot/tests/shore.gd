extends SceneTree
const Shore := preload("res://scripts/locations/shore.gd")
var preview: Node3D
var current := 0

func show_room(index: int, encounter := "", has_tea := false):
	if preview:
		root.remove_child(preview)
		preview.queue_free()
	current = wrapi(index,0,Shore.INTERIORS.size())
	preview = Shore.new()
	preview.location = Shore.INTERIORS[current]
	preview.caller = "Oskar"
	preview.encounter = encounter
	preview.has_tea = has_tea
	root.add_child(preview)
	root.title = Shore.PLACE[preview.location] + "   |   Tab: next room    Space: approach    R: restart"


func _input(event):
	if preview and event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB: show_room(current+1)
			KEY_R: show_room(current,preview.encounter,preview.has_tea)
			KEY_T: show_room(0,"teaSteal")
			KEY_Y: show_room(0,"teaAsk",true)
			KEY_SPACE: preview.approach_target()
			KEY_E: preview.start_conversation()
			KEY_1, KEY_2, KEY_3:
				if preview.location == "eight" and preview.in_dialogue:
					preview.kneel_by(["Tomas","Ilse","Grace"][event.keycode-KEY_1])


func _initialize():
	run.call_deferred()

func run():
	if "--preview" in OS.get_cmdline_user_args():
		show_room(0)
		return
	if "--tea" in OS.get_cmdline_user_args():
		for entry in ["given","refused","steal"]:
			show_room(0,"teaSteal" if entry == "steal" else "teaAsk",entry == "given")
			preview.approach_target()
			await create_timer(4.2).timeout
			assert(preview.in_dialogue)
			assert((preview.tea_lid.position.x > 0.3) == (entry == "given"))
			await RenderingServer.frame_post_draw
			var path := "res://../tools/chars/.build/shore_%s.png" % entry
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(path).simplify_path())
			print("PASS tea ",entry)
		quit()
		return
	if "--beds" in OS.get_cmdline_user_args():
		for sleeper in ["Tomas","Ilse","Grace"]:
			show_room(Shore.INTERIORS.find("eight"))
			preview.isa.position = preview.destination
			preview.start_conversation()
			preview.kneel_by(sleeper)
			await create_timer(2.4).timeout
			await RenderingServer.frame_post_draw
			var file := ProjectSettings.globalize_path("res://../tools/chars/.build/shore_"+sleeper+".png").simplify_path()
			assert(is_equal_approx(preview.isa.position.x,preview.get_node(sleeper).position.x))
			assert(is_equal_approx(preview.isa.position.y,-0.44))
			root.get_texture().get_image().save_png(file)
			print("PASS bedside ",sleeper)
		quit()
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
