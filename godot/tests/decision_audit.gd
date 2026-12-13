extends "res://tests/replay.gd"
# Measures how often the night decision (enter the dream vs keep watch) is a real choice.
# Usage: godot --headless --path godot -s res://tests/decision_audit.gd
# 2026-12-12 on Tardis: v0.4 offered the dream in 52.3-57.7% of runs by policy; v0.5 (easier tea) 57.3-71.2%.

func _init() -> void:
	rules = Rules.new()
	var agg := {}
	for i in 27000:
		var setting := i / (RUNS_PER_CELL * POLICIES.size())
		var policy: String = POLICIES[(i / RUNS_PER_CELL) % POLICIES.size()]
		var rd = Rng.new(i * 7919 + 17)
		var rp = Rng.new(i * 104729 + 3)
		var su := setup(policy, rp)
		var st: Dictionary = rules.new_state(su.dice, su.strengths, SETTINGS[setting])
		rules.start(st)
		var offered := false
		var path := [st.node]
		var steps := 0
		while st.ending == null and steps < 400:
			steps += 1
			if st.node == "night":
				offered = bool(st.hasTea)
			var v: Dictionary = st.view
			match v.kind:
				"choices":
					rules.choose(st, pol_choose(policy, rp, v.choices))
				"check":
					if v.check.secretOpt != null and pol_secret_opt(policy, rp):
						rules.choose_secret(st)
					else:
						var r: Dictionary = rules.roll(st, pol_option(policy, rp, v.check.options), rd)
						for g in 12:
							var k = pol_spend(policy, rp, rules.result(st, r), rules.spend_options(st, r))
							if k == null:
								break
							rules.spend(st, r, k, rd)
						rules.accept(st, r)
				"progress":
					rules.accept_progress(st, rules.progress_roll(st, rd))
			path.append(st.node)
		var key: String = policy
		if not agg.has(key):
			agg[key] = {"n": 0, "offered": 0, "dream": 0, "watch": 0, "tomas_refuses": 0}
		var a: Dictionary = agg[key]
		a.n += 1
		if offered: a.offered += 1
		if "caller" in path: a.dream += 1
		if "watch" in path: a.watch += 1
		if "tomasChoice" in path and not ("tomasWill" in st.flags and st.flags.tomasWill == true) and "tomasStays" in st.flags: a.tomas_refuses += 1
	for k in agg:
		var a: Dictionary = agg[k]
		print("%s n=%d dream_offered=%.1f%% entered_dream=%.1f%% kept_watch=%.1f%% tomas_stayed=%.1f%%" % [k, a.n, 100.0*a.offered/a.n, 100.0*a.dream/a.n, 100.0*a.watch/a.n, 100.0*a.tomas_refuses/a.n])
	quit(0)
