extends Control
## Night Eleven, playable: the dialogue box over the GDScript rules engine.
##
## Everything the player reads comes from the engine's own transcript, so what is on screen,
## what the replay test checks and what the playtest log saves are the same lines.
## Setup (arrange Isa's dice, pick two strengths, rules) -> play -> ending -> again.
## Mouse or keyboard: arrows/Tab move between buttons, Enter/Space press, 1-9 press the nth button.
## Each run writes playtests/night_eleven_<date>_<time>.txt at the repo root, updated after every step.
##
## User args (after `--`): --auto=N presses the first button N times (smoke test; its log goes to user://playtests
## and says AUTO), --shot=PATH saves a screenshot afterwards, --quit quits.

const Rules := preload("res://scripts/story/night_eleven_rules.gd")
const Rng := preload("res://addons/gamekit/story/mulberry32.gd")
const PORTRAIT_DIR := "res://assets/portraits/lamplight/"
## Lamplight portraits (ChatGPT; style in docs/art_bible_lamplight.md): neutral, plus one emotional
## variant on the nodes in PORTRAIT_MOODS. Anyone missing here gets a name card.
const PORTRAITS := {"Isa": "isa_neutral", "Tomas": "tomas_neutral", "June": "june_neutral",
	"Delphine": "delphine_neutral", "Oskar": "oskar_neutral", "Rafa": "rafa_neutral",
	"Bram": "bram_neutral", "Ilse": "ilse_neutral", "Femi": "femi_neutral", "Matti": "matti_neutral",
	"Broadcast": "broadcast_announcement", "Okonjo child": "okonjo_a_reading",
	"Okonjo sibling": "okonjo_b_farewell"}
const PORTRAIT_MOODS := {
	"Delphine": {"morning": "delphine_relief", "watchDawn": "delphine_relief"},
	"Oskar": {"linnetTalk": "oskar_resolve"},
	"Rafa": {"leantoTalk": "rafa_shame"},
	"Bram": {"bedsideEnd": "bram_reassuring"},
	"Ilse": {"dawn": "ilse_dismay"},
	"Isa": {"dawn": "isa_hesitant_smile", "watchDawn": "isa_hesitant_smile", "morning": "isa_hesitant_smile"},
	"Tomas": {"tomasChoice": "tomas_hurt"},
	"Femi": {"cliff": "femi_anxiety", "watch": "femi_relief"},
	"Matti": {"page": "matti_remembering"},
	"June": {"juneAsk": "june_concerned", "juneAlone": "june_concerned"},
}
const TOMAS_NODES := ["bakery", "tomasChoice"]
const PRESETS := {
	"The pilot": {},
	"The listener": {"Charm": 20, "Brains": 12, "Grit": 10, "Brawn": 8, "Flight": 6, "Fight": 4},
	"The stubborn one": {"Fight": 20, "Grit": 12, "Brawn": 10, "Brains": 8, "Charm": 6, "Flight": 4},
}
const STAT_COLORS := {
	"Brains": "#8fc1e3", "Brawn": "#e3a16f", "Fight": "#e3736f", "Flight": "#9fd6a8",
	"Charm": "#e7a6cf", "Grit": "#d9c27a", "Secret": "#c9a2ff", "Progress": "#cfd8dc",
}
const INK := Color("#ece3d2")
const DIM := Color("#a99f8f")
const AMBER := Color("#e7a45d")
const BG_WAKE := Color("#121a1f")
const BG_DREAM := Color("#1b1526")
const PANEL := Color("#1a252b")

var rules
var rng
var seed := 0
var st: Dictionary
var dice := {}
var strengths: Array = ["Weather Eye", "Steady Hands"]
var settings := {}
var pick_stat := ""
var shown := 0
var log_path := ""
var started_at := ""
var auto_steps := 0

const Shore := preload("res://scripts/locations/shore.gd")
const Arc := preload("res://scripts/story/days_12_14.gd")
const ArcStage := preload("res://scripts/locations/arc_stage.gd")
const ARC_PLACES := {
	"broadcast":"leanto", "bedside":"eight", "hall":"hall", "page":"hall",
	"cliff":"cliff", "firelight":"fire", "pale_shore":"pale", "shells":"pale",
	"watch":"pim", "vote":"assembly", "last_word":"assembly",
	"broken_vote":"assembly", "scout":"assembly", "crossing":"assembly"
}
const LOCATIONS := {
	"shed":"shed", "shedTalk":"shed", "teaAsk":"shed", "teaSteal":"shed",
	"eight":"eight", "bedside":"eight", "bedsideWords":"eight", "bedsideEnd":"eight",
	"leanto":"leanto", "leantoTalk":"leanto", "nine":"fire",
	"watch":"watch", "watchDawn":"watchDawn", "side":"side", "hand":"hand",
	"fire": "fire", "juneAsk": "fire", "seven": "fire",
	"linnet": "linnet", "linnetTalk": "linnet", "pim": "pim", "night": "night", "caller": "night",
	"dream": "dream", "dreamPick": "dream", "quay": "quay", "gangway": "gangway",
	"twothirtyfive": "berth", "castoff": "berth", "whoBoards": "berth", "boarding": "berth",
	"bakery": "bakery", "tomasChoice": "bakery", "dawn": "dawn",
	"morning": "morning", "vowroll": "morning", "tell": "morning"
}
const WALKS := {
	"hall":"Read the register", "cliff":"Walk to the lookout", "pale":"Go to Pim", "assembly":"Join the vote",
	"shed":"Go to Delphine", "eight":"Join the singers", "leanto":"Go to Rafa",
	"watch":"Take watch", "watchDawn":"Go to June", "side":"Go to Tomas", "hand":"Join your caller",
	"fire": "Join the fire", "linnet": "Walk to the Linnet", "pim": "Go to the bedrolls",
	"night": "Return to camp", "dream": "Walk down the quay", "quay": "Look for Ilse",
	"gangway": "Go to the gangway", "berth": "Go to the berth", "dawn": "Walk to the water",
	"morning": "Return to the fire", "bakery": "Walk to Tomas"
}
var location_scene
var location_key := ""
var entry_line := 0
var room_view: SubViewportContainer
var approach: Button
var bg: ColorRect
var setup_box: Control
var play_box: Control
var feed: VBoxContainer
var scroll: ScrollContainer
var actions: VBoxContainer
var sheet: RichTextLabel
const DialogueBox := preload("res://addons/gamekit/ui/dialogue_box.gd")
const Lamp := preload("res://scripts/ui/lamplight_skin.gd")
const TitleScreen := preload("res://scripts/ui/title_screen.gd")
## Title screen and chapter cards. Off under test scripts (a SceneTree script), so checks and their
## captures see the play screen; a test can switch it back on after the scene is ready.
var presentation := true
var title: Control
var chapters_shown := {}
var dialogue: DialogueBox
var stat_rows: VBoxContainer
var strength_rows: HBoxContainer
var begin_btn: Button


func _ready() -> void:
	rules = Rules.new()
	if rules.errors.size():
		push_error("rules failed to load: %s" % rules.errors)
	dice = (rules.data.default_dice as Dictionary).duplicate()
	settings = (rules.data.default_settings as Dictionary).duplicate()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--auto="):
			auto_steps = int(a.get_slice("=", 1))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	bg = ColorRect.new()
	bg.color = BG_WAKE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_build_setup()
	_build_play()
	_show_setup()
	presentation = get_tree().get_script() == null and auto_steps == 0
	if presentation:
		show_title()
	if auto_steps > 0:
		_auto.call_deferred()


# ================================================================ helpers

func _label(text: String, size := 18, color := INK) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String, cb: Callable, size := 18) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(cb)
	return b


func _panel(child: Control, color := PANEL, pad := 14) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(pad)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(child)
	return p


func _esc(s: String) -> String:
	return s.replace("[", "[lb]")


func _col(stat: String) -> String:
	return STAT_COLORS.get(stat, "#ece3d2")


func _pct(x: float) -> String:
	return str(roundi(x * 100.0))


# ================================================================ setup screen

func _build_setup() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)
	setup_box = margin
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	layout.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	sc.add_child(v)
	v.add_child(_label("THE COMMON DREAM  ·  NIGHT ELEVEN", 16, AMBER))
	v.add_child(_label("Arrange Isa", 34))
	v.add_child(_label("Six stats, six dice. Click one die, then another, to swap them. That is Isa awake. In the dream every die turns over: d20 becomes d4, d12 becomes d6, d10 becomes d8. The voice she leans on all day goes quiet there, and the voice she never listens to gets loud.", 17, DIM))
	stat_rows = VBoxContainer.new()
	v.add_child(stat_rows)
	var presets := HBoxContainer.new()
	presets.add_theme_constant_override("separation", 8)
	for name in PRESETS:
		presets.add_child(_button(name, _preset.bind(name), 16))
	presets.add_child(_button("Shuffle", _preset.bind("shuffle"), 16))
	for preset in presets.get_children():
		preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		preset.alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(presets)
	v.add_child(_label("Strengths: pick two", 22))
	strength_rows = HBoxContainer.new()
	strength_rows.add_theme_constant_override("separation", 8)
	v.add_child(strength_rows)
	v.add_child(_label("Secret Hindrance: Cast Off Early. When the sirens started, you cast off with people still running for the gangway. You've told no one. Choosing a line that keeps it pays a Benny, up to 3. Telling it to someone awake outgrows it. It has a voice, and the voice is disguised.", 16, Color(_col("Secret"))))
	var rules_row := HBoxContainer.new()
	rules_row.add_theme_constant_override("separation", 10)
	var rules_label := _label("Rules:", 16, DIM)
	rules_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	rules_row.add_child(rules_label)
	rules_row.add_child(_option("ties", [["challenge", "Ties: challenge die wins"], ["player", "Ties: you win"]]))
	rules_row.add_child(_option("explode", [["chain", "Dice explode: chain"], ["once", "Dice explode: once"]]))
	rules_row.add_child(_option("cap", [[5, "Token cap 5"], [3, "Token cap 3"], [99, "No token cap"]]))
	v.add_child(rules_row)
	begin_btn = _button("Go down to the fire", _begin, 22)
	begin_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(begin_btn)
	v.add_child(_label("Keys: arrows or Tab to move, Enter or Space to press, 1 to 9 for the numbered buttons.", 14, DIM))


func _option(key: String, items: Array) -> OptionButton:
	var o := OptionButton.new()
	o.add_theme_font_size_override("font_size", 15)
	for i in items.size():
		o.add_item(items[i][1], i)
		if str(items[i][0]) == str(settings[key]):
			o.select(i)
	o.item_selected.connect(func(i): settings[key] = items[i][0])
	return o


func _render_setup() -> void:
	for c in stat_rows.get_children():
		c.queue_free()
	for s in rules.data.stats:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var n := _label(s, 20, Color(_col(s)))
		n.custom_minimum_size = Vector2(90, 0)
		row.add_child(n)
		var cov := _label(rules.data.stat_covers[s], 15, DIM)
		cov.custom_minimum_size = Vector2(300, 0)
		row.add_child(cov)
		var d: int = dice[s]
		var b := _button("%s d%d awake   ·   d%d in the dream" % ["▶" if pick_stat == s else " ", d, int(rules.data.mirror[str(d)])], _swap.bind(s), 17)
		b.custom_minimum_size = Vector2(320, 36)
		row.add_child(b)
		stat_rows.add_child(row)
	for c in strength_rows.get_children():
		c.queue_free()
	for k in rules.data.strengths:
		var b := _button(("✓ " if k in strengths else "   ") + k + "\n" + rules.data.strengths[k].text, _toggle_strength.bind(k), 15)
		b.custom_minimum_size = Vector2(250, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strength_rows.add_child(b)


func _swap(s: String) -> void:
	if pick_stat == "":
		pick_stat = s
	elif pick_stat == s:
		pick_stat = ""
	else:
		var t: int = dice[pick_stat]
		dice[pick_stat] = dice[s]
		dice[s] = t
		pick_stat = ""
	_render_setup()


func _preset(name: String) -> void:
	if name == "shuffle":
		var z: Array = rules.data.sizes.duplicate()
		z.shuffle()
		for i in rules.data.stats.size():
			dice[rules.data.stats[i]] = z[i]
	elif PRESETS[name].is_empty():
		dice = (rules.data.default_dice as Dictionary).duplicate()
	else:
		dice = (PRESETS[name] as Dictionary).duplicate()
	pick_stat = ""
	_render_setup()


func _toggle_strength(k: String) -> void:
	if k in strengths:
		strengths.erase(k)
	else:
		strengths.append(k)
		if strengths.size() > 2:
			strengths.pop_front()
	_render_setup()


func _show_setup() -> void:
	if rules is Arc:
		rules = Rules.new()
	_clear_location()
	bg.color = BG_WAKE
	play_box.visible = false
	setup_box.visible = true
	_render_setup()
	begin_btn.grab_focus.call_deferred()


# ================================================================ play screen

func _build_play() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	play_box = margin
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	margin.add_child(h)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	h.add_child(left)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	feed = VBoxContainer.new()
	feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed.add_theme_constant_override("separation", 10)
	scroll.add_child(feed)
	dialogue = DialogueBox.new(Color("#202e35"), DIM)
	actions = dialogue.actions
	left.add_child(dialogue)
	sheet = RichTextLabel.new()
	sheet.bbcode_enabled = true
	sheet.fit_content = false
	sheet.scroll_active = true
	sheet.custom_minimum_size = Vector2(300, 0)
	sheet.add_theme_font_size_override("normal_font_size", 15)
	sheet.add_theme_font_size_override("bold_font_size", 15)
	sheet.add_theme_color_override("default_color", INK)
	var sp := _panel(sheet)
	sp.custom_minimum_size = Vector2(320, 0)
	h.add_child(sp)


func _set_portrait(slot: VBoxContainer, who: String) -> void:
	var file: String = PORTRAIT_MOODS.get(who, {}).get(str(st.get("node", "")), PORTRAITS.get(who, ""))
	var path := PORTRAIT_DIR + file + ".png"
	if who.is_empty():
		dialogue.speaker(slot, "")
	elif not file.is_empty() and ResourceLoader.exists(path):
		dialogue.speaker(slot, who, load(path))
	else:
		dialogue.speaker(slot, who + " (portrait to come)")


func show_title() -> void:
	if title == null:
		title = TitleScreen.new()
		title.new_game.connect(_close_title)
		add_child(title)
	title.show()
	title.buttons[0].grab_focus.call_deferred()


func _close_title() -> void:
	title.hide()
	_show_setup()


func _chapter(node: String, card: String) -> void:
	if presentation and not chapters_shown.has(node):
		chapters_shown[node] = true
		Lamp.show_chapter(self, card)


func _continue_arc() -> void:
	var arc := Arc.new()
	var next_state := arc.continue_from(st)
	if next_state.is_empty():
		return
	rules = arc
	st = next_state
	_refresh()


func _begin() -> void:
	if rules is Arc:
		rules = Rules.new()
	_clear_location()
	if strengths.size() < 2:
		begin_btn.text = "Pick two strengths first"
		get_tree().create_timer(1.6).timeout.connect(func(): begin_btn.text = "Go down to the fire")
		return
	seed = int(Time.get_unix_time_from_system() * 1000.0) % 2147483647
	rng = Rng.new(seed)
	st = rules.new_state(dice, strengths, settings)
	var t := Time.get_datetime_dict_from_system()
	started_at = "%04d-%02d-%02d %02d:%02d:%02d" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	var dir := ProjectSettings.globalize_path("res://").path_join("../playtests").simplify_path()
	if auto_steps > 0 or DirAccess.make_dir_recursive_absolute(dir) != OK:
		dir = ProjectSettings.globalize_path("user://playtests")
		DirAccess.make_dir_recursive_absolute(dir)
	log_path = dir.path_join("night_eleven_%04d%02d%02d_%02d%02d%02d.txt" % [t.year, t.month, t.day, t.hour, t.minute, t.second])
	for c in feed.get_children():
		c.queue_free()
	shown = 0
	setup_box.visible = false
	play_box.visible = true
	chapters_shown.clear()
	_chapter("start", "chapter_11")
	rules.start(st)
	_refresh()


# ---------------------------------------------------------------- rendering the transcript

func _clear_location() -> void:
	if location_scene == null:
		return
	room_view.hide()
	room_view.queue_free()
	approach.hide()
	approach.queue_free()
	location_scene = null
	location_key = ""
	bg.show()
	play_box.show()


func _sync_location() -> void:
	var next: String = ARC_PLACES[st.node] if rules is Arc else LOCATIONS.get(st.node, "")
	if location_key == next:
		if st.node == "bedsideWords":
			location_scene.kneel_by(st.flags.bedsideAt)
		if st.node == "boarding":
			location_scene.leaving = true
		return
	_clear_location()
	if next.is_empty():
		return
	location_key = next
	room_view = SubViewportContainer.new()
	room_view.stretch = true
	room_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(room_view)
	move_child(room_view, 0)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	room_view.add_child(viewport)
	# Fade each place up from the night instead of a hard cut.
	DialogueBox.fade_in(room_view)
	if next == "bakery":
		location_scene = load("res://scenes/bakery_look.tscn").instantiate()
		location_scene.story_mode = true
	else:
		location_scene = ArcStage.new() if next in ArcStage.SETS else Shore.new()
		location_scene.location = next
		location_scene.encounter = st.node
		location_scene.has_tea = st.hasTea
		if rules is Arc:
			if st.node == "bedside":
				location_scene.encounter = "day12_bedside"
			location_scene.awakened = st.woke.duplicate()
			location_scene.june_asleep = st.flags.night_eleven_ending == "asked" and "June" not in st.woke
		if st.caller != null:
			location_scene.caller = str(st.caller)
		location_scene.leaving = st.node == "boarding"
	location_scene.conversation_requested.connect(_open_dialogue)
	viewport.add_child(location_scene)
	bg.hide()
	play_box.hide()
	var prompt: String = WALKS[next]
	if st.node == "teaSteal":
		prompt = "Go to the apron"
	elif rules is Arc:
		prompt = {"broadcast":"Listen to the radio", "bedside":"Join the family", "watch":"Check on Pim"}.get(st.node,prompt)
	approach = _button(prompt, location_scene.approach_target)
	Lamp.style_walk(approach, next)
	approach.custom_minimum_size.x = 252
	approach.alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(approach)
	approach.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	approach.position -= Vector2(24, 24)
	approach.pressed.connect(approach.hide)
	# Keep repeat visits and short transitions flowing without another walk.
	if auto_steps > 0 or st.ending != null or st.node in ["tomasChoice", "dreamPick", "boarding", "morning", "night", "pim"]:
		location_scene.isa.global_position = location_scene.destination
		location_scene.start_conversation()


func _open_dialogue() -> void:
	approach.hide()
	_scroll_to.call_deferred(entry_line)
	bg.show()
	bg.color = Color(BG_DREAM if st.dreaming else BG_WAKE, 0.81)
	play_box.show()
	_focus_first.call_deferred()


func _refresh() -> void:
	var lines: Array = st.transcript
	var first_new := feed.get_child_count()
	while shown < lines.size():
		_add_line(str(lines[shown]))
		shown += 1
	bg.color = BG_DREAM if st.dreaming else BG_WAKE
	entry_line = first_new
	_sync_location()
	if location_scene != null and location_scene.in_dialogue:
		bg.color = Color(bg.color, 0.81)
	var other := ""
	if rules is Arc:
		other = {"broadcast":"Broadcast","hall":"Okonjo child","crossing":"Okonjo sibling","firelight":"Oskar","bedside":"Femi","page":"Matti","cliff":"Femi","watch":"Femi",
			"vote":"Rafa","last_word":"Rafa"}.get(st.node,"")
	elif st.node in TOMAS_NODES:
		other = "Tomas"
	elif st["with"].size() > 0:
		other = st["with"][0]
	if rules is Arc and st.node == "vote":
		_chapter("vote", "beach_vote")
	if rules is Arc and Lamp.CHAPTERS.has(st.node):
		_chapter(st.node, Lamp.CHAPTERS[st.node])
	_set_portrait(dialogue.left, "Isa")
	_set_portrait(dialogue.right, other)
	_render_sheet()
	_render_actions()
	_write_log()
	_scroll_to.call_deferred(first_new)


## Bring the new text into view: its first line at the top when it is taller than the window.
func _scroll_to(first_new: int) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var bottom := int(scroll.get_v_scroll_bar().max_value - scroll.size.y)
	if first_new < feed.get_child_count():
		var top := int((feed.get_child(first_new) as Control).position.y) - 8
		scroll.scroll_vertical = mini(top, bottom)
	else:
		scroll.scroll_vertical = bottom


var _voice_re := RegEx.create_from_string("^([A-Z][A-Z' ]{2,})( \\(d(\\d+)(, quiet)?\\))?: (.*)$")

func _add_line(line: String) -> void:
	line = line.strip_edges()
	if line == "":
		return
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.selection_enabled = true
	r.add_theme_font_size_override("normal_font_size", 19)
	r.add_theme_font_size_override("bold_font_size", 19)
	r.add_theme_font_size_override("italics_font_size", 19)
	r.add_theme_color_override("default_color", INK)
	var bb := ""
	if line.begins_with("== ") and line.ends_with(" =="):
		bb = "\n[font_size=24][color=#e7a45d]%s[/color][/font_size]" % _esc(line.substr(3, line.length() - 6))
	elif line.begins_with("> "):
		bb = "[color=#9fb7c2][i]%s[/i][/color]" % _esc(line.substr(2))
	elif line.begins_with("[ENDING: "):
		bb = "[font_size=28][color=#e7a45d]%s[/color][/font_size]" % _esc(line.trim_prefix("[ENDING: ").trim_suffix("]"))
	elif line.begins_with("[Memory: "):
		bb = "[color=#d9c27a][b]MEMORY · " + _esc(line.substr(9, line.find("]") - 9).to_upper()) + "[/b]\n" + _esc(line.substr(line.find("]") + 2)) + "[/color]"
	elif line.begins_with("[SECRET"):
		bb = "[color=%s]%s[/color]" % [_col("Secret"), _esc(line.trim_prefix("[").trim_suffix("]"))]
	elif line.begins_with("[CHECK ") or line.begins_with("[PROGRESS ROLL"):
		bb = "[font_size=15][color=#a99f8f]%s[/color][/font_size]" % _esc(line.trim_prefix("[").trim_suffix("]"))
	elif line.begins_with("[") and line.ends_with("]"):
		bb = "[color=#c9a2ff][i]%s[/i][/color]" % _esc(line.trim_prefix("[").trim_suffix("]"))
	else:
		var m := _voice_re.search(line)
		if m:
			var label := m.get_string(1)
			var stat := label.capitalize().replace(" ", "")
			var color: String = STAT_COLORS.get(stat, _col("Secret"))
			var quiet := m.get_string(4) != ""
			var die := m.get_string(3)
			bb = "[indent][color=%s][b]%s%s%s[/b]   %s[/color][/indent]" % [color, _esc(label), (" d" + die) if die != "" else "", " · your quietest voice" if quiet else "", _esc(m.get_string(5))]
		else:
			bb = _esc(line)
	r.text = bb
	feed.add_child(r)


func _render_sheet() -> void:
	var cur: Dictionary = st.dream if st.dreaming else st.wake
	var other: Dictionary = st.wake if st.dreaming else st.dream
	var cap := "" if int(st.settings.cap) >= 99 else "/" + str(st.settings.cap)
	var t := "[color=#e7a45d][b]%s[/b][/color]\n" % ("DREAMING · dice turned over" if st.dreaming else "AWAKE")
	var badge := 11
	if rules is Arc:
		if st.node in ["hall", "page"]:
			badge = 12
		elif st.node in ["pale_shore", "shells"]:
			badge = 13
		elif st.node in ["watch", "vote", "last_word", "scout", "crossing", "broken_vote"]:
			badge = 14
		else:
			badge = 0
	if badge:
		t = "[img=100x30]%sbadge_%d.png[/img]  " % [Lamp.UI, badge] + t
	if st.node == "twothirtyfive":
		t += "[img=32x32]%sclock.png[/img]  2:38 a.m.\n" % Lamp.UI
	t += "%s   Momentum [b]%d[/b]\nTokens [b]%d%s[/b]   Bennies %s\n\n" % [Lamp.spirit_meter(st.spirit), st.momentum, st.tokens, cap, _pips(st.bennies, 3)]
	for s in rules.data.stats:
		t += "[color=%s][b]%s[/b][/color] d%d%s   [color=#a99f8f]%s d%d[/color]\n" % [_col(s), s, cur[s], " · quietest" if cur[s] == 4 else "", "awake" if st.dreaming else "dream", other[s]]
	t += "\n[b]Vow:[/b] Find out why Matti stayed\n%s  %d of 10\n" % [_pips(st.vow, 10), st.vow]
	t += "\n[b]Bonds[/b]\n"
	for k in rules.data.people:
		t += "%s %s %d%s%s\n" % [k, _pips(st.bonds[k], 10), st.bonds[k], " · lends" if st.bonds[k] >= 3 else "", " (lent)" if st.lent.get(k, false) else ""]
	var pull := 0
	var secs := []
	for k in rules.data.secrets:
		if st.secrets.get(k, false):
			pull += 1
			secs.append(rules.data.secrets[k].name + " · held")
		elif st.told.get(k, false):
			secs.append(rules.data.secrets[k].name + " · told")
	t += "\n[b]Secrets · Pull %d[/b]\n[color=#c9a2ff]%s[/color]\n" % [pull, "\n".join(PackedStringArray(secs)) if secs.size() else "none"]
	if st.promises.size():
		t += "\n[b]Promises[/b]\n"
		for p in st.promises:
			t += "%s: %s%s\n" % [p.to, p.what, " ✓" if p.kept == true else (" ✗" if p.kept == false else "")]
	if st.caller != null:
		t += "\n[b]Caller[/b] %s\n" % st.caller
	t += "\n[b]Strengths[/b]\n%s\n" % " · ".join(PackedStringArray(st.strengths))
	t += "\n[color=#a99f8f]Log: %s[/color]" % _esc(log_path.get_file())
	sheet.text = t


func _pips(n: int, mx: int) -> String:
	return "[color=#e7a45d]" + "●".repeat(maxi(n, 0)) + "[/color][color=#3c4a50]" + "●".repeat(maxi(mx - n, 0)) + "[/color]"


# ---------------------------------------------------------------- actions in the dialogue box

func _clear_actions() -> void:
	dialogue.clear_actions()


func _numbered(i: int, text: String, cb: Callable, color := "") -> Button:
	var b := dialogue.numbered(i, text, cb, color)
	Lamp.style_choice(b)
	return b


func _focus_first() -> void:
	dialogue.focus_first()


func _render_actions() -> void:
	_clear_actions()
	var v: Dictionary = st.view
	match v.kind:
		"choices":
			for i in v.choices.size():
				var c: Dictionary = v.choices[i]
				var txt: String = c.t
				if c.secret != null:
					txt += "   [%s%s]" % [rules.data.secrets[c.secret].name, " · Benny" if c.held else ""]
				_numbered(i, txt, _on_choice.bind(i), _col("Secret") if c.secret != null else "")
		"check":
			var c: Dictionary = v.check
			actions.add_child(_label(("CLOSED CHECK · ONE CHANCE" if c.closed else "MARKED CHECK") + (" · DREAM DICE" if st.dreaming else "") + "   " + c.name, 16, AMBER))
			for i in c.options.size():
				var o: Dictionary = c.options[i]
				var od := _odds(o.die, o.add.adds, o.ch)
				var who: String = (o.who.to_upper() + "'S ") if o.who != null else ""
				var txt := "%s%s d%d%s vs %s 2d%d  ·  %s\n      Strong %s%%  Weak %s%%  Miss %s%%%s" % [
					who, o.stat.to_upper(), o.die, (" +%d" % o.add.adds) if o.add.adds else "", o.diff, o.ch, o.label,
					_pct(od.strong), _pct(od.weak), _pct(od.miss), ("   (" + ", ".join(PackedStringArray(o.add.why)) + ")") if o.add.why.size() else ""]
				_numbered(i, txt, _on_option.bind(i), _col(o.who if o.who != null else o.stat))
			if c.secretOpt != null:
				_numbered(c.options.size(), "%s · SECRET, no roll  ·  %s" % [rules.data.secrets[c.secretOpt.secret].name.to_upper(), c.secretOpt.t], _on_secret_opt, _col("Secret"))
		"progress":
			var p: Dictionary = v.progress
			var od := _progress_odds(p.boxes)
			actions.add_child(_label("PROGRESS ROLL · VOW   %s\n%d filled boxes against 2d10.  Strong %s%%  Weak %s%%  Miss %s%%" % [p.name, p.boxes, _pct(od.strong), _pct(od.weak), _pct(od.miss)], 17, AMBER))
			_numbered(0, "Roll", _on_progress)
		"ending":
			var card := Lamp.ending_card(str(st.ending))
			if card != null and not feed.has_node("EndingCard_" + str(st.ending)):
				var r := TextureRect.new()
				r.name = "EndingCard_" + str(st.ending)
				r.texture = card
				r.custom_minimum_size = Vector2(0, 300)
				r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				feed.add_child(r)
			actions.add_child(_label(("DAY 14 · " if rules is Arc else "NIGHT ELEVEN · ") + v.name, 22, AMBER))
			if v.growth != "":
				actions.add_child(_label(v.growth, 17))
			actions.add_child(_label(_summary_line(), 15, DIM))
			if not log_path.is_empty():
				actions.add_child(_label("Playtest log saved: " + log_path, 14, DIM))
			var offset := 0
			if not rules is Arc and st.ending in Arc.new().data.continues:
				_numbered(0, "Continue to Day 12", _continue_arc)
				offset = 1
			_numbered(offset, "Play again, same Isa", _begin)
			_numbered(offset + 1, "Rearrange Isa", _show_setup)
	_focus_first.call_deferred()


func _on_choice(i: int) -> void:
	rules.choose(st, i)
	_refresh()


func _on_secret_opt() -> void:
	rules.choose_secret(st)
	_refresh()


func _on_progress() -> void:
	var r: Dictionary = rules.progress_roll(st, rng)
	_clear_actions()
	actions.add_child(_label("Progress %d  vs  d10 %d & d10 %d   →   %s" % [r.boxes, r.c1, r.c2, rules.data.result_words[r.final].to_upper()], 22, AMBER))
	_numbered(0, "Continue", func(): rules.accept_progress(st, r); _refresh())
	_focus_first.call_deferred()


func _on_option(i: int) -> void:
	var r: Dictionary = rules.roll(st, i, rng)
	_show_roll(r)


func _show_roll(r: Dictionary) -> void:
	_clear_actions()
	var res: String = rules.result(st, r)
	var parts := ("momentum %d" % r.burned) if r.burned != null else "+".join(PackedStringArray(r.faces.map(func(x): return str(x)))) + ((" + %d" % r.adds) if r.adds else "")
	var who: String = (r.who + "'s ") if r.who != null else ""
	actions.add_child(_label("%s%s d%d%s:  %s%s  =  %d     vs     d%d %d  &  d%d %d" % [
		who, r.stat, r.die, " (exploded)" if r.faces.size() > 1 and r.burned == null else "", parts,
		(" + %d" % r.bonus) if r.bonus else "", rules.score(r), r.ch, r.c1, r.ch, r.c2], 20, Color(_col(r.who if r.who != null else r.stat))))
	actions.add_child(_label(rules.data.result_words[res].to_upper(), 26, AMBER if res != "miss" else Color("#e3736f")))
	if r.why.size():
		actions.add_child(_label("Adds: " + ", ".join(PackedStringArray(r.why)), 14, DIM))
	if r.spends.size():
		actions.add_child(_label("Spent: " + ", ".join(PackedStringArray(r.spends)), 14, DIM))
	var n := 0
	_numbered(n, "Accept the roll", _on_accept.bind(r))
	if res != "strong":
		for o in rules.spend_options(st, r):
			n += 1
			_numbered(n, o.t + ((" (%d left)" % o.n) if o.has("n") else ""), _on_spend.bind(r, o.k))
	_render_sheet()
	_write_log()
	_focus_first.call_deferred()


func _on_spend(r: Dictionary, k: String) -> void:
	rules.spend(st, r, k, rng)
	_show_roll(r)


func _on_accept(r: Dictionary) -> void:
	rules.accept(st, r)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: int = event.physical_keycode
	if location_scene != null and not location_scene.in_dialogue and k == KEY_E:
		location_scene.start_conversation()
		get_viewport().set_input_as_handled()
		return
	if k >= KEY_1 and k <= KEY_9 and dialogue.activate(k - KEY_1):
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- odds (display only; same maths as the browser build)

func _die_dist(n: int) -> Dictionary:
	var d := {}
	var max_blow := 8 if st.settings.explode == "chain" else 1
	_rec(d, n, 0, 1.0, 0, max_blow)
	return d


func _rec(d: Dictionary, n: int, t: int, p: float, k: int, max_blow: int) -> void:
	for v in range(1, n + 1):
		var q := p / n
		if v == n and k < max_blow:
			_rec(d, n, t + v, q, k + 1, max_blow)
		else:
			d[t + v] = d.get(t + v, 0.0) + q


func _p_beat(a: int, ch: int) -> float:
	return clampf(float(a if st.settings.ties == "player" else a - 1), 0.0, float(ch)) / ch


func _odds(n: int, adds: int, ch: int) -> Dictionary:
	var s := 0.0
	var w := 0.0
	var m := 0.0
	var dist := _die_dist(n)
	for a0 in dist:
		var pb := _p_beat(a0 + adds, ch)
		var p: float = dist[a0]
		s += p * pb * pb
		w += p * 2.0 * pb * (1.0 - pb)
		m += p * (1.0 - pb) * (1.0 - pb)
	return {"strong": s, "weak": w, "miss": m}


func _progress_odds(boxes: int) -> Dictionary:
	var pb := _p_beat(boxes, 10)
	return {"strong": pb * pb, "weak": 2.0 * pb * (1.0 - pb), "miss": (1.0 - pb) * (1.0 - pb)}


# ---------------------------------------------------------------- playtest log

func _summary_line() -> String:
	var s: Dictionary = st.stats
	var woke: Array = st.woke.map(func(w): return "Ilse (white ship)" if w == "IlseShip" else w)
	return "Woke: %s · Vow %d/10%s · Memories %d/4 · Secret lines %dx · Bennies earned %d, spent %d · Rolls %d" % [
		", ".join(PackedStringArray(woke)) if woke.size() else "nobody", st.vow,
		(" (" + str(st.flags.vowResult) + ")") if st.flags.has("vowResult") else "", st.frags.size(),
		s.secretChoices, s.benniesEarned, s.benniesSpent, st.rolls.size()]


func _write_log() -> void:
	if log_path == "":
		return
	var s: Dictionary = st.stats
	var pull := 0
	var secs := []
	for k in rules.data.secrets:
		if st.secrets.get(k, false):
			pull += 1
			secs.append(rules.data.secrets[k].name + " (held)")
		elif st.told.get(k, false):
			secs.append(rules.data.secrets[k].name + " (told)")
	var bonds := []
	for k in st.bonds:
		bonds.append("%s %d" % [k, st.bonds[k]])
	var proms := []
	for p in st.promises:
		proms.append("%s: %s %s" % [p.to, p.what, "[kept]" if p.kept == true else ("[broken]" if p.kept == false else "[open]")])
	var woke: Array = st.woke.map(func(w): return "Ilse (white ship)" if w == "IlseShip" else w)
	var head := [
		"THE COMMON DREAM · %s · playtest log" % ("DAYS 11–14" if rules is Arc else "NIGHT ELEVEN"),
		"Build: Godot dialogue box (scenes/night_eleven_play.tscn) · started %s · dice seed %d%s" % [started_at, seed, " · AUTO SMOKE TEST, not a human playtest" if auto_steps > 0 else ""],
		"Rules: ties %s, explode %s, token cap %s" % [st.settings.ties, st.settings.explode, "none" if int(st.settings.cap) >= 99 else str(st.settings.cap)],
		"Awake: " + ", ".join(PackedStringArray(rules.data.stats.map(func(k): return "%s d%d" % [k, st.wake[k]]))),
		"Dream: " + ", ".join(PackedStringArray(rules.data.stats.map(func(k): return "%s d%d" % [k, st.dream[k]]))),
		"Strengths: " + ", ".join(PackedStringArray(st.strengths)),
		"Ending: " + (rules.nodes[st.ending].name if st.ending != null else "(in progress at node %s)" % st.node),
		"Secret lines chosen %dx · Bennies earned %d, spent %d, lost to telling %d · Tokens earned %d, spent %d · Momentum burns %d · Islander dice rolled %d" % [
			s.secretChoices, s.benniesEarned, s.benniesSpent, s.benniesLost, s.tokensEarned, s.tokensSpent, s.burns, s.lent],
		"Vow %d/10%s · Spirit %d/5 · Pull at end %d · Caller %s · Woke: %s" % [st.vow, (" (" + str(st.flags.vowResult) + ")") if st.flags.has("vowResult") else "",
			st.spirit, pull, st.caller if st.caller != null else "none", ", ".join(PackedStringArray(woke)) if woke.size() else "nobody"],
		"Bonds: " + ", ".join(PackedStringArray(bonds)),
		"Secrets: " + ", ".join(PackedStringArray(secs)),
		"Promises: " + ("; ".join(PackedStringArray(proms)) if proms.size() else "none"),
		"",
	]
	var f := FileAccess.open(log_path, FileAccess.WRITE)
	if f == null:
		push_error("could not write playtest log " + log_path)
		return
	f.store_string("\n".join(PackedStringArray(head)) + "\n".join(PackedStringArray(st.transcript)) + "\n")
	f.close()


# ---------------------------------------------------------------- smoke test

func _auto() -> void:
	await get_tree().process_frame
	begin_btn.pressed.emit()
	for i in auto_steps:
		await get_tree().process_frame
		await get_tree().process_frame
		var buttons := actions.get_children().filter(func(c): return c is Button)
		if buttons.is_empty():
			break
		if st.ending != null:
			break
		(buttons[0] as Button).pressed.emit()
	await get_tree().process_frame
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			await get_tree().create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.get_slice("=", 1))
	print("auto: ending=%s node=%s log=%s" % [st.ending, st.node, log_path])
	if "--quit" in OS.get_cmdline_user_args():
		get_tree().quit()
