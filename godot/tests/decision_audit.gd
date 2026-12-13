extends "res://tests/replay.gd"
## godot --headless --path godot -s res://tests/decision_audit.gd
## Observe the displayed menu before replay chooses. Never draw extra random numbers.
var offered := false
var night_seen := false


func pol_choose(policy: String, rp, choices: Array) -> int:
	if rules.st.node == "night":
		night_seen = true
		var dream := false
		var watch := false
		for choice in choices:
			dream = dream or choice.t == "Enter the dream."
			watch = watch or choice.t.begins_with("Keep watch in the shed.")
		if not watch or dream != bool(rules.st.hasTea):
			rules._fail("Unexpected night menu. Check choice wording and tea condition.")
		offered = offered or (dream and watch)
	return super.pol_choose(policy, rp, choices)


func _init() -> void:
	rules = Rules.new()
	var agg := {}
	for key in POLICIES + ["all"]:
		agg[key] = {"n": 0, "offered": 0, "dream": 0, "watch": 0, "tomas_refuses": 0}
	for i in RUNS_PER_CELL * SETTINGS.size() * POLICIES.size():
		offered = false
		night_seen = false
		var run := run_one(i)
		var st: Dictionary = run.st
		if st.ending == null or not rules.errors.is_empty() or ("night" in run.path and not night_seen):
			push_error("Invalid replay %d. %s" % [i, rules.errors])
			quit(1)
			return
		for key in [run.policy, "all"]:
			var a: Dictionary = agg[key]
			a.n += 1
			if offered: a.offered += 1
			if "caller" in run.path: a.dream += 1
			if "watch" in run.path: a.watch += 1
			if "tomasChoice" in run.path and not st.flags.get("tomasWill", false) and "tomasStays" in st.flags:
				a.tomas_refuses += 1
	for key in agg:
		var a: Dictionary = agg[key]
		print("%s offered=%d/%d (%.2f%%) entered_dream=%.2f%% kept_watch=%.2f%% tomas_stayed=%.2f%%" % [
			key, a.offered, a.n, 100.0*a.offered/a.n, 100.0*a.dream/a.n, 100.0*a.watch/a.n, 100.0*a.tomas_refuses/a.n])
	quit(0)
