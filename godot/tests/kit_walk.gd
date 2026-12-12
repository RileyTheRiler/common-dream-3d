extends SceneTree
## Runs Night Eleven through the kit's generic StoryWalk, with a small player for dice checks.
const Rules := preload("res://scripts/story/night_eleven_rules.gd")
const StoryWalk := preload("res://addons/gamekit/testing/story_walk.gd")


func _init() -> void:
	var data: Dictionary = Rules.new().data
	var make_state := func(_seed):
		var r := Rules.new()
		return r.new_state(data.default_dice, [], {})
	var play := func(r, v: Dictionary, rng) -> Dictionary:
		if v.kind == "check":
			var roll: Dictionary = r.roll(r.st, int(rng.next() * v.check.options.size()), rng)
			return r.accept(r.st, roll)
		if v.kind == "progress":
			return r.accept_progress(r.st, r.progress_roll(r.st, rng))
		return {}
	var report := StoryWalk.run(func(): return Rules.new(), make_state, 500, play, data.rules.start_node)
	print("endings ", report.endings, " unreached ", report.unreached)
	var ok: bool = report.errors.is_empty() and report.stuck.is_empty() and report.endings.size() >= 4
	print("PASS kit walk on Night Eleven" if ok else "FAIL kit walk " + str(report.errors.slice(0, 5)) + " stuck " + str(report.stuck.slice(0, 5)))
	quit(0 if ok else 1)
