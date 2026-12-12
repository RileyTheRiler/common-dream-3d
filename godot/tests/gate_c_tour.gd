extends SceneTree
## Gate C candidate tour: a short, unlogged walk through the Night Eleven slice in story order.
## Windowed only. Synthetic, not human evidence. Usage:
##   godot --path godot --resolution 1280x720 --fixed-fps 30 --write-movie ../review/gate_c/tour.avi
##         -s res://tests/gate_c_tour.gd -- --stills=../review/gate_c
const Shore := preload("res://scripts/locations/shore.gd")
var stills := ""
var shot := 0

## [location, encounter, has_tea, seconds, action]
const TOUR := [
	["fire", "", false, 5.0, "walk"],
	["shed", "teaAsk", true, 6.5, "walk"],
	["eight", "", false, 6.0, "Grace"],
	["watch", "", false, 4.0, "walk"],
	["hand", "", false, 4.0, "walk"],
	["linnet", "", false, 4.5, "walk"],
	["quay", "", false, 4.5, "walk"],
	["gangway", "", false, 4.5, "walk"],
	["dream", "", false, 4.0, "walk"],
	["bakery", "", false, 5.0, "walk"],
	["watchDawn", "", false, 5.0, "visit"],
	["dawn", "", false, 4.5, "walk"],
	["morning", "", false, 4.5, "walk"],
]


func _initialize() -> void:
	run.call_deferred()


func _still(tag: String) -> void:
	if stills == "":
		return
	await RenderingServer.frame_post_draw
	shot += 1
	var file := "%s/gate_c_%02d_%s.png" % [stills, shot, tag]
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://" + file).simplify_path())


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--stills="):
			stills = arg.trim_prefix("--stills=")
	root.title = "Common Dream 3D  /  Night Eleven  /  Gate C candidate tour (unlogged)"
	for step in TOUR:
		var key: String = step[0]
		if key == "bakery":
			await _bakery(step[3])
			continue
		var scene = Shore.new()
		scene.location = key
		scene.caller = "Oskar"
		scene.encounter = step[1]
		scene.has_tea = step[2]
		root.add_child(scene)
		await create_timer(0.9).timeout
		match step[4]:
			"walk":
				scene.approach_target()
			"visit":
				scene.isa.position = scene.destination
				scene.start_conversation()
			_:
				scene.isa.position = scene.destination
				scene.start_conversation()
				scene.kneel_by(step[4])
		await create_timer(step[3] * 0.6).timeout
		await _still(key)
		await create_timer(step[3] * 0.4).timeout
		root.remove_child(scene)
		scene.queue_free()
	print("TOUR DONE ", shot, " stills")
	quit()


func _bakery(seconds: float) -> void:
	var ui = load("res://scenes/night_eleven_play.tscn").instantiate()
	root.add_child(ui)
	ui.st = ui.rules.new_state(ui.dice, ui.strengths, ui.settings)
	ui.rng = ui.Rng.new(123)
	ui.setup_box.hide()
	ui.rules.start(ui.st)
	ui.rules.enter("dream")
	ui.shown = ui.st.transcript.size()
	ui.rules.enter("bakery")
	ui._refresh()
	# The still is the room; after the walk the story panel covers it.
	await create_timer(1.6).timeout
	await _still("bakery")
	ui.approach.pressed.emit()
	await create_timer(seconds).timeout
	assert(ui.log_path == "")
	root.remove_child(ui)
	ui.queue_free()
