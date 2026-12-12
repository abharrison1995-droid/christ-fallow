extends Node

const Look = preload("res://scripts/ui/fallow_theme.gd")
const Overlay = preload("res://scripts/ui/menu_overlay.gd")
const Awakening = preload("res://scripts/ui/awakening_screen.gd")
const Settings = preload("res://scripts/ui/settings_screen.gd")
const Embers = preload("res://scripts/ui/title_embers.gd")
const CampaignSession = preload("res://scripts/systems/campaign_session.gd")
const Builder = preload("res://scripts/ui/battle_builder.gd")
const CustomBattleSession = preload("res://scripts/systems/custom_battle_session.gd")
const ART := "res://assets/ui/title_mammoth.png"

var _title: Control
var _body: HBoxContainer
var _stack: VBoxContainer
var _buttons: VBoxContainer
var _start: Button
var _continue: Button
var _new_game: Button
var _custom_battle: Button
var _battle_session: Node
var _save_hint: Label
var _status: Label
var _page: Control
var _page_trigger: Control
var _session: Node
var _launching := false
var _menu_open := false
var _quitting := false


class TallyEmblem extends Control:
	func _ready() -> void:
		custom_minimum_size = Vector2(36, 28)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color("211812")
		draw_line(Vector2(5.0, 23.0), Vector2(7.0, 5.0), ink, 2.2, true)
		draw_line(Vector2(11.5, 23.0), Vector2(12.5, 5.0), ink, 2.2, true)
		draw_line(Vector2(18.0, 23.0), Vector2(18.5, 5.0), ink, 2.2, true)
		draw_line(Vector2(24.5, 23.0), Vector2(24.0, 5.0), ink, 2.2, true)
		draw_line(Vector2(2.0, 19.0), Vector2(28.0, 8.0), Color("9e3e26"), 2.4, true)
		draw_circle(Vector2(32.0, 14.0), 2.5, Color("e89b4f"))


func _ready() -> void:
	_session = CampaignSession.new()
	_session.title_restored.connect(_return_to_title)
	add_child(_session)
	_battle_session = CustomBattleSession.new()
	_battle_session.title_restored.connect(_return_to_title)
	_battle_session.builder_requested.connect(_show_builder)
	_battle_session.rematch_requested.connect(_begin_custom_battle)
	add_child(_battle_session)
	get_tree().auto_accept_quit = false
	_build_title()
	_show_start()
	SoundManager.set_music_state("TITLE", 0.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit_game()


func _quit_game() -> void:
	if _quitting:
		return
	_quitting = true
	SoundManager.shutdown()
	if DisplayServer.get_name() != "headless":
		# Give the mixer time to drop the stopped playback before normal shutdown.
		await get_tree().create_timer(maxf(0.05, AudioServer.get_output_latency())).timeout
	get_tree().quit()


func _build_title() -> void:
	_title = Control.new()
	_title.name = "TitleInterface"
	_title.theme = Look.create_bone_ledger()
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_title)

	var backdrop := ColorRect.new()
	backdrop.color = Look.LEDGER_BG
	_fill(backdrop)

	var vignette := TextureRect.new()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	grad.colors = PackedColorArray([Color(0.96, 0.92, 0.84, 0.45), Color(0.89, 0.835, 0.73, 0.0), Color(0.45, 0.35, 0.24, 0.22)])
	var vignette_tex := GradientTexture2D.new()
	vignette_tex.gradient = grad
	vignette_tex.fill = GradientTexture2D.FILL_RADIAL
	vignette_tex.fill_from = Vector2(0.45, 0.45)
	vignette_tex.fill_to = Vector2(1.0, 1.0)
	vignette_tex.width = 256
	vignette_tex.height = 256
	vignette.texture = vignette_tex
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill(vignette)

	var embers := Embers.new()
	embers.modulate = Color(0.75, 0.45, 0.18, 0.35)
	_fill(embers)

	for inset_spec: Array in [
		[38.0, 28.0, 2, Color(0.22, 0.165, 0.114, 0.48)],
		[46.0, 35.0, 1, Color(0.22, 0.165, 0.114, 0.24)],
	]:
		var frame := Panel.new()
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		frame.offset_left = float(inset_spec[0])
		frame.offset_top = float(inset_spec[1])
		frame.offset_right = -float(inset_spec[0])
		frame.offset_bottom = -float(inset_spec[1])
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fs := StyleBoxFlat.new()
		fs.bg_color = Color.TRANSPARENT
		fs.border_color = inset_spec[3] as Color
		fs.set_border_width_all(int(inset_spec[2]))
		frame.add_theme_stylebox_override("panel", fs)
		_title.add_child(frame)

	_body = HBoxContainer.new()
	_body.anchor_left = 0.06
	_body.anchor_right = 0.94
	_body.anchor_top = 0.09
	_body.anchor_bottom = 0.91
	_body.add_theme_constant_override("separation", 36)
	_title.add_child(_body)

	var left_col := CenterContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 0.43
	_body.add_child(left_col)

	_stack = VBoxContainer.new()
	_stack.custom_minimum_size.x = 400.0
	_stack.add_theme_constant_override("separation", 0)
	left_col.add_child(_stack)

	var emblem_row := HBoxContainer.new()
	emblem_row.add_theme_constant_override("separation", 10)
	emblem_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(emblem_row)
	emblem_row.add_child(TallyEmblem.new())
	var subtitle := Look.label("STONE AGE TRIBAL CHRONICLE", &"QuietLabel", 12)
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	emblem_row.add_child(subtitle)

	var crest_gap := Control.new()
	crest_gap.custom_minimum_size.y = 8
	crest_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(crest_gap)

	var logo := Look.label("CHRIST\nFALLOW", &"DisplayTitle", 72)
	logo.add_theme_constant_override("line_spacing", -14)
	logo.add_theme_color_override("font_shadow_color", Color(1.0, 0.97, 0.90, 0.65))
	logo.add_theme_constant_override("shadow_offset_y", 1)
	_stack.add_child(logo)

	var rule_gap := Control.new()
	rule_gap.custom_minimum_size.y = 12
	rule_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(rule_gap)

	var rule := ColorRect.new()
	rule.color = Look.LEDGER_EDGE
	rule.custom_minimum_size = Vector2(132, 2)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(rule)

	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(gap)

	_start = _menu_button("Start", _show_main_menu, _stack, &"PrimaryButton")
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 9)
	_stack.add_child(_buttons)
	_continue = _menu_button("Continue", func(): _begin_campaign(true), _buttons)
	_new_game = _menu_button("New Game", _show_awakening, _buttons)
	_menu_button("Load Game", _show_load, _buttons)
	_custom_battle = _menu_button("Custom Battle", _show_builder, _buttons)
	_menu_button("Settings", _show_settings, _buttons)
	_menu_button("Quit", _quit_game, _buttons)
	_save_hint = Look.label("", &"QuietLabel", 14)
	_save_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_save_hint.add_theme_color_override("font_color", Color("7d3221"))
	_buttons.add_child(_save_hint)
	_status = Look.label("", &"", 14)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status)

	var vrule := ColorRect.new()
	vrule.custom_minimum_size.x = 1
	vrule.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vrule.color = Color(0.22, 0.165, 0.114, 0.28)
	vrule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(vrule)

	var right_col := Control.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.57
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(right_col)

	var aspect := AspectRatioContainer.new()
	aspect.ratio = 7.0 / 6.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aspect.offset_left = 10.0
	aspect.offset_top = 18.0
	aspect.offset_right = -10.0
	aspect.offset_bottom = -18.0
	aspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(aspect)

	var mat := PanelContainer.new()
	var mat_style := Look.panel(Look.LEDGER_MAT, Color("3c2d1f"), 10, 2)
	mat_style.set_border_width_all(2)
	mat.add_theme_stylebox_override("panel", mat_style)
	mat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aspect.add_child(mat)

	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", Look.panel(Color("d6c3a0"), Color(0.13, 0.094, 0.07, 0.5), 0, 1))
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.add_child(well)

	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(ART):
		art.texture = load(ART)
	well.add_child(art)


func _fill(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(control)


func _menu_button(caption: String, action: Callable, parent: VBoxContainer, style: StringName = &"MenuButtonRow") -> Button:
	var result := Look.button(caption, action, style)
	result.custom_minimum_size.y = 49
	result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if style == &"MenuButtonRow":
		result.focus_entered.connect(func():
			var focus_fill := Look.panel(Look.LEDGER_INK, Look.GOLD, 6, 4)
			focus_fill.set_border_width_all(2)
			focus_fill.content_margin_left = 18
			focus_fill.content_margin_right = 18
			result.add_theme_stylebox_override("normal", focus_fill)
			result.add_theme_color_override("font_color", Color("f4ead5"))
			result.add_theme_color_override("font_focus_color", Color("f4ead5"))
		)
		result.focus_exited.connect(func():
			result.remove_theme_stylebox_override("normal")
			result.remove_theme_color_override("font_color")
			result.remove_theme_color_override("font_focus_color")
		)
	parent.add_child(result)
	return result


func _show_start() -> void:
	_menu_open = false
	_buttons.hide()
	_start.show()
	_start.grab_focus()


func _show_main_menu() -> void:
	_menu_open = true
	_start.hide()
	_buttons.show()
	_refresh_save()
	if _continue.disabled:
		_new_game.grab_focus()
	else:
		_continue.grab_focus()
	if not bool(Preferences.get_value("reduced_motion")):
		_buttons.modulate.a = 0.3
		create_tween().tween_property(_buttons, "modulate:a", 1.0, 0.18)


func _refresh_save() -> void:
	var result := GameState.read_campaign_save()
	_continue.disabled = result.has("error")
	_save_hint.text = "Incompatible save. Open Load Game for details." if result.get("incompatible", false) 		else str(result.get("error", ""))
	_save_hint.visible = _continue.disabled


func _add_page(page: Control) -> void:
	_page_trigger = get_viewport().gui_get_focus_owner()
	if is_instance_valid(_page):
		_title.remove_child(_page)
		_page.queue_free()
	_page = page
	_body.hide()
	_title.add_child(_page)


func _close_page() -> void:
	_title.remove_child(_page)
	_page.queue_free()
	_page = null
	_body.show()
	if is_instance_valid(_page_trigger):
		_page_trigger.grab_focus()


func _show_awakening() -> void:
	var page := Awakening.new()
	page.closed.connect(_close_page)
	page.campaign_selected.connect(func(leader: String, tribe: String, lineage: int, map_fog: bool, opening_cavern: bool, profile: Dictionary):
		_begin_campaign(false, leader, tribe, lineage, map_fog, opening_cavern, profile)
	)
	_add_page(page)


func _show_settings() -> void:
	var page := Settings.new()
	page.closed.connect(_close_page)
	_add_page(page)


func _show_load() -> void:
	var page := Overlay.new()
	_add_page(page)
	page.setup("Load Game", Vector2(650, 330))
	var result := GameState.read_campaign_save()
	var back := Look.button("Back", _close_page)
	page.footer.add_child(back)
	if result.has("error"):
		# The title only reads the save. It never changes or deletes it, even when incompatible.
		if result.get("incompatible", false):
			page.content.add_child(Look.label("Incompatible save", &"SectionTitle"))
		var reason := Look.label(result["error"], &"QuietLabel")
		reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.content.add_child(reason)
		back.grab_focus()
		return
	var data: Dictionary = result["data"]
	page.content.add_child(Look.label(data["factions"][0]["name"], &"SectionTitle"))
	page.content.add_child(Look.label("Day %d  ·  %s" % [data["day_count"], data["factions"][0]["leader_name"]]))
	var saved := Time.get_datetime_string_from_unix_time(int(result["modified"]), true)
	page.content.add_child(Look.label("Saved %s UTC" % saved, &"QuietLabel"))
	var load_button := Look.button("Load Campaign", func(): _begin_campaign(true), &"PrimaryButton")
	page.footer.add_child(load_button)
	load_button.grab_focus()


func _begin_campaign(load_saved: bool, leader: String = "", tribe: String = "", lineage: int = 0, map_fog: bool = true, opening_cavern: bool = false, profile: Dictionary = {}) -> void:
	if _launching or _quitting:
		return
	_launching = true
	if is_instance_valid(_page):
		_close_page()
	_buttons.hide()
	_status.text = "Loading campaign…" if load_saved else "Preparing Crown Ridges…"
	# Present the loading status before constructing the world on the main thread.
	await get_tree().process_frame
	await get_tree().process_frame
	if _quitting:
		return
	if not await _session.launch(load_saved, leader, tribe, lineage, map_fog, opening_cavern, profile):
		_launching = false
		_show_main_menu()
		_status.text = "The campaign could not be loaded. Open Load Game for details." if load_saved else "Crown Ridges could not be prepared. Start New Game to retry."
		return
	# Keep the loading status up while the first frames build the world's render pipelines.
	while GameState.is_pipeline_warmup_pending():
		await get_tree().process_frame
	_title.hide()
	_launching = false


func _show_builder(setup: Dictionary = {}) -> void:
	_title.show()
	_show_main_menu()
	var builder := Builder.new()
	builder.setup = CustomBattleSession.default_setup(setup)
	builder.closed.connect(_close_page)
	builder.started.connect(_begin_custom_battle)
	_add_page(builder)


## The battle session never reads or writes the campaign save.
func _begin_custom_battle(setup: Dictionary = {}) -> void:
	if _launching or _quitting:
		return
	_launching = true
	if is_instance_valid(_page):
		_close_page()
	_title.show()
	_buttons.hide()
	_status.text = "Clearing the battlefield…"
	await get_tree().process_frame
	await get_tree().process_frame
	if _quitting:
		return
	if not await _battle_session.launch(setup):
		_launching = false
		_show_main_menu()
		_status.text = "The battlefield could not be prepared. Choose Custom Battle to retry."
		return
	while GameState.is_pipeline_warmup_pending():
		await get_tree().process_frame
	_title.hide()
	_launching = false


func _return_to_title() -> void:
	_status.text = ""
	_title.show()
	_show_main_menu()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _title.visible or _launching or not event.is_action_pressed("ui_cancel"):
		return
	if is_instance_valid(_page):
		# Settings owns Escape because it needs to persist its changes first.
		if _page.get_script() in [Overlay, Builder]:
			_close_page()
	elif _menu_open:
		_show_start()
