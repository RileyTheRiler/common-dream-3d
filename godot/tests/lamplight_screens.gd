extends SceneTree
## Windowed captures of the round 4 screens: title, a chapter card over play, the textured
## choices and Spirit meter, Matti's portrait at the last bench, and an ending card.
## Usage: godot --path godot --windowed --resolution 1280x720 -s res://tests/lamplight_screens.gd
const Play := preload("res://scenes/night_eleven_play.tscn")
const Arc := preload("res://scripts/story/days_12_14.gd")
var folder := ProjectSettings.globalize_path("res://../review/readiness").simplify_path()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	_run.call_deferred()


func _snap(name: String, frames := 6) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	print("PASS capture ", name)


func fail(why: String) -> void:
	push_error(why)
	quit(1)


func _run() -> void:
	var ui = Play.instantiate()
	root.add_child(ui)
	await process_frame
	ui.presentation = true
	ui.show_title()
	if ui.title.buttons.size() != 4 or not ui.title.buttons[1].disabled:
		return fail("Title menu")
	await _snap("title", 10)
	ui.title.buttons[0].pressed.emit()
	if ui.title.visible or not ui.setup_box.visible:
		return fail("New Game did not open setup")
	await _snap("setup")
	if not root.get_visible_rect().encloses(ui.begin_btn.get_global_rect()):
		return fail("Start button outside viewport")
	var options := ui.stat_rows.get_parent() as VBoxContainer
	var presets := options.get_child(ui.stat_rows.get_index() + 1)
	for button in presets.get_children():
		if button.size.x < 120:
			return fail("Collapsed preset button")
	var scroller := options.get_parent() as ScrollContainer
	scroller.scroll_vertical = int(scroller.get_v_scroll_bar().max_value)
	await _snap("setup_options")
	if not root.get_visible_rect().encloses(ui.begin_btn.get_global_rect()):
		return fail("Start button scrolled out of view")
	ui.begin_btn.pressed.emit()
	# This is a capture, not a playtest: keep its log out of the playtests folder.
	var made_log: String = ui.log_path
	await _snap("chapter_11", 30)
	if not ui.has_node("ChapterCard"):
		return fail("No Night 11 card")
	await create_timer(4.0).timeout
	if ui.has_node("ChapterCard"):
		return fail("Chapter card did not fade out")
	await _snap("fire_walk")
	_join(ui)
	await _snap("play_choices")
	# Jump to Day 13's last bench to see Matti, then the vote's ending card.
	var arc := Arc.new()
	ui.rules = arc
	ui.st = arc.continue_from(_ended(ui))
	if ui.st.is_empty():
		return fail("No handoff")
	ui.presentation = false
	arc.st = ui.st
	ui.st.caller = "Bram"
	arc.enter("hall")
	arc.enter("page")
	ui._refresh()
	_join(ui)
	await _snap("matti_page", 20)
	if ui.dialogue.right.get_child_count() == 0:
		return fail("No right portrait")
	for place in ui.WALKS:
		var button := Button.new()
		ui.Lamp.style_walk(button, place)
		var loaded := button.icon != null
		button.free()
		if not loaded:
			return fail("Missing walk icon for " + place)
	ui.presentation = true
	ui.st.caller = null
	ui.st.dreaming = false
	arc.enter("vote")
	ui._refresh()
	if not ui.has_node("ChapterCard") or ui.approach.icon == null:
		return fail("Missing beach vote art")
	await create_timer(0.8).timeout
	await _snap("beach_vote")
	await create_timer(3.0).timeout
	ui.presentation = false
	_join(ui)
	arc.enter("scout")
	if ui.st.ending == null:
		return fail("Entering scout did not end the arc")
	ui._refresh()
	await _snap("ending_" + str(ui.st.ending), 20)
	if not ui.feed.has_node("EndingCard_" + str(ui.st.ending)):
		return fail("No ending card")
	if FileAccess.file_exists(made_log):
		DirAccess.remove_absolute(made_log)
	print("PASS lamplight screens")
	quit(0)


func _ended(ui) -> Dictionary:
	var s: Dictionary = ui.st.duplicate(true)
	s.ending = "aloud"
	s.node = "aloud"
	return s


func _join(ui) -> void:
	ui.location_scene.isa.global_position = ui.location_scene.destination
	ui.location_scene.start_conversation()
