extends SceneTree
## Replays the browser baseline in Godot and compares every run.
##
##   Godot --headless --path godot -s res://tests/replay.gd                 # all 27,000 runs
##   Godot --headless --path godot -s res://tests/replay.gd -- --run=123    # one run's transcript
##   Godot --headless --path godot -s res://tests/replay.gd -- --limit=500  # first 500 runs
##
## Mirrors tools/baseline/harness.js line for line: same seeds, same policies, same draw order.
## A run matches when its ending, step count, spend count, final state summary and the SHA-256
## of its whole transcript equal the browser's. Exit code 0 only if all runs match with no errors.

const Rules := preload("res://scripts/story/night_eleven_rules.gd")
const Rng := preload("res://addons/gamekit/story/mulberry32.gd")
## v0.1 is the browser build itself. v0.2 is v0.1 with the text-only story fixes of 2026-12-11 (tea hint at
## 7 p.m., ending line, Ilse reactions); it was written with --write and checked to differ from v0.1 only
## in the transcript hash of runs that show the changed lines.
## v0.3 is v0.2 with the story consistency fixes of 2026-12-12; v0.4 adds the text-only upgrades Riley chose the
## same day (docs/story_review_night_eleven.md). Each was written with --write and checked to match the one before
## in ending, steps, spends and final state for all 27,000 runs.
## v0.5 is the first rules change: Delphine gives the tea at bond 3 (2 after the promise) instead of 4 (3).
## 3,202 runs changed; Spirit rules are untouched (docs/story_review_night_eleven.md, item A).
const BASELINE := "res://tests/baseline/night_eleven_v0.5_runs.csv"
const REPORT := "res://tests/reports/replay_report.md"

const POLICIES := ["random", "honest", "hider"]
const SETTINGS := [
	{"ties": "challenge", "explode": "chain", "cap": 5},
	{"ties": "player", "explode": "chain", "cap": 5},
	{"ties": "challenge", "explode": "once", "cap": 3},
]
const RUNS_PER_CELL := 3000

var rules
var args := {}


func _init() -> void:
	rules = Rules.new()
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if args.has("ui-coverage"):
		var checks = preload("res://tests/location_routes.gd").new()
		root.add_child.call_deferred(checks)
		return
	if args.has("run"):
		var r := run_one(int(args.run))
		print("# run %s policy %s setting %d ending %s" % [args.run, r.policy, r.setting, r.st.ending])
		print("# path " + ">".join(PackedStringArray(r.path)))
		print("# summary " + summary(r.st))
		print("\n".join(PackedStringArray(r.st.transcript)))
		quit(0)
		return
	quit(compare(int(args.get("limit", "27000"))))


func setup(policy: String, rp) -> Dictionary:
	if policy != "random":
		return {"dice": rules.data.default_dice.duplicate(), "strengths": []}
	var arr: Array = rules.data.sizes.duplicate()
	for k in range(arr.size() - 1, 0, -1):
		var j := int(floor(rp.next() * (k + 1)))
		var t = arr[k]
		arr[k] = arr[j]
		arr[j] = t
	var dice := {}
	for i in rules.data.stats.size():
		dice[rules.data.stats[i]] = arr[i]
	var pool: Array = rules.data.strengths.keys()
	var n := int(floor(rp.next() * 3))
	var strengths := []
	for k in n:
		strengths.append(pool.pop_at(int(floor(rp.next() * pool.size()))))
	return {"dice": dice, "strengths": strengths}


func pol_choose(policy: String, rp, choices: Array) -> int:
	var n := choices.size()
	if policy == "random":
		return int(floor(rp.next() * n))
	var idx := []
	for i in n:
		var c: Dictionary = choices[i]
		if policy == "honest" and c.secret == null:
			idx.append(i)
		elif policy == "hider" and c.secret != null and c.held:
			idx.append(i)
	if idx.size():
		return idx[int(floor(rp.next() * idx.size()))]
	return int(floor(rp.next() * n))


func pol_option(policy: String, rp, opts: Array) -> int:
	if policy == "random":
		return int(floor(rp.next() * opts.size()))
	var best := 0
	var bv := -1000000000
	for i in opts.size():
		var o: Dictionary = opts[i]
		var v: int = o.die + o.add.adds - o.ch
		if v > bv:
			bv = v
			best = i
	return best


func pol_secret_opt(policy: String, rp) -> bool:
	if policy == "random":
		return rp.next() < 0.5
	return policy == "hider"


func pol_spend(policy: String, rp, res: String, opts: Array):
	if res == "strong" or opts.is_empty():
		return null
	if policy == "random":
		return opts[int(floor(rp.next() * opts.size()))].k if rp.next() < 0.5 else null
	return opts[0].k


func run_one(i: int, buttons = null) -> Dictionary:
	var setting := i / (RUNS_PER_CELL * POLICIES.size())
	var policy: String = POLICIES[(i / RUNS_PER_CELL) % POLICIES.size()]
	var rd = Rng.new(i * 7919 + 17)
	var rp = Rng.new(i * 104729 + 3)
	var su := setup(policy, rp)
	var st: Dictionary = rules.new_state(su.dice, su.strengths, SETTINGS[setting])
	rules.start(st)
	var path := [st.node]
	var steps := 0
	var spends := 0
	while st.ending == null:
		steps += 1
		if steps > 400:
			rules._fail("step limit")
			break
		var v: Dictionary = st.view
		match v.kind:
			"choices":
				var index := pol_choose(policy, rp, v.choices)
				if buttons != null:
					buttons.append(index)
				rules.choose(st, index)
			"check":
				if v.check.secretOpt != null and pol_secret_opt(policy, rp):
					if buttons != null:
						buttons.append(v.check.options.size())
					rules.choose_secret(st)
				else:
					var index := pol_option(policy, rp, v.check.options)
					if buttons != null:
						buttons.append(index)
					var r: Dictionary = rules.roll(st, index, rd)
					for g in 12:
						var k = pol_spend(policy, rp, rules.result(st, r), rules.spend_options(st, r))
						if k == null:
							break
						if buttons != null:
							var options: Array = rules.spend_options(st, r)
							buttons.append(1 + options.map(func(o): return o.k).find(k))
						rules.spend(st, r, k, rd)
						spends += 1
					if buttons != null:
						buttons.append(0)
					rules.accept(st, r)
			"progress":
				if buttons != null:
					buttons.append_array([0, 0])
				rules.accept_progress(st, rules.progress_roll(st, rd))
			_:
				rules._fail("unknown view kind %s" % v.kind)
				break
		path.append(st.node)
	return {"st": st, "policy": policy, "setting": setting, "path": path, "steps": steps, "spends": spends}


func summary(st: Dictionary) -> String:
	var b := []
	for k in rules.data.people:
		b.append(str(st.bonds[k]))
	var told := []
	for k in st.told:
		if st.told[k]:
			told.append(k)
	told.sort()
	var frags := "+".join(PackedStringArray(st.frags))
	return " ".join(PackedStringArray([str(st.spirit), str(st.vow), str(st.momentum), str(st.tokens), str(st.bennies),
		"/".join(PackedStringArray(b)), "+".join(PackedStringArray(told)) if told.size() else "-",
		frags if frags != "" else "-", str(st.rolls.size())]))


func compare(limit: int) -> int:
	var t0 := Time.get_ticks_msec()
	var base := {}
	for line in FileAccess.get_file_as_string(BASELINE).split("\n"):
		if line == "" or line.begins_with("#") or line.begins_with("run,"):
			continue
		var f := line.split(",")
		base[int(f[0])] = f
	var total := mini(limit, base.size())
	var rows := []
	var ok := 0
	var mismatches := []
	var err_runs := 0
	var reached := {}
	var endings := {}
	for k in rules.nodes:
		reached[k] = 0
	for i in total:
		var errs_before: int = rules.errors.size()
		var r := run_one(i)
		if rules.errors.size() > errs_before:
			err_runs += 1
		var seen := {}
		for id in r.path:
			seen[id] = true
		for id in seen:
			reached[id] += 1
		var cell := "%s, setting %d" % [r.policy, r.setting]
		if not endings.has(cell):
			endings[cell] = {}
		endings[cell][r.st.ending] = endings[cell].get(r.st.ending, 0) + 1
		var sha: String = "\n".join(PackedStringArray(r.st.transcript)).sha256_text()
		var got := [str(i), r.policy, str(r.setting), str(r.st.ending), str(r.steps), str(r.spends), summary(r.st), sha]
		rows.append(",".join(PackedStringArray(got)))
		var want: PackedStringArray = base[i]
		var diff := []
		var names := ["run", "policy", "setting", "ending", "steps", "spends", "summary", "sha256"]
		for c in names.size():
			if got[c] != want[c]:
				diff.append(names[c])
		if diff.is_empty():
			ok += 1
		elif mismatches.size() < 25:
			mismatches.append("run %d (%s): %s differ; browser `%s` vs Godot `%s`" % [i, cell, ", ".join(PackedStringArray(diff)), ",".join(want.slice(3, 7)), ",".join(PackedStringArray(got.slice(3, 7)))])
	if args.has("write"):
		# A new baseline from this engine, same format (header lines kept from the current one).
		var head := []
		for line in FileAccess.get_file_as_string(BASELINE).split("\n"):
			if line.begins_with("#") or line.begins_with("run,"):
				head.append(line)
		var fw := FileAccess.open(args.write, FileAccess.WRITE)
		fw.store_string("\n".join(PackedStringArray(head + rows)) + "\n")
		fw.close()
		print("wrote ", args.write)
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var out := []
	out.append("# Night Eleven replay: Godot vs browser baseline")
	out.append("")
	out.append("Generated by `godot/tests/replay.gd` on %s in %.1f s." % [Time.get_datetime_string_from_system(false, true), secs])
	out.append("")
	out.append("- Runs compared: %d" % total)
	out.append("- Identical to the browser run (ending, steps, spends, final state, transcript SHA-256): %d" % ok)
	out.append("- Mismatched: %d" % (total - ok))
	out.append("- Runs with engine errors: %d (%d errors)" % [err_runs, rules.errors.size()])
	out.append("")
	out.append("## Ending rates")
	out.append("")
	out.append("| Policy, setting | Said Aloud | What Did He Say? | She Asked You | Turning Hours | Fourth Sleeper (dream) | Fourth Sleeper (drift) |")
	out.append("| --- | --- | --- | --- | --- | --- | --- |")
	for cell in endings:
		var e: Dictionary = endings[cell]
		var n := 0
		for k in e:
			n += e[k]
		var row: String = "| " + str(cell)
		for k in ["aloud", "whatsaid", "asked", "turning", "sleeper", "drift"]:
			row += " | %.1f%%" % (100.0 * e.get(k, 0) / n)
		out.append(row + " |")
	out.append("")
	out.append("## Nodes never reached")
	out.append("")
	var never := []
	for k in reached:
		if reached[k] == 0:
			never.append(k)
	out.append(", ".join(PackedStringArray(never)) if never.size() else "None.")
	if mismatches.size():
		out.append("")
		out.append("## First mismatches")
		out.append("")
		for mm in mismatches:
			out.append("- " + mm)
	if rules.errors.size():
		out.append("")
		out.append("## First errors")
		out.append("")
		for e in rules.errors.slice(0, 15):
			out.append("- " + e)
	var text := "\n".join(PackedStringArray(out)) + "\n"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REPORT).get_base_dir())
	var fa := FileAccess.open(REPORT, FileAccess.WRITE)
	fa.store_string(text)
	fa.close()
	print(text)
	return 0 if ok == total and rules.errors.is_empty() else 1
