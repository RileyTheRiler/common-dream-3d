extends Node
## Windowed: godot --path godot -s res://tests/replay.gd -- --ui-coverage
## Generate button indices from replay policies, then independently verify the
## rendered game against v0.2 transcript hashes. Never call _begin or write logs.
const Play := preload("res://scenes/night_eleven_play.tscn")
var seen := {}
var endings := {}
var error := ""

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var runner = get_tree()
	var baseline := FileAccess.open(runner.BASELINE, FileAccess.READ)
	var required := ["shed","eight","leanto","watch","watchDawn","side","hand","fire","linnet","night","dream","bakery","quay","gangway","berth","dawn","morning","pim"]
	while not baseline.eof_reached():
		var record := baseline.get_csv_line()
		if record.size() != 8 or not record[0].is_valid_int():
			continue
		var i := int(record[0])
		if i > 500:
			break
		var buttons := []
		var sample: Dictionary = runner.run_one(i,buttons)
		if endings.has(record[3]) and not required.any(func(k): return not seen.has(k) and k in sample.path):
			continue
		await check_route(i, sample, buttons, record)
		if error != "":
			push_error(error)
			runner.quit(1)
			return
		if endings.size() == 5 and required.all(func(k): return seen.has(k)):
			print("PASS UI coverage: ",endings," locations ",seen.keys())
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
			if not ui.play_box.visible:
				var before: int = ui.st.transcript.size()
				ui.approach.pressed.emit()
				for frame in 160:
					if ui.play_box.visible:
						break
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
