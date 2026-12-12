extends SceneTree
## Synthetic integration test. No playtest log or human evidence.
var ui

func _initialize():
	run.call_deferred()

func capture(tag):
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../tools/chars/.build/story_" + tag + ".png").simplify_path())

func run():
	ui = load("res://scenes/night_eleven_play.tscn").instantiate()
	root.add_child(ui)
	ui.st = ui.rules.new_state(ui.dice, ui.strengths, ui.settings)
	ui.rng = ui.Rng.new(123)
	ui.setup_box.hide()
	ui.rules.start(ui.st)
	ui.rules.enter("dream")
	ui.shown = ui.st.transcript.size()
	ui.rules.enter("bakery")
	ui._refresh()
	if "--preview" in OS.get_cmdline_user_args():
		root.title = "Common Dream 3D  /  Bakery preview  /  No playtest log"
		ui.location_scene.caption.text += "   /   PREVIEW"
		ui.location_scene.tree_exited.connect(_finish_preview, CONNECT_ONE_SHOT)
		return
	await create_timer(0.5).timeout
	await capture("room")
	assert(not ui.play_box.visible)
	ui.approach.pressed.emit()
	await create_timer(4.0).timeout
	assert(ui.play_box.visible and ui.location_scene.in_dialogue)
	await capture("check")
	for i in 3:
		var buttons = ui.actions.get_children().filter(func(c): return c is Button)
		buttons[0].pressed.emit()
		await process_frame
		if i == 1:
			assert(ui.st.node == "tomasChoice")
	assert(ui.location_key != "bakery" and ui.play_box.visible and ui.rules.errors.is_empty())
	var next_node = ui.st.node
	ui.rules.enter("bakery")
	ui._refresh()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	ui._unhandled_input(key)
	assert(not ui.play_box.visible)
	ui.location_scene.isa.global_position = ui.location_scene.DEMO_PATH[-1]
	ui._unhandled_input(key)
	assert(ui.play_box.visible and ui.location_scene.in_dialogue)
	print("PASS manual interaction and bakery -> roll -> tomasChoice -> ", next_node)
	quit()


func _finish_preview():
	# Stop before the next location. A fresh run starts at setup.
	ui._show_setup.call_deferred()
	root.title = "Common Dream 3D"
