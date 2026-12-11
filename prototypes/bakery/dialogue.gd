extends CanvasLayer

const INK := Color("#102128")
const TEXT := Color("#f4ebd8")
const MUTED := Color("#c1b8a3")
const AMBER := Color("#e7a45d")
const REACTION_TIME := 0.65
const FADE_TIME := 0.8

var active := false
var turns: Array
var endings: Array
var portraits: Dictionary
var branch := -1
var turn := 0
var introduction: PanelContainer
var panel: PanelContainer
var portrait: TextureRect
var speaker: Label
var line: Label
var count: Label
var advance: Button
var choices: VBoxContainer
var replies: Array[Button]
var curtain: ColorRect
var replay: Button


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dialogue.json"))
	turns = data["script"]
	endings = data["endings"]
	for expression in ["neutral", "stay", "leave"]:
		var pair := {}
		for person in ["Isa", "Tomas"]:
			pair[person] = load("res://portraits/%s_%s.png" % [person.to_lower(), expression])
		portraits[expression] = pair
	build_interface()


func begin() -> void:
	active = true
	introduction.hide()
	panel.show()
	show_turn()


func _unhandled_key_input(event: InputEvent) -> void:
	if not active:
		return
	if choices.visible and event.is_action_pressed("north"):
		replies[0].grab_focus()
		get_viewport().set_input_as_handled()
	elif choices.visible and event.is_action_pressed("south"):
		replies[1].grab_focus()
		get_viewport().set_input_as_handled()
	if not event.is_action_pressed("talk"):
		return
	var button := get_viewport().gui_get_focus_owner() as Button
	if button == null or button.disabled or not button.is_visible_in_tree():
		return
	if button == advance or button == replay or replies.has(button):
		get_viewport().set_input_as_handled()
		button.pressed.emit()


func show_turn() -> void:
	var expression := "neutral"
	var words: String
	var who: String
	if turn < turns.size():
		who = turns[turn][0]
		words = turns[turn][1]
	else:
		who = "Isa" if turn == turns.size() else "Tomas"
		words = endings[branch][turn - turns.size()]
		expression = "stay" if branch == 0 else "leave"
	portrait.texture = portraits[expression][who]
	speaker.text = who
	line.text = words
	count.text = "%d / %d" % [turn + 1, turns.size() + 2]
	var choosing := turn == turns.size() - 1
	choices.visible = choosing
	advance.visible = not choosing
	if choosing:
		replies[0].grab_focus()
	elif advance.visible:
		advance.grab_focus()


func next_turn() -> void:
	if not advance.visible:
		return
	if turn == turns.size() + 1:
		advance.hide()
		curtain.show()
		await fade_to(1.0)
		panel.hide()
		replay.show()
		replay.grab_focus()
		return
	if turn == turns.size():
		advance.hide()
		await get_tree().create_timer(REACTION_TIME).timeout
	turn += 1
	show_turn()


func choose(reply: int) -> void:
	branch = reply
	turn += 1
	show_turn()


func start_replay() -> void:
	replay.hide()
	await fade_to(0.0)
	curtain.hide()
	turn = 0
	branch = -1
	panel.show()
	show_turn()


func fade_to(alpha: float) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(curtain, "color:a", alpha, FADE_TIME)
	await tween.finished


func build_interface() -> void:
	introduction = PanelContainer.new()
	add_child(introduction)
	introduction.position = Vector2(32, 30)
	introduction.add_theme_stylebox_override("panel", box_style(INK, Color("#516760"), 16, 10))
	var heading := VBoxContainer.new()
	heading.add_theme_constant_override("separation", 5)
	introduction.add_child(heading)
	heading.add_child(make_label("NIGHT ELEVEN  /  BAKERY", 19, AMBER))
	heading.add_child(make_label("WASD / arrows  ·  Walk to Tomas", 16, MUTED))

	panel = PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -493
	panel.offset_right = 493
	panel.offset_top = -234
	panel.offset_bottom = -37
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var frame := box_style(Color("#102128f5"), Color("#61726a"), 17, 16)
	frame.shadow_color = Color("#050b10b0")
	frame.shadow_size = 15
	frame.shadow_offset = Vector2(0, 5)
	panel.add_theme_stylebox_override("panel", frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 21)
	panel.add_child(row)

	var portrait_border := PanelContainer.new()
	portrait_border.add_theme_stylebox_override("panel", box_style(INK, Color("#66746a"), 1, 1))
	portrait_border.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(portrait_border)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(142, 142)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait_border.add_child(portrait)

	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation", 5)
	row.add_child(copy)
	speaker = make_label("", 19, AMBER)
	copy.add_child(speaker)
	line = make_label("", 25, TEXT)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.y = 35
	copy.add_child(line)

	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 4)
	copy.add_child(choices)
	choices.add_child(make_label("W / S or ↑ / ↓ to choose  ·  E to confirm", 18, MUTED))
	for index in endings.size():
		var reply := make_button(endings[index][0])
		reply.alignment = HORIZONTAL_ALIGNMENT_LEFT
		choices.add_child(reply)
		reply.pressed.connect(choose.bind(index))
		replies.append(reply)
	replies[0].focus_neighbor_bottom = replies[0].get_path_to(replies[1])
	replies[1].focus_neighbor_top = replies[1].get_path_to(replies[0])

	var controls := HBoxContainer.new()
	controls.size_flags_vertical = Control.SIZE_EXPAND_FILL | Control.SIZE_SHRINK_END
	controls.alignment = BoxContainer.ALIGNMENT_END
	controls.add_theme_constant_override("separation", 14)
	copy.add_child(controls)
	count = make_label("", 14, MUTED)
	count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_child(count)
	advance = make_button("Continue [E]")
	controls.add_child(advance)
	advance.pressed.connect(next_turn)
	panel.hide()

	curtain = ColorRect.new()
	add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color = Color(0, 0, 0, 0)
	replay = make_button("Replay [E]")
	curtain.add_child(replay)
	replay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	replay.offset_left = -64
	replay.offset_right = 64
	replay.offset_top = -22
	replay.offset_bottom = 22
	replay.pressed.connect(start_replay)
	replay.hide()
	curtain.hide()


func make_label(value: String, size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tint)
	return label


func make_button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 42
	button.add_theme_font_size_override("font_size", 20)
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color("#ffce97"))
	button.add_theme_stylebox_override("normal", box_style(Color("#23373b"), Color("#8a6e51"), 14, 5))
	button.add_theme_stylebox_override("hover", box_style(Color("#344a4b"), AMBER, 14, 5))
	button.add_theme_stylebox_override("pressed", box_style(Color("#182d35"), AMBER, 14, 5))
	var focus := box_style(Color.TRANSPARENT, Color("#ffce97"), 14, 5)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	return button


func box_style(fill: Color, border: Color, horizontal: int, vertical: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style
