extends Node
## Windowed: godot --path godot -s res://tests/replay.gd -- --ui-coverage
## Generate button indices from replay policies, then independently verify the
## rendered game against v0.2 transcript hashes. Never call _begin or write logs.
const Play := preload("res://scenes/night_eleven_play.tscn")
var seen := {}
var encounters := {}
var endings := {}
var error := ""

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var runner = get_tree()
	var baseline := FileAccess.open(runner.BASELINE, FileAccess.READ)
	var required := ["shed","eight","leanto","watch","watchDawn","side","hand","fire","linnet","night","dream","bakery","quay","gangway","berth","dawn","morning","pim"]
	var scenes := ["teaAsk","teaSteal","bedsideWords"]
	while not baseline.eof_reached():
		var record := baseline.get_csv_line()
		if record.size() != 8 or not record[0].is_valid_int():
			continue
		var i := int(record[0])
		if i > 500:
			break
		var buttons := []
		var sample: Dictionary = runner.run_one(i,buttons)
		var new_place := required.any(func(k): return not seen.has(k) and k in sample.path)
		var new_scene := scenes.any(func(k): return not encounters.has(k) and k in sample.path)
		if endings.has(record[3]) and not new_place and not new_scene:
			continue
		await check_route(i, sample, buttons, record)
		if error != "":
			push_error(error)
			runner.quit(1)
			return
		if endings.size() == 5 and required.all(func(k): return seen.has(k)) and scenes.all(func(k): return encounters.has(k)):
			print("PASS UI coverage: ",endings," locations ",seen.keys()," encounters ",encounters.keys())
			runner.quit(0)
			return
	push_error("Missing UI coverage: " + str(seen))
	runner.quit(1)

func check_route(i: int, sample: Dictionary, buttons: Array, record: PackedStringArray) -> void:
	var runner = get_tree()
	var ui = Play.instantiate()
	add_child(ui)
	var setup: Dictionary = runner.setup(sample.policy,runner.Rng.new(i * 104729 + 3))
	ui.dice = setup.dice
	ui.strengths = setup.strengths
	ui.settings = runner.SETTINGS[sample.setting]
	ui.rng = runner.Rng.new(i * 7919 + 17)
	ui.st = ui.rules.new_state(ui.dice,ui.strengths,ui.settings)
	ui.setup_box.hide()
	ui.rules.start(ui.st)
	ui._refresh()
	for index in buttons:
		await runner.process_frame
		if ui.location_scene != null:
			seen[ui.location_key] = true
			if ui.st.node in ["teaAsk","teaSteal","bedsideWords"]:
				encounters[ui.st.node] = true
				if ui.st.node == "bedsideWords":
					if not ui.location_scene.isa.has_meta("kneeling"):
						error = "Missing bedside pose on run %d" % i
						return
				elif ui.location_scene.encounter != ui.st.node or ui.location_scene.has_tea != ui.st.hasTea:
					error = "Tea scene out of sync on run %d" % i
					return
			if not ui.play_box.visible:
				var before: int = ui.st.transcript.size()
				ui.approach.pressed.emit()
				# Wait on the clock, not a frame count: the walk is time-based, and a free GPU
				# can draw 160 frames before Isa reaches her mark.
				var started := Time.get_ticks_msec()
				while not ui.play_box.visible and Time.get_ticks_msec() - started < 12000:
					await runner.process_frame
				if not ui.play_box.visible or ui.st.transcript.size() != before:
					error = "Walk failed or advanced story at " + ui.st.node
					return
		var choices: Array = ui.actions.get_children().filter(func(c): return c is Button)
		if index >= choices.size() or not choices[index].is_visible_in_tree():
			error = "Unavailable choice at " + ui.st.node
			return
		choices[index].pressed.emit()
	var hash_value := "\n".join(PackedStringArray(ui.st.transcript)).sha256_text()
	if ui.st.ending != record[3] or hash_value != record[7] or ui.log_path != "" or not ui.rules.errors.is_empty():
		error = "UI mismatch on run %d at %s" % [i,ui.st.node]
		return
	print("PASS UI route ",i," ending ",ui.st.ending)
	endings[ui.st.ending] = i
	ui.queue_free()
	await runner.process_frame
