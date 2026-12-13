extends RefCounted
## Lamplight round 4 art in the play screen: textured choice buttons, chapter cards,
## ending cards and the Spirit meter. Art lives in res://assets/ui/lamplight, cards and title.

const UI := "res://assets/ui/lamplight/"
const CARDS := "res://assets/cards/"
## Story node that opens each chapter, and the card it shows.
const CHAPTERS := {"hall": "chapter_12", "pale_shore": "chapter_13", "watch": "chapter_14"}
## Ending node to ending card. The vote outcomes use their Stay and Leave names.
const ENDINGS := {"aloud": "aloud", "asked": "asked", "sleeper": "sleeper", "drift": "drift",
	"turning": "turning", "whatsaid": "whatsaid", "scout": "stay_scout",
	"crossing": "leave_crossing", "broken_vote": "broken_vote"}

static var _styles := {}


static func _box(file: String) -> StyleBoxTexture:
	if not _styles.has(file):
		var sb := StyleBoxTexture.new()
		sb.texture = load(UI + file + "_9slice.png")
		sb.set_texture_margin_all(8)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		_styles[file] = sb
	return _styles[file]


## Round 4 choice button states on any Button.
static func style_choice(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _box("choice_normal"))
	b.add_theme_stylebox_override("hover", _box("choice_hover"))
	b.add_theme_stylebox_override("focus", _box("choice_hover"))
	b.add_theme_stylebox_override("pressed", _box("choice_pressed"))
	b.add_theme_stylebox_override("disabled", _box("choice_disabled"))
	b.add_theme_color_override("font_disabled_color", Color("#6f7476"))


## BBCode image of the Spirit meter (0 to 5 diamonds).
static func spirit_meter(n: int) -> String:
	return "[img=150x27]%sspirit_%d.png[/img]" % [UI, clampi(n, 0, 5)]


static func ending_card(ending: String) -> Texture2D:
	var path: String = CARDS + "ending_" + ENDINGS.get(ending, "") + ".jpg"
	return load(path) if ENDINGS.has(ending) and ResourceLoader.exists(path) else null


## A full-screen chapter card that fades in, holds and fades out by itself.
## It never takes input, so play and tests carry on underneath.
static func show_chapter(parent: Control, card: String, hold := 2.2) -> TextureRect:
	var path := CARDS + card + (".png" if card == "beach_vote" else ".jpg")
	if not ResourceLoader.exists(path):
		return null
	var r := TextureRect.new()
	r.texture = load(path)
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	r.name = "ChapterCard"
	parent.add_child(r)
	var t := r.create_tween()
	t.tween_property(r, "modulate:a", 1.0, 0.6)
	t.tween_interval(hold)
	t.tween_property(r, "modulate:a", 0.0, 0.8)
	t.tween_callback(r.queue_free)
	return r


const WALK_ICONS := {
	"hall":"chalkboard", "cliff":"chart", "pale":"pim_shells", "assembly":"vote",
	"shed":"tea_tin", "eight":"turning_cloth", "leanto":"radio", "watch":"lamp_lit",
	"watchDawn":"lamp_unlit", "side":"bedroll", "hand":"shared_coat", "fire":"lantern",
	"linnet":"linnet", "pim":"bedroll", "night":"lamp", "dream":"spiral",
	"quay":"nets", "gangway":"rope", "berth":"boarding_list", "dawn":"water",
	"morning":"cup", "bakery":"loaf"
}


static func style_walk(button: Button, place: String) -> void:
	style_choice(button)
	if WALK_ICONS.has(place):
		button.icon = load(UI + "icons/" + WALK_ICONS[place] + ".png")
		button.add_theme_constant_override("icon_max_width", 36)
