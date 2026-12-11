extends RefCounted
## Night Eleven rules engine.
##
## Plays res://data/night_eleven.json exactly the way the browser build's story core plays
## (reference/night_eleven_v0.1.html): same state, same order of random draws, same transcript.
## tests/replay.gd checks that claim against 27,000 recorded browser runs.
##
## The story file holds the text, branches, effects and numbers. This script holds only the
## mechanics that read them: how a node is entered, how a check is rolled and spent on, and
## how the expression language in the story file is evaluated (see docs/night_eleven_format.md).
##
## Usage:
##   var rules = NightElevenRules.new()
##   var st = rules.new_state(rules.data.default_dice, [], {})
##   var view = rules.start(st)          # then choose / roll + spend + accept / progress
## The state is a Dictionary with the same keys as the browser build's state object.

const INPUTS := ["spirit", "momentum", "tokens", "bennies", "vow", "tea", "hasTea", "hour", "caller",
	"follow", "dreaming", "visited", "dreamVisits", "woke", "lastLabel", "it", "a", "b"]

var data: Dictionary
var nodes: Dictionary
var rules: Dictionary
var errors: Array[String] = []

var st: Dictionary = {}
var _exprs := {}
var _tpls := {}


func _init(path := "res://data/night_eleven.json") -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		_fail("could not parse " + path)
		return
	data = _ints(parsed)
	nodes = data.nodes
	rules = data.rules


## JSON numbers arrive as floats. Every number in the story file is a whole number.
func _ints(v):
	if v is float:
		return int(v)
	if v is Array:
		var out := []
		for x in v:
			out.append(_ints(x))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _ints(v[k])
		return out
	return v


func _fail(msg: String) -> void:
	errors.append(msg)
	push_error("night_eleven: " + msg)


# ---------- state ----------

func new_state(dice: Dictionary, strengths: Array, settings: Dictionary) -> Dictionary:
	var wake := {}
	var dream := {}
	for k in data.stats:
		wake[k] = int(dice[k])
		dream[k] = int(data.mirror[str(wake[k])])
	var bonds := {}
	for k in data.people:
		bonds[k] = data.people[k].start
	var cfg := (data.default_settings as Dictionary).duplicate()
	cfg.merge(settings, true)
	var s := {
		"wake": wake, "dream": dream, "dreaming": false, "strengths": strengths.duplicate(), "settings": cfg,
		"bonds": bonds, "lent": {}, "with": [], "secrets": (rules.start_secrets as Dictionary).duplicate(),
		"told": {}, "paid": {}, "revealed": false, "watchUsed": false, "frags": [], "flags": {},
		"visited": [], "dreamVisits": [], "woke": [], "caller": null, "promises": [], "follow": null,
		"stats": {"secretChoices": 0, "benniesEarned": 0, "benniesSpent": 0, "benniesLost": 0,
			"tokensEarned": 0, "tokensSpent": 0, "burns": 0, "lent": 0},
		"node": null, "ending": null, "rolls": [], "transcript": [], "lastLabel": "", "view": null,
	}
	for k in data.secrets:
		s.paid[k] = 0
	for k in rules.start:
		s[k] = rules.start[k]
	return s


func dice_now() -> Dictionary:
	return st.dream if st.dreaming else st.wake


func loudest() -> String:
	for k in data.stats:
		if st.wake[k] == 20:
			return k
	return ""


func log_line(line: String) -> void:
	st.transcript.append(line)


# ---------- expression helpers (callable from the story file) ----------

func truthy(v) -> bool:
	if v == null:
		return false
	if v is bool:
		return v
	if v is int or v is float:
		return v != 0
	if v is String:
		return v != ""
	return true

func has(k: String) -> bool: return truthy(st.flags.get(k))
func has_flag(k: String) -> bool: return st.flags.has(k)
func flag(k: String): return st.flags.get(k)
func bond(w) -> int: return st.bonds.get(w, 0) if w != null else 0
func held(k: String) -> bool: return st.secrets.get(k, false) == true
func told(k: String) -> bool: return st.told.get(k, false) == true
func frag(id: String) -> bool: return id in st.frags
func table(name: String, key) -> String: return str(data.tables[name].get(key, "")) if data.tables.has(name) else str(data[name].get(key, ""))
func keys(name: String) -> Array: return (data[name] as Dictionary).keys()
func pick(c, a, b): return a if truthy(c) else b
func join(arr: Array, sep: String) -> String: return sep.join(PackedStringArray(arr.map(func(x): return str(x))))
func difficulty_name(i: int) -> String: return data.difficulty_order[i]

func held_count() -> int:
	var n := 0
	for k in st.secrets:
		if st.secrets[k]:
			n += 1
	return n

func without(arr: Array, x) -> Array: return arr.filter(func(y): return y != x)
func without_all(arr: Array, other: Array) -> Array: return arr.filter(func(y): return not (y in other))
func compact(arr: Array) -> Array: return arr.filter(func(y): return y != null)

func concat(a: Array, b: Array) -> Array:
	var out := a.duplicate()
	out.append_array(b)
	return out

func m(name: String, a = null, b = null):
	var def = data.macros.get(name)
	if def == null:
		_fail("unknown macro " + name)
		return null
	if def is Dictionary and def.has("expr"):
		return ev(def.expr, null, a, b)
	return value(def)


# ---------- evaluation ----------

func ev(src: String, it = null, a = null, b = null):
	var e: Expression = _exprs.get(src)
	if e == null:
		e = Expression.new()
		if e.parse(src, INPUTS) != OK:
			_fail("parse error in '%s': %s" % [src, e.get_error_text()])
			return null
		_exprs[src] = e
	var r = e.execute([st.spirit, st.momentum, st.tokens, st.bennies, st.vow, st.tea, st.hasTea, st.hour,
		st.caller, st.follow, st.dreaming, st.visited, st.dreamVisits, st.woke, st.lastLabel, it, a, b], self, false)
	if e.has_execute_failed():
		_fail("evaluation failed in '%s' at node %s: %s" % [src, st.node, e.get_error_text()])
		return null
	return r


## A value is a literal, {"expr"}, {"macro"} or {"if", "then", "else"}.
func value(v, it = null):
	if v is Dictionary:
		if v.has("expr"):
			return ev(v.expr, it)
		if v.has("macro"):
			return m(v.macro)
		if v.has("if"):
			return value(v.then if truthy(ev(v["if"], it)) else v.get("else"), it)
	if v is Array:
		return v.duplicate(true)
	return v


## Fills {{expression}} slots in a template.
func render(tpl: String, it = null) -> String:
	if not tpl.contains("{{"):
		return tpl
	var parts = _tpls.get(tpl)
	if parts == null:
		parts = []
		var rest := tpl
		while true:
			var i := rest.find("{{")
			if i < 0:
				parts.append([false, rest])
				break
			var j := rest.find("}}", i)
			parts.append([false, rest.substr(0, i)])
			parts.append([true, rest.substr(i + 2, j - i - 2).strip_edges()])
			rest = rest.substr(j + 2)
		_tpls[tpl] = parts
	var out := ""
	for p in parts:
		out += str(ev(p[1], it)) if p[0] else p[1]
	return out


## Turns a list of paragraph items into strings.
func paras(items, it = null) -> Array:
	var out := []
	if items == null:
		return out
	for item in items:
		_para(item, it, out)
	return out


func _para(item, it, out: Array) -> void:
	if item is String:
		out.append(render(item, it))
		return
	if item.has("parts"):
		if item.has("if") and not truthy(ev(item["if"], it)):
			return
		var sel := []
		for p in item.parts:
			_para(p, it, sel)
		if sel.is_empty() and not item.get("always", false):
			return
		out.append(render(item.get("prefix", ""), it) + item.get("sep", "").join(PackedStringArray(sel)) + render(item.get("suffix", ""), it))
		return
	if item.has("expr"):
		out.append(str(ev(item.expr, it)))
		return
	if item.has("if"):
		if truthy(ev(item["if"], it)):
			_para(item.t, it, out)
		elif item.has("else"):
			_para(item["else"], it, out)


func text_one(item, it = null) -> String:
	var out := []
	_para(item, it, out)
	return out[0] if out.size() > 0 else ""


# ---------- effects ----------

func _arg(op: Array, i: int, it):
	return value(op[i], it) if i < op.size() else null


func run_fx(ops, it = null) -> void:
	if ops == null:
		return
	for op in ops:
		match op[0]:
			"spirit": fx_spirit(_arg(op, 1, it))
			"bond": fx_bond(_arg(op, 1, it), _arg(op, 2, it))
			"mom": fx_mom(_arg(op, 1, it))
			"mark": fx_mark(_arg(op, 1, it) if op.size() > 1 else 1)
			"flag": st.flags[_arg(op, 1, it)] = _arg(op, 2, it) if op.size() > 2 else true
			"frag": fx_frag(_arg(op, 1, it))
			"token": fx_token()
			"take": st.secrets[_arg(op, 1, it)] = true
			"tell": fx_tell(_arg(op, 1, it))
			"promise": promise(_arg(op, 1, it), _arg(op, 2, it))
			"settle": settle(_arg(op, 1, it), _arg(op, 2, it))
			"set": st[op[1]] = _arg(op, 2, it)
			"add": st[op[1]] += _arg(op, 2, it)
			"push": st[op[1]].append(_arg(op, 2, it))
			"push_all": st[op[1]].append_array(_arg(op, 2, it))
			"floor": st[op[1]] = maxi(st[op[1]], _arg(op, 2, it))
			"if":
				if truthy(ev(op[1], it)):
					run_fx(op[2], it)
				elif op.size() > 3:
					run_fx(op[3], it)
			"do": run_fx(data.effect_macros[op[1]], it)
			_: _fail("unknown effect " + str(op[0]))


func fx_spirit(n: int) -> void:
	var lo: int = rules.spirit_floor_dreaming if st.dreaming else rules.spirit_floor_awake
	st.spirit = maxi(lo, mini(rules.spirit_max, st.spirit + n))

func fx_bond(who, n: int) -> void:
	st.bonds[who] = maxi(rules.bond_min, mini(rules.bond_max, st.bonds[who] + n))

func fx_mom(n: int) -> void:
	st.momentum = maxi(rules.momentum_min, mini(rules.momentum_max, st.momentum + n))

func fx_mark(n: int) -> void:
	st.vow = mini(rules.vow_max, st.vow + rules.vow_boxes_per_mark * (n if n else 1))

func fx_frag(id: String) -> void:
	if id in st.frags:
		return
	st.frags.append(id)
	fx_mark(1)

func fx_token() -> void:
	if st.tokens < st.settings.cap:
		st.tokens += 1
		st.stats.tokensEarned += 1

func fx_keep(key: String) -> void:
	st.stats.secretChoices += 1
	if st.secrets[key] and st.bennies < rules.bennies_max:
		st.bennies += 1
		st.paid[key] += 1
		st.stats.benniesEarned += 1

func fx_tell(key: String) -> void:
	if not st.secrets[key]:
		return
	st.secrets[key] = false
	st.told[key] = true
	var lose := mini(st.bennies, st.paid[key])
	st.bennies -= lose
	st.stats.benniesLost += lose
	st.paid[key] = 0

func promise(to: String, what: String) -> void:
	for p in st.promises:
		if p.to == to and p.what == what:
			return
	st.promises.append({"to": to, "what": what, "kept": null})

func settle(to: String, kept: bool) -> void:
	for p in st.promises:
		if p.to == to and p.kept == null:
			p.kept = kept


# ---------- flow ----------

func start(s: Dictionary) -> Dictionary:
	st = s
	return enter(rules.start_node)


func enter(id: String) -> Dictionary:
	var n: Dictionary = nodes[id]
	var col: Dictionary = rules.collapse
	if not n.get("ending", false) and st.spirit <= col.at_or_below and not (id in col.exempt):
		return enter(col.dreaming if st.dreaming else col.awake)
	st.node = id
	var was_dreaming: bool = st.dreaming
	if n.has("with"):
		st["with"] = n["with"].duplicate()
	run_fx(n.get("enter"))
	var v := {"id": id, "scene": null, "paras": [], "voices": [], "quiet": null, "kind": null, "dreaming": st.dreaming}
	if n.has("scene"):
		v.scene = render(n.scene)
	if n.get("flip", false) and not was_dreaming:
		v.flip = data.stats.map(func(k): return {"stat": k, "from": st.wake[k], "to": st.dream[k]})
	if v.scene:
		log_line("\n== " + v.scene + " ==")
	if n.get("ending", false):
		st.ending = id
		v.kind = "ending"
		v.name = n.name
		v.paras = paras(n.text)
		var g = n.get("growth")
		v.growth = (render(g) if g is String else text_one(g)) if g != null else ""
		for p in v.paras:
			log_line(p)
		log_line("[ENDING: " + n.name + "]")
		st.view = v
		return v
	v.paras = paras(n.text)
	for p in v.paras:
		log_line(p)
	if v.has("flip"):
		log_line("[DREAM ARRANGEMENT: " + ", ".join(PackedStringArray(v.flip.map(func(f): return "%s d%d>d%d" % [f.stat, f.from, f.to]))) + "]")
	var d := dice_now()
	for x in n.get("voices", []):
		if x.has("secret"):
			if not held(x.secret):
				continue
			var sv := secret_voice(x.secret)
			v.voices.append({"stat": sv.stat, "label": sv.label, "die": sv.die, "secret": true, "disguised": sv.disguised, "t": x.t})
		elif d[x.stat] >= x.min:
			v.voices.append({"stat": x.stat, "label": x.stat.to_upper(), "die": d[x.stat], "t": x.t})
	var q := ""
	for k in data.stats:
		if d[k] == 4:
			q = k
			break
	if n.has("quiet") and q != "" and n.quiet.has(q):
		v.quiet = {"stat": q, "label": q.to_upper(), "die": 4, "t": n.quiet[q]}
	for x in v.voices:
		log_line(x.label + (" (d%d)" % x.die if x.die else "") + ": " + x.t)
	if v.quiet:
		log_line(v.quiet.label + " (d4, quiet): " + v.quiet.t)
	if st.dreaming and not was_dreaming:
		var note := []
		_para(rules.dream_entry_note, null, note)
		for line in note:
			log_line(line)
	if n.has("argue"):
		v.argue = n.argue
	if n.has("choices"):
		v.kind = "choices"
		v.choices = build_choices(n).map(func(c): return {"t": c.t, "secret": c.item.get("secret"), "held": held(c.item.secret) if c.item.has("secret") else false})
	elif n.has("check"):
		var c: Dictionary = n.check
		v.kind = "check"
		var opts := []
		for o in build_options(c):
			var diff: String = value(o.diff)
			opts.append({"stat": o.stat, "who": o.get("who"), "label": render(o.label), "diff": diff,
				"die": die_for(o), "ch": data.difficulty[diff], "add": adds_for(o), "hands": o.get("hands", false), "sleeper": o.get("sleeper", false)})
		var so = null
		if c.has("secret_opt") and held(c.secret_opt.secret):
			so = {"t": render(c.secret_opt.t), "secret": c.secret_opt.secret}
		v.check = {"name": c.name, "closed": c.get("closed", false), "options": opts, "secretOpt": so}
	elif n.has("progress"):
		v.kind = "progress"
		v.progress = {"name": n.progress.name, "boxes": st.vow}
	st.view = v
	return v


func secret_voice(key: String) -> Dictionary:
	if st.revealed or st.dreaming:
		return {"stat": "Secret", "label": data.secrets[key].name.to_upper(), "die": null, "disguised": false}
	var how: String = data.secrets[key].disguise
	var k := loudest() if how == "loudest" else how
	return {"stat": k, "label": k.to_upper(), "die": st.wake[k], "disguised": true}


func build_choices(n: Dictionary) -> Array:
	var spec = n.choices
	if spec is Dictionary:
		var picked = []
		for c in spec.cases:
			if not c.has("if") or truthy(ev(c["if"])):
				picked = c.choices
				break
		spec = picked
	var out := []
	for item in spec:
		if item.has("foreach"):
			for x in ev(item.foreach):
				out.append({"item": item, "it": x, "t": text_one(item.t, x)})
		elif not item.has("if") or truthy(ev(item["if"])):
			out.append({"item": item, "it": null, "t": text_one(item.t)})
	return out


## Applies effects, then logs the reply and what changed, in the browser build's order.
func _apply(fx, it, reply: Array) -> void:
	var before: Array = st.frags.duplicate()
	var sec: Dictionary = st.secrets.duplicate()
	run_fx(fx, it)
	for p in reply:
		log_line(p)
	for f in st.frags:
		if not (f in before):
			log_line("[Memory: " + data.frags[f].title + "] " + data.frags[f].t)
	for k in sec:
		if sec[k] and not st.secrets[k]:
			log_line("[SECRET TOLD: " + data.secrets[k].name + ". Outgrown; its Bennies are gone and it no longer pulls.]")
	for k in sec:
		if not sec[k] and st.secrets[k]:
			log_line("[SECRET TAKEN ON: " + data.secrets[k].name + ". Keeping it pays Bennies. It pulls in the dream.]")


func choose(s: Dictionary, i: int) -> Dictionary:
	st = s
	var c: Dictionary = build_choices(nodes[st.node])[i]
	var item: Dictionary = c.item
	var sec = item.get("secret")
	log_line("> " + c.t + (" [" + data.secrets[sec].name + "]" if sec != null else ""))
	if sec != null and held(sec):
		fx_keep(sec)
	_apply(item.get("fx"), c.it, [])
	for p in paras(item.get("reply", []), c.it):
		log_line(p)
	return enter(value(item.next, c.it))


func choose_secret(s: Dictionary) -> Dictionary:
	st = s
	var c: Dictionary = nodes[st.node].check
	var f: Dictionary = c.secret_opt
	log_line("> " + render(f.t) + " [" + data.secrets[f.secret].name + "]")
	fx_keep(f.secret)
	_apply(f.get("fx"), null, paras(f.get("reply", [])))
	st.follow = null
	st.rolls.append({"check": c.name, "stat": data.secrets[f.secret].name, "die": null, "skipped": true})
	return enter(value(c.next))


# ---------- dice ----------

func build_options(c: Dictionary) -> Array:
	return c.options.filter(func(o): return not o.has("if") or truthy(ev(o["if"])))

func die_for(o: Dictionary) -> int:
	return data.people[o.who].lend.die if o.has("who") else dice_now()[o.stat]

func adds_for(o: Dictionary) -> Dictionary:
	var a := 0
	var why := []
	var own := not o.has("who")
	if st.follow != null and st.follow == o.stat and own:
		a += rules.follow_bonus
		why.append("you listened to " + o.stat + " +1")
	var we: Dictionary = data.strengths["Weather Eye"]
	if "Weather Eye" in st.strengths and o.stat == we.stat and not st.dreaming and own:
		a += we.add
		why.append("Weather Eye +1")
	if "Steady Hands" in st.strengths and o.get("hands", false) and own:
		a += data.strengths["Steady Hands"].add
		why.append("Steady Hands +2")
	if o.has("extra") and truthy(ev(o.extra["if"])):
		a += o.extra.n
		why.append(render(o.extra.why))
	return {"adds": mini(a, rules.adds_max), "why": why}


func roll_die(n: int, rng, explode: String) -> Dictionary:
	var total := 0
	var k := 0
	var faces := []
	var max_blow: int = rules.explode_max_blows.chain if explode == "chain" else rules.explode_max_blows.other
	while true:
		var v := 1 + int(floor(rng.next() * n))
		faces.append(v)
		total += v
		if v == n and k < max_blow:
			k += 1
			continue
		break
	return {"total": total, "faces": faces}


func beats(a: int, c: int, ties: String) -> bool:
	return a >= c if ties == "player" else a > c

func judge(score: int, c1: int, c2: int, ties: String) -> String:
	var n := (1 if beats(score, c1, ties) else 0) + (1 if beats(score, c2, ties) else 0)
	return "strong" if n == 2 else ("weak" if n == 1 else "miss")

func score(r: Dictionary) -> int:
	return (r.burned if r.burned != null else r.base + r.adds) + r.bonus

func result(s: Dictionary, r: Dictionary) -> String:
	return judge(score(r), r.c1, r.c2, s.settings.ties)


func roll(s: Dictionary, oi: int, rng) -> Dictionary:
	st = s
	var c: Dictionary = nodes[st.node].check
	var o: Dictionary = build_options(c)[oi]
	var a := adds_for(o)
	var die := die_for(o)
	var d := roll_die(die, rng, st.settings.explode)
	var diff: String = value(o.diff)
	var ch: int = data.difficulty[diff]
	var c1 := 1 + int(floor(rng.next() * ch))
	var c2 := 1 + int(floor(rng.next() * ch))
	var r := {"stat": o.stat, "who": o.get("who"), "label": render(o.label), "diff": diff, "die": die, "faces": d.faces,
		"base": d.total, "adds": a.adds, "why": a.why, "ch": ch, "c1": c1, "c2": c2, "bonus": 0, "burned": null,
		"spends": [], "sleeper": o.get("sleeper", false), "closed": c.get("closed", false), "oi": oi}
	st.lastLabel = r.label
	if o.has("who"):
		st.stats.lent += 1
	r.initial = result(st, r)
	return r


func spend_options(s: Dictionary, r: Dictionary) -> Array:
	st = s
	var o := []
	if st.tokens > 0:
		o.append({"k": "token", "t": "Spend an Adversity Token (+1)", "n": st.tokens})
	for w in st["with"]:
		if data.people.has(w) and st.bonds[w] >= rules.lend_min_bond and not st.lent.get(w, false):
			o.append({"k": "lend:" + w, "t": "Take " + w + "'s token (+1, bond " + str(st.bonds[w]) + ")"})
	if "Night Watch" in st.strengths and not st.watchUsed:
		o.append({"k": "watch", "t": "Night Watch (+2, once per night)"})
	if r.burned == null and st.momentum > r.base + r.adds + r.bonus:
		o.append({"k": "burn", "t": "Burn momentum (score becomes " + str(st.momentum) + ")"})
	if st.bennies > 0:
		o.append({"k": "bennyDie", "t": "Benny: reroll the d" + str(r.die) + ", keep the better", "n": st.bennies})
		o.append({"k": "bennyCh", "t": "Benny: reroll the higher challenge die, keep the lower", "n": st.bennies})
	return o


func spend(s: Dictionary, r: Dictionary, k: String, rng) -> String:
	st = s
	if k == "token" and st.tokens > 0:
		st.tokens -= 1
		st.stats.tokensSpent += 1
		r.bonus += 1
		r.spends.append("token +1")
	elif k.begins_with("lend:"):
		var w := k.substr(5)
		if not st.lent.get(w, false) and st.bonds[w] >= rules.lend_min_bond:
			st.lent[w] = true
			r.bonus += 1
			r.spends.append(w + "'s token +1")
	elif k == "watch" and not st.watchUsed:
		st.watchUsed = true
		r.bonus += data.strengths["Night Watch"].bonus
		r.spends.append("Night Watch +2")
	elif k == "burn" and r.burned == null:
		r.burned = st.momentum
		r.spends.append("burned momentum " + str(st.momentum))
		st.momentum = rules.burn_resets_momentum_to
		st.stats.burns += 1
	elif k == "bennyDie" and st.bennies > 0:
		st.bennies -= 1
		st.stats.benniesSpent += 1
		var d := roll_die(r.die, rng, st.settings.explode)
		var faces := "+".join(PackedStringArray(d.faces.map(func(x): return str(x))))
		r.spends.append("Benny reroll: " + faces + (" (kept)" if d.total > r.base else " (kept old " + str(r.base) + ")"))
		if d.total > r.base:
			r.base = d.total
			r.faces = d.faces
	elif k == "bennyCh" and st.bennies > 0:
		st.bennies -= 1
		st.stats.benniesSpent += 1
		var v := 1 + int(floor(rng.next() * r.ch))
		var hi := "c1" if r.c1 >= r.c2 else "c2"
		var old: int = r[hi]
		r.spends.append("Benny reroll challenge " + str(old) + " to " + str(v) + (" (kept)" if v < old else " (kept " + str(old) + ")"))
		if v < old:
			r[hi] = v
	return result(st, r)


func accept(s: Dictionary, r: Dictionary) -> Dictionary:
	st = s
	var c: Dictionary = nodes[st.node].check
	var res := result(st, r)
	var note = null
	var sv: Dictionary = data.strengths["Soft Voice"]
	if res == "miss" and r.stat == sv.stat and r.sleeper and r.who == null and "Soft Voice" in st.strengths:
		res = "weak"
		note = "Soft Voice turns the miss into a weak hit."
	r.final = res
	var vow_stat: bool = r.stat in c.vow and r.who == null
	var gain := []
	var g: Dictionary = rules.gain
	if res == "strong":
		if vow_stat:
			fx_mark(g.strong_vow_marks)
			gain.append("vow +1 mark")
		else:
			fx_mom(g.strong_momentum)
			gain.append("momentum +2")
	elif res == "weak":
		fx_mom(g.weak_momentum)
		gain.append("momentum +1")
	else:
		var before: int = st.tokens
		fx_token()
		gain.append("Adversity Token +1" if st.tokens > before else "Adversity Token (at cap)")
	var results: Dictionary = c.results
	var rs = results.get("any" if r.who != null else r.stat)
	if rs == null:
		rs = results.get(r.stat)
	if rs == null:
		rs = results.get("any")
	var ro: Dictionary = rs[res]
	var who: String = (r.who + "'s ") if r.who != null else ""
	var faces := "+".join(PackedStringArray(r.faces.map(func(x): return str(x))))
	log_line("[CHECK " + c.name + " | " + who + r.stat + " d" + str(r.die) + " rolled " + faces
		+ (" +" + str(r.adds) if r.adds else "") + " vs " + r.diff + " " + str(r.c1) + " & " + str(r.c2)
		+ (" | spent: " + ", ".join(PackedStringArray(r.spends)) if r.spends.size() else "")
		+ " | score " + str(score(r)) + " = " + data.result_words[res].to_upper() + " | " + ", ".join(PackedStringArray(gain)) + "]")
	var text := paras(ro.get("t", []))
	_apply(ro.get("fx"), null, text)
	st.follow = null
	st.rolls.append({"check": c.name, "stat": r.stat, "who": r.who, "die": r.die, "faces": r.faces, "adds": r.adds,
		"diff": r.diff, "c1": r.c1, "c2": r.c2, "initial": r.initial, "final": res, "spends": r.spends.duplicate(),
		"score": score(r), "dream": st.dreaming, "note": note})
	return enter(value(c.next))


func progress_roll(s: Dictionary, rng) -> Dictionary:
	st = s
	var die: int = rules.progress_challenge_die
	var r := {"progress": true, "boxes": st.vow, "c1": 1 + int(floor(rng.next() * die)), "c2": 0}
	r.c2 = 1 + int(floor(rng.next() * die))
	r.final = judge(st.vow, r.c1, r.c2, st.settings.ties)
	return r


func accept_progress(s: Dictionary, r: Dictionary) -> Dictionary:
	st = s
	var p: Dictionary = nodes[st.node].progress
	var ro: Dictionary = p.results[r.final]
	log_line("[PROGRESS ROLL " + p.name + " | " + str(r.boxes) + " boxes vs " + str(r.c1) + " & " + str(r.c2) + " = " + data.result_words[r.final].to_upper() + "]")
	st.flags.vowResult = r.final
	_apply(null, null, paras(ro.get("t", [])))
	st.rolls.append({"check": "Vow: " + p.name, "stat": "Progress", "die": null, "boxes": r.boxes, "c1": r.c1, "c2": r.c2, "final": r.final, "spends": []})
	return enter(value(p.next))
