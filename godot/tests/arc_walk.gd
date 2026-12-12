extends SceneTree
## Exercise the actual ending buttons, walks, scene changes, check and restart.
const Play := preload("res://scenes/night_eleven_play.tscn")
var ui
var seen := {}


func _init() -> void:
	run.call_deferred()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var target := args[0] if args.size() else "scout"
	for ending in ["aloud","whatsaid","asked","turning","sleeper","drift"]:
		var menu = Play.instantiate()
		root.add_child(menu)
		menu.st = menu.rules.new_state(menu.rules.data.default_dice, [], {})
		menu.rules.start(menu.st)
		menu.rules.enter(ending)
		menu._render_actions()
		var actions = menu.actions.get_children().filter(func(c): return c is Button)
		var eligible: bool = ending not in ["sleeper","drift"]
		if ("Continue to Day 12" in actions[0].text) != eligible or actions.size() != (3 if eligible else 2):
			return fail("Wrong ending actions for " + ending)
		menu.queue_free()
		await process_frame
	print("PASS six ending menus")
	ui = Play.instantiate()
	root.add_child(ui)
	ui.rng = ui.Rng.new(17)
	ui.st = ui.rules.new_state(ui.rules.data.default_dice, [], {})
	ui.rules.start(ui.st)
	ui.rules.enter({"scout":"turning","crossing":"asked","broken_vote":"whatsaid"}[target])
	ui.setup_box.hide()
	ui.play_box.show()
	ui._refresh()
	var folder := ProjectSettings.globalize_path("res://../review/arc")
	DirAccess.make_dir_recursive_absolute(folder)
	for step in 24:
		await process_frame
		if ui.play_box.visible and ui.location_key == "assembly" and ui.st.ending == "broken_vote":
			seen.assembly = true
		if not ui.play_box.visible:
			var stage = ui.location_scene
			if stage == null:
				return fail("No stage")
			ui.approach.pressed.emit()
			var started := Time.get_ticks_msec()
			while not ui.play_box.visible and Time.get_ticks_msec()-started < 25000:
				await process_frame
			if not ui.play_box.visible:
				return fail("Walk blocked at " + ui.st.node)
			await RenderingServer.frame_post_draw
			seen[ui.location_key] = true
			print("PASS walk ", ui.location_key)
			if target == "scout" and ui.location_key in ["hall","cliff","assembly","pale","eight","leanto"]:
				var image: Image = stage.get_viewport().get_texture().get_image()
				image.save_png(folder.path_join(ui.location_key+".png"))
		var buttons = ui.actions.get_children().filter(func(c): return c is Button)
		if buttons.is_empty():
			return fail("No actions at " + ui.st.node)
		if target == "scout" and ui.st.node in ["turning","hall","cliff","scout"]:
			for frame in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			var suffix := "_roll" if "Accept" in buttons[0].text else ""
			root.get_texture().get_image().save_png(folder.path_join(ui.st.node+suffix+"_ui.png"))
		if step == 0 and not "Continue to Day 12" in buttons[0].text:
			return fail("Missing handoff")
		if step > 0 and ui.st.ending != null:
			if ui.st.ending != target or seen.size() != 8 or not ui.rules.errors.is_empty():
				return fail(str([seen,ui.rules.errors]))
			print("PASS vote ",ui.st.ending)
			buttons[1].pressed.emit()
			if not ui.setup_box.visible or ui.rules.story_name != "night_eleven":
				return fail("Restart failed")
			print("PASS return to setup")
			quit()
			return
		if target == "broken_vote" and ui.st.node == "watch":
			# Exercise the exact boundary just before the awake Spirit cost.
			ui.st.spirit = 1
			buttons[1].pressed.emit()
		elif target == "crossing" and ui.st.node == "vote":
			buttons[-1].pressed.emit()
		else:
			buttons[0].pressed.emit()
	fail("Step limit")


func fail(reason: String) -> void:
	push_error(reason)
	quit(1)
