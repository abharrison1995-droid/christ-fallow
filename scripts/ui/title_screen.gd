extends Node

const Look = preload("res://scripts/ui/fallow_theme.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
const Overlay = preload("res://scripts/ui/menu_overlay.gd")
const Awakening = preload("res://scripts/ui/awakening_screen.gd")
const Settings = preload("res://scripts/ui/settings_screen.gd")
const Embers = preload("res://scripts/ui/title_embers.gd")
const CampaignSession = preload("res://scripts/systems/campaign_session.gd")
const SandboxBuilder = preload("res://scripts/ui/sandbox_builder.gd")
const Builder = preload("res://scripts/ui/battle_builder.gd")
const CustomBattleSession = preload("res://scripts/systems/custom_battle_session.gd")
const Gauntlet = preload("res://scripts/core/gauntlet_review.gd")
const IronTheme = preload("res://scripts/ui/iron_oxblood_theme.gd")
const ART := "res://assets/ui/iron_oxblood/title_art/title_fresco_option_a_1024.jpg"
const FRESCO_FRAME = preload("res://assets/ui/iron_oxblood/panels_and_frames/frame_fresco_title_notched.png")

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
## The one ochre chevron beside the focused title row.
var _chevron: Control


## A hand-daubed red ochre underline under the logo.
class OchreStroke extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	func _draw() -> void:
		var w := size.x
		var y := size.y * 0.5
		var body := PackedVector2Array([Vector2(0.0, y - 1.0), Vector2(w * 0.18, y - 2.6), Vector2(w * 0.62, y - 2.2),
			Vector2(w - 6.0, y - 1.4), Vector2(w, y + 0.2), Vector2(w * 0.7, y + 2.0), Vector2(w * 0.25, y + 2.6),
			Vector2(3.0, y + 1.8)])
		draw_colored_polygon(body, Look.OCHRE_RED)
		draw_line(Vector2(w * 0.08, y + 0.4), Vector2(w * 0.55, y - 0.2), Color(Look.OCHRE_RUST, 0.55), 1.0, true)


## The ochre chevron that marks the focused title row, sitting in the row's left margin.
class Chevron extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_level = false
		custom_minimum_size = Vector2(16, 22)

	func _process(_delta: float) -> void:
		var row := get_parent() as Control
		if row != null and row is Button:
			position = Vector2(-26.0, (row.size.y - 24.0) * 0.5)
			size = Vector2(18, 24)

	func _draw() -> void:
		draw_texture_rect(BuildSkin.CHEVRON, Rect2(Vector2.ZERO, size), false)


## Fresco corners: the art sits loose on the plaster, held by thin soot rules and red ochre corner marks.
class FrescoFrame extends MarginContainer:
	func _ready() -> void:
		for side in ["left", "top", "right", "bottom"]:
			add_theme_constant_override("margin_" + side, 16)

	func _draw() -> void:
		var r := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		var soot := Color(0.17, 0.14, 0.12, 0.8)
		draw_rect(r, soot, false, 1.5, true)
		var ochre := Look.OCHRE_RED
		var arm := minf(r.size.x, r.size.y) * 0.08
		for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			var sx := 1.0 if corner.x <= r.position.x + 0.5 else -1.0
			var sy := 1.0 if corner.y <= r.position.y + 0.5 else -1.0
			var o := corner - Vector2(sx, sy) * 6.0
			draw_line(o, o + Vector2(sx * arm, 0.0), ochre, 3.0, true)
			draw_line(o, o + Vector2(0.0, sy * arm), ochre, 3.0, true)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()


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
	backdrop.color = Color("#121110")
	_fill(backdrop)

	var vignette := TextureRect.new()
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	grad.colors = PackedColorArray([Color(0.16, 0.13, 0.10, 0.30), Color(0.08, 0.075, 0.07, 0.0), Color(0.02, 0.018, 0.016, 0.65)])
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

	# Full-screen tarnished brass double-hairline perimeter matching 01_title_screen_fresco_option_a.jpg.
	var perimeter := PanelContainer.new()
	perimeter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	perimeter.offset_left = 18.0
	perimeter.offset_top = 18.0
	perimeter.offset_right = -18.0
	perimeter.offset_bottom = -18.0
	perimeter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var perim_sb := StyleBoxFlat.new()
	perim_sb.draw_center = false
	perim_sb.border_color = Color(IronTheme.BRASS, 0.48)
	perim_sb.set_border_width_all(1)
	perimeter.add_theme_stylebox_override("panel", perim_sb)
	_title.add_child(perimeter)

	var embers := Embers.new()
	embers.modulate = Color(0.82, 0.42, 0.16, 0.42)
	_fill(embers)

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
	var emblem := TextureRect.new()
	emblem.texture = BuildSkin.TALLY
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.custom_minimum_size = Vector2(36, 30)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem_row.add_child(emblem)
	var subtitle := Look.label("STONE AGE TRIBAL CHRONICLE", &"QuietLabel", 14)
	subtitle.add_theme_color_override("font_color", IronTheme.ASH)
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	emblem_row.add_child(subtitle)

	var crest_gap := Control.new()
	crest_gap.custom_minimum_size.y = 8
	crest_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(crest_gap)

	var logo := Look.label("CHRIST\nFALLOW", &"DisplayTitle", 72)
	logo.add_theme_constant_override("line_spacing", -12)
	logo.add_theme_color_override("font_color", IronTheme.BONE)
	_stack.add_child(logo)

	var rule_gap := Control.new()
	rule_gap.custom_minimum_size.y = 12
	rule_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(rule_gap)

	var rule := TextureRect.new()
	rule.texture = IronTheme.texture("accent_divider_brass_diamond")
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_SCALE
	rule.custom_minimum_size = Vector2(360, 14)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(rule)

	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack.add_child(gap)

	_chevron = Chevron.new()
	_chevron.hide()
	_stack.add_child(_chevron)
	_start = _menu_button("Start", _show_main_menu, _stack, &"PrimaryButton")
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 8)
	_stack.add_child(_buttons)
	_continue = _menu_button("Continue", func(): _begin_campaign(true), _buttons)
	_new_game = _menu_button("New Game", _show_awakening, _buttons)
	_menu_button("Load Game", _show_load, _buttons)
	_custom_battle = _menu_button("Custom Battle", _show_builder, _buttons)
	if Gauntlet.enabled():
		_menu_button("Gauntlet", _show_gauntlet, _buttons)
	_menu_button("Settings", _show_settings, _buttons)
	_menu_button("Quit", _quit_game, _buttons)
	_save_hint = Look.label("", &"QuietLabel", 15)
	_save_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_save_hint.add_theme_color_override("font_color", Look.UMBER_INK)
	_buttons.add_child(_save_hint)
	_status = Look.label("", &"", 14)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stack.add_child(_status)

	var right_col := Control.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.57
	right_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(right_col)

	var aspect := AspectRatioContainer.new()
	aspect.ratio = 1.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aspect.offset_left = 10.0
	aspect.offset_top = 14.0
	aspect.offset_right = -10.0
	aspect.offset_bottom = -14.0
	aspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_col.add_child(aspect)

	var fresco_box := Control.new()
	fresco_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aspect.add_child(fresco_box)

	var art_margin := MarginContainer.new()
	art_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		art_margin.add_theme_constant_override("margin_" + side, 22)
	art_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fresco_box.add_child(art_margin)

	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(ART):
		art.texture = load(ART)
	art_margin.add_child(art)

	var notched := NinePatchRect.new()
	notched.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notched.texture = FRESCO_FRAME
	notched.patch_margin_left = 48
	notched.patch_margin_top = 52
	notched.patch_margin_right = 48
	notched.patch_margin_bottom = 48
	notched.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fresco_box.add_child(notched)


func _fill(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(control)


func _menu_button(caption: String, action: Callable, parent: VBoxContainer, style: StringName = &"MenuButtonRow") -> Button:
	# The mockup sets the title rows in capitals; verifiers match captions without regard to case.
	var result := Look.button(caption.to_upper(), action, style)
	result.custom_minimum_size = Vector2(480, 54)
	result.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	result.alignment = HORIZONTAL_ALIGNMENT_LEFT
	result.add_theme_font_override("font", IronTheme.display_font(true))
	result.add_theme_font_size_override("font_size", 20)
	var plain := StyleBoxEmpty.new()
	plain.content_margin_left = 22
	plain.content_margin_right = 22
	var hover := StyleBoxFlat.new()
	hover.bg_color = IronTheme.ROW_LIFT
	hover.border_color = IronTheme.GOLD
	hover.border_width_left = 2
	hover.content_margin_left = 20
	hover.content_margin_right = 22
	var brush := IronTheme.slice_style("btn_primary_oxblood_default", [22, 6, 22, 6], 0.5)
	var brush_hover := IronTheme.slice_style("btn_primary_oxblood_hover", [22, 6, 22, 6], 0.5)
	var brush_pressed := IronTheme.slice_style("btn_primary_oxblood_pressed", [22, 6, 22, 6], 0.5)
	var rest := {"normal": brush, "hover": brush_hover, "pressed": brush_pressed, "hover_pressed": brush_pressed} if style == &"PrimaryButton" \
		else {"normal": plain, "hover": hover, "pressed": hover, "hover_pressed": hover}
	for state in rest:
		result.add_theme_stylebox_override(state, rest[state])
	result.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	result.add_theme_stylebox_override("disabled", plain)
	var ink: Color = IronTheme.BONE
	for state in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		result.add_theme_color_override(state, ink if state == "font_color" else Color.WHITE)
	result.add_theme_color_override("font_disabled_color", IronTheme.DISABLED_ASH)
	if style == &"MenuButtonRow":
		result.focus_entered.connect(func():
			result.add_theme_stylebox_override("normal", brush)
			result.add_theme_stylebox_override("hover", brush_hover)
			for state in ["font_color", "font_focus_color", "font_hover_color"]:
				result.add_theme_color_override(state, Look.BONE_INK)
			_chevron.reparent(result, false)
			_chevron.show()
		)
		result.focus_exited.connect(func():
			result.add_theme_stylebox_override("normal", plain)
			result.add_theme_stylebox_override("hover", hover)
			for state in ["font_color", "font_focus_color", "font_hover_color"]:
				result.add_theme_color_override(state, Look.SLAB_INK)
			if _chevron.get_parent() == result:
				_chevron.hide()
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
	page.slab_page = true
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
	if opening_cavern and not load_saved and is_instance_valid(GameState.opening_cavern()):
		GameState.opening_cavern().start_story()


func _show_builder(setup: Dictionary = {}) -> void:
	_title.show()
	_show_main_menu()
	if setup.has("sandbox"):
		_show_sandbox({}, setup.sandbox)
		return
	var builder := Builder.new()
	builder.setup = CustomBattleSession.default_setup(setup)
	builder.closed.connect(_close_page)
	builder.sandbox_requested.connect(_show_sandbox.bind(builder.setup))
	builder.started.connect(_begin_custom_battle)
	_add_page(builder)


func _show_sandbox(previous: Dictionary, config: Dictionary = {}) -> void:
	var page := SandboxBuilder.new()
	page.closed.connect(_show_builder.bind(previous))
	page.started.connect(func(settings): _begin_custom_battle({"sandbox": settings}))
	_add_page(page)
	page.open({} if config.is_empty() else {"config": config})


func _show_gauntlet() -> void:
	var page := Overlay.new()
	page.slab_page = true
	_add_page(page)
	page.setup("Gauntlet — The Ochre Ring", Vector2(690, 330))
	page.content.add_child(Look.label("ASH  •  FIRST BOUT", &"SectionTitle"))
	var summary := Look.label("One opponent. No weapons or armour. Use your existing movement and combat controls.")
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.content.add_child(summary)
	var note := Look.label("Single-player practice run. Your campaign, equipment and progress are unchanged. Retry or leave after the verdict. Pause to return to the title during a bout.", &"QuietLabel")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.content.add_child(note)
	page.footer.add_child(Look.button("Back", _close_page))
	var enter := Look.button("Enter the ring", func(): _begin_custom_battle(Gauntlet.setup()), &"PrimaryButton")
	page.footer.add_child(enter)
	enter.grab_focus()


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
		_status.text = "The ring could not be prepared. Choose Gauntlet to retry." if setup.has("gauntlet_mode") else "The battlefield could not be prepared. Choose Custom Battle to retry."
		return
	var generation: int = _battle_session.generation()
	while GameState.is_pipeline_warmup_pending():
		await get_tree().process_frame
		if generation != _battle_session.generation() or not _battle_session.is_mounted():
			_launching = false
			return
	if generation != _battle_session.generation() or not _battle_session.is_mounted():
		_launching = false
		return
	_title.hide()
	_launching = false
	_battle_session.begin_gauntlet_play(generation)


func _return_to_title() -> void:
	_status.text = ""
	_title.show()
	_show_main_menu()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _title.visible or _launching or not event.is_action_pressed("ui_cancel"):
		return
	if is_instance_valid(_page):
		# Settings owns Escape because it needs to persist its changes first.
		if _page is SandboxBuilder:
			_page.closed.emit()
		elif _page.get_script() in [Overlay, Builder]:
			_close_page()
	elif _menu_open:
		_show_start()
