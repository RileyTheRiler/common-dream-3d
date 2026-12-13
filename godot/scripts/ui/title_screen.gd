extends Control
## Title screen: the dawn key art, the hand-lettered logo and the menu (Lamplight round 4 and 5).
## New Game emits new_game. Continue stays disabled until the game has saves.

signal new_game

const Lamp := preload("res://scripts/ui/lamplight_skin.gd")
const INK := Color("#f3e6c4")

var buttons: Array[Button] = []
var fullscreen_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var art := TextureRect.new()
	art.texture = load("res://assets/title/title_dawn.jpg")
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(art)
	# Shade the left side so the cream lettering reads, as in the round 5 title layout.
	var shade := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.035, 0.07, 0.085, 0.94))
	grad.set_color(1, Color(0.035, 0.07, 0.085, 0.0))
	grad.set_offset(0, 0.25)
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 4
	shade.texture = gt
	shade.anchor_bottom = 1.0
	shade.anchor_right = 0.62
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(shade)
	var col := VBoxContainer.new()
	col.anchor_left = 0.04
	col.anchor_top = 0.03
	col.anchor_right = 0.36
	col.anchor_bottom = 0.97
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/title/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	logo.size_flags_stretch_ratio = 1.5
	col.add_child(logo)
	var menu := VBoxContainer.new()
	menu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu.add_theme_constant_override("separation", 10)
	col.add_child(menu)
	_item(menu, "New Game", func(): new_game.emit())
	_item(menu, "Continue", func(): pass).disabled = true
	fullscreen_btn = _item(menu, "", _toggle_fullscreen)
	_label_fullscreen()
	_item(menu, "Quit", func(): get_tree().quit())
	buttons[0].grab_focus.call_deferred()


func _item(menu: Control, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", INK)
	b.add_theme_color_override("font_focus_color", INK)
	Lamp.style_choice(b)
	b.pressed.connect(cb)
	menu.add_child(b)
	buttons.append(b)
	return b


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	_label_fullscreen()


func _label_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	fullscreen_btn.text = "Settings: " + ("Fullscreen" if full else "Windowed")
