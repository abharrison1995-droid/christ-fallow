extends RefCounted

const Data = preload("res://scripts/core/game_data.gd")
const BossMechanics = preload("res://scripts/core/boss_mechanics.gd")
const BossHealthBar = preload("res://scripts/ui/boss_health_bar.gd")
## HUD panel construction, alignment, and live status refresh helpers for HUDController.

const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const Interaction = preload("res://scripts/entities/player_interaction.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const HUDDrawers = preload("res://scripts/ui/hud_drawers.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
const OchreHud = preload("res://scripts/ui/ochre_hud.gd")
const BoneClock = preload("res://scripts/ui/bone_clock.gd")
const VitalsBar = preload("res://scripts/ui/vitals_bar.gd")
const AbilityTick = preload("res://scripts/ui/ability_tick.gd")
const BowPose = preload("res://scripts/entities/hunting_bow_pose.gd")
const VITALS_PANEL = preload("res://assets/ui/iron_oxblood/panels_and_frames/panel_subcard_9slice.png")
const VITALS_HP_FILL = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/vitals_fill_hp_oxblood.png")
const VITALS_STAMINA_FILL = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/vitals_fill_stamina_gold.png")
const VITALS_HP_ICON = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/icon_vitals_hp_heart.png")
const VITALS_STAMINA_ICON = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/icon_vitals_stamina_bolt.png")
## The bottom-centre vitals slab and the bottom-right command slab (Iron & Oxblood tokens).
const VITALS_WIDTH := 460.0
const VITALS_BAR_HEIGHT := 26.0
const VITALS_OPACITY := 0.92
const COMMAND_SLAB_WIDTH := 420.0
const NAME_MAX_WIDTH := 200.0
const BOTTOM_MARGIN := 20.0
## Every drawer but Build (which keeps the mockup's slab size) opens this wide.
const DRAWER_WIDTH := 1080.0
const WEATHER_ICONS := [
	preload("res://assets/ui/icons/weather_clear.svg"), preload("res://assets/ui/icons/weather_overcast.svg"),
	preload("res://assets/ui/icons/weather_rain.svg"), preload("res://assets/ui/icons/weather_storm.svg"),
]

const Look = preload("res://scripts/ui/fallow_theme.gd")
const MinimapWidget = preload("res://scripts/ui/minimap_widget.gd")
const CombatMarks = preload("res://scripts/ui/combat_marks.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")

const DRAWER_LINKS := [
	["Build", "build_drawer", "BUILD"],
	["Tribe", "command_drawer", "TRIBE"],
]

const TRIBE_NAV_TABS := [
	["Colony", "COLONY"],
	["Pack", "PACK"],
	["Perks", "PERKS"],
	["Diplomacy", "DIPLOMACY"],
	["Warband", "MENU"],
	["Faith", "RELIGION"],
]


## The consolidated drawer rail on the HUD: Build [B] and the unified Tribe Hub [Tab].
static func drawer_links() -> Array:
	return DRAWER_LINKS


static func tribe_nav_tabs() -> Array:
	return TRIBE_NAV_TABS.filter(func(item: Array) -> bool: return Data.FAITH_ENABLED or str(item[1]) != "RELIGION")


static func sync_drawer_links(hud: Control) -> void:
	for item in drawer_links():
		var tab: String = str(item[2])
		var btn: Button = hud._drawer_links.get(tab) as Button
		if is_instance_valid(btn):
			btn.text = "%s  %s" % [item[0], Preferences.keybind_text(str(item[1]))]


static func sync_tribe_nav(hud: Control) -> void:
	if not is_instance_valid(hud._tribe_nav_bar):
		return
	var in_bench := false
	if hud._active_tab == "COLONY":
		var col_view: Variant = hud._drawer_views.get("COLONY")
		in_bench = is_instance_valid(col_view) and is_instance_valid(col_view.get("_weapon_bench"))
	var in_tribe: bool = hud.is_tribe_tab(hud._active_tab) and not in_bench
	hud._tribe_nav_bar.visible = in_tribe
	for key in hud._tribe_nav_links:
		var btn: Button = hud._tribe_nav_links[key] as Button
		if is_instance_valid(btn):
			btn.set_pressed_no_signal(in_tribe and str(key) == hud._active_tab)


static func make_panel_style(bg: Color = Color(0.082, 0.067, 0.055, 0.88), border: Color = Look.EDGE, pad: int = 10, radius: int = 5) -> StyleBoxFlat:
	return Look.panel(bg, border, pad, radius)


## The radar's bone compass ring, in base pixels.
const RADAR_SIZE := 204.0
## The top-left objective strip and guide card share the top-right strips' 18 px side margin.
const CORNER_MARGIN := 18.0
const TUTORIAL_WIDTH := 352.0
const OBJECTIVE_MIN_WIDTH := 360.0
## Guide checklist marks (Job 36): a tick for done, an open ring for to-do, a dash for a step passed by.
const CHECK_DONE := "✓"
const CHECK_OPEN := "○"
const CHECK_PASSED := "–"


static func _make_whisper_style(alpha: float = 0.78) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.082, 0.067, 0.055, alpha)
	st.border_color = Look.GOLD
	st.border_width_left = 3
	st.corner_radius_top_right = 4
	st.corner_radius_bottom_right = 4
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	return st


static func sync_event_panel_style(hud: Control) -> void:
	if hud._event_panel == null:
		return
	# Collapsed, the log is a quiet line over the world; opened, it reads on the limestone card.
	if hud._event_expanded:
		hud._event_panel.add_theme_stylebox_override("panel", OchreHud.card_style([16, 10, 14, 12]))
	elif ("--whole-day-pack-receipt-review" in OS.get_cmdline_user_args()) and hud._pack_receipt_timer>0.0 and is_instance_valid(hud._latest_event) and hud._latest_event.text.begins_with("Pack: "):
		hud._event_panel.add_theme_stylebox_override("panel",OchreHud.chip_style())
	else:
		var quiet := StyleBoxEmpty.new()
		quiet.content_margin_top = 4
		quiet.content_margin_bottom = 4
		hud._event_panel.add_theme_stylebox_override("panel", quiet)


## Job 36: the objective runs to its full length when the corner beside the resource strip has room, and wraps to
## a second line there when it does not, instead of trailing off at a fixed 360 px. Returns the strip's new size.
static func fit_objective_label(hud: Control, top_bar_rect: Rect2, vp_size: Vector2) -> Vector2:
	var panel := hud._objective_panel as Control
	var label := hud._objective_label as Label
	if not is_instance_valid(label) or not label.visible or label.text.is_empty():
		return panel.get_combined_minimum_size()
	var font: Font = label.get_theme_font("font")
	var font_size: int = label.get_theme_font_size("font_size")
	var text_width: float = ceilf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x) + 2.0
	var chrome: float = panel.get_combined_minimum_size().x - label.get_combined_minimum_size().x
	var right_edge: float = top_bar_rect.position.x - 16.0 if top_bar_rect.size.x > 0.0 else vp_size.x - CORNER_MARGIN
	var room: float = maxf(OBJECTIVE_MIN_WIDTH, right_edge - CORNER_MARGIN - chrome)
	if text_width <= room:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.custom_minimum_size = Vector2(maxf(OBJECTIVE_MIN_WIDTH, text_width), 0.0)
	else:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible = 2
		# Two full lines with the label's own line spacing, or the label keeps one line and trims it.
		var lines := 2.0
		var height: float = lines * font.get_height(font_size) + (lines - 1.0) * label.get_theme_constant("line_spacing")
		var style: StyleBox = label.get_theme_stylebox("normal")
		var margins: Vector2 = style.get_minimum_size() if style != null else Vector2.ZERO
		label.custom_minimum_size = Vector2(room, ceilf(height + margins.y) + 2.0)
	return panel.get_combined_minimum_size()


static func check_mark(done: bool) -> String:
	return CHECK_DONE if done else CHECK_OPEN


static func align_upper_hud(hud: Control) -> void:
	var vp_size: Vector2 = hud.size if (hud.size.x > 0.0 and hud.size.y > 0.0) else hud.get_viewport_rect().size
	var top_end_y: float = (hud._top_bar as Control).get_rect().end.y
	if top_end_y <= 0.0:
		top_end_y = 56.0
	if is_instance_valid(hud._stockpile_popover):
		hud._stockpile_popover.offset_top = top_end_y + 6.0
		hud._stockpile_popover.offset_right = -20.0
	var pills_end_y: float = top_end_y
	if is_instance_valid(hud._status_pills_bar):
		hud._status_pills_bar.offset_top = top_end_y + 6.0
		hud._status_pills_bar.offset_right = -20.0
		var ph: float = maxf(26.0, hud._status_pills_bar.get_combined_minimum_size().y)
		hud._status_pills_bar.offset_bottom = top_end_y + 6.0 + ph
		pills_end_y = hud._status_pills_bar.offset_bottom

	if is_instance_valid(hud._boss_bar):
		var half_width := clampf(vp_size.x * 0.16, 140.0, 270.0)
		hud._boss_bar.offset_left = -half_width
		hud._boss_bar.offset_right = half_width
		hud._boss_bar.offset_top = pills_end_y + (46.0 if vp_size.x < 1280.0 else 8.0)
		hud._boss_bar.offset_bottom = hud._boss_bar.offset_top + 60.0

	# The objective strip sits level with the top-right strips, tucked into the top-left corner with the same
	# 12 px top and 18 px side margins. Only a screen too narrow for both on one row drops it below the strips.
	var top_bar_rect: Rect2 = (hud._top_bar as Control).get_rect()
	var corner_top: float = top_bar_rect.position.y if top_bar_rect.size.y > 0.0 else 12.0
	var objective_min: Vector2 = fit_objective_label(hud, top_bar_rect, vp_size)
	var fits_beside: bool = top_bar_rect.size.x <= 0.0 or CORNER_MARGIN + objective_min.x + 16.0 <= top_bar_rect.position.x
	var row2_top: float = corner_top if fits_beside else top_end_y + 8.0
	hud._objective_panel.offset_left = CORNER_MARGIN
	hud._tutorial_panel.offset_left = CORNER_MARGIN
	hud._tutorial_panel.offset_right = CORNER_MARGIN + TUTORIAL_WIDTH
	var objective_height: float = maxf(34.0, objective_min.y)
	hud._objective_panel.offset_top = row2_top
	hud._objective_panel.offset_bottom = row2_top + objective_height
	var objective_end_y: float = row2_top + objective_height

	var tutorial_top: float = objective_end_y + 5.0
	hud._tutorial_panel.offset_top = tutorial_top
	hud._tutorial_panel.offset_bottom = tutorial_top + 132.0

	var row3_y: float = maxf(objective_end_y, top_end_y) + 8.0
	if hud._tutorial_panel.visible and vp_size.x < 1040.0:
		row3_y = maxf(row3_y, hud._tutorial_panel.offset_bottom + 8.0)

	if is_instance_valid(hud._shrine_ribbon) and hud._shrine_ribbon.visible:
		var sr_h: float = maxf(40.0, (hud._shrine_ribbon as Control).get_combined_minimum_size().y)
		hud._shrine_ribbon.offset_top = row3_y
		hud._shrine_ribbon.offset_bottom = row3_y + sr_h
		row3_y += sr_h + 6.0

	if is_instance_valid(hud._waypoint_pill) and hud._waypoint_pill.visible:
		var wp_h: float = maxf(32.0, (hud._waypoint_pill as Control).get_combined_minimum_size().y)
		hud._waypoint_pill.offset_top = row3_y
		hud._waypoint_pill.offset_bottom = row3_y + wp_h
		row3_y += wp_h + 6.0

	var build_banner_height: float = maxf(42.0, (hud._build_banner as Control).get_combined_minimum_size().y)
	hud._build_banner.offset_top = row3_y
	hud._build_banner.offset_bottom = row3_y + build_banner_height
	# Building is unavailable in flight, so the two banners share a row.
	hud._flight_banner.offset_top = row3_y
	hud._flight_banner.offset_bottom = row3_y + hud._flight_banner.get_combined_minimum_size().y
	var raid_top: float = row3_y + build_banner_height + 8.0
	if not hud._active_tab.is_empty():
		raid_top = top_end_y + 6.0
		if hud._boss_bar.visible:
			raid_top = maxf(raid_top, hud._boss_bar.offset_bottom + 6.0)
	hud._raid_panel.offset_top = raid_top
	hud._raid_panel.offset_bottom = raid_top

	var minimap_rect: Rect2 = (hud._minimap_panel as Control).get_rect()
	var minimap_top: float = minimap_rect.position.y if minimap_rect.size.y > 0.0 else (vp_size.y - 246.0)
	if is_instance_valid(hud._event_panel):
		var ev_bottom: float = minimap_top - 8.0
		var ev_h: float = 186.0 if hud._event_expanded else maxf(68.0, (hud._event_panel as Control).get_combined_minimum_size().y)
		hud._event_panel.offset_bottom = ev_bottom - vp_size.y
		hud._event_panel.offset_top = (ev_bottom - ev_h) - vp_size.y

	var minimap_right: float = minimap_rect.end.x if minimap_rect.size.x > 0.0 else 224.0
	var margin_x := 20.0
	var left_limit: float = maxf(margin_x, minimap_right + 12.0)
	var right_limit: float = vp_size.x - margin_x
	var max_width: float = maxf(340.0, right_limit - left_limit)
	var drawer_w: float = minf(1040.0, max_width)
	var drawer_left: float = clampf((vp_size.x - drawer_w) * 0.5, left_limit, maxf(left_limit, right_limit - drawer_w))
	var squad_top: float = minf(hud._squad_bar.position.y, vp_size.y - 160.0) if hud._squad_bar.size.y > 0.0 else (vp_size.y - 160.0)
	var drawer_top: float = maxf(maxf(objective_end_y, pills_end_y) + 8.0, 96.0)
	var drawer_bottom: float = maxf(drawer_top + 140.0, squad_top - 8.0)
	if not hud._active_tab.is_empty():
		drawer_top = raid_top + 6.0
		if hud._raid_panel.visible:
			drawer_top += hud._raid_panel.get_combined_minimum_size().y
		if hud._raid_panel.visible or hud._boss_bar.visible:
			# With an urgent strip, use the space normally reserved for the hidden squad bar.
			drawer_bottom = vp_size.y - 20.0
	if not hud._active_tab.is_empty() and hud._active_tab != "BUILD":
		# The other drawers hide the radar and the Chieftain panel too, so they take the screen down to its margin.
		drawer_w = minf(DRAWER_WIDTH, vp_size.x - margin_x * 2.0)
		drawer_left = (vp_size.x - drawer_w) * 0.5
		drawer_bottom = vp_size.y - margin_x
	if hud._active_tab == "BUILD":
		var floor_y: float = drawer_top
		drawer_w = minf(BuildSkin.PANEL_SIZE.x, max_width)
		drawer_left = clampf((vp_size.x - drawer_w) * 0.5, left_limit, maxf(left_limit, right_limit - drawer_w))
		# Stay inside the band set above: clear of the squad bar's spot, or down to the screen edge under a raid strip.
		var bottom_limit: float = drawer_bottom
		var drawer_h: float = minf(BuildSkin.PANEL_SIZE.y, bottom_limit - floor_y)
		drawer_top = clampf((vp_size.y - drawer_h) * 0.5, floor_y, bottom_limit - drawer_h)
		drawer_bottom = drawer_top + drawer_h
		hud._build_stage_height = BuildSkin.stage_height(drawer_h)
		var stage: Control = hud._drawer_content.find_child("PreviewStage", true, false) as Control if is_instance_valid(hud._drawer_content) else null
		if stage != null:
			stage.custom_minimum_size.y = hud._build_stage_height
	if hud._drawer_panel.get_meta("iron_oxblood_active", false) == true and hud._active_tab == "COLONY":
		var col_view: Variant = hud._drawer_views.get("COLONY")
		if is_instance_valid(col_view) and is_instance_valid(col_view.get("_weapon_bench")):
			preload("res://scripts/ui/iron_oxblood_theme.gd")._fit_iron_slab(hud)
			if is_instance_valid(hud._inspector_panel) and hud._inspector_panel.visible and hud._inspector_panel.has_method("_fit_panel_bounds"):
				hud._inspector_panel._fit_panel_bounds()
			return
	hud._drawer_panel.offset_left = drawer_left
	hud._drawer_panel.offset_right = drawer_left + drawer_w
	hud._drawer_panel.offset_top = drawer_top
	hud._drawer_panel.offset_bottom = drawer_bottom

	if is_instance_valid(hud._inspector_panel) and hud._inspector_panel.visible and hud._inspector_panel.has_method("_fit_panel_bounds"):
		hud._inspector_panel._fit_panel_bounds()


static func set_hud_visible(hud: Control, vis: bool) -> void:
	hud._top_bar.visible = vis
	if is_instance_valid(hud._status_pills_bar):
		hud._status_pills_bar.visible = vis and (not is_instance_valid(hud._stockpile_popover) or not hud._stockpile_popover.visible)
	hud._objective_panel.visible = vis and not GameState.is_custom_battle()
	if GameState.is_custom_battle():
		# Job 36: a battle has no stores, days or seasons, and its clock stands still, so only Pause stays up there.
		hud._bone_clock.hide()
		var resources := hud._top_bar.find_child("ResourceStrip", true, false) as Control
		if resources != null:
			resources.hide()
		for child in hud._pause_btn.get_parent().get_children():
			child.visible = child == hud._pause_btn
		for link: Button in hud._drawer_links.values():
			link.hide()
	hud._tutorial_panel.visible = vis and not GameState.tutorial_completed and not GameState.tutorial_skipped
	hud._minimap_panel.visible = vis
	hud._event_panel.visible = vis
	hud._squad_bar.visible = vis and not GameState.spectating_battle()
	if is_instance_valid(hud._shrine_ribbon):
		hud._shrine_ribbon.visible = vis and hud._shrine_ribbon_timer > 0.0
	if not vis:
		hud._boss_bar.hide()
		hud.close_order_strip()
		if hud.has_method("close_stockpile_popover"):
			hud.close_stockpile_popover()
		hud._world_map.close()
		hud._build_banner.hide()
		hud._flight_banner.hide()
		hud._inspector_panel.close()
		hud._raid_panel.hide()
		if is_instance_valid(hud._waypoint_pill):
			hud._waypoint_pill.hide()
		clear_hud_highlight(hud)
	else:
		sync_waypoint_hud(hud)


static func build_boss_bar(hud: Control) -> void:
	var bar := BossHealthBar.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	hud.add_child(bar)
	bar.add_notch(BossMechanics.HIGH)
	bar.add_notch(BossMechanics.LOW)
	hud._boss_bar = bar


static func sync_boss_bar(hud: Control) -> void:
	var leader: Node3D = GameState.get_faction_leader(0)
	var actor := BossMechanics.active_boss(leader) if is_instance_valid(leader) else null
	hud.boss_bar_actor = actor
	if actor == null:
		hud._boss_bar.hide()
		return
	var ratio := clampf(float(actor.get("hp")) / maxf(float(actor.get("max_hp")), 1.0), 0.0, 1.0)
	hud._boss_bar.present(BossMechanics.display_name(actor), BossMechanics.hp_phase(actor), ratio, BossMechanics.active_tell(actor))


static func build_top_bar(hud: Control) -> void:
	hud._top_bar = PanelContainer.new()
	hud._top_bar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hud._top_bar.anchor_left = 1.0
	hud._top_bar.anchor_right = 1.0
	hud._top_bar.anchor_top = 0.0
	hud._top_bar.anchor_bottom = 0.0
	hud._top_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud._top_bar.offset_top = 12.0
	hud._top_bar.offset_right = -18.0
	hud._top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud._top_bar)

	# The bone clock stands left of two Ochre & Bone strips, right-aligned: resources above, the world status below.
	var clock_row := HBoxContainer.new()
	clock_row.add_theme_constant_override("separation", 10)
	clock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._top_bar.add_child(clock_row)
	hud._bone_clock = BoneClock.new()
	hud._bone_clock.name = "BoneClock"
	clock_row.add_child(hud._bone_clock)
	var strips := VBoxContainer.new()
	strips.add_theme_constant_override("separation", 5)
	strips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_row.add_child(strips)
	var resource_strip := PanelContainer.new()
	resource_strip.name = "ResourceStrip"
	resource_strip.size_flags_horizontal = Control.SIZE_SHRINK_END
	resource_strip.add_theme_stylebox_override("panel", OchreHud.resource_strip_style())
	resource_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	strips.add_child(resource_strip)
	var resource_row := HBoxContainer.new()
	resource_row.add_theme_constant_override("separation", 9)
	resource_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resource_strip.add_child(resource_row)
	var status_strip := PanelContainer.new()
	status_strip.name = "StatusStrip"
	status_strip.size_flags_horizontal = Control.SIZE_SHRINK_END
	status_strip.add_theme_stylebox_override("panel", OchreHud.status_strip_style())
	status_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	strips.add_child(status_strip)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_strip.add_child(bar)

	hud._pop_label = OchreHud.ink_label("", 15)
	hud._pop_label.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.add_child(hud._pop_label)
	bar.add_child(OchreHud.separator())

	for key in Data.active_resource_keys():
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		chip.tooltip_text = "%s — click for Stockpile & Production details" % str(key).capitalize()
		chip.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				var pc: Node = GameState.player_controller
				if pc == null or not pc.get("is_build_mode") == true:
					hud.toggle_stockpile_popover()
				chip.accept_event()
		)
		resource_row.add_child(chip)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(row)
		var tex: Texture2D = OchreHud.resource_icon(str(key))
		if tex != null:
			var ico := TextureRect.new()
			ico.texture = tex
			ico.custom_minimum_size = Vector2(24, 24)
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(ico)
		else:
			row.add_child(OchreHud.ink_label(str(key).substr(0, 2).to_upper(), 12))
		var amount: Label = OchreHud.ink_label("0", 18, OchreHud.tabular_bold())
		amount.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(amount)
		hud._resource_values[key] = amount

	# The date closes the resource strip; the time of day belongs to the bone clock, not here.
	resource_row.add_child(OchreHud.separator())
	hud._clock_label = OchreHud.ink_label("", 16)
	resource_row.add_child(hud._clock_label)
	resource_row.add_child(OchreHud.ink_label("·", 16, Look.body_font(), OchreHud.SEPARATOR))
	# The season and weather button joins here when it is built below.

	hud._stockpile_toggle_btn = Look.button("Armory", hud.toggle_stockpile_popover)
	hud._stockpile_toggle_btn.toggle_mode = true
	hud._stockpile_toggle_btn.tooltip_text = "Show Stockpile, Tech Tier & Tribe Stats"
	OchreHud.strip_button(hud._stockpile_toggle_btn)
	hud._stockpile_toggle_btn.pressed.connect(func(): hud._stockpile_toggle_btn.release_focus())
	bar.add_child(hud._stockpile_toggle_btn)
	var armory_separator := OchreHud.separator()
	bar.add_child(armory_separator)
	# Build focus hides Armory; its separator goes with it.
	hud._stockpile_toggle_btn.visibility_changed.connect(func(): armory_separator.visible = hud._stockpile_toggle_btn.visible)

	hud._pause_btn = Look.button("Pause [P]", hud._overlays.toggle_pause)
	OchreHud.strip_button(hud._pause_btn)
	bar.add_child(hud._pause_btn)

	# Compact HUD Status Pills (Season/Weather, Exhaustion/Sleep warning, Stealth Crouch indicator)
	hud._status_pills_bar = HBoxContainer.new()
	hud._status_pills_bar.name = "StatusPillsBar"
	hud._status_pills_bar.add_theme_constant_override("separation", 6)
	hud._status_pills_bar.anchor_left = 1.0
	hud._status_pills_bar.anchor_right = 1.0
	hud._status_pills_bar.anchor_top = 0.0
	hud._status_pills_bar.anchor_bottom = 0.0
	hud._status_pills_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud._status_pills_bar.offset_top = 62.0
	hud._status_pills_bar.offset_right = -20.0
	hud._status_pills_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud._status_pills_bar)

	hud._stealth_pill = PanelContainer.new()
	hud._stealth_pill.add_theme_stylebox_override("panel", OchreHud.pill_style())
	hud._stealth_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._stealth_pill.visible = false
	var st_lbl := Look.label("Crouched · Ambush +35%", &"QuietLabel", 11)
	OchreHud.inkify(st_lbl, 13, Look.body_bold_font(), OchreHud.STEALTH_INK)
	hud._stealth_pill.add_child(st_lbl)
	hud._status_pills_bar.add_child(hud._stealth_pill)

	hud._exhaustion_pill = PanelContainer.new()
	hud._exhaustion_pill.add_theme_stylebox_override("panel", OchreHud.pill_style())
	hud._exhaustion_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._exhaustion_pill.visible = false
	hud._exhaustion_pill_lbl = Look.label("Dusk · Rest at Hut [%s]" % Preferences.keybind_text("interact"), &"QuietLabel", 11)
	OchreHud.inkify(hud._exhaustion_pill_lbl, 13, Look.body_bold_font(), OchreHud.NIGHT_INK)
	hud._exhaustion_pill.add_child(hud._exhaustion_pill_lbl)
	hud._status_pills_bar.add_child(hud._exhaustion_pill)

	hud._weather_pill_btn = Look.button("Spring · Clear", func():
		if is_instance_valid(hud._overlays) and hud._overlays.has_method("open_daily_report"):
			hud._overlays.open_daily_report()
	)
	OchreHud.strip_button(hud._weather_pill_btn)
	hud._weather_pill_btn.add_theme_constant_override("icon_max_width", 17)
	hud._weather_pill_btn.icon = WEATHER_ICONS[0]
	hud._weather_pill_btn.tooltip_text = "Season & Weather — Click to open the Morning Tribal Report"
	hud._weather_pill_btn.pressed.connect(func(): hud._weather_pill_btn.release_focus())
	resource_row.add_child(hud._weather_pill_btn)

	hud._festival_ceremony_btn = Look.button("Begin Ceremony", func():
		hud._festival_ceremony_btn.release_focus()
		hud.begin_festival_ceremony()
	, &"PrimaryButton")
	hud._festival_ceremony_btn.name = "BeginFestivalCeremony"
	hud._festival_ceremony_btn.add_theme_font_size_override("font_size", 11)
	hud._festival_ceremony_btn.hide()
	hud._status_pills_bar.add_child(hud._festival_ceremony_btn)

	# Floating Stockpile & Production Popover (hidden by default; keeps Row 1 slim)
	hud._stockpile_popover = PanelContainer.new()
	hud._stockpile_popover.add_theme_stylebox_override("panel", make_panel_style(Color(0.082, 0.067, 0.055, 0.96), Look.GOLD, 12, 5))
	hud._stockpile_popover.anchor_left = 1.0
	hud._stockpile_popover.anchor_right = 1.0
	hud._stockpile_popover.anchor_top = 0.0
	hud._stockpile_popover.anchor_bottom = 0.0
	hud._stockpile_popover.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud._stockpile_popover.offset_right = -20.0
	hud._stockpile_popover.offset_top = 62.0
	hud._stockpile_popover.visible = false
	hud._stockpile_popover.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(hud._stockpile_popover)

	var pop_vb := VBoxContainer.new()
	pop_vb.add_theme_constant_override("separation", 8)
	hud._stockpile_popover.add_child(pop_vb)
	var pop_hdr := HBoxContainer.new()
	pop_vb.add_child(pop_hdr)
	var pop_title := Look.label("Stockpile & Tribe Telemetry", &"SectionTitle", 16)
	pop_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pop_hdr.add_child(pop_title)
	var pop_close := Look.button("Close", hud.close_stockpile_popover)
	pop_close.add_theme_font_size_override("font_size", 12)
	pop_hdr.add_child(pop_close)
	hud._popover_summary_label = Look.label("", &"QuietLabel", 13)
	pop_vb.add_child(hud._popover_summary_label)
	hud._stock_label = Look.label("", &"QuietLabel", 13)
	pop_vb.add_child(hud._stock_label)
	var pop_grid := GridContainer.new()
	pop_grid.columns = 4
	pop_grid.add_theme_constant_override("h_separation", 12)
	pop_grid.add_theme_constant_override("v_separation", 6)
	pop_vb.add_child(pop_grid)
	for key in Data.active_resource_keys():
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 6)
		pop_grid.add_child(item)
		var p_tex: Texture2D = OchreHud.resource_icon(str(key))
		if p_tex != null:
			var p_ico := TextureRect.new()
			p_ico.texture = p_tex
			p_ico.custom_minimum_size = Vector2(18, 18)
			p_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			p_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			item.add_child(p_ico)
		item.add_child(Look.label(str(key).capitalize(), &"QuietLabel", 13))
		var val_lbl := Look.label("0", &"", 14)
		val_lbl.add_theme_font_override("font", Look.body_bold_font())
		item.add_child(val_lbl)
		hud._popover_resource_values[key] = val_lbl

	# Row 2 (Left, below Row 1): Whisper Objective Rail
	hud._objective_panel = PanelContainer.new()
	hud._objective_panel.add_theme_stylebox_override("panel", OchreHud.calm_strip_style())
	hud._objective_panel.anchor_left = 0.0
	hud._objective_panel.anchor_right = 0.0
	hud._objective_panel.anchor_top = 0.0
	hud._objective_panel.anchor_bottom = 0.0
	hud._objective_panel.offset_left = 20.0
	hud._objective_panel.offset_top = 64.0
	hud._objective_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(hud._objective_panel)
	var objectives := HBoxContainer.new()
	objectives.add_theme_constant_override("separation", 10)
	hud._objective_panel.add_child(objectives)
	var tally := TextureRect.new()
	tally.texture = BuildSkin.TALLY
	tally.custom_minimum_size = Vector2(22, 20)
	tally.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tally.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objectives.add_child(tally)
	hud._objective_label = OchreHud.ink_label("", 15, Look.body_bold_font())
	hud._objective_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud._objective_label.custom_minimum_size.x = OBJECTIVE_MIN_WIDTH
	hud._objective_label.mouse_filter = Control.MOUSE_FILTER_PASS
	objectives.add_child(hud._objective_label)
	hud._grace_label = OchreHud.ink_label("", 14, OchreHud.tabular_bold(), OchreHud.UMBER)
	objectives.add_child(hud._grace_label)
	hud._objective_collapse_btn = Look.button("Hide", hud.toggle_objective_collapsed)
	OchreHud.strip_button(hud._objective_collapse_btn, 14)
	objectives.add_child(hud._objective_collapse_btn)

	# Row 3a (Center, below Row 2): O10 Shrine Victory Ribbon (0 px when hidden)
	hud._shrine_ribbon = PanelContainer.new()
	var ribbon_style := Look.panel(Color(0.11, 0.082, 0.058, 0.94), Look.GOLD, 8, 4)
	ribbon_style.border_width_left = 0
	ribbon_style.border_width_right = 0
	ribbon_style.border_width_top = 2
	ribbon_style.border_width_bottom = 2
	hud._shrine_ribbon.add_theme_stylebox_override("panel", ribbon_style)
	hud._shrine_ribbon.anchor_left = 0.5
	hud._shrine_ribbon.anchor_right = 0.5
	hud._shrine_ribbon.offset_left = -260.0
	hud._shrine_ribbon.offset_right = 260.0
	hud._shrine_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._shrine_ribbon.hide()
	hud.add_child(hud._shrine_ribbon)
	var ribbon_vb := VBoxContainer.new()
	ribbon_vb.add_theme_constant_override("separation", 2)
	ribbon_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._shrine_ribbon.add_child(ribbon_vb)
	hud._shrine_title_label = Look.label("Shrine Consecrated", &"SectionTitle", 17)
	hud._shrine_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud._shrine_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_vb.add_child(hud._shrine_title_label)
	hud._shrine_detail_label = Look.label("", &"QuietLabel", 13)
	hud._shrine_detail_label.add_theme_color_override("font_color", Look.BONE)
	hud._shrine_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud._shrine_detail_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon_vb.add_child(hud._shrine_detail_label)

	# Row 3b (Center, below Row 2 / Shrine Ribbon): O6 Waypoint ETA / Auto-Travel Pill
	hud._waypoint_pill = PanelContainer.new()
	hud._waypoint_pill.add_theme_stylebox_override("panel", make_panel_style(Color(0.082, 0.067, 0.055, 0.88), Look.GOLD, 6, 4))
	hud._waypoint_pill.anchor_left = 0.5
	hud._waypoint_pill.anchor_right = 0.5
	hud._waypoint_pill.offset_left = -180.0
	hud._waypoint_pill.offset_right = 180.0
	hud._waypoint_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	hud._waypoint_pill.hide()
	hud.add_child(hud._waypoint_pill)
	hud._waypoint_hud_row = HBoxContainer.new()
	hud._waypoint_hud_row.add_theme_constant_override("separation", 8)
	hud._waypoint_hud_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hud._waypoint_hud_row.visible = false
	hud._waypoint_pill.add_child(hud._waypoint_hud_row)
	hud._waypoint_dist_label = Look.label("", &"QuietLabel", 13)
	hud._waypoint_dist_label.add_theme_color_override("font_color", Look.GOLD)
	hud._waypoint_dist_label.add_theme_font_override("font", Look.body_bold_font())
	hud._waypoint_hud_row.add_child(hud._waypoint_dist_label)
	hud._auto_travel_hud_label = Look.label("Auto-Travel", &"QuietLabel", 12)
	hud._auto_travel_hud_label.add_theme_color_override("font_color", Look.ICE)
	hud._auto_travel_hud_label.visible = false
	hud._waypoint_hud_row.add_child(hud._auto_travel_hud_label)
	var wp_clear := Look.button("✕", func(): hud.clear_world_waypoint())
	wp_clear.tooltip_text = "Clear Waypoint"
	wp_clear.add_theme_font_size_override("font_size", 11)
	wp_clear.pressed.connect(func(): wp_clear.release_focus())
	hud._waypoint_hud_row.add_child(wp_clear)


static func build_tutorial_panel(hud: Control) -> void:
	hud._tutorial_panel = PanelContainer.new()
	hud._tutorial_panel.add_theme_stylebox_override("panel", OchreHud.guide_card_style())
	hud._tutorial_panel.anchor_left = 0.0
	hud._tutorial_panel.anchor_right = 0.0
	hud._tutorial_panel.anchor_top = 0.0
	hud._tutorial_panel.anchor_bottom = 0.0
	hud._tutorial_panel.offset_left = 20.0
	hud._tutorial_panel.offset_top = 104.0
	hud._tutorial_panel.offset_right = 372.0
	hud._tutorial_panel.offset_bottom = 234.0
	hud.add_child(hud._tutorial_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	hud._tutorial_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	hud._tutorial_title = OchreHud.ink_label("Awakening Guide (Step 1/5)", 18, BuildSkin.display_font(true), BuildSkin.HEADING_INK)
	hud._tutorial_title.uppercase = true
	hud._tutorial_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hud._tutorial_title)
	if "--opening-contextual-lessons-review" in OS.get_cmdline_user_args():
		var clips := Button.new()
		hud._tutorial_clips = clips
		clips.name = "OpeningClips"
		clips.text = "Clips"
		clips.tooltip_text = "Replay opening tutorials or enable full lesson help"
		clips.visible = false
		OchreHud.strip_button(clips, 14)
		hdr.add_child(clips)
		clips.pressed.connect(func():
			clips.release_focus()
			var cavern: Node = GameState.opening_cavern()
			if is_instance_valid(cavern):
				cavern.open_lesson_library()
		)

	var skip_btn := Button.new()
	hud._tutorial_skip = skip_btn
	skip_btn.text = "Skip"
	skip_btn.tooltip_text = "Hide guide (your early Peace Buffer before bandit attacks remains active)"
	skip_btn.pressed.connect(func():
		skip_btn.release_focus()
		hud._on_skip_tutorial_pressed()
	)
	OchreHud.strip_button(skip_btn, 14)
	hdr.add_child(skip_btn)

	hud._tutorial_body = Label.new()
	hud._tutorial_body.text = "Walk near 3 wandering locals and press [%s] to recruit them into your tribe." % Preferences.keybind_text("interact")
	hud._tutorial_body.add_theme_font_size_override("font_size", 14)
	hud._tutorial_body.add_theme_font_override("font", Look.body_font())
	hud._tutorial_body.add_theme_color_override("font_color", OchreHud.INK)
	hud._tutorial_body.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	hud._tutorial_body.autowrap_mode = TextServer.AUTOWRAP_WORD
	hud._tutorial_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(hud._tutorial_body)

	hud._tutorial_progress = Label.new()
	hud._tutorial_progress.text = CHECK_OPEN + " Recruit tribesfolk (0/3)"
	hud._tutorial_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud._tutorial_progress.add_theme_color_override("font_color", OchreHud.UMBER)
	hud._tutorial_progress.add_theme_font_override("font", Look.body_bold_font())
	hud._tutorial_progress.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	hud._tutorial_progress.add_theme_font_size_override("font_size", 12)
	vb.add_child(hud._tutorial_progress)

	var action_btn := Button.new()
	hud._tutorial_action = action_btn
	action_btn.name = "OpeningAction"
	action_btn.visible = false
	action_btn.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		action_btn.add_theme_stylebox_override(state, BuildSkin.button_style(BuildSkin.SOOT_BUTTON if state == "normal" else BuildSkin.SOOT_BUTTON_ALT))
	for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		action_btn.add_theme_color_override(slot, Look.BONE_INK)
	action_btn.pressed.connect(func():
		var cavern: Node = GameState.opening_cavern()
		if cavern != null and cavern.has_method("use_context_action"):
			cavern.use_context_action()
		update_tutorial_and_banners(hud)
	)
	vb.add_child(action_btn)


static func build_mode_banner(hud: Control) -> void:
	hud._build_banner = PanelContainer.new()
	hud._build_banner.add_theme_stylebox_override("panel", make_panel_style(Color(0.082, 0.067, 0.055, 0.92), Look.GOLD, 8, 5))
	hud._build_banner.anchor_left = 0.5
	hud._build_banner.anchor_right = 0.5
	hud._build_banner.anchor_top = 0.0
	hud._build_banner.anchor_bottom = 0.0
	hud._build_banner.offset_left = -300.0
	hud._build_banner.offset_right = 300.0
	hud._build_banner.offset_top = 112.0
	hud._build_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._build_banner.visible = false
	hud.add_child(hud._build_banner)

	hud._build_banner_label = Label.new()
	hud._build_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud._build_banner_label.add_theme_color_override("font_color", Color("f6d48a"))
	hud._build_banner_label.add_theme_font_size_override("font_size", 13)
	hud._build_banner.add_child(hud._build_banner_label)


static func build_flight_banner(hud: Control) -> void:
	hud._flight_banner = PanelContainer.new()
	hud._flight_banner.anchor_left = 0.5
	hud._flight_banner.anchor_right = 0.5
	hud._flight_banner.offset_left = -220.0
	hud._flight_banner.offset_right = 220.0
	hud._flight_banner.offset_top = 112.0
	hud._flight_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._flight_banner.hide()
	hud.add_child(hud._flight_banner)
	hud._flight_banner_label = Label.new()
	hud._flight_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud._flight_banner_label.add_theme_font_size_override("font_size", 14)
	hud._flight_banner.add_child(hud._flight_banner_label)


## The warning and the forced landing carry their own mark as well as their own colour.
static func sync_flight_banner(hud: Control) -> void:
	var pc: Node = GameState.player_controller
	var text := ""
	var forced := false
	if is_instance_valid(pc) and pc.is_airborne():
		var flight: RefCounted = pc._mounted_animal.flight
		var stamina: float = pc._mounted_animal.flight_stamina
		forced = flight.forced()
		if forced:
			text = "▼  Forced landing  ·  %s" % flight.cause
		elif stamina < Farming.FLIGHT_LOW_STAMINA:
			text = "▲  Low flight stamina  ·  %d%%" % ceili(stamina * 100.0)
	hud._flight_banner.visible = not text.is_empty()
	if text.is_empty() or hud._flight_banner_label.text == text:
		return
	hud._flight_banner_label.text = text
	hud._flight_banner_label.modulate = Look.DANGER if forced else Look.GOLD
	hud._flight_banner.add_theme_stylebox_override("panel",
		make_panel_style(Color(0.082, 0.067, 0.055, 0.94), Look.DANGER if forced else Look.GOLD, 8, 5))
	hud._align_upper_hud()


static func sync_build_banner(hud: Control) -> void:
	if hud._build_banner == null:
		return
	var pc: Node = GameState.player_controller
	var active: bool = hud._active_tab != "BUILD" and pc != null and pc.is_build_mode
	hud._build_banner.visible = active
	if active and hud._build_banner_label != null:
		var bp_type: String = str(pc.blueprint_type)
		var info: Dictionary = GameData.BUILDINGS.get(bp_type, {})
		var b_name: String = str(info.get("name", bp_type))
		var warning: String = pc.blueprint_placement_message()
		var next_text := "%s   ·   LMB Place   T Rotate   Esc / RMB Cancel" % b_name
		if not warning.is_empty():
			next_text += "\n" + warning
		var changed: bool = hud._build_banner_label.text != next_text
		hud._build_banner_label.text = next_text
		hud._build_banner_label.modulate = Look.BONE if warning.is_empty() else Look.DANGER
		if changed:
			hud._align_upper_hud()


static func build_minimap(hud: Control) -> void:
	hud._minimap_panel = PanelContainer.new()
	hud._minimap_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hud._minimap_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud._minimap_panel.offset_left = 20.0
	hud._minimap_panel.offset_right = 224.0
	hud._minimap_panel.offset_top = -18.0 - RADAR_SIZE
	hud._minimap_panel.offset_bottom = -18.0
	hud._minimap_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	hud._minimap_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hud._minimap_panel.tooltip_text = "Open World Map [M]"
	hud._minimap_panel.gui_input.connect(hud._on_radar_input)
	hud._minimap_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hud.add_child(hud._minimap_panel)
	# The live map is clipped to a disc that runs just under the bone compass ring's inner edge.
	var dial := Control.new()
	dial.custom_minimum_size = Vector2(RADAR_SIZE, RADAR_SIZE)
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._minimap_panel.add_child(dial)
	var map_radius: float = RADAR_SIZE * 0.5 * OchreHud.RADAR_BEZEL_INNER + 2.5
	# The widget draws its map out to its half-size less 4 px.
	var map_side: float = (map_radius + 4.0) * 2.0
	var disc_gradient := Gradient.new()
	disc_gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	disc_gradient.offsets = PackedFloat32Array([0.0, map_radius / (map_side * 0.5)])
	disc_gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var disc := GradientTexture2D.new()
	disc.gradient = disc_gradient
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	disc.width = int(map_side)
	disc.height = int(map_side)
	var mask := TextureRect.new()
	mask.texture = disc
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.position = Vector2.ONE * (RADAR_SIZE - map_side) * 0.5
	mask.size = Vector2(map_side, map_side)
	dial.add_child(mask)
	var minimap := Control.new()
	minimap.name = "RadarWidget"
	minimap.set_script(MinimapWidget)
	minimap.set("bone_bezel", true)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mask.add_child(minimap)
	var bezel := TextureRect.new()
	bezel.texture = OchreHud.RADAR_BEZEL
	bezel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bezel.stretch_mode = TextureRect.STRETCH_SCALE
	bezel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bezel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dial.add_child(bezel)

	# [M] opens the World Map; the range chip toggles 80 m and 150 m.
	var map_key := PanelContainer.new()
	map_key.add_theme_stylebox_override("panel", OchreHud.chip_style())
	map_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_key.position = Vector2(RADAR_SIZE - 30.0, 6.0)
	map_key.add_child(OchreHud.ink_label("M", 13, BuildSkin.display_font()))
	dial.add_child(map_key)
	hud._radar_range_btn = Button.new()
	hud._radar_range_btn.text = "150 m"
	hud._radar_range_btn.pressed.connect(hud._on_radar_range_pressed)
	hud._radar_range_btn.focus_mode = Control.FOCUS_NONE
	hud._radar_range_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	hud._radar_range_btn.tooltip_text = "Toggle radar range (80 m / 150 m)"
	OchreHud.strip_button(hud._radar_range_btn, 11)
	for state_name: String in ["normal", "disabled"]:
		hud._radar_range_btn.add_theme_stylebox_override(state_name, OchreHud.chip_style())
	hud._radar_range_btn.position = Vector2(RADAR_SIZE - 48.0, RADAR_SIZE - 26.0)
	dial.add_child(hud._radar_range_btn)
	sync_radar_range_button(hud)


static func sync_radar_range_button(hud: Control) -> void:
	if hud._radar_range_btn == null:
		return
	var range_m := 150.0
	if Preferences != null and Preferences.DEFAULTS.has("radar_range_m"):
		range_m = float(Preferences.get_value("radar_range_m"))
	(hud._radar_range_btn as Button).text = "80 m" if range_m < 115.0 else "150 m"


static func sync_waypoint_hud(hud: Control) -> void:
	if hud._waypoint_hud_row == null or hud._waypoint_dist_label == null:
		return
	var wp: Variant = hud.get_world_waypoint()
	if hud.full_panel_open() or not GameState.game_active or not (wp is Vector3):
		hud._waypoint_hud_row.visible = false
		if is_instance_valid(hud._waypoint_pill) and hud._waypoint_pill.visible:
			hud._waypoint_pill.hide()
			hud._align_upper_hud()
		return
	var target: Vector3 = wp as Vector3
	var leader := GameState.get_faction_leader(0) as Node3D
	var origin: Vector3 = leader.global_position if is_instance_valid(leader) else GameState.valley_layout.camp_position(0)
	var dist_m: int = roundi(Vector2(target.x - origin.x, target.z - origin.z).length())
	hud._waypoint_dist_label.text = ("Tainted camp: %d m" if hud._world_map.camp_waypoint_owned else "Waypoint: %d m") % dist_m
	var pc: Node = GameState.player_controller
	var auto_on: bool = is_instance_valid(pc) and pc.has_method("is_auto_travel_active") and pc.is_auto_travel_active()
	if hud._auto_travel_hud_label != null:
		hud._auto_travel_hud_label.visible = auto_on
	hud._waypoint_hud_row.visible = true
	if is_instance_valid(hud._waypoint_pill) and not hud._waypoint_pill.visible:
		hud._waypoint_pill.show()
		hud._align_upper_hud()


static func build_log_panel(hud: Control) -> void:
	hud._event_panel = PanelContainer.new()
	hud._event_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hud._event_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud._event_panel.offset_left = 20
	hud._event_panel.offset_right = 356
	hud._event_panel.offset_top = -322
	hud._event_panel.offset_bottom = -250
	sync_event_panel_style(hud)
	hud.add_child(hud._event_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	hud._event_panel.add_child(stack)
	hud._event_toggle = Look.button("Event Log  +", hud._toggle_event_log)
	hud._event_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	OchreHud.strip_button(hud._event_toggle, 12)
	hud._event_toggle.add_theme_stylebox_override("normal", OchreHud.chip_style())
	hud._event_toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stack.add_child(hud._event_toggle)
	hud._prev_event = Look.label("", &"QuietLabel", 12)
	_whisper_text(hud._prev_event, 12)
	hud._prev_event.custom_minimum_size.y = 18
	hud._prev_event.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._prev_event.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud._prev_event.hide()
	stack.add_child(hud._prev_event)
	hud._latest_event = Look.label("", &"QuietLabel", 13)
	_whisper_text(hud._latest_event, 14)
	hud._latest_event.custom_minimum_size.y = 20
	hud._latest_event.mouse_filter = Control.MOUSE_FILTER_PASS
	hud._latest_event.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stack.add_child(hud._latest_event)
	hud._log_box = RichTextLabel.new()
	hud._log_box.add_theme_font_size_override("normal_font_size", 13)
	hud._log_box.add_theme_font_override("normal_font", Look.body_font())
	hud._log_box.add_theme_color_override("default_color", OchreHud.INK)
	hud._log_box.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	hud._log_box.add_theme_constant_override("outline_size", 0)
	hud._log_box.scroll_following = true
	hud._log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hud._log_box.hide()
	stack.add_child(hud._log_box)


## A quiet line over the world: pale text with a soft soot shadow. Its severity tint comes from modulate.
static func _whisper_text(label: Label, size: int) -> void:
	label.add_theme_font_override("font", Look.body_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color(0.06, 0.045, 0.035, 0.75))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_constant_override("shadow_outline_size", 0)
	label.add_theme_color_override("font_outline_color", Color(0.06, 0.045, 0.035, 0.35))
	label.add_theme_constant_override("outline_size", 2)


static func build_squad_bar(hud: Control) -> void:
	build_vitals_panel(hud)

	# The Chieftain's command slab, bottom right: name and weapon, the Warband pill with Fire and Warhorn,
	# then the drawer rail. The vitals moved to their own slab at the bottom centre.
	hud._squad_bar = PanelContainer.new()
	hud._squad_bar.name = "CommandSlab"
	hud._squad_bar.add_theme_stylebox_override("panel", OchreHud.card_style([16, 10, 16, 11]))
	hud._squad_bar.custom_minimum_size.x = COMMAND_SLAB_WIDTH
	hud._squad_bar.anchor_left = 1.0
	hud._squad_bar.anchor_right = 1.0
	hud._squad_bar.anchor_top = 1.0
	hud._squad_bar.anchor_bottom = 1.0
	hud._squad_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud._squad_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud._squad_bar.offset_right = -20.0
	hud._squad_bar.offset_bottom = -BOTTOM_MARGIN
	hud.add_child(hud._squad_bar)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	hud._squad_bar.add_child(vb)

	# Row A: the Chieftain's name, the POV toggle and a separate weapon card.
	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 6)
	vb.add_child(top_r)
	hud._leader_name_label = Look.label("Leader", &"SectionTitle", 16)
	hud._leader_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	OchreHud.inkify(hud._leader_name_label, 19, BuildSkin.display_font())
	hud._leader_name_label.uppercase = true
	# A long name trims at NAME_MAX_WIDTH (see update_squad_bar) so the slab keeps its width.
	hud._leader_name_label.clip_text = true
	hud._leader_name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	top_r.add_child(hud._leader_name_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_child(spacer)
	hud._weapon_card = PanelContainer.new()
	var card: PanelContainer = hud._weapon_card
	card.name = "EquippedWeapon"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", OchreHud.card_style([15, 7, 15, 7]))
	card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_right = -20.0
	card.offset_left = -20.0
	hud.add_child(card)
	var gear := HBoxContainer.new()
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear.add_theme_constant_override("separation", 12)
	card.add_child(gear)
	hud._leader_weapon_label = Look.label("", &"QuietLabel", 18)
	hud._leader_weapon_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._leader_weapon_label.mouse_filter = Control.MOUSE_FILTER_PASS
	OchreHud.inkify(hud._leader_weapon_label, 18, Look.body_font(), OchreHud.INK)
	gear.add_child(hud._leader_weapon_label)
	hud._ammo_label = Look.label("", &"QuietLabel", 19)
	hud._ammo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OchreHud.inkify(hud._ammo_label, 19, Look.body_font(), OchreHud.NIGHT_INK)
	gear.add_child(hud._ammo_label)
	card.resized.connect(func(): sync_lower_panels(hud))

	hud._pov_btn = Button.new()
	hud._pov_btn.text = "POV: 3rd  Z"
	hud._pov_btn.toggle_mode = true
	OchreHud.strip_button(hud._pov_btn, 13)
	hud._pov_btn.tooltip_text = "Toggle First-Person POV [Z]. Scroll up at close zoom to enter, down to exit."
	hud._pov_btn.pressed.connect(func():
		if is_instance_valid(GameState.player_controller) and GameState.player_controller.has_method("toggle_first_person"):
			GameState.player_controller.toggle_first_person()
		hud._pov_btn.release_focus()
	)
	top_r.add_child(hud._pov_btn)

	# The expanded Warband (squads and orders) opens in its own small slab above this one.
	hud._warband_panel = PanelContainer.new()
	hud._warband_panel.name = "WarbandSlab"
	hud._warband_panel.add_theme_stylebox_override("panel", OchreHud.card_style([14, 9, 14, 9]))
	hud._warband_panel.anchor_left = 1.0
	hud._warband_panel.anchor_right = 1.0
	hud._warband_panel.anchor_top = 1.0
	hud._warband_panel.anchor_bottom = 1.0
	hud._warband_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud._warband_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud._warband_panel.offset_right = -20.0
	hud._warband_panel.custom_minimum_size.x = COMMAND_SLAB_WIDTH
	hud._warband_panel.hide()
	hud.add_child(hud._warband_panel)
	var warband_vb := VBoxContainer.new()
	warband_vb.add_theme_constant_override("separation", 5)
	hud._warband_panel.add_child(warband_vb)

	hud._squad_row = HBoxContainer.new()
	hud._squad_row.add_theme_constant_override("separation", 4)
	warband_vb.add_child(hud._squad_row)

	for s in HUDDrawers.SQUAD_CLASS_SPECS:
		var btn := Button.new()
		btn.text = str(s["short"])
		btn.toggle_mode = true
		OchreHud.strip_button(btn, 13)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sid: int = int(s["id"])
		btn.pressed.connect(func():
			if GameState.combat_command_system != null:
				GameState.combat_command_system.select_squad(sid)
			btn.release_focus()
		)
		hud._squad_row.add_child(btn)
		hud._squad_btns[sid] = btn
	hud._squad_status = Look.label("", &"QuietLabel", 12)
	OchreHud.inkify(hud._squad_status, 13, Look.body_font(), OchreHud.UMBER)
	hud._squad_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud._squad_status.custom_minimum_size.x = 96
	hud._squad_row.add_child(hud._squad_status)

	var orders_r := HBoxContainer.new()
	orders_r.add_theme_constant_override("separation", 4)
	warband_vb.add_child(orders_r)
	for index in HUDDrawers.TACTICAL_ORDER_SPECS.size():
		var o: Dictionary = HUDDrawers.TACTICAL_ORDER_SPECS[index]
		var btn := Button.new()
		btn.text = "%s  %s" % [o["short"], o["direct"]] if hud._combat_layout_a else "%d  %s" % [index + 1, o["short"]]
		btn.toggle_mode = true
		OchreHud.strip_button(btn, 13)
		btn.tooltip_text = str(o["full"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var oid: int = int(o["id"])
		btn.pressed.connect(func():
			btn.release_focus()
			hud.submit_warband_order(oid)
		)
		orders_r.add_child(btn)
		hud._order_btns[oid] = btn

	# Row B: the Warband pill, then the Fire and Warhorn toggles.
	var ord_r := HBoxContainer.new()
	ord_r.add_theme_constant_override("separation", 6)
	vb.add_child(ord_r)

	hud._order_strip_btn = Button.new()
	hud._order_strip_btn.text = "Warband  [G] ▾"
	hud._order_strip_btn.tooltip_text = "Expand Squads & Tactical Orders [G]"
	OchreHud.strip_button(hud._order_strip_btn, 13)
	hud._order_strip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._order_strip_btn.clip_text = true
	hud._order_strip_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	hud._order_strip_btn.pressed.connect(func():
		hud._order_strip_btn.release_focus()
		hud.toggle_order_strip()
	)
	ord_r.add_child(hud._order_strip_btn)

	hud._fire_btn = Button.new()
	hud._fire_btn.text = "Fire  F5"
	hud._fire_btn.toggle_mode = true
	OchreHud.strip_button(hud._fire_btn, 13)
	hud._fire_btn.pressed.connect(func():
		if GameState.combat_command_system != null:
			GameState.combat_command_system.toggle_fire_at_will()
		hud._fire_btn.release_focus()
	)
	ord_r.add_child(hud._fire_btn)

	hud._warhorn_btn = Button.new()
	hud._warhorn_btn.text = "Warhorn  H"
	hud._warhorn_btn.toggle_mode = true
	OchreHud.strip_button(hud._warhorn_btn, 13)
	hud._warhorn_btn.pressed.connect(func():
		if GameState.combat_command_system != null:
			GameState.combat_command_system.toggle_warhorn()
		hud._warhorn_btn.release_focus()
	)
	ord_r.add_child(hud._warhorn_btn)

	# Row C: Consolidated HUD rail — Build [B] and the unified Tribe Hub [Tab].
	var drawer_rail := HBoxContainer.new()
	drawer_rail.add_theme_constant_override("separation", 8)
	vb.add_child(drawer_rail)
	for item in drawer_links():
		var tab: String = str(item[2])
		var key_text: String = Preferences.keybind_text(str(item[1]))
		var button: Button = Look.button("%s  %s" % [item[0], key_text], func(): hud.toggle_drawer(tab),
			&"PrimaryButton" if tab == "BUILD" else &"RailLink")
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		OchreHud.style_drawer_link(button, tab, false)
		if tab == "BUILD":
			var d_tex: Texture2D = Look.icon_texture("drawer_build")
			if d_tex != null:
				button.icon = d_tex
				button.expand_icon = true
				button.add_theme_constant_override("icon_max_width", 14)
		drawer_rail.add_child(button)
		hud._drawer_links[tab] = button

	# Separate compact personal-party access; no footprint when empty.
	hud._party_strip_btn=Look.button("Party",func(): hud.toggle_drawer("PARTY"))
	hud._party_strip_btn.name="PersonalPartyStrip"
	OchreHud.strip_button(hud._party_strip_btn,13)
	hud._party_strip_btn.clip_text=true
	hud._party_strip_btn.hide()
	vb.add_child(hud._party_strip_btn)

	hud._squad_bar.visibility_changed.connect(func(): sync_lower_panels(hud))
	hud._squad_bar.resized.connect(func(): sync_lower_panels(hud))
	sync_order_strip(hud)


## An ability hint with its hairline tick under it, stacked tight so the hint row keeps its height.
static func _ticked(label: Label, tick: Control) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.add_child(label)
	stack.add_child(tick)
	return stack


## The Chieftain's vitals slab at the bottom centre: the ability hints over HP and stamina, plus the mount's
## gallop pool or the flight bar while riding. The limestone is a little see-through so the ground reads under it.
static func build_vitals_panel(hud: Control) -> void:
	hud._vitals_panel = PanelContainer.new()
	hud._vitals_panel.name = "VitalsSlab"
	hud._vitals_panel.add_theme_stylebox_override("panel", BuildSkin.texture_style(VITALS_PANEL, [12, 12, 12, 12], [14, 7, 14, 9]))
	hud._vitals_panel.self_modulate = Color(1, 1, 1, VITALS_OPACITY)
	hud._vitals_panel.custom_minimum_size.x = VITALS_WIDTH
	hud._vitals_panel.anchor_left = 0.5
	hud._vitals_panel.anchor_right = 0.5
	hud._vitals_panel.anchor_top = 1.0
	hud._vitals_panel.anchor_bottom = 1.0
	hud._vitals_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud._vitals_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud._vitals_panel.offset_bottom = -BOTTOM_MARGIN
	hud._vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud._vitals_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._vitals_panel.add_child(vb)

	# The ability hints: Blessing on the left, roll and jump with any wound in the middle, the throw on the right.
	var hints := HBoxContainer.new()
	hints.add_theme_constant_override("separation", 10)
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hints)
	hud._blessing_label = Look.label("[Q] Blessing Ready", &"QuietLabel", 13)
	OchreHud.inkify(hud._blessing_label, 14, Look.body_bold_font(), BuildSkin.HEADING_INK)
	hints.add_child(hud._blessing_label)
	var middle := HBoxContainer.new()
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override("separation", 6)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hints.add_child(middle)
	hud._leader_wound_readout = CombatMarks.add_wound_readout(middle)
	hud._mobility_label = Look.label("", &"QuietLabel", 12)
	OchreHud.inkify(hud._mobility_label, 13, Look.body_font(), OchreHud.UMBER)
	hud._roll_tick = AbilityTick.new()
	middle.add_child(_ticked(hud._mobility_label, hud._roll_tick))
	hud._javelin_label = Look.label("", &"QuietLabel", 12)
	OchreHud.inkify(hud._javelin_label, 14, Look.body_font(), OchreHud.UMBER)
	hud._javelin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud._bow_tick = AbilityTick.new()
	hud._bow_tick.ready_at_mark = true
	hints.add_child(_ticked(hud._javelin_label, hud._bow_tick))

	var hp_bar := VitalsBar.new(VITALS_HP_FILL, VITALS_HP_ICON, "HP", VITALS_BAR_HEIGHT)
	hp_bar.critical_ratio = 0.25
	hp_bar.trails = true
	hp_bar.max_value = 100.0
	hp_bar.value = 100.0
	vb.add_child(hp_bar)
	hud._leader_hp_bar = hp_bar
	hud._leader_hp_label = hp_bar.value_label
	hud._leader_hp_label.text = "100 / 100"

	var stamina_bar := VitalsBar.new(VITALS_STAMINA_FILL, VITALS_STAMINA_ICON, "STAMINA", VITALS_BAR_HEIGHT)
	stamina_bar.max_value = ChieftainCombat.MAX_STAMINA
	stamina_bar.value = ChieftainCombat.MAX_STAMINA
	vb.add_child(stamina_bar)
	hud._leader_stamina_bar = stamina_bar
	hud._leader_stamina_label = stamina_bar.value_label
	hud._leader_stamina_label.text = "%d / %d" % [ChieftainCombat.MAX_STAMINA, ChieftainCombat.MAX_STAMINA]

	# Riding adds a slim third bar: the mount's gallop pool, or the flying mount's stamina.
	hud._mount_stamina_row = HBoxContainer.new()
	hud._mount_stamina_row.add_theme_constant_override("separation", 8)
	hud._mount_stamina_row.hide()
	vb.add_child(hud._mount_stamina_row)
	hud._mount_stamina_bar = ProgressBar.new()
	hud._mount_stamina_bar.max_value = 1.0
	hud._mount_stamina_bar.step = 0.0
	hud._mount_stamina_bar.custom_minimum_size = Vector2(78, 8)
	hud._mount_stamina_bar.show_percentage = false
	hud._mount_stamina_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._mount_stamina_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The Chieftain's stamina took the sand colour, so the mount's keeps a colour of its own.
	OchreHud.style_meter(hud._mount_stamina_bar, Color("#5f9c88"), 10.0)
	hud._mount_stamina_row.add_child(hud._mount_stamina_bar)
	hud._mount_stamina_label = Look.label("100% Gallop", &"QuietLabel", 13)
	OchreHud.inkify(hud._mount_stamina_label, 14, OchreHud.tabular_bold())
	hud._mount_stamina_label.custom_minimum_size.x = 122
	hud._mount_stamina_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud._mount_stamina_row.add_child(hud._mount_stamina_label)

	hud._flight_row = HBoxContainer.new()
	hud._flight_row.add_theme_constant_override("separation", 8)
	hud._flight_row.hide()
	vb.add_child(hud._flight_row)
	hud._flight_bar = ProgressBar.new()
	hud._flight_bar.max_value = 1.0
	hud._flight_bar.step = 0.01
	hud._flight_bar.custom_minimum_size = Vector2(78, 8)
	hud._flight_bar.show_percentage = false
	hud._flight_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._flight_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	OchreHud.style_meter(hud._flight_bar, Color("#6f97bf"), 10.0)
	hud._flight_row.add_child(hud._flight_bar)
	hud._flight_label = Look.label("100% Flight", &"QuietLabel", 13)
	OchreHud.inkify(hud._flight_label, 14, OchreHud.tabular_bold())
	hud._flight_label.custom_minimum_size.x = 118
	hud._flight_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud._flight_row.add_child(hud._flight_label)


## The vitals slab follows the command slab's visibility (drawers, modals, Build and spectating hide both), and the
## Warband slab sits just above the command slab while the order strip is open.
static func sync_lower_panels(hud: Control) -> void:
	if not is_instance_valid(hud._squad_bar):
		return
	var shown: bool = hud._squad_bar.visible
	if is_instance_valid(hud._vitals_panel) and hud._vitals_panel.visible != shown:
		hud._vitals_panel.visible = shown
	if is_instance_valid(hud._warband_panel):
		var open: bool = shown and (hud._combat_layout_a or hud._order_strip_open)
		if hud._warband_panel.visible != open:
			hud._warband_panel.visible = open
		hud._weapon_card.visible = shown
		var edge: float = -BOTTOM_MARGIN - hud._squad_bar.size.y - 6.0
		if not is_equal_approx(hud._weapon_card.offset_bottom, edge):
			hud._weapon_card.offset_bottom = edge
			hud._weapon_card.offset_top = edge
		var bottom: float = edge - hud._weapon_card.size.y - 6.0
		if not is_equal_approx(hud._warband_panel.offset_bottom, bottom):
			hud._warband_panel.offset_bottom = bottom
			hud._warband_panel.offset_top = bottom


static func sync_order_strip(hud: Control) -> void:
	var expanded: bool = hud._combat_layout_a or hud._order_strip_open
	hud._order_strip_btn.visible = true
	if is_instance_valid(hud._squad_row):
		hud._squad_row.visible = expanded
	for button: Button in hud._order_btns.values():
		button.visible = expanded
	sync_lower_panels(hud)
	update_squad_status(hud)


static func build_drawer_panel(hud: Control) -> void:
	hud._drawer_panel = PanelContainer.new()
	hud._drawer_panel.hide()
	hud._drawer_panel_style = Look.panel(Color(0.082, 0.067, 0.055, 0.94), Look.GOLD, 16, 5)
	hud._drawer_panel.add_theme_stylebox_override("panel", hud._drawer_panel_style)
	# Every drawer's content draws on limestone: soot ink, red ochre primary, soot secondary (Job 36).
	hud._drawer_panel.theme = Look.create_ochre()
	hud._drawer_panel.anchor_left = 0.0
	hud._drawer_panel.anchor_right = 0.0
	hud._drawer_panel.anchor_top = 0.0
	hud._drawer_panel.anchor_bottom = 0.0
	hud._drawer_panel.offset_left = 236.0
	hud._drawer_panel.offset_top = 104.0
	hud._drawer_panel.offset_right = 1276.0
	hud._drawer_panel.offset_bottom = 660.0
	hud.add_child(hud._drawer_panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	hud._drawer_panel.add_child(stack)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	stack.add_child(header)
	# Build shows the tally mark and a subtitle under its title (build_skin.gd); other drawers keep the title alone.
	hud._drawer_mark = TextureRect.new()
	hud._drawer_mark.texture = BuildSkin.TALLY
	hud._drawer_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud._drawer_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hud._drawer_mark.custom_minimum_size = Vector2(50, 46)
	hud._drawer_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud._drawer_mark.hide()
	header.add_child(hud._drawer_mark)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", -4)
	header.add_child(title_box)
	hud._drawer_title = Look.label("", &"DisplayTitle", 30)
	hud._drawer_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_child(hud._drawer_title)
	hud._drawer_subtitle = Look.label(BuildSkin.SUBTITLE, &"", 18)
	hud._drawer_subtitle.uppercase = true
	BuildSkin.style_text(hud._drawer_subtitle, BuildSkin.display_font(false), 20, BuildSkin.HEADING_INK)
	hud._drawer_subtitle.hide()
	title_box.add_child(hud._drawer_subtitle)
	hud._drawer_close = Look.button("Close  Esc", hud.close_drawer)
	hud._drawer_close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(hud._drawer_close)
	hud._drawer_separator = HSeparator.new()
	stack.add_child(hud._drawer_separator)
	hud._drawer_rule = TextureRect.new()
	hud._drawer_rule.texture = BuildSkin.DIVIDER
	hud._drawer_rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud._drawer_rule.stretch_mode = TextureRect.STRETCH_SCALE
	hud._drawer_rule.custom_minimum_size.y = 5
	hud._drawer_rule.modulate = Color(1, 1, 1, 0.42)
	hud._drawer_rule.hide()
	stack.add_child(hud._drawer_rule)
	# Unified Tribe Hub top-level navigation bar (Colony, Perks, Diplomacy, Warband; Faith only when enabled).
	hud._tribe_nav_bar = HBoxContainer.new()
	hud._tribe_nav_bar.name = "TribeNavBar"
	hud._tribe_nav_bar.add_theme_constant_override("separation", 6)
	hud._tribe_nav_bar.hide()
	stack.add_child(hud._tribe_nav_bar)
	hud._tribe_nav_links.clear()
	for entry in tribe_nav_tabs():
		var nav_label: String = str(entry[0])
		var nav_tab: String = str(entry[1])
		var nav_btn := Button.new()
		nav_btn.text = nav_label
		nav_btn.toggle_mode = true
		nav_btn.theme_type_variation = &"TabLink"
		nav_btn.set_meta("qa_tag", "tribe-nav:" + nav_tab)
		nav_btn.pressed.connect(func():
			nav_btn.release_focus()
			hud.open_tribe_tab(nav_tab)
		)
		hud._tribe_nav_bar.add_child(nav_btn)
		hud._tribe_nav_links[nav_tab] = nav_btn
	hud._drawer_scroll = ScrollContainer.new()
	hud._drawer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hud._drawer_scroll.follow_focus = true
	hud._drawer_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(hud._drawer_scroll)
	hud._drawer_content = VBoxContainer.new()
	hud._drawer_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud._drawer_content.add_theme_constant_override("separation", 12)
	hud._drawer_scroll.add_child(hud._drawer_content)


static func build_raid_panel(hud: Control) -> void:
	# The Ochre & Bone urgent strip: flame, red ochre call and the alert in soot ink.
	hud._raid_panel = PanelContainer.new()
	hud._raid_panel.name = "UrgentStrip"
	hud._raid_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud._raid_panel.offset_left = -265
	hud._raid_panel.offset_right = 265
	hud._raid_panel.offset_top = 180
	hud._raid_panel.add_theme_stylebox_override("panel", OchreHud.urgent_strip_style())
	hud._raid_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._raid_panel.hide()
	hud.add_child(hud._raid_panel)
	var alert := HBoxContainer.new()
	alert.add_theme_constant_override("separation", 9)
	alert.alignment = BoxContainer.ALIGNMENT_CENTER
	alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud._raid_panel.add_child(alert)
	var flame := TextureRect.new()
	flame.texture = OchreHud.URGENT_FLAME
	flame.custom_minimum_size = Vector2(20, 26)
	flame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	flame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alert.add_child(flame)
	var title: Label = OchreHud.ink_label("RAID INCOMING:", 19, BuildSkin.display_font(true), Color("#E05347"))
	alert.add_child(title)
	hud._raid_banner = OchreHud.ink_label("", 18, Look.body_font())
	hud._raid_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud._raid_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alert.add_child(hud._raid_banner)


static func build_fp_reticle(hud: Control) -> void:
	var reticle := Control.new()
	reticle.name = "FirstPersonReticle"
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.custom_minimum_size = Vector2(24, 24)
	reticle.offset_left = -12.0
	reticle.offset_top = -12.0
	reticle.offset_right = 12.0
	reticle.offset_bottom = 12.0
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.visible = false
	hud.add_child(reticle)

	var dot := ColorRect.new()
	dot.position = Vector2(11, 11)
	dot.size = Vector2(2, 2)
	dot.color = Look.GOLD
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.add_child(dot)

	for r: Array in [[Vector2(11, 3), Vector2(2, 5)], [Vector2(11, 16), Vector2(2, 5)], [Vector2(3, 11), Vector2(5, 2)], [Vector2(16, 11), Vector2(5, 2)]]:
		var tick := ColorRect.new()
		tick.position = r[0]
		tick.size = r[1]
		tick.color = Color(0.95, 0.90, 0.72, 0.85)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reticle.add_child(tick)

	hud._fp_reticle = reticle


static func build_melee_aim_reticle(hud: Control) -> void:
	var marker := Control.new()
	marker.name = "MeleeAimReticle"
	marker.custom_minimum_size = Vector2(22, 22)
	marker.size = Vector2(22, 22)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.visible = false
	hud.add_child(marker)

	# Outer gold brackets with dark backing + center dot (off by default; toggled via Preferences "combat_aim_reticle").
	for seg: Array in [
		[Vector2(8, 0), Vector2(6, 4)],
		[Vector2(8, 18), Vector2(6, 4)],
		[Vector2(0, 8), Vector2(4, 6)],
		[Vector2(18, 8), Vector2(4, 6)],
	]:
		var bg := ColorRect.new()
		bg.position = seg[0]
		bg.size = seg[1]
		bg.color = Color(0.10, 0.07, 0.04, 0.78)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_child(bg)
		var bar := ColorRect.new()
		bar.position = (seg[0] as Vector2) + Vector2(1, 1)
		bar.size = (seg[1] as Vector2) - Vector2(2, 2)
		bar.color = Color(0.98, 0.84, 0.36, 0.96)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_child(bar)

	var dot_bg := ColorRect.new()
	dot_bg.position = Vector2(8, 8)
	dot_bg.size = Vector2(6, 6)
	dot_bg.color = Color(0.10, 0.07, 0.04, 0.82)
	dot_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(dot_bg)
	var dot := ColorRect.new()
	dot.name = "Dot"
	dot.position = Vector2(9, 9)
	dot.size = Vector2(4, 4)
	dot.color = Look.GOLD
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(dot)

	hud._melee_aim_reticle = marker


static func sync_melee_aim_reticle(hud: Control) -> void:
	if hud._melee_aim_reticle == null:
		return
	if Preferences.get_value("combat_aim_reticle") != true or hud.blocks_world_input():
		hud._melee_aim_reticle.visible = false
		return
	var pc: Node = GameState.player_controller
	if not is_instance_valid(pc) or not is_instance_valid(pc.camera) or pc.is_airborne():
		hud._melee_aim_reticle.visible = false
		return
	var combat: RefCounted = pc._chieftain_combat
	if combat == null or combat.solid == null or not combat.solid.any_active():
		hud._melee_aim_reticle.visible = false
		return
	var aim_world: Vector3 = combat.solid.aim_world_point()
	if pc.camera.is_position_behind(aim_world):
		hud._melee_aim_reticle.visible = false
		return
	var screen_pt: Vector2 = pc.camera.unproject_position(aim_world)
	var rect := hud.get_viewport_rect()
	hud._melee_aim_reticle.position = Vector2(
		clampf(screen_pt.x - 11.0, 4.0, rect.size.x - 26.0),
		clampf(screen_pt.y - 11.0, 4.0, rect.size.y - 26.0)
	)
	hud._melee_aim_reticle.modulate = Color(1.0, 0.95, 0.72, 1.0) if combat.solid.thrust_held else Color.WHITE
	hud._melee_aim_reticle.visible = true


static func sync_pov_state(hud: Control, can_toggle: bool) -> void:
	var pc: Node = GameState.player_controller
	var fp: bool = is_instance_valid(pc) and pc.is_first_person
	var looking: bool = is_instance_valid(pc) and pc.is_mouse_look_active()
	if hud._pov_btn != null:
		var pov: String = Preferences.keybind_text("pov_toggle")
		var look: String = Preferences.keybind_text("combat_look")
		hud._pov_btn.text = ("POV: 1st  %s" if fp else "POV: 3rd  %s") % pov
		hud._pov_btn.tooltip_text = "[%s] Switch camera. [%s] %s. Scroll to zoom." % [
			pov, look, "Release cursor" if looking else "Enable mouse look"]
		hud._pov_btn.set_pressed_no_signal(fp)
		hud._pov_btn.disabled = not can_toggle
	if hud._fp_reticle != null:
		hud._fp_reticle.visible = looking and can_toggle and hud._top_bar.visible and not pc.is_airborne()


static func update_top_bar(hud: Control) -> void:
	if not GameState.factions.has(0):
		return
	var f0: Dictionary = GameState.factions[0]
	var res: Dictionary = f0["resources"]
	var stock: Dictionary = f0["stockpile"]

	update_clock(hud)
	var units: Array = GameState.get_faction_units(0, true)
	var lvl: int = PerkSystem.get_level(f0)
	var xp: float = PerkSystem.get_xp(f0)
	var req_xp: float = PerkSystem.xp_for_next_level(lvl)
	var sp: int = PerkSystem.get_skill_points(f0)
	var xp_str := "MAX" if lvl >= PerkSystem.MAX_LEVEL else "%d/%d XP" % [int(xp), int(req_xp)]
	var full_summary := "Lv.%d (%s)  ·  Pop %d/%d  ·  Morale %d%%  ·  Captives %d" % [
		lvl, xp_str, units.size(), GameState.get_housing_capacity(0), int(GameState.get_average_morale(0)), int(f0.get("captured_cavemen", 0)),
	]
	hud._pop_label.text = "Pop %d/%d  ·  Lv.%d" % [units.size(), GameState.get_housing_capacity(0), lvl]
	hud._pop_label.tooltip_text = full_summary
	if is_instance_valid(hud._popover_summary_label):
		hud._popover_summary_label.text = full_summary
	if hud._tribe_nav_links.has("PERKS"):
		(hud._tribe_nav_links["PERKS"] as Button).text = ("Perks (+%d)" % sp) if sp > 0 else "Perks"
	for key in hud._resource_values:
		var val_text := str(int(res.get(key, 0.0)))
		(hud._resource_values[key] as Label).text = val_text
		if hud._popover_resource_values.has(key):
			(hud._popover_resource_values[key] as Label).text = val_text
		if key=="food" and preload("res://scripts/core/food_forecast_review.gd").enabled():
			var food_hint:String=preload("res://scripts/core/food_forecast_review.gd").summary(GameState,0)
			(hud._resource_values[key] as Label).tooltip_text=food_hint
			if hud._popover_resource_values.has(key):(hud._popover_resource_values[key] as Label).tooltip_text=food_hint

	hud._stock_label.text = "Tier %d | Spears:%d Knives:%d Bows:%d Clubs:%d Javs:%d Armor:%d" % [
		int(f0.get("tech_tier", 1)), int(stock.get("spears", 0)), int(stock.get("knives", 0)), int(stock.get("bows", 0)), int(stock.get("clubs", 0)), int(stock.get("javelins", 0)), int(stock.get("armor", 0))
	]
	update_objective_banner(hud, f0)


static func update_clock(hud: Control) -> void:
	var hour := int(GameState.time_of_day)
	var minute := int((GameState.time_of_day - float(hour)) * 60.0)
	var phase := "Daylight"
	if GameState.current_phase == GameData.SchedulePhase.DUSK_HEARTH:
		phase = "Dusk"
	elif GameState.current_phase == GameData.SchedulePhase.NIGHT_SLEEP:
		phase = "Night"
	hud._clock_label.text = "Day %d" % GameState.day_count
	hud._clock_label.tooltip_text = "%02d:%02d · %s" % [hour, minute, phase]
	if is_instance_valid(hud._bone_clock):
		hud._bone_clock.set_time(GameState.time_of_day, phase)
	if is_instance_valid(hud._status_pills_bar):
		hud._status_pills_bar.visible = not hud.full_panel_open() and hud._top_bar.visible and (not is_instance_valid(hud._stockpile_popover) or not hud._stockpile_popover.visible)
	if is_instance_valid(hud._weather_pill_btn):
		if GameState.is_festival_day():
			hud._weather_pill_btn.icon = null
			hud._weather_pill_btn.text = "%s · %s" % [GameState.festival_day_label(), GameState.festival_name()]
		else:
			hud._weather_pill_btn.icon = WEATHER_ICONS[int(GameState.weather_system.weather_type)]
			hud._weather_pill_btn.text = "%s · %s" % [GameState.get_season_name(), GameState.get_weather_name()]
	if is_instance_valid(hud._exhaustion_pill) and is_instance_valid(hud._exhaustion_pill_lbl):
		var ikey: String = Preferences.keybind_text("interact")
		if GameState.is_custom_battle():
			# A battle has no huts and refuses sleep (Job 36).
			hud._exhaustion_pill.visible = false
		elif GameState.is_exhausted:
			hud._exhaustion_pill.visible = true
			hud._exhaustion_pill_lbl.text = "EXHAUSTED · Sleep at Hut [%s]" % ikey
			hud._exhaustion_pill_lbl.add_theme_color_override("font_color", Look.DANGER)
		elif GameState.time_of_day >= 20.0 or GameState.time_of_day < 5.0:
			hud._exhaustion_pill.visible = true
			hud._exhaustion_pill_lbl.text = "Night · Rest at Hut [%s]" % ikey
			hud._exhaustion_pill_lbl.add_theme_color_override("font_color", OchreHud.NIGHT_INK)
		else:
			hud._exhaustion_pill.visible = false
	if is_instance_valid(hud._stealth_pill):
		var leader: Node = GameState.get_faction_leader(0)
		hud._stealth_pill.visible = is_instance_valid(leader) and leader.get("is_crouching") == true


static func sync_festival_button(hud: Control) -> void:
	var button: Button = hud._festival_ceremony_btn
	if not is_instance_valid(button):
		return
	button.visible = GameState.is_festival_day() and GameState.festival_state["ceremony_completed"] != true
	if button.visible:
		var reason: String = GameState.festival_ceremony_reason()
		button.disabled = not reason.is_empty()
		button.tooltip_text = reason if not reason.is_empty() else "Begin the rite at the hearth. You can skip during the ceremony."


static func update_objective_banner(hud: Control, f0: Dictionary) -> void:
	if hud._grace_label != null:
		if GameState.is_raid_grace_active():
			var rem: int = ceili(GameState.bandit_grace_remaining)
			var mins: int = rem / 60
			var secs: int = rem % 60
			hud._grace_label.text = ("Peace Buffer: %d:%02d · waiting" if GameState.is_world_held() else "Peace Buffer: %d:%02d") % [mins, secs]
			hud._grace_label.add_theme_color_override("font_color", OchreHud.UMBER if rem > 30 else Look.DANGER)
		else:
			hud._grace_label.text = "Raiders Active"
			hud._grace_label.add_theme_color_override("font_color", Look.DANGER)

	if hud._objective_label == null:
		return
	var opening = GameState.opening_cavern()
	if opening != null and opening.is_pending():
		# The Waking Hollow owns the opening objective until the tribe founds its home.
		var next_step := ""
		for row: Dictionary in opening.objective_rows():
			if row.get("done") != true and row.get("bypassed") != true:
				next_step = str(row.get("text", ""))
				break
		hud._objective_label.text = "Objective: %s." % next_step if not next_step.is_empty() else "Objective: The Waking Hollow."
		return
	var camp = GameState.shrines.camp
	if camp.pending():
		if GameState.shrines.active.get("id") == camp.ID:
			hud._objective_label.text = "Defeat the possessed chieftain to liberate the camp."
		elif camp.stage == "scouted":
			hud._objective_label.text = "Regroup and return to the tainted camp." if camp.contact == "hostile" else "Prepare before entering the tainted camp."
			if camp.contact == "deferred":
				hud._objective_label.text = "Back away from the camp. Return when ready."
		elif camp.wayfinding_review():
			if camp.track_selected:
				hud._objective_label.text = "Follow the marked route to the tainted camp."
			elif hud._world_map.waypoint is Vector3:
				hud._objective_label.text = "Waypoint selected. Clear it to resume your home guide."
			else:
				hud._objective_label.text = "Prepare your settlement. Track camp on the map [%s] when ready." % Preferences.keybind_text("world_map")
		else:
			hud._objective_label.text = "Find the tainted camp. Open the map [%s] and select Track camp." % Preferences.keybind_text("world_map")
		return
	# While the early guide owns the task, the top banner must not prescribe a different building.
	if camp.wayfinding_review() and not GameState.tutorial_completed and not GameState.tutorial_skipped:
		var step: int = clampi(GameState.tutorial_step, 1, 5)
		var goals := ["Gather supplies", "Found your home", "Equip and shelter your tribe", "Recruit your first settler", "Roles and commands"]
		hud._objective_label.text = "Awakening guide: %s (%d/5)" % [goals[step - 1], step]
		return
	var route = GameState.shrines.regions
	if not route.current().is_empty():
		hud._objective_label.text = "%s · %d left · Map [%s]" % [route.names[route.current()], route.remaining(GameState).size(), Preferences.keybind_text("world_map")]
		return
	var build_key: String = Preferences.keybind_text("build_drawer")
	var tribe_key: String = Preferences.keybind_text("command_drawer")
	var wild_left: int = GameState.get_faction_units(-1, true).size()
	if f0.get("is_founded") != true:
		if wild_left > 0:
			hud._objective_label.text = "Objective: Recruit wanderers (%d left, [%s]) & press [%s] Build to light Campfire." % [wild_left, Preferences.keybind_text("interact"), build_key]
		else:
			hud._objective_label.text = "Objective: Press [%s] Build to place your Tribal Campfire." % build_key
	elif not GameState.has_building(0, "SACRED_TOTEM", true) or not GameState.has_building(0, "CRAFTING_PIT", true):
		hud._objective_label.text = "Objective: Press [%s] Build for Sacred Totem & Crafting Pit, and assign workers in [%s] Tribe." % [build_key, tribe_key]
	elif Data.FAITH_ENABLED and int(f0.get("patron_god", GameData.PatronGod.NONE)) == GameData.PatronGod.NONE:
		hud._objective_label.text = "Objective: Open [%s] Tribe → Faith to choose your Patron God & Tenets." % tribe_key
	else:
		var united := 0
		for fid in range(1, 5):
			if GameState.factions.has(fid):
				if GameState.factions[fid].get("is_defeated") == true or GameState.is_treaty_ally(0, fid):
					united += 1
		hud._objective_label.text = "Objective: Unite the Valley (%d/4 Rival Tribes Allied or Conquered) — [%s] Tribe → Diplomacy." % [united, tribe_key]


static func clear_hud_highlight(hud: Control) -> void:
	hud._highlighted_hud_tab = ""
	for key in hud._drawer_links.keys():
		var button: Button = hud._drawer_links[key] as Button
		if button != null:
			OchreHud.style_drawer_link(button, str(key), false)


static func sync_tutorial_highlights(hud: Control) -> void:
	var target: Dictionary = AwakeningGuide.get_objective_target(GameState)
	var next_tab: String = str(target.get("highlight_hud", "")) if target.get("active") == true else ""
	if next_tab == hud._highlighted_hud_tab:
		return
	hud._highlighted_hud_tab = next_tab
	if hud._highlighted_hud_tab.is_empty():
		clear_hud_highlight(hud)
		return
	for key in hud._drawer_links.keys():
		var button: Button = hud._drawer_links[key] as Button
		if button == null:
			continue
		var link_key := str(key)
		var lit: bool = link_key == hud._highlighted_hud_tab or (link_key == "TRIBE" and hud.is_tribe_tab(hud._highlighted_hud_tab))
		OchreHud.style_drawer_link(button, link_key, lit)


static func update_tutorial_and_banners(hud: Control) -> void:
	sync_build_banner(hud)
	sync_tutorial_highlights(hud)
	if hud.full_panel_open():
		return
	if hud._tutorial_panel == null or not GameState.factions.has(0):
		return
	var cavern: Node = GameState.opening_cavern()
	if is_instance_valid(hud._tutorial_clips):
		hud._tutorial_clips.visible = is_instance_valid(cavern) and cavern.contextual_lessons_enabled() and cavern.active and not cavern.boss_engaged() and not GameState.tutorial_skipped
	if cavern != null and cavern.is_pending() and not GameState.tutorial_skipped:
		# The opening objective card: five steps that tick off as the player completes them.
		hud._tutorial_panel.visible = true
		hud._tutorial_panel.offset_bottom = hud._tutorial_panel.offset_top + 200.0
		hud._tutorial_title.text = "The Waking Hollow"
		hud._tutorial_skip.text = "Hide" if cavern.left_cave else "Skip"
		hud._tutorial_skip.tooltip_text = "Hide the guide and keep your choices" if cavern.left_cave else "Skip the Waking Hollow: move outside with its rewards (asks first)"
		hud._tutorial_body.text = cavern.current_hint()
		var lines: PackedStringArray = []
		for row: Dictionary in cavern.objective_rows():
			var marker := CHECK_PASSED if row.get("bypassed") == true else check_mark(row["done"] == true)
			lines.append("%s %s" % [marker, str(row["text"])])
		hud._tutorial_progress.text = "\n".join(lines)
		# The command tutorial's card carries a longer lesson.
		if not str(cavern.command_hint()).is_empty():
			hud._tutorial_panel.offset_bottom += 40.0
		var action: String = str(cavern.context_action()) if cavern.has_method("context_action") else ""
		hud._tutorial_action.visible = not action.is_empty()
		if not action.is_empty():
			hud._tutorial_action.text = "%s  [%s]" % [action, Preferences.keybind_text("interact")]
			hud._tutorial_panel.offset_bottom += 38.0
		return
	hud._tutorial_action.visible = false
	hud._tutorial_panel.offset_bottom = hud._tutorial_panel.offset_top + 130.0
	hud._tutorial_skip.text = "Skip"
	hud._tutorial_skip.tooltip_text = "Hide guide (your early Peace Buffer before bandit attacks remains active)"
	if GameState.tutorial_completed or GameState.tutorial_skipped:
		hud._tutorial_panel.visible = false
		return

	hud._tutorial_panel.visible = true
	var cur: int = GameState.tutorial_step
	var target: Dictionary = AwakeningGuide.get_objective_target(GameState)
	var live_hint: String = str(target.get("hint", ""))
	hud._tutorial_title.text = "Awakening Guide (Step %d/5)" % cur
	if hud._world_map.opening_waypoint_overrides_guide():
		hud._tutorial_title.text = "Home guide (route paused)"
		live_hint = "Clear the selected waypoint to resume home guidance."
	if cur == 1:
		var gathered: int = mini(int(GameState.tutorial_harvest_count), AwakeningGuide.HARVEST_GOAL)
		var interact_key: String = Preferences.keybind_text("interact")
		hud._tutorial_body.text = live_hint if not live_hint.is_empty() else "Pick up loose sticks, stones or berries with [%s], or swing [RMB] at the blazed tree or chalk-marked rock." % interact_key
		hud._tutorial_progress.text = "%s Gather by hand ([%s]) or swing ([RMB]) (%d/%d)" % [
			check_mark(gathered >= AwakeningGuide.HARVEST_GOAL), interact_key, gathered, AwakeningGuide.HARVEST_GOAL]
	elif cur == 2:
		var founded: bool = GameState.factions[0].get("is_founded") == true
		hud._tutorial_body.text = live_hint if not live_hint.is_empty() else "Open [B] Build, select Tribal Campfire, then [LMB] click clear ground to light it."
		hud._tutorial_progress.text = "%s Open [B] Build & light Tribal Campfire" % check_mark(founded)
	elif cur == 3:
		var hut_name: String = GameData.BUILDINGS["SLEEPING_HUT"]["name"]
		var has_hut: bool = not GameState.get_faction_buildings(0, "SLEEPING_HUT", true).is_empty()
		var has_shack: bool = not GameState.get_faction_buildings(0, "SHAMAN_SHACK", true).is_empty()
		var lvl: int = PerkSystem.get_level(GameState.factions[0])
		hud._tutorial_body.text = live_hint if not live_hint.is_empty() else "Build a %s and Healing Shack ([B]) and reach Tribal Level 2." % hut_name
		hud._tutorial_progress.text = "%s First weapon  %s %s  %s Healing Shack\n%s Tribal Level %d/2" % [
			check_mark(AwakeningGuide.has_opening_weapon(GameState)),
			check_mark(has_hut), hut_name,
			check_mark(has_shack),
			check_mark(lvl >= AwakeningGuide.FERAL_UNLOCK_LEVEL),
			mini(lvl, 2),
		]
	elif cur == 4:
		var goal: int = AwakeningGuide.recruit_goal(GameState)
		var rec: int = mini(AwakeningGuide.recruit_count(GameState), goal)
		var goal_text: String = AwakeningGuide.follower_goal_text(GameState)
		hud._tutorial_body.text = live_hint if not live_hint.is_empty() else "Discover a roaming feral: offer Food ([%s]) or subdue & heal them as a captive." % Preferences.keybind_text("interact")
		hud._tutorial_progress.text = "%s %s (%d/%d)" % [check_mark(rec >= goal),
			goal_text if not goal_text.is_empty() else "Win over your first feral tribesman", rec, goal]
	else:
		hud._tutorial_body.text = live_hint
		hud._tutorial_progress.text = "%s Role ([%s])  %s Melee ([RMB])\n%s Throw (%s)  %s Order (%s)" % [
			check_mark(GameState.tutorial_assigned_role),
			Preferences.keybind_text("command_drawer"),
			check_mark(GameState.tutorial_cleaved),
			check_mark(GameState.tutorial_thrown),
			"RMB" if hud._combat_layout_a else Preferences.keybind_text("javelin"),
			check_mark(GameState.tutorial_ordered),
			"[F1]" if hud._combat_layout_a else "[G]",
		]

	# Keep the current objective/progress; explain the actual Interact conflict in the early guide.
	if GameState.shrines.camp.wayfinding_review() and not hud._world_map.opening_waypoint_overrides_guide() and is_instance_valid(GameState.player_controller):
		var pc: Node = GameState.player_controller
		var conflict := Interaction.early_gather_conflict(pc, Interaction.get_active_interact_target(pc))
		if not conflict.is_empty():
			hud._tutorial_body.text = conflict


static func sync_leader_action_hint(hud: Control) -> void:
	var pc: Node = GameState.player_controller
	if not is_instance_valid(pc):
		return
	var throw_key := Preferences.keybind_text("javelin")
	if hud._combat_layout_a and not pc._solid_melee_ready():
		throw_key += " / RMB"
	var throw_cd: float = pc._javelin_cd
	var javelin: bool = pc.can_throw_javelin()
	var action := "Javelin Ready" if javelin else "Throw Rock"
	if throw_cd > 0.0:
		var using_sling: bool = is_instance_valid(pc.leader_unit) and pc.leader_unit.projectile_type == "SLING_STONE" and not pc.is_mounted()
		action = "%s %.0fs" % ["Javelin" if javelin else ("Sling" if using_sling else "Rock"), ceilf(throw_cd)]
	hud._javelin_label.text = "[%s] %s" % [throw_key, action]
	var mount_name: String = pc.get_mount_name()
	if mount_name.is_empty() and is_instance_valid(pc.leader_unit) and throw_cd <= 0.0:
		var held := Preferences.keybind_text("held_shot")
		if javelin:
			hud._javelin_label.text = "[%s] Quick  [MMB/%s] Throw" % [throw_key, held]
		elif pc.leader_unit.projectile_type == "SLING_STONE":
			hud._javelin_label.text = "[LMB/%s] Circle & release" % held
		elif pc.leader_unit.get_equipped_weapon_id() == "HUNTING_BOW":
			hud._javelin_label.text = "[LMB/%s] Draw bow" % held
	if is_instance_valid(pc.leader_unit) and pc.leader_unit.empty_bundle():
		hud._javelin_label.text = "Recover a spear"
	elif GameState.ammo.stones == 0 and not javelin and is_instance_valid(pc.leader_unit) and pc.leader_unit.projectile_type != "ARROW":
		hud._javelin_label.text = "Gather loose stones"
	hud._mobility_label.visible = mount_name.is_empty() and is_instance_valid(pc.leader_unit) and not pc.leader_unit.is_out_of_commission()
	if hud._mobility_label.visible:
		var roll_cd: float = pc._dash_cd
		var roll := "Roll %.1fs" % roll_cd if roll_cd > 0.0 else "Roll"
		hud._mobility_label.text = "[%s] %s · [%s] Jump" % [Preferences.keybind_text("roll"), roll, Preferences.keybind_text("jump")]
	sync_ability_ticks(hud)
	if GameState.arena_bout.has("verdict"):
		hud._blessing_label.text = ""
		hud._mobility_label.visible = false
		hud._javelin_label.text = ""
		return
	if not mount_name.is_empty():
		var flight: Dictionary = pc.get_flight_status()
		if not flight.is_empty():
			_sync_flight_hint(hud, flight, mount_name)
			return
		hud._blessing_label.text = "%s  ·  [%s] Gallop  ·  [%s] Dismount" % [
			mount_name, Preferences.keybind_text("sprint_gallop"), Preferences.keybind_text("interact")]
		var refusal: String = pc.get_mount_refusal()
		if not refusal.is_empty():
			hud._javelin_label.text = refusal
		return
	if is_instance_valid(pc.leader_unit) and pc.leader_unit.is_out_of_commission():
		hud._blessing_label.text = "[Out of Commission · %ds]" % ceili(pc.leader_unit.arena_recovery_remaining)
		hud._javelin_label.text = "Recovering"
		return
	if hud._festival_ceremony_btn.visible and not hud._festival_ceremony_btn.disabled and GameState.can_interact_with_festival(pc.leader_unit):
		hud._blessing_label.text = "[%s] Begin Ceremony" % OS.get_keycode_string(Preferences.get_keybind("interact"))
		return
	var cooldown: float = pc._blessing_cd
	if pc.physical_melee_enabled and is_instance_valid(pc.leader_unit):
		var drive: RefCounted = pc._physical_chief
		var hint := "[%s] Kick" % Preferences.keybind_text("guard")
		if pc.leader_unit.knocked_down:
			hint = "Getting up"
		elif drive.clinching():
			hint = "Clinch  ·  " + hint
		elif drive.holding(0) or drive.holding(1):
			hint = "Holding  ·  " + hint
		elif pc.has_solid_melee_weapon_out() and not pc.is_mouse_look_active():
			hint = "[%s] Mouse look  ·  " % Preferences.keybind_text("combat_look") + hint
		elif pc.leader_unit.get_equipped_weapon_id() == "UNARMED":
			hint = "[%s/%s] Grab  ·  " % [Preferences.keybind_text("blessing"), Preferences.keybind_text("interact")] + hint
		if pc.target_lock.engaged():
			hint = "[%s] Unlock · Wheel switches" % Preferences.keybind_text("target_lock")
		elif GameState.is_arena_bout_active() and pc.leader_unit.get_equipped_weapon_id() == "UNARMED":
			hint = "[MMB/%s] Lock · " % Preferences.keybind_text("target_lock") + "[%s] Kick" % Preferences.keybind_text("guard")
		if Data.FAITH_ENABLED:
			hint += "  ·  [%s] Blessing" % Preferences.keybind_text("physical_blessing")
		hud._blessing_label.text = hint
		return
	var key := Preferences.keybind_text("blessing")
	hud._blessing_label.text = "[%s] Blessing Ready" % key if cooldown <= 0.0 else "[%s] Blessing (%.0fs)" % [key, cooldown]


## Every frame: the roll tick refills over the cooldown, and while the Hunting Bow is drawn its pull replaces the
## throw hint, with a mark at the shortest draw that looses an arrow. The text hints above refresh more slowly.
static func sync_ability_ticks(hud: Control) -> void:
	var pc: Node = GameState.player_controller
	if not is_instance_valid(pc) or hud._roll_tick == null:
		return
	var leader: Node = pc.leader_unit
	var on_foot: bool = is_instance_valid(leader) and pc.get_mount_name().is_empty()
	hud._roll_tick.show_cooldown(float(pc._dash_cd) if on_foot and hud._mobility_label.visible else 0.0)
	if on_foot and pc.held_shot.active():
		var shot: RefCounted = pc.held_shot
		hud._javelin_label.text = ("Release now" if shot.ready() else ("Circle to wind" if shot.sling else "Pull back, drive forward"))
		hud._bow_tick.set_share(shot.charge, 0.2)
		return
	var drawing: bool = on_foot and pc.get("_bow_drawing") == true
	if not drawing:
		if hud._bow_tick.share >= 0.0:
			hud._bow_tick.set_share(-1.0)
			sync_leader_action_hint(hud)
		return
	var pull := clampf(float(leader.get("bow_draw_ratio")), 0.0, 1.0)
	var loose := pull * BowPose.FULL_DRAW_SECONDS >= BowPose.MINIMUM_DRAW_SECONDS - 0.0001
	hud._javelin_label.text = ("Full draw · release " if pull >= 1.0 else "Drawing · release ") + pc._bow_release_label if loose else "Drawing…"
	hud._bow_tick.set_share(pull, BowPose.MINIMUM_DRAW_SECONDS / BowPose.FULL_DRAW_SECONDS)


static func _sync_flight_hint(hud: Control, flight: Dictionary, mount_name: String) -> void:
	var refusal: String = flight["refusal"]
	if flight["airborne"] != true:
		hud._blessing_label.text = "%s  ·  [%s] Dismount" % [mount_name, Preferences.keybind_text("interact")]
		hud._javelin_label.text = refusal if not refusal.is_empty() else "[Space] Take off"
		return
	hud._blessing_label.text = "%s  ·  [Space] Climb  [Shift] Descend" % mount_name
	if not str(flight["cause"]).is_empty():
		hud._javelin_label.text = "Forced landing"
	elif flight["landing"] == true:
		hud._javelin_label.text = "Landing  ·  [Space] Climb away"
	else:
		hud._javelin_label.text = refusal if not refusal.is_empty() else "[%s] Land" % Preferences.keybind_text("interact")


static func sync_weapon_card(hud: Control, leader: Node) -> void:
	var selected: String = leader.selected_weapon_id()
	var weapon: Dictionary = GameData.WEAPON_DEFS.get(selected, {})
	var count := -1
	if selected in GameData.JAVELIN_THROW_WEAPONS:
		count = GameState.ammo.spears
	elif weapon.get("projectile_type") == "SLING_STONE":
		count = GameState.ammo.stones
	if hud._card_weapon == selected and hud._card_count == count:
		return
	hud._card_weapon = selected
	hud._card_count = count
	hud._leader_weapon_label.text = str(weapon.get("name", "Unarmed"))
	hud._leader_weapon_label.tooltip_text = ("Hold LMB to draw. Release LMB to shoot. Right-click to cancel."
		if selected == "HUNTING_BOW" else hud._leader_weapon_label.text)
	hud._ammo_label.text = "×%d" % count if count >= 0 else ""
	hud._ammo_label.visible = count >= 0
	hud._ammo_label.add_theme_color_override("font_color", Color("#ff967a") if count == 0 else OchreHud.NIGHT_INK)
	hud._weapon_card.reset_size()


static func update_squad_bar(hud: Control) -> void:
	var leader: Node = GameState.get_faction_leader(0)
	if leader != null:
		if hud._leader_name_label.text != leader.unit_name:
			hud._leader_name_label.text = leader.unit_name
			var name_font: Font = hud._leader_name_label.get_theme_font("font")
			var name_size: int = hud._leader_name_label.get_theme_font_size("font_size")
			var name_w: float = name_font.get_string_size(leader.unit_name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
			hud._leader_name_label.custom_minimum_size.x = minf(ceilf(name_w) + 2.0, NAME_MAX_WIDTH)
		hud._leader_name_label.tooltip_text = leader.unit_name
		sync_weapon_card(hud, leader)
		hud._leader_hp_label.text = "%d / %d" % [ceili(leader.hp), ceili(leader.max_hp)]
		hud._leader_hp_bar.max_value = leader.max_hp
		hud._leader_hp_bar.value = leader.hp
		CombatMarks.update_wound_readout(hud._leader_wound_readout, leader)
	var controller: Node = GameState.player_controller
	if is_instance_valid(controller):
		var stamina: float = controller.get_stamina()
		hud._leader_stamina_bar.value = stamina
		hud._leader_stamina_label.text = "%d / %d" % [ceili(stamina), ceili(hud._leader_stamina_bar.max_value)]
		var flight: Dictionary = controller.get_flight_status()
		hud._flight_row.visible = not flight.is_empty()
		if not flight.is_empty():
			var share := float(flight["stamina"])
			hud._flight_bar.value = share
			hud._flight_label.text = "%s%d%% Flight" % ["▲ " if share < Farming.FLIGHT_LOW_STAMINA else "", ceili(share * 100.0)]
			if flight["airborne"] == true:
				hud._flight_label.text += "  ·  %d m" % roundi(float(flight["height"]))

	sync_mount_stamina(hud)
	sync_leader_action_hint(hud)
	update_squad_status(hud)
	sync_personal_party_strip(hud)


static func sync_mount_stamina(hud: Control) -> void:
	var controller: Node = GameState.player_controller
	var share: float = controller.get_mount_stamina() if is_instance_valid(controller) else -1.0
	hud._mount_stamina_row.visible = share >= 0.0
	if share < 0.0:
		return
	hud._mount_stamina_bar.value = share
	var state := "Gallop"
	var tint := Color("#c9a35c")
	if controller.is_mount_galloping() and share > 0.0:
		state = "Galloping"
		tint = Color("#edc370")
	elif share <= Farming.GALLOP_RESTART:
		state = "Tired"
		tint = Color("#e08471")
	elif share < 1.0:
		state = "Recovering"
		tint = Color("#7eb5a3")
	var label := "%d%% %s" % [ceili(share * 100.0), state]
	if hud._mount_stamina_label.text != label:
		hud._mount_stamina_label.text = label
	var fill: StyleBoxFlat = hud._mount_stamina_bar.get_theme_stylebox("fill")
	if fill.bg_color != tint:
		fill.bg_color = tint


static func update_squad_status(hud: Control) -> void:
	var commands := GameState.combat_command_system
	if not is_instance_valid(commands):
		return
	var report: Dictionary = commands.get_squad_status()
	var cavern := GameState.opening_cavern()
	var personal: bool = is_instance_valid(cavern) and is_instance_valid(cavern.story) and cavern.story.beat == "joined" and not (cavern.guide_released and cavern.healer_released) and commands.selected_warrior_class < 0 and report.selected_count == 0
	if personal:
		report["order"] = GameData.SquadOrder.HOLD if cavern.story.holding else GameData.SquadOrder.FOLLOW
		report["caption"] = "Kou-ugh · Hold" if cavern.story.holding else "Kou-ugh · Follow"
		if cavern.story.rescue.stage == "party":
			report["caption"] = "Party (2) - Hold" if cavern.story.holding else "Party (2) - Follow"
	var selected_short := "All"
	for index in HUDDrawers.SQUAD_CLASS_SPECS.size():
		var spec: Dictionary = HUDDrawers.SQUAD_CLASS_SPECS[index]
		var button: Button = hud._squad_btns[spec["id"]]
		var prefix := "" if hud._order_strip_open else "%d  " % (index + 1)
		button.text = "%s%s %d" % [prefix, spec["short"], report["counts"].get(spec["id"], 0)]
		var is_sel: bool = int(spec["id"]) == commands.selected_warrior_class
		button.set_pressed_no_signal(is_sel)
		if is_sel:
			selected_short = str(spec["short"])
	for id in hud._order_btns:
		(hud._order_btns[id] as Button).set_pressed_no_signal(id == report["order"])
	if is_instance_valid(hud._order_strip_btn):
		var sel_count: int = int(report.get("selected_count", 0))
		var caption: String = str(report.get("caption", "Follow"))
		var arrow := "▴" if hud._combat_layout_a or hud._order_strip_open else "▾"
		# The pill stays short enough for the slim slab; the order caption shows in its tooltip and the open Warband.
		hud._order_strip_btn.text = "Warband · %s (%d)  [G] %s" % [selected_short, sel_count, arrow]
		hud._order_strip_btn.tooltip_text = "%s — Squads & Tactical Orders [G]" % caption
		if personal:
			hud._order_strip_btn.text = "Party · Kou-ugh  [%s] %s" % [Preferences.keybind_text("orders"), arrow]
			hud._order_strip_btn.tooltip_text = caption + " · Follow to regroup, or Hold position."
			if cavern.story.rescue.stage == "party":
				hud._order_strip_btn.text = "Party (2)  [%s] %s" % [Preferences.keybind_text("orders"), arrow]
				hud._order_strip_btn.tooltip_text = "Kou-ugh and Barrius of Ugh\n" + hud._order_strip_btn.tooltip_text
	hud._squad_status.text = report["caption"]
	var rally_point: Variant = report["rally_point"]
	hud._squad_status.tooltip_text = "Rally near %.0f E, %.0f S" % [rally_point.x, rally_point.z] if rally_point is Vector3 else ""


static func sync_personal_party_strip(hud:Control) -> void:
	if not is_instance_valid(hud._party_strip_btn):
		return
	var gear=preload("res://scripts/core/party_gear_review.gd")
	var party=preload("res://scripts/core/personal_party_review.gd")
	var members:Array=party.members(GameState) if (gear.enabled() or party.roster_link_enabled()) and not GameState.is_custom_battle() else []
	hud._party_strip_btn.visible=not members.is_empty()
	if members.is_empty():
		return
	var names:PackedStringArray=[]
	var urgent:PackedStringArray=[]
	var named_urgent:PackedStringArray=[]
	for u in members:
		var label:String="%s: %d/%d HP"%[u.unit_name,ceili(u.hp),ceili(u.max_hp)]
		if u.is_wounded or u.hp<=u.max_hp*0.3:
			var notice:String=str(u.unit_name)+" wounded" if u.is_wounded else str(u.unit_name)+" low HP"
			urgent.append(notice)
			if not u.named_companion_key.is_empty():
				named_urgent.append(notice)
		names.append(label)
	var caption:String="Party %d/4"%members.size()
	if not urgent.is_empty():
		caption+=" | "+(named_urgent[0] if not named_urgent.is_empty() else urgent[0])
	hud._party_strip_btn.text=caption
	hud._party_strip_btn.tooltip_text="Personal party (not Warband)\n"+ "\n".join(names)
	hud._party_strip_btn.set_pressed_no_signal(hud._active_tab=="PARTY")
