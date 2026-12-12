extends "res://scripts/story/night_eleven_rules.gd"
## Separate rules instance so replaying Night Eleven never changes its collapse table.

func _init() -> void:
	super()
	var arc: Dictionary = _ints(JSON.parse_string(FileAccess.get_file_as_string("res://data/days_12_14.json")))
	story_name = "days_12_14"
	nodes = arc.nodes
	data.nodes = nodes
	data.continues = arc.continues
	rules.start_node = arc.start_node
	rules.collapse = arc.collapse


func continue_from(previous: Dictionary) -> Dictionary:
	if previous.get("ending") not in data.continues:
		return {}
	var state := previous.duplicate(true)
	state.flags.night_eleven_ending = previous.ending
	state.ending = null
	state.follow = null
	start(state)
	return state
