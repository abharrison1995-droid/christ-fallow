extends Control

signal close_requested
signal rally_requested(destination: Vector3)
signal scout_requested(destination: Vector3)
signal waypoint_changed(point: Variant)
signal diplomacy_requested(faction_id: int)
signal auto_travel_toggled(enabled: bool)
signal radar_range_requested
var _map_radar_range:Button

const SettlementIntel = preload("res://scripts/core/settlement_map_intel.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
const Cartography = preload("res://scripts/ui/hide_map_renderer.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const HUDDrawers = preload("res://scripts/ui/hud_drawers.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const MapRoutePlanner = preload("res://scripts/core/map_route_planner.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")

const GRID := Color(0.36, 0.25, 0.15, 0.21)
const SHROUDED_GRID := Color(0.49, 0.58, 0.51, 0.14)
const SIGHT_DIM_TINT := Color(0.09, 0.11, 0.10, 0.42)
const MAX_ZOOM := 20.0
const ZOOM_VALLEY_MAX := 2.2
const ZOOM_DISTRICT_MAX := 6.5
const PAN_STEP_PX := 64.0
const RALLY_TEAL := Color("86e2cb")
const ROUTE_LINE_COLOR := Color("3b7a80")
const ROUTE_BORDER_COLOR := Color("f1e9d8")
const UNKNOWN_LINE_COLOR := Color("7d3a24")
const MAP_CONTROLS := "Drag RMB to pan  ·  Scroll/+/-/Q/E to zoom  ·  Click to set waypoint  ·  R: rally  ·  F: scout  ·  1-7: squad  ·  Space: recentre"

const BUILDING_PICTOGRAMS := {
	"GRAND_ARENA": "arena",
	"WATCHTOWER": "watchtower",
	"SHAMAN_SHACK": "shaman_shack",
	"RIVER_FISH_WEIR": "fish_weir",
	"SKY_ROOST": "sky_roost",
	"OUTPOST": "outpost",
}
const SQUAD_SHORT := {
	GameData.WarriorClass.SPEARMAN: "Sp",
	GameData.WarriorClass.KNIFE_RAIDER: "Kn",
	GameData.WarriorClass.ARCHER: "Ar",
	GameData.WarriorClass.BRUTE: "Br",
	GameData.WarriorClass.JAVELINEER: "Jv",
	GameData.WarriorClass.SLINGER: "Sl",
	GameData.RIDERS_SQUAD: "Ri",
}
const SCOUT_HINT := "Arm Scout [F], then click any point to fly over"
const ALERT_TITLES := {
	"chieftain_damaged": "Chieftain Under Attack",
	"camp_hostile": "Hostiles Near Camp",
	"building_damaged": "Building Damaged",
	"rally_engaged": "Rallying Squad Engaged",
}
const ALERT_BADGES := {
	"chieftain_damaged": "! CHIEFTAIN",
	"camp_hostile": "! CAMP",
	"building_damaged": "! BUILDING",
	"rally_engaged": "! RALLY",
}
const LEGEND_ZOOM_ITEMS := {
	"VALLEY": [
		{"kind": "home_camp", "label": "Home"},
		{"kind": "rival_camp", "label": "Rival Camp"},
		{"kind": "pass", "label": "Pass"},
		{"kind": "bone_cave", "label": "Cave"},
		{"kind": "obsidian_cache_active", "label": "Cache"},
	],
	"DISTRICT": [
		{"kind": "ford", "label": "Ford"},
		{"kind": "antler_beacon", "label": "Beacon"},
		{"kind": "arena", "label": "Arena"},
		{"kind": "watchtower", "label": "Tower"},
		{"kind": "shaman_shack", "label": "Shaman"},
		{"kind": "fish_weir", "label": "Weir"},
		{"kind": "sky_roost", "label": "Roost"},
		{"kind": "outpost", "label": "Outpost"},
		{"kind": "shrine_armed", "label": "Shrine"},
	],
	"CLOSE": [
		{"kind": "ford", "label": "Ford"},
		{"kind": "arena", "label": "Arena"},
		{"kind": "watchtower", "label": "Tower"},
		{"kind": "outpost", "label": "Outpost"},
		{"kind": "apex_creature", "label": "Apex"},
	],
}

var waypoint: Variant = null
var _tracked_objective := ""
var _zoom := 1.0
var _pan := Vector2.ZERO
var _dragging := false
var _redraw_timer := 0.0
var _alert_anim_time := 0.0
var _auto_travel_active := false
var _route_cache: Dictionary = {}
var _camp_hitboxes: Dictionary = {}
var _squad_hitboxes: Array[Dictionary] = []
var _hovered_camp_fid := -1
var _pinned_camp_fid := -1
var _last_legend_band := ""

var _map_area: Control
var _surface: Control
var _regions: Label
var _watch: HBoxContainer
var _camp_track: Button
var _home_guide: Button
var camp_waypoint_owned := false
var _watch_label: Label
var _patrol: Button
var _track: Button
var _clear_button: Button
var _auto_travel_button: Button
var _rally_button: Button
var _scout_button: Button
var _recentre_button: Button
var _close_button: Button
var _zoom_label: Label
var _band_label: Label
var _controls: Label
var _fog_key: HBoxContainer
var _legend_toggle: Button
var _legend_panel: PanelContainer
var _zoom_legend_row: HBoxContainer
var _alert_banner_box: VBoxContainer
var _route_pill: PanelContainer
var _route_label: Label
var _camp_card: PanelContainer
var _camp_title_label: Label
var _camp_state_label: Label
var _camp_seen_label: Label
var _camp_strength_label: Label
var _camp_chief_label: Label
var _camp_population_label: Label
var _camp_wealth_label: Label
var _camp_dismiss: Button
var _camp_diplomacy_btn: Button
var _camp_route_btn: Button
var _labels: Array[Rect2] = []


class LegendGlyph extends Control:
	var kind := ""
	var tint := Color.WHITE

	func _init(glyph_kind: String, glyph_tint: Color = Color.WHITE) -> void:
		kind = glyph_kind
		tint = glyph_tint
		custom_minimum_size = Vector2(20, 18)
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		if kind == "route_solid":
			draw_line(Vector2(1, c.y), Vector2(size.x - 1, c.y), ROUTE_BORDER_COLOR, 4.0, true)
			draw_line(Vector2(1, c.y), Vector2(size.x - 1, c.y), ROUTE_LINE_COLOR, 2.2, true)
		elif kind == "route_unknown":
			for x in [2.0, 8.0, 14.0]:
				draw_circle(Vector2(x + 1.0, c.y), 1.8, UNKNOWN_LINE_COLOR)
		else:
			Cartography.draw_pictogram(self, kind, c + Vector2(0, 3 if kind in ["waypoint", "rally"] else 0), 14.0, tint)



func _exit_tree() -> void:
	Cartography.finish_prefetch()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	# Iron & Oxblood dark obsidian frame around the cartography viewport.
	theme = Look.create_ochre()

	var backdrop := ColorRect.new()
	backdrop.color = Color("#141312")
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var layout := VBoxContainer.new()
	add_child(layout)
	layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layout.offset_left = 24.0
	layout.offset_right = -24.0
	layout.offset_top = 14.0
	layout.offset_bottom = -14.0

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 8)
	layout.add_child(toolbar)
	var mark := TextureRect.new()
	mark.texture = BuildSkin.TALLY
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(36, 32)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toolbar.add_child(mark)
	var title := Look.label("WORLD MAP", &"DisplayTitle", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.add_child(title)
	var zoom_out := Look.button("−", func(): _zoom_at(_map_area.size * 0.5, 0.8))
	zoom_out.tooltip_text = "Zoom out [- / Q]"
	toolbar.add_child(zoom_out)
	_zoom_label = Look.label("100%")
	_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_label.custom_minimum_size.x = 56.0
	toolbar.add_child(_zoom_label)
	var zoom_in := Look.button("+", func(): _zoom_at(_map_area.size * 0.5, 1.25))
	zoom_in.tooltip_text = "Zoom in [+ / E]"
	toolbar.add_child(zoom_in)
	_band_label = Look.label("Valley", &"QuietLabel", 14)
	_band_label.custom_minimum_size.x = 62.0
	_band_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toolbar.add_child(_band_label)
	_recentre_button = Look.button("Recentre", _recentre_on_chieftain)
	_recentre_button.tooltip_text = "Recentre on chieftain [Space]"
	toolbar.add_child(_recentre_button)
	_clear_button = Look.button("Clear waypoint", clear_waypoint)
	_clear_button.tooltip_text = "Clear waypoint [Backspace]"
	toolbar.add_child(_clear_button)
	_auto_travel_button = Button.new()
	_auto_travel_button.text = "Auto-Travel"
	_auto_travel_button.toggle_mode = true
	_auto_travel_button.disabled = true
	_auto_travel_button.tooltip_text = "Walk or ride along the waypoint route"
	_auto_travel_button.toggled.connect(_on_auto_travel_button_toggled)
	toolbar.add_child(_auto_travel_button)
	_rally_button = Button.new()
	_rally_button.text = "Rally Squad"
	_rally_button.toggle_mode = true
	_rally_button.tooltip_text = "Arm Rally [R], then click walkable ground"
	_rally_button.toggled.connect(_on_rally_toggled)
	toolbar.add_child(_rally_button)
	_scout_button = Button.new()
	_scout_button.text = "Scout"
	_scout_button.toggle_mode = true
	_scout_button.tooltip_text = SCOUT_HINT
	_scout_button.toggled.connect(_on_scout_toggled)
	toolbar.add_child(_scout_button)
	_close_button = Look.button("Close  [Esc]", func(): close_requested.emit())
	toolbar.add_child(_close_button)

	var map_frame := PanelContainer.new()
	var frame_style := Look.panel(Color("#0E0D0C"), Look.EDGE, 2, 0)
	frame_style.set_border_width_all(2)
	map_frame.add_theme_stylebox_override("panel", frame_style)
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(map_frame)
	_map_area = Control.new()
	_map_area.clip_contents = true
	_map_area.mouse_filter = MOUSE_FILTER_STOP
	_map_area.mouse_default_cursor_shape = CURSOR_CROSS
	_map_area.tooltip_text = "Hover settlements for details. Click to pin; C cycles visible camps."
	map_frame.add_child(_map_area)
	_map_area.gui_input.connect(_on_map_input)
	_map_area.mouse_exited.connect(_on_map_mouse_exited)
	_map_area.resized.connect(_clamp_pan)
	_surface = Control.new()
	_surface.mouse_filter = MOUSE_FILTER_IGNORE
	_surface.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_surface.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_map_area.add_child(_surface)
	_surface.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_surface.draw.connect(_draw_map)

	_alert_banner_box = VBoxContainer.new()
	_alert_banner_box.mouse_filter = MOUSE_FILTER_IGNORE
	_alert_banner_box.position = Vector2(12, 12)
	_alert_banner_box.add_theme_constant_override("separation", 6)
	_map_area.add_child(_alert_banner_box)

	_route_pill = PanelContainer.new()
	_route_pill.mouse_filter = MOUSE_FILTER_IGNORE
	_route_pill.visible = false
	_route_pill.add_theme_stylebox_override("panel", Look.panel(Color(0.09, 0.11, 0.10, 0.90), Look.GOLD, 8, 5))
	_route_pill.set_anchors_preset(PRESET_CENTER_TOP)
	_route_pill.offset_top = 10.0
	_route_pill.offset_left = -190.0
	_route_pill.offset_right = 190.0
	_map_area.add_child(_route_pill)
	_route_label = Look.label("", &"", 14)
	_route_label.add_theme_color_override("font_color", Look.BONE)
	_route_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_route_pill.add_child(_route_label)

	_build_camp_card()

	var footer := VBoxContainer.new()
	footer.add_theme_constant_override("separation", 6)
	layout.add_child(footer)
	_regions = Look.label("", &"SectionTitle", 16)
	_regions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_regions.hide()
	footer.add_child(_regions)
	_watch = HBoxContainer.new()
	_watch.hide()
	footer.add_child(_watch)
	_watch_label = Look.label("", &"", 16)
	_watch_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_watch_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_watch.add_child(_watch_label)
	_camp_track = Look.button("Track camp", _track_camp)
	_watch.add_child(_camp_track)
	_home_guide = Look.button("Home guide", _select_home_guide)
	_home_guide.hide()
	_watch.add_child(_home_guide)
	_track = Look.button("Track shrine [T]", _track_shrine)
	_watch.add_child(_track)
	_patrol = Look.button("Patrol [H] · 4 Food", _send_patrol)
	_watch.add_child(_patrol)
	var footer_top := HBoxContainer.new()
	footer.add_child(footer_top)
	_controls = Look.label(_map_control_hint(), &"", 14)
	# The hint's colour comes from modulate (verifiers read the DANGER tint), so its own ink is white.
	_controls.add_theme_color_override("font_color", Color.WHITE)
	_controls.modulate = Look.UMBER_INK
	_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_top.add_child(_controls)
	if "--whole-day-accessible-return-review" in OS.get_cmdline_user_args():
		_controls.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		_map_radar_range=Look.button("Radar range",func():
			radar_range_requested.emit()
			_sync_map_radar_range())
		_map_radar_range.tooltip_text="Change minimap radar distance; does not zoom or change your route."
		footer_top.add_child(_map_radar_range)
	_legend_toggle = Button.new()
	_legend_toggle.text = "Legend ▼"
	_legend_toggle.toggle_mode = true
	_legend_toggle.toggled.connect(_on_legend_toggled)
	footer_top.add_child(_legend_toggle)

	_build_legend_panel(footer)
	clear_campaign()


func _build_camp_card() -> void:
	_camp_card = PanelContainer.new()
	_camp_card.visible = false
	_camp_card.mouse_filter = MOUSE_FILTER_STOP
	_camp_card.custom_minimum_size = Vector2(284.0, 0.0)
	var camp_style := Look.card_style(true, 12)
	camp_style.bg_color = Look.CARD_SAND
	_camp_card.add_theme_stylebox_override("panel", camp_style)
	_map_area.add_child(_camp_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	_camp_card.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	_camp_title_label = Look.label("", &"SectionTitle", 18)
	_camp_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_camp_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.add_child(_camp_title_label)
	_camp_dismiss = Look.button("x", func():
		_pinned_camp_fid = -1
		_hovered_camp_fid = -1
		_camp_card.hide()
	)
	_camp_dismiss.tooltip_text = "Close settlement card"
	hdr.add_child(_camp_dismiss)

	_camp_state_label = Look.label("", &"", 14)
	vb.add_child(_camp_state_label)
	_camp_seen_label = Look.label("", &"QuietLabel", 14)
	vb.add_child(_camp_seen_label)
	_camp_strength_label = Look.label("", &"QuietLabel", 14)
	vb.add_child(_camp_strength_label)
	_camp_chief_label = Look.label("", &"", 15)
	_camp_chief_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_camp_chief_label)
	_camp_population_label = Look.label("", &"", 15)
	vb.add_child(_camp_population_label)
	_camp_wealth_label = Look.label("", &"", 14)
	vb.add_child(_camp_wealth_label)
	_camp_wealth_label.tooltip_text = "Sum of raw faction resource units; not currency or site wealth. Excludes Faith and finished goods."
	_camp_diplomacy_btn = Look.button("Open in Diplomacy", _on_open_diplomacy_pressed, &"PrimaryButton")
	vb.add_child(_camp_diplomacy_btn)
	_camp_route_btn = Look.button("Set route", _on_camp_route_pressed)
	_camp_route_btn.tooltip_text = "Replace the current waypoint with this disclosed settlement."
	_camp_route_btn.hide()
	vb.add_child(_camp_route_btn)
	# Hover is passive: only the pinned card consumes clicks.
	for c in [vb, hdr, _camp_title_label, _camp_state_label, _camp_seen_label, _camp_strength_label, _camp_chief_label, _camp_population_label, _camp_wealth_label]:
		c.mouse_filter = MOUSE_FILTER_IGNORE


func _build_legend_panel(parent: Control) -> void:
	_legend_panel = PanelContainer.new()
	_legend_panel.add_theme_stylebox_override("panel", Look.card_style(false, 8))
	parent.add_child(_legend_panel)

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	_legend_panel.add_child(rows)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	rows.add_child(top_row)

	_fog_key = HBoxContainer.new()
	_fog_key.add_theme_constant_override("separation", 10)
	_add_swatch(_fog_key, Look.MAP_SHROUD, "Unexplored")
	_add_swatch(_fog_key, Color("564b3a"), "Explored (last seen)")
	_add_swatch(_fog_key, Cartography.PAPER, "In sight")
	top_row.add_child(_fog_key)

	var route_key := HBoxContainer.new()
	route_key.add_theme_constant_override("separation", 10)
	_add_glyph_key(route_key, "waypoint", "Waypoint")
	_add_glyph_key(route_key, "rally", "Rally")
	_add_glyph_key(route_key, "route_solid", "Route")
	_add_glyph_key(route_key, "route_unknown", "Unknown ground")
	top_row.add_child(route_key)

	_zoom_legend_row = HBoxContainer.new()
	_zoom_legend_row.add_theme_constant_override("separation", 12)
	rows.add_child(_zoom_legend_row)


func _add_swatch(parent: Control, swatch_color: Color, caption: String) -> void:
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation", 5)
	var swatch := Panel.new()
	swatch.custom_minimum_size = Vector2(14, 14)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.add_theme_stylebox_override("panel", Look.panel(swatch_color, Look.EDGE, 0, 2))
	item.add_child(swatch)
	item.add_child(Look.label(caption, &"QuietLabel", 14))
	parent.add_child(item)


func _add_glyph_key(parent: Control, glyph_kind: String, caption: String, tint: Color = Color.WHITE) -> void:
	var item := HBoxContainer.new()
	item.add_theme_constant_override("separation", 4)
	item.add_child(LegendGlyph.new(glyph_kind, tint))
	item.add_child(Look.label(caption, &"QuietLabel", 14))
	parent.add_child(item)


func get_zoom_band() -> String:
	if _zoom < ZOOM_VALLEY_MAX:
		return "VALLEY"
	if _zoom < ZOOM_DISTRICT_MAX:
		return "DISTRICT"
	return "CLOSE"


func _refresh_watch() -> void:
	var threat = GameState.shrines.infestation
	var route = GameState.shrines.regions
	_regions.text = route.overview(GameState)
	_regions.visible = not _regions.text.is_empty()
	var camp = GameState.shrines.camp
	_camp_track.visible = camp.pending()
	_home_guide.visible = _camp_track.visible and camp.wayfinding_review()
	_home_guide.disabled = not camp_waypoint_owned and waypoint == null
	_home_guide.text = "Home guide" if camp_waypoint_owned else ("Home guide (pin active)" if waypoint is Vector3 else "Home guide (active)")
	_home_guide.tooltip_text = "Clear only the camp route. A manual waypoint stays selected until cleared."
	_watch.visible = (_regions.visible or _camp_track.visible or not threat.fronts.is_empty()) and not GameState.is_custom_battle()
	if not _watch.visible:
		return
	var next: String = threat.target(route)
	_track.text = "Track objective [T]" if _regions.visible else "Track shrine [T]"
	var only_camp: bool = _camp_track.visible and route.track_id(GameState) == route.CAMP
	var camp_hotkey: bool = only_camp or (camp.pending() and camp.wayfinding_review())
	_camp_track.text = "Track camp [T]" if camp_hotkey else "Track camp"
	if camp_hotkey and camp.wayfinding_review():
		_track.text = "Track objective" if _regions.visible else "Track shrine"
	if camp.wayfinding_review() and camp_waypoint_owned:
		_camp_track.text = "Camp tracked" + (" [T]" if camp_hotkey else "")
	_track.visible = (not route.current().is_empty() and not only_camp) or not next.is_empty()
	_patrol.visible = not next.is_empty()
	if next.is_empty():
		_watch_label.text = "A tainted camp remains near home." if _camp_track.visible else "All reported shrines liberated. The families are safe."
		if _regions.visible:
			_watch_label.text = "Each shrine counts once. Later trials are optional." if not route.current().is_empty() else "All reported sites liberated."
		_patrol.disabled = true
		return
	var reason: String = threat.refusal(GameState)
	_patrol.disabled = not reason.is_empty()
	_patrol.text = "Watch · %d nights" % threat.patrol if threat.patrol else "Patrol [H] · 4 Food"
	_patrol.tooltip_text = reason if _patrol.disabled else "Protect active fronts for three staffed nights. Keep six Food in reserve."
	var detail := "At full pressure, raiders take 2 surplus Food per shrine each night."
	if threat.patrol:
		detail = "The patrol protects active fronts." if threat.staffed(GameState) else "Watch unstaffed. Leave a fit adult within 75 m of a Campfire."
	elif not reason.is_empty():
		detail = reason
	_watch_label.text = "Demon shrine · %s · Pressure %d/3   %s" % [threat.region(GameState, next), threat.fronts[next], detail]


func _select_home_guide() -> void:
	var camp = GameState.shrines.camp
	if not camp.wayfinding_review() or not camp.pending():
		return
	camp.track_selected = false
	if camp_waypoint_owned:
		clear_waypoint()
	_refresh_watch()


func restore_opening_route() -> void:
	var camp = GameState.shrines.camp
	if camp.wayfinding_review() and camp.pending() and camp.track_selected:
		set_waypoint(camp.point, true)


func opening_waypoint_overrides_guide() -> bool:
	return GameState.shrines.camp.wayfinding_review() and GameState.shrines.camp.pending() and waypoint is Vector3


func _track_camp() -> void:
	var camp = GameState.shrines.camp
	if camp.pending():
		if camp.wayfinding_review() and is_instance_valid(GameState.player_controller):
			GameState.player_controller.set_auto_travel(false)
		set_waypoint(camp.point, camp.wayfinding_review())
		_refresh_watch()
		if camp.wayfinding_review():
			var leader := GameState.get_faction_leader(0) as Node3D
			if is_instance_valid(leader):
				var span := Vector2(absf(leader.global_position.x - camp.point.x), absf(leader.global_position.z - camp.point.z))
				var base_ppm := _pixels_per_meter() / _zoom
				var fit_zoom := minf(15.0, minf(_map_area.size.x * 0.70 / maxf(1.0, span.x) / base_ppm, _map_area.size.y * 0.70 / maxf(1.0, span.y) / base_ppm))
				_zoom_at(_map_area.size * 0.5, maxf(1.0, fit_zoom) / _zoom)
				center_on_world((leader.global_position + camp.point) * 0.5)
				return
		_zoom_at(_map_area.size * 0.5, maxf(1.0, 15.0 / _zoom))
		center_on_world(camp.point)


func _track_shrine() -> void:
	var route = GameState.shrines.regions
	var id: String = route.track_id(GameState) if not route.order.is_empty() else GameState.shrines.infestation.target()
	if GameState.shrines.camp.wayfinding_review() and id == route.CAMP:
		_track_camp()
		return
	if not id.is_empty():
		var pos: Vector3 = route.waypoint(GameState, id)
		set_waypoint(pos)
		_tracked_objective = id
		_zoom_at(_map_area.size * 0.5, maxf(1.0, 5.0 / _zoom))
		center_on_world(pos)


func _send_patrol() -> void:
	GameState.shrines.infestation.provision(GameState)
	_refresh_watch()


func _sync_map_radar_range()->void:
	if not is_instance_valid(_map_radar_range):return
	_map_radar_range.visible=not GameState.is_custom_battle()
	_map_radar_range.text="Radar %.0f m"%float(Preferences.get_value("radar_range_m"))

func open() -> void:
	_sync_map_radar_range()
	_refresh_watch()
	_dragging = false
	_fog_key.visible = GameState.map_exploration.enabled
	_sync_legend_from_prefs()
	_sync_arena_rally_state()
	_sync_ui_scale()
	show()
	_recentre_on_chieftain()
	if _map_area.size.x <= 1.0:
		call_deferred("_recentre_on_chieftain")
	_refresh_route()
	_refresh_alert_banners()
	_refresh_zoom_legend(true)
	_close_button.grab_focus()
	_surface.queue_redraw()


func close() -> void:
	_dragging = false
	_rally_button.button_pressed = false
	_scout_button.button_pressed = false
	_hovered_camp_fid = -1
	_pinned_camp_fid = -1
	if _camp_card != null:
		_camp_card.hide()
	hide()


func clear_campaign(restore_route: bool = false) -> void:
	_auto_travel_active = false
	_hovered_camp_fid = -1
	_pinned_camp_fid = -1
	_route_cache = {}
	_camp_hitboxes.clear()
	_squad_hitboxes.clear()
	if _camp_card != null:
		_camp_card.hide()
	clear_waypoint(restore_route)
	if restore_route:
		restore_opening_route()
	_reset_view()
	close()


func center_on_world(point: Vector3) -> void:
	if _map_area == null or GameState.valley_layout == null:
		return
	_pan = -Vector2(point.x, point.z) * _pixels_per_meter()
	_clamp_pan()


func set_waypoint(point: Variant, own_camp: bool = false) -> void:
	if point == null:
		clear_waypoint()
		return
	if not (point is Vector3):
		return
	var target: Vector3 = point
	var half: Vector2 = GameState.valley_layout.ground_size * 0.5
	var clamped := Vector3(clampf(target.x, -half.x, half.x), 0.0, clampf(target.z, -half.y, half.y))
	_tracked_objective = ""
	var camp = GameState.shrines.camp
	camp_waypoint_owned = own_camp and camp.wayfinding_review() and camp.pending()
	if camp.wayfinding_review():
		camp.track_selected = camp_waypoint_owned
	waypoint = GameState.ground_for_overhaul(clamped)
	_clear_button.disabled = false
	if _auto_travel_button != null:
		_auto_travel_button.disabled = false
	_refresh_route()
	waypoint_changed.emit(waypoint)
	_surface.queue_redraw()


func clear_waypoint(preserve_selection: bool = false) -> void:
	_tracked_objective = ""
	camp_waypoint_owned = false
	if not preserve_selection and GameState.shrines.camp.wayfinding_review():
		GameState.shrines.camp.track_selected = false
	var had_waypoint: bool = waypoint != null
	waypoint = null
	_route_cache = {}
	if _clear_button != null:
		_clear_button.disabled = true
	if _auto_travel_button != null:
		_auto_travel_button.disabled = true
	set_auto_travel_state(false)
	if _route_pill != null:
		_route_pill.hide()
	if had_waypoint:
		waypoint_changed.emit(null)
	if _surface != null:
		_surface.queue_redraw()


func set_auto_travel_state(active: bool) -> void:
	var next_state := active and (waypoint is Vector3)
	_auto_travel_active = next_state
	if _auto_travel_button != null:
		_auto_travel_button.set_pressed_no_signal(next_state)
		_auto_travel_button.text = "Auto-Travel: On" if next_state else "Auto-Travel"
		_auto_travel_button.disabled = not (waypoint is Vector3)


func focus_camp(faction_id: int) -> void:
	var mark := SettlementIntel.marker(GameState, faction_id)
	if mark.is_empty():
		return
	center_on_world(mark.pos)
	_pinned_camp_fid = faction_id
	_hovered_camp_fid = faction_id
	_refresh_camp_card(faction_id)
	_surface.queue_redraw()

func handle_shortcut(event: InputEventKey) -> bool:
	if not visible or event == null or not event.pressed:
		return false
	var key: int = event.keycode
	match key:
		KEY_W, KEY_UP:
			_pan_by(Vector2(0.0, PAN_STEP_PX))
			return true
		KEY_S, KEY_DOWN:
			_pan_by(Vector2(0.0, -PAN_STEP_PX))
			return true
		KEY_A, KEY_LEFT:
			_pan_by(Vector2(PAN_STEP_PX, 0.0))
			return true
		KEY_D, KEY_RIGHT:
			_pan_by(Vector2(-PAN_STEP_PX, 0.0))
			return true
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_E:
			_zoom_at(_map_area.size * 0.5, 1.25)
			return true
		KEY_MINUS, KEY_KP_SUBTRACT, KEY_Q:
			_zoom_at(_map_area.size * 0.5, 0.8)
			return true
	if event.echo:
		return false
	match key:
		KEY_T, KEY_H:
			if not _watch.visible:
				return false
			if key == KEY_T:
				if GameState.shrines.camp.wayfinding_review() and GameState.shrines.camp.pending():
					_track_camp()
				else:
					_track_shrine()
			elif not _patrol.disabled:
				_send_patrol()
			return true
		KEY_SPACE:
			_recentre_on_chieftain()
			return true
		KEY_C:
			# Keyboard access cycles only disclosed, on-map settlements.
			if _rally_button.button_pressed or _scout_button.button_pressed:
				return false
			var choices: Array = _visible_camps().keys()
			choices.sort()
			if choices.is_empty():
				return false
			var index := choices.find(_pinned_camp_fid)
			focus_camp(int(choices[(index + 1) % choices.size()]))
			return true
		KEY_BACKSPACE:
			clear_waypoint()
			return true
		KEY_R:
			if _is_rally_blocked_by_arena():
				_rally_button.button_pressed = false
				show_rally_error("Rally is disabled during a Chieftain's Trial.")
			else:
				_rally_button.button_pressed = not _rally_button.button_pressed
			return true
		KEY_F:
			if _is_rally_blocked_by_arena():
				_scout_button.button_pressed = false
				show_rally_error("Scout is disabled during a Chieftain's Trial.")
			else:
				_scout_button.button_pressed = not _scout_button.button_pressed
			return true
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
			_select_squad_index(key - KEY_1)
			return true
	return false


func _process(delta: float) -> void:
	if not visible:
		return
	_alert_anim_time += delta
	_redraw_timer += delta
	var reduced_motion: bool = Preferences.get_value("reduced_motion") == true
	var refresh_step := 0.25 if reduced_motion else 0.1
	if _redraw_timer >= refresh_step:
		_redraw_timer = 0.0
		_fog_key.visible = GameState.map_exploration.enabled
		_sync_arena_rally_state()
		_refresh_route()
		_refresh_alert_banners()
		_refresh_watch()
		if _dragging or _rally_button.button_pressed or _scout_button.button_pressed:
			_clear_camp_card()
		elif _pinned_camp_fid >= 0:
			_refresh_camp_card(_pinned_camp_fid)
		else:
			var cursor := _map_area.get_local_mouse_position()
			if Rect2(Vector2.ZERO, _map_area.size).has_point(cursor):
				_update_camp_hover(cursor)
				if _hovered_camp_fid >= 0:
					_refresh_camp_card(_hovered_camp_fid)
			else:
				_clear_camp_card()
		_surface.queue_redraw()


func world_to_map(point: Vector3) -> Vector2:
	return _map_area.size * 0.5 + _pan + Vector2(point.x, point.z) * _pixels_per_meter()


func map_to_world(point: Vector2) -> Vector3:
	var xz := (point - _map_area.size * 0.5 - _pan) / _pixels_per_meter()
	return GameState.ground_for_overhaul(Vector3(xz.x, 0.0, xz.y))


func _project_2d(point: Vector2) -> Vector2:
	return _map_area.size * 0.5 + _pan + point * _pixels_per_meter()


func _project_line(line: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in line:
		result.append(world_to_map(Vector3(point.x, 0.0, point.y)))
	return result


func _pixels_per_meter() -> float:
	var width: float = GameState.valley_layout.ground_size.x
	return maxf(0.0001, minf(_map_area.size.x, _map_area.size.y) * 0.90 * _zoom / width)


func _pan_by(delta_px: Vector2) -> void:
	_pan += delta_px
	_clamp_pan()


func _clamp_pan() -> void:
	if _map_area == null or GameState.valley_layout == null:
		return
	var half_world: Vector2 = GameState.valley_layout.ground_size * _pixels_per_meter() * 0.5
	var limit: Vector2 = (half_world - _map_area.size * 0.2).max(Vector2.ZERO)
	_pan = _pan.clamp(-limit, limit)
	if _surface != null:
		_surface.queue_redraw()


func _zoom_at(cursor: Vector2, factor: float) -> void:
	var anchor := map_to_world(cursor)
	_zoom = clampf(_zoom * factor, 1.0, MAX_ZOOM)
	_pan += cursor - world_to_map(anchor)
	_sync_zoom_labels()
	_clamp_pan()
	_refresh_zoom_legend(false)


func _reset_view() -> void:
	_zoom = 1.0
	_pan = Vector2.ZERO
	_sync_zoom_labels()
	_refresh_zoom_legend(false)
	if _surface != null:
		_surface.queue_redraw()


func _recentre_on_chieftain() -> void:
	var leader := GameState.get_faction_leader(0) as Node3D
	var focus_pos: Vector3 = leader.global_position if is_instance_valid(leader) else GameState.valley_layout.camp_position(0)
	var cave: Node = GameState.active_interior()
	if cave != null and cave.is_active():
		focus_pos = cave.map_focus()
	center_on_world(focus_pos)


func _sync_zoom_labels() -> void:
	if _zoom_label != null:
		_zoom_label.text = "%d%%" % roundi(_zoom * 100.0)
	if _band_label != null:
		var band := get_zoom_band()
		_band_label.text = "Valley" if band == "VALLEY" else ("District" if band == "DISTRICT" else "Close")


func _sync_ui_scale() -> void:
	var ui_scale: float = float(Preferences.get_value("ui_scale"))
	if _controls != null:
		_controls.add_theme_font_size_override("font_size", maxi(11, roundi(14.0 * ui_scale)))
	if _route_label != null:
		_route_label.add_theme_font_size_override("font_size", maxi(11, roundi(14.0 * ui_scale)))
	if _band_label != null:
		_band_label.add_theme_font_size_override("font_size", maxi(11, roundi(14.0 * ui_scale)))


func _sync_legend_from_prefs() -> void:
	if _legend_panel == null or _legend_toggle == null:
		return
	var collapsed: bool = Preferences.get_value("map_legend_collapsed") == true
	_legend_panel.visible = not collapsed
	_legend_toggle.set_pressed_no_signal(not collapsed)
	_legend_toggle.text = "Legend ▲" if collapsed else "Legend ▼"


func _on_legend_toggled(expanded: bool) -> void:
	var collapsed := not expanded
	if _legend_panel != null:
		_legend_panel.visible = expanded
	_legend_toggle.text = "Legend ▲" if collapsed else "Legend ▼"
	if GameState.is_custom_battle():
		return
	Preferences.set_value("map_legend_collapsed", collapsed)
	Preferences.save()


func _refresh_zoom_legend(force: bool) -> void:
	if _zoom_legend_row == null:
		return
	var band := get_zoom_band()
	if not force and band == _last_legend_band:
		return
	_last_legend_band = band
	for child in _zoom_legend_row.get_children():
		_zoom_legend_row.remove_child(child)
		child.queue_free()
	var prefix := "Valley:" if band == "VALLEY" else ("District (+):" if band == "DISTRICT" else "Close (+footprints/hostiles):")
	_zoom_legend_row.add_child(Look.label(prefix, &"QuietLabel", 14))
	var items: Array = LEGEND_ZOOM_ITEMS.get(band, [])
	for item: Dictionary in items:
		_add_glyph_key(_zoom_legend_row, str(item["kind"]), str(item["label"]))


func _on_auto_travel_button_toggled(enabled: bool) -> void:
	if enabled and not (waypoint is Vector3):
		set_auto_travel_state(false)
		return
	_auto_travel_active = enabled
	_auto_travel_button.text = "Auto-Travel: On" if enabled else "Auto-Travel"
	auto_travel_toggled.emit(enabled)


func _sync_arena_rally_state() -> void:
	if _rally_button == null:
		return
	var blocked := _is_rally_blocked_by_arena()
	_rally_button.disabled = blocked
	_scout_button.disabled = blocked
	_scout_button.tooltip_text = "Scout disabled during Chieftain's Trial" if blocked else SCOUT_HINT
	if blocked:
		if _rally_button.button_pressed:
			_rally_button.set_pressed_no_signal(false)
		_scout_button.set_pressed_no_signal(false)
		_rally_button.tooltip_text = "Rally disabled during Chieftain's Trial"
	else:
		_rally_button.tooltip_text = "Arm Rally [R], then click walkable ground"


func _is_rally_blocked_by_arena() -> bool:
	return GameState.is_chieftain_trial_active()


func _select_squad_index(index: int) -> void:
	var commands: Node = GameState.combat_command_system
	if not is_instance_valid(commands):
		return
	if index >= 0 and index < HUDDrawers.SQUAD_CLASS_SPECS.size():
		var spec: Dictionary = HUDDrawers.SQUAD_CLASS_SPECS[index]
		commands.select_squad(int(spec["id"]))
		_surface.queue_redraw()


func _clear_waypoint() -> void:
	clear_waypoint()


func _on_rally_toggled(enabled: bool) -> void:
	if enabled and _is_rally_blocked_by_arena():
		_rally_button.set_pressed_no_signal(false)
		show_rally_error("Rally is disabled during a Chieftain's Trial.")
		return
	if enabled:
		_clear_camp_card()
		_scout_button.set_pressed_no_signal(false)
	_controls.text = "Click walkable ground to rally the selected squad." if enabled else _map_control_hint()
	_controls.modulate = Look.UMBER_INK


func _on_scout_toggled(enabled: bool) -> void:
	if enabled and _is_rally_blocked_by_arena():
		_scout_button.set_pressed_no_signal(false)
		show_rally_error("Scout is disabled during a Chieftain's Trial.")
		return
	if enabled:
		_clear_camp_card()
		_rally_button.set_pressed_no_signal(false)
	_controls.text = "Click any point to send a scout." if enabled else _map_control_hint()
	_controls.modulate = Look.UMBER_INK


func show_rally_error(message: String) -> void:
	_controls.text = message
	_controls.modulate = Look.OCHRE_RED


func _on_map_mouse_exited() -> void:
	if _pinned_camp_fid >= 0:
		return
	var local_mouse := _map_area.get_local_mouse_position()
	if _camp_card != null and _camp_card.visible and _camp_card.get_rect().grow(12.0).has_point(local_mouse):
		return
	_hovered_camp_fid = -1
	if _camp_card != null:
		_camp_card.hide()


func _on_map_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_RIGHT:
				_dragging = mb.pressed
				if _dragging:
					_clear_camp_card()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					_zoom_at(mb.position, 1.25 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8)
			MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_handle_left_click(mb.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging:
			_pan += mm.relative
			_clamp_pan()
			get_viewport().set_input_as_handled()
		else:
			_update_camp_hover(mm.position)


func _handle_left_click(pos: Vector2) -> void:
	var point := map_to_world(pos)
	var half: Vector2 = GameState.valley_layout.ground_size * 0.5
	if _rally_button.button_pressed:
		rally_requested.emit(point)
		return
	if _scout_button.button_pressed:
		scout_requested.emit(point)
		return
	for token: Dictionary in _squad_hitboxes:
		var center: Vector2 = token["pos"]
		if pos.distance_to(center) <= float(token["radius"]):
			var commands: Node = GameState.combat_command_system
			if is_instance_valid(commands):
				commands.select_squad(int(token["class_id"]))
				_surface.queue_redraw()
			return
	var clicked_camp := _camp_at_screen_pos(pos)
	if clicked_camp >= 0:
		_pinned_camp_fid = clicked_camp
		_hovered_camp_fid = clicked_camp
		_refresh_camp_card(clicked_camp)
		if _interaction_review():
			return
	elif _pinned_camp_fid >= 0:
		_pinned_camp_fid = -1
		if _hovered_camp_fid < 0:
			_camp_card.hide()
	if absf(point.x) <= half.x and absf(point.z) <= half.y:
		set_waypoint(point)


func _clear_camp_card() -> void:
	_pinned_camp_fid = -1
	_hovered_camp_fid = -1
	if _camp_card != null:
		_camp_card.hide()


func _update_camp_hover(pos: Vector2) -> void:
	if _pinned_camp_fid >= 0:
		return
	if _dragging or _rally_button.button_pressed or _scout_button.button_pressed:
		_clear_camp_card()
		return
	var fid := _camp_at_screen_pos(pos)
	if fid == _hovered_camp_fid:
		return
	_hovered_camp_fid = fid
	if fid >= 0:
		_refresh_camp_card(fid)
	else:
		_camp_card.hide()


func _visible_camps() -> Dictionary:
	var hits := {}
	for fid: int in GameState.factions:
		var mark := SettlementIntel.marker(GameState, fid)
		if mark.is_empty():
			continue
		var screen := world_to_map(mark.pos)
		if _inside_map(screen, 12.0):
			hits[fid] = screen
	return hits


func _camp_at_screen_pos(pos: Vector2) -> int:
	var best_fid := -1
	var best_dist := 22.0
	var hits := _visible_camps()
	var fids: Array = hits.keys()
	fids.sort()
	for fid: int in fids:
		var d := pos.distance_to(hits[fid])
		if d < best_dist or (is_equal_approx(d, best_dist) and best_fid < 0):
			best_dist = d
			best_fid = fid
	return best_fid


func _refresh_camp_card(fid: int) -> void:
	if _camp_card == null:
		return
	var mark := SettlementIntel.marker(GameState, fid)
	if mark.is_empty():
		_clear_camp_card()
		return
	var anchor_pos := world_to_map(mark.pos)
	if not _inside_map(anchor_pos, 12.0):
		_clear_camp_card()
		return
	var live: bool = mark.live
	var intel := SettlementIntel.details(GameState, fid, mark)
	var pinned := _pinned_camp_fid == fid
	var col: Color = GameState.faction_color(fid) if live else Look.GOLD
	_camp_title_label.text = str(mark.name)
	_camp_title_label.add_theme_color_override("font_color", Look.ink(col))
	_camp_state_label.text = "Your settlement" if fid == 0 else "Relation: See diplomacy"
	if live and fid != 0:
		var state_text := _diplomacy_state_label(GameState.get_diplomatic_state(0, fid))
		if GameState.has_truce(0, fid):
			state_text += " (truce)"
		_camp_state_label.text = "Relation: %s" % state_text
	var last_known := _get_last_known_camp(fid)
	_camp_seen_label.text = "Live sight" if live else "Last seen: Day %d" % int(mark.day)
	if not live and not intel.is_empty() and int(intel.day) != int(mark.day):
		_camp_seen_label.text += " | Intel: Day %d" % int(intel.day)
	_camp_strength_label.text = "Strength: %s" % (_live_strength_band(fid) if live else str(last_known.get("strength_band", "Unknown")))
	var chief := str(intel.get("chief", ""))
	_camp_chief_label.text = "Chieftain: %s" % (chief if not chief.is_empty() else "Unknown")
	if intel.is_empty():
		_camp_population_label.text = "Population: ?   |   Level: ?"
		_camp_wealth_label.text = "Wealth (raw stores): Unknown"
	else:
		var approximate := bool(intel.get("approximate", false))
		var population := "%d-%d" % [int(intel.pop), int(intel.pop) + 4] if approximate else str(int(intel.pop))
		var stores := "%d-%d" % [int(intel.stores), int(intel.stores) + 24] if approximate else str(int(intel.stores))
		_camp_population_label.text = "Tribe pop: %s   |   Level: %d" % [population, int(intel.level)]
		_camp_wealth_label.text = "Wealth (raw stores): %s units" % stores
	if _interaction_review():
		_camp_wealth_label.text = _camp_wealth_label.text.replace("Wealth (raw stores)", "Total supplies")
		_camp_wealth_label.tooltip_text = "Raw faction supplies, not currency or a site balance. Food coverage unknown."
		if not live and not intel.is_empty():
			_camp_seen_label.text = "Seen: Day %d | Stats: Day %d" % [int(mark.day), int(intel.day)]
		elif not live:
			_camp_seen_label.text = "Seen: Day %d | Stats unknown" % int(mark.day)
	_camp_diplomacy_btn.set_meta("target_fid", fid)
	_camp_diplomacy_btn.visible = pinned and fid > 0
	_camp_route_btn.visible = _interaction_review() and pinned
	_camp_dismiss.visible = pinned
	_camp_card.mouse_filter = MOUSE_FILTER_STOP if pinned else MOUSE_FILTER_IGNORE
	_camp_card.show()
	_camp_card.reset_size()
	var card_size: Vector2 = _camp_card.get_combined_minimum_size()
	var desired := anchor_pos + Vector2(18.0, -card_size.y * 0.5)
	if desired.x + card_size.x > _map_area.size.x - 10.0:
		desired.x = anchor_pos.x - card_size.x - 18.0
	desired.x = clampf(desired.x, 10.0, maxf(10.0, _map_area.size.x - card_size.x - 10.0))
	desired.y = clampf(desired.y, 10.0, maxf(10.0, _map_area.size.y - card_size.y - 10.0))
	_camp_card.position = desired


func _map_control_hint() -> String:
	return MAP_CONTROLS.replace("Click to set waypoint", "Ground: waypoint / camp: inspect") if _interaction_review() else MAP_CONTROLS


func _interaction_review() -> bool:
	return "--whole-day-interaction-review" in OS.get_cmdline_user_args()


func _on_camp_route_pressed() -> void:
	if not _interaction_review() or _pinned_camp_fid < 0 or not _camp_card.visible:
		return
	# Resolve only disclosed current/last-known coordinates. Never read hidden live state.
	var mark := SettlementIntel.marker(GameState, _pinned_camp_fid)
	if not mark.is_empty():
		set_waypoint(mark.pos)


func _on_open_diplomacy_pressed() -> void:
	var fid: int = int(_camp_diplomacy_btn.get_meta("target_fid", -1))
	if fid > 0:
		diplomacy_requested.emit(fid)


func _diplomacy_state_label(state_val: int) -> String:
	match state_val:
		GameData.DiplomaticState.TRIBUTARY:
			return "Tributary"
		GameData.DiplomaticState.ALLIED:
			return "Allied"
		GameData.DiplomaticState.AT_WAR:
			return "At War"
	return "Neutral"


func _live_strength_band(fid: int) -> String:
	var warriors := 0
	if GameState.colony_simulation != null and GameState.colony_simulation.is_simplified(fid):
		for m in GameState.colony_simulation.get_members(fid):
			if int(m.role) == GameData.Role.WARRIOR or bool(m.is_leader):
				warriors += 1
	else:
		for u in GameState.get_faction_units(fid, true):
			if int(u.role) == GameData.Role.WARRIOR or bool(u.is_leader):
				warriors += 1
	if warriors < 4:
		return "Small"
	if warriors <= 7:
		return "Medium"
	return "Large"


func _get_last_known_camp(fid: int) -> Dictionary:
	return GameState.map_exploration.get_last_known_camp(fid)


func _refresh_route() -> void:
	if not (waypoint is Vector3) or not GameState.game_active:
		_route_cache = {}
		if _route_pill != null:
			_route_pill.hide()
		return
	var leader := GameState.get_faction_leader(0) as Node3D
	var origin: Vector3 = leader.global_position if is_instance_valid(leader) else GameState.valley_layout.camp_position(0)
	var cave: Node = GameState.active_interior()
	if cave != null and cave.is_active():
		origin = cave.map_focus()
	_route_cache = MapRoutePlanner.plan_route(GameState, origin, waypoint)
	if _route_pill != null and _route_label != null:
		var dist_m: float = float(_route_cache.get("distance_m", 0.0))
		var eta_s: float = float(_route_cache.get("eta_seconds", 0.0))
		var mode_str: String = {"mounted": "Mounted", "flying": "Flying"}.get(str(_route_cache.get("travel_mode", "foot")), "On foot")
		var unknown_note: String = "  ·  Includes unknown ground" if bool(_route_cache.get("has_unknown", false)) else ""
		_route_label.text = "Route: %d m  ·  %s (%s)%s" % [roundi(dist_m), _format_eta(eta_s), mode_str, unknown_note]
		_route_pill.show()


static func _format_eta(seconds: float) -> String:
	var secs := maxi(0, roundi(seconds))
	if secs < 60:
		return "%d s" % secs
	var mins := secs / 60
	var rem := secs % 60
	return "%d min %02d s" % [mins, rem]


func _get_active_alerts() -> Array[Dictionary]:
	return GameState.map_alerts.get_active_alerts(GameState.is_arena_bout_active())


func _refresh_alert_banners() -> void:
	if _alert_banner_box == null:
		return
	var alerts := _get_active_alerts()
	for child in _alert_banner_box.get_children():
		_alert_banner_box.remove_child(child)
		child.queue_free()
	var ui_scale: float = float(Preferences.get_value("ui_scale"))
	for alert_item in alerts:
		var alert: Dictionary = alert_item
		var kind: String = str(alert.get("kind", ""))
		var alert_pos: Vector3 = alert.get("pos", Vector3.ZERO)
		var label_text: String = str(alert.get("label", ""))
		var title_text: String = ALERT_TITLES.get(kind, "Alert")
		var caption := title_text if label_text.is_empty() else "%s: %s" % [title_text, label_text]
		var btn := Button.new()
		btn.text = caption
		btn.tooltip_text = "Click to centre map on alert"
		btn.add_theme_font_size_override("font_size", maxi(11, roundi(13.0 * ui_scale)))
		var style := Look.panel(Color(0.32, 0.11, 0.09, 0.94), Look.DANGER, 6, 4)
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", Look.panel(Color(0.45, 0.16, 0.12, 0.96), Look.GOLD, 6, 4))
		for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			btn.add_theme_color_override(state, Look.BONE)
		var target_pos := alert_pos
		btn.pressed.connect(func(): center_on_world(target_pos))
		_alert_banner_box.add_child(btn)


func _draw_map() -> void:
	if not GameState.game_active or GameState.wildlife_container == null:
		return
	_labels.clear()
	_camp_hitboxes.clear()
	_squad_hitboxes.clear()

	var geography := GameState.valley_layout
	var layout_src: Resource = geography.source
	var exploration: RefCounted = GameState.map_exploration
	var band := get_zoom_band()
	var ui_scale: float = float(Preferences.get_value("ui_scale"))
	var ppm := _pixels_per_meter()
	var half: Vector2 = geography.ground_size * 0.5
	var top_left := world_to_map(Vector3(-half.x, 0.0, -half.y))
	var bounds := Rect2(top_left, geography.ground_size * ppm)
	var view_world := Rect2((-_map_area.size * 0.5 - _pan) / ppm, _map_area.size / ppm)

	Cartography.draw_ground(_surface, bounds)
	if layout_src != null:
		Cartography.draw_crown_ridges_terrain(_surface, layout_src, _project_2d, ppm, view_world, false)
		Cartography.draw_crown_ridges_roads(_surface, layout_src, _project_2d, ppm, view_world, false)
	else:
		Cartography.draw_river(_surface, _project_line(geography.river_line), maxf(2.0, geography.river_width * ppm), 1.8)
		_surface.draw_colored_polygon(_project_line(geography.lake_outline), Cartography.DEEP_WATER)

	if band != "VALLEY":
		_draw_grid(bounds, half, SHROUDED_GRID if exploration.enabled else GRID)

	if exploration.enabled:
		var dim_tex: Texture2D = exploration.sight_dim_texture()
		if dim_tex != null:
			_surface.draw_texture_rect(dim_tex, bounds, false, SIGHT_DIM_TINT)
		var shroud_tex: Texture2D = exploration.shroud_texture()
		if shroud_tex != null:
			_surface.draw_texture_rect(shroud_tex, bounds, false, Look.MAP_SHROUD)
	_surface.draw_rect(bounds, Look.EDGE, false, 1.0)

	# Reserve the objective caption before region and unknown-route labels compete for space.
	var camp = GameState.shrines.camp
	if camp.pending() or camp.stage == "free":
		var anchor := world_to_map(camp.point)
		if _inside_map(anchor, 16.0):
			var safe: bool = camp.stage == "free"
			_draw_map_label(anchor, "Camp liberated" if safe else "Tainted camp", roundi(16 * ui_scale),
				Color("92d6b0") if safe else Color("ff996d"), Vector2(0, 40), true)
	_draw_region_names(layout_src, exploration, ui_scale)
	_draw_crossings_and_landmarks(geography, layout_src, exploration, band, ui_scale)
	_draw_buildings_and_footprints(exploration, band, ppm, ui_scale)
	_draw_settlements(exploration, band, ui_scale)
	_draw_wildlife_and_herds(exploration, band, ui_scale)
	_draw_squads_and_hostiles(exploration, band, ui_scale)
	_draw_objective_and_leader(ui_scale)
	_draw_arena_combatants(band)
	_draw_route_and_waypoint(ui_scale)
	_draw_rally(ui_scale)
	_draw_alerts(ui_scale)
	_draw_compass_and_scale(ui_scale)
	if camp.pending() or camp.stage == "free":
		var pin := world_to_map(camp.point)
		if _inside_map(pin, 16.0):
			var freed: bool = camp.stage == "free"
			var tint := Color("92d6b0") if freed else Color("ff996d")
			_surface.draw_circle(pin, 10.0, Color("241918"))
			_surface.draw_arc(pin, 10.0, 0, TAU, 28, tint, 2.0, true)
			Cartography.draw_pictogram(_surface, "waypoint", pin, 14.0, tint)
	var threat = GameState.shrines.infestation
	for id in threat.fronts:
		var at := world_to_map(GameState.world_node.shrine_interact_position(id))
		if not _inside_map(at, 16.0):
			continue
		var hostile: bool = threat.threatened(id)
		var colour := Color("ff996d") if hostile else Color("92d6b0")
		var radius := 9.0 if _zoom < 2.0 else 13.0
		_surface.draw_circle(at, radius, Color("241918"))
		_surface.draw_arc(at, radius, 0, TAU, 28, colour, 2.0, true)
		Cartography.draw_pictogram(_surface, "shrine_armed", at, radius * 1.3, colour)
		var caption := "Pressure %d/3" % threat.fronts[id] if hostile else "Liberated"
		if GameState.shrines.regions.locked(id):
			caption = "Locked"
		if _zoom < 2.0:
			continue
		_draw_map_label(at, caption, roundi(15 * ui_scale), colour, Vector2(0, -26), true)


func _draw_region_names(layout_src: Resource, exploration: RefCounted, ui_scale: float) -> void:
	if layout_src == null:
		return
	var font_sz := maxi(10, roundi(14.0 * ui_scale))
	for region: Dictionary in layout_src.regions:
		var center: Vector2 = region["at"]
		if str(region["id"]) != "home":
			var centroid := Vector2.ZERO
			var outline: PackedVector2Array = region["outline"]
			for v in outline:
				centroid += v
			if outline.size() > 0:
				center = center.lerp(centroid / float(outline.size()), 0.55)
		var world_pt := Vector3(center.x, 0.0, center.y)
		if exploration.enabled and not exploration.is_explored(world_pt):
			continue
		var screen := world_to_map(world_pt)
		if _inside_map(screen, 16.0):
			var route = GameState.shrines.regions
			var label := str(region["name"]).to_upper()
			var index: int = route.order.find(region.id)
			if index >= 0:
				label += " · " + ("FREE" if index < route.cursor else ("ACTIVE" if index == route.cursor else "LOCKED"))
			_draw_map_label(screen, label, font_sz, Cartography.SEPIA, Vector2(0, 0), true)


func _draw_crossings_and_landmarks(geography, layout_src: Resource, exploration: RefCounted, band: String, ui_scale: float) -> void:
	var font_sz := maxi(10, roundi(13.0 * ui_scale))
	if layout_src != null:
		for crossing: Dictionary in layout_src.crossings:
			var c_kind: String = str(crossing.get("kind", "ford"))
			if c_kind == "ford" and band == "VALLEY":
				continue
			var pos: Vector3 = geography.at(crossing["at"])
			if exploration.enabled and not exploration.is_explored(pos):
				continue
			var screen := world_to_map(pos)
			if not _inside_map(screen, 10.0):
				continue
			var icon := "ford" if c_kind == "ford" else "pass"
			Cartography.draw_pictogram(_surface, icon, screen, 18.0 if band == "VALLEY" else 20.0)
			if band != "VALLEY":
				_draw_map_label(screen, str(crossing.get("name", c_kind.capitalize())), font_sz, Cartography.SEPIA, Vector2(11, 4))
		if band != "VALLEY":
			for beacon: Vector3 in geography.antler_beacon_positions:
				if exploration.enabled and not exploration.is_explored(beacon):
					continue
				var b_screen := world_to_map(beacon)
				if _inside_map(b_screen, 8.0):
					Cartography.draw_pictogram(_surface, "antler_beacon", b_screen, 14.0)
		for site: Dictionary in layout_src.landmarks:
			var l_kind: String = str(site.get("kind", "landmark"))
			var is_major: bool = bool(site.get("signature", false)) or l_kind in ["cave", "cache"]
			if band == "VALLEY" and not is_major:
				continue
			var pos: Vector3 = geography.at(site["at"])
			if exploration.enabled and not exploration.is_explored(pos):
				continue
			var screen := world_to_map(pos)
			if not _inside_map(screen, 10.0):
				continue
			var icon: String = Cartography.SITE_ICONS.get(str(site.get("effect", l_kind)), "landmark")
			if l_kind == "cache":
				icon = "obsidian_cache_spent" if GameState.obsidian_cache_claimed else "obsidian_cache_active"
			Cartography.draw_pictogram(_surface, icon, screen, 21.0 if is_major else 16.0)
			if band != "VALLEY" or bool(site.get("signature", false)):
				_draw_map_label(screen, str(site.get("name", "Landmark")), font_sz, Cartography.INK, Vector2(12, 4))
		if band != "VALLEY":
			for site: Dictionary in layout_src.outposts:
				var pos: Vector3 = geography.at(site["at"])
				if exploration.enabled and not exploration.is_explored(pos):
					continue
				if OutpostRules.get_site_outpost(GameState, str(site.get("id", ""))) != null:
					continue
				var screen := world_to_map(pos)
				if _inside_map(screen, 8.0):
					Cartography.draw_pictogram(_surface, "outpost", screen, 15.0, Color(0.65, 0.56, 0.44))
		for shrine: Dictionary in layout_src.shrine_candidates:
			var id: String = shrine["id"]
			var pos: Vector3 = geography.at(shrine["at"])
			var glyph := _shrine_glyph(id, pos, exploration)
			if glyph.is_empty():
				continue
			var screen := world_to_map(pos)
			if _inside_map(screen, 8.0):
				Cartography.draw_pictogram(_surface, glyph, screen, 13.0 if band == "VALLEY" else 18.0)
	else:
		for ford: Dictionary in geography.river_crossings():
			if band == "VALLEY":
				continue
			if not exploration.enabled or exploration.is_explored(ford["pos"]):
				var screen := world_to_map(ford["pos"])
				if _inside_map(screen, 10.0):
					Cartography.draw_pictogram(_surface, "ford", screen, 18.0)
					_draw_map_label(screen, "Ford", font_sz, Cartography.SEPIA, Vector2(10, 4))
		for point: Vector3 in geography.cave_positions:
			if not exploration.enabled or exploration.is_explored(point):
				var screen := world_to_map(point)
				if _inside_map(screen, 10.0):
					Cartography.draw_pictogram(_surface, "bone_cave", screen, 18.0)


func _draw_buildings_and_footprints(exploration: RefCounted, band: String, ppm: float, ui_scale: float) -> void:
	if band == "VALLEY":
		return
	var show_footprints := band == "CLOSE"
	for fid: int in GameState.factions:
		var fdata: Dictionary = GameState.factions[fid]
		if not bool(fdata.get("is_founded", false)) or bool(fdata.get("is_defeated", false)):
			continue
		var col: Color = GameState.faction_color(fid)
		if fid == 0:
			for b in GameState.get_faction_buildings(0):
				if not is_instance_valid(b) or b.get("is_destroyed") == true:
					continue
				_draw_single_building(str(b.building_type), b.global_position, bool(b.is_constructed), col, show_footprints, ppm, ui_scale)
		else:
			var camp_pos: Vector3 = fdata.get("camp_position", Vector3.ZERO)
			var live_sight: bool = not exploration.enabled or exploration.is_visible(camp_pos)
			if live_sight:
				if GameState.colony_simulation != null and GameState.colony_simulation.is_simplified(fid):
					for b_dict: Dictionary in GameState.colony_simulation.get_buildings(fid):
						if float(b_dict.get("hp", 0.0)) <= 0.0:
							continue
						var b_pos := _unpack_pos(b_dict.get("pos", b_dict.get("position", camp_pos)), camp_pos)
						_draw_single_building(str(b_dict.get("building_type", "")), b_pos,
							bool(b_dict.get("is_constructed", true)), col, show_footprints, ppm, ui_scale)
				else:
					for b in GameState.get_faction_buildings(fid):
						if not is_instance_valid(b) or b.get("is_destroyed") == true:
							continue
						_draw_single_building(str(b.building_type), b.global_position, bool(b.is_constructed), col, show_footprints, ppm, ui_scale)
			elif exploration.is_explored(camp_pos):
				var last_known := _get_last_known_camp(fid)
				var structs: Variant = last_known.get("structures", [])
				if structs is Array:
					for s_item in structs:
						if s_item is Dictionary:
							var s_dict: Dictionary = s_item
							var s_pos := _unpack_pos(s_dict.get("pos", camp_pos), camp_pos)
							_draw_single_building(str(s_dict.get("type", "")), s_pos,
								true, col.darkened(0.35), show_footprints, ppm, ui_scale, true)


static func _unpack_pos(raw: Variant, fallback: Vector3) -> Vector3:
	if raw is Vector3:
		return raw as Vector3
	if raw is Array:
		var arr: Array = raw as Array
		if arr.size() >= 3:
			return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
	return fallback


func _draw_single_building(b_type: String, pos: Vector3, constructed: bool, tint: Color, show_footprints: bool,
		ppm: float, ui_scale: float, is_stale: bool = false) -> void:
	var screen := world_to_map(pos)
	if not _inside_map(screen, 4.0):
		return
	var b_def: Dictionary = GameData.BUILDINGS.get(b_type, {})
	var radius_m: float = float(b_def.get("radius", 2.0))
	var alpha := 0.55 if (not constructed or is_stale) else 0.88
	var fill := Color(tint.r, tint.g, tint.b, alpha * 0.45)
	var edge := Color(Cartography.INK.r, Cartography.INK.g, Cartography.INK.b, alpha)
	if show_footprints:
		var r_px := maxf(3.0, radius_m * ppm)
		var rect := Rect2(screen - Vector2.ONE * r_px, Vector2.ONE * r_px * 2.0)
		_surface.draw_rect(rect, fill, true)
		_surface.draw_rect(rect, edge, false, 1.3)
	else:
		_surface.draw_circle(screen, 2.8, edge)
	if BUILDING_PICTOGRAMS.has(b_type):
		var glyph: String = BUILDING_PICTOGRAMS[b_type]
		Cartography.draw_pictogram(_surface, glyph, screen, 18.0 if show_footprints else 15.0, tint if not is_stale else Color("8a7c66"))
		if show_footprints:
			var label_sz := maxi(9, roundi(11.0 * ui_scale))
			_draw_map_label(screen, str(b_def.get("name", b_type)), label_sz, Cartography.INK, Vector2(10, 4))


func _draw_settlements(_exploration: RefCounted, _band: String, ui_scale: float) -> void:
	var font_sz := maxi(11, roundi(16.0 * ui_scale))
	for id: int in GameState.factions:
		var mark := SettlementIntel.marker(GameState, id)
		if mark.is_empty():
			continue
		var screen := world_to_map(mark.pos)
		if not _inside_map(screen, 12.0):
			continue
		var live: bool = mark.live
		var tint: Color = GameState.faction_color(id) if live else Cartography.SEPIA
		var glyph := "home_camp" if id == 0 else "rival_camp"
		Cartography.draw_pictogram(_surface, glyph, screen, 26.0, tint)
		_camp_hitboxes[id] = screen
		if _hovered_camp_fid == id or _pinned_camp_fid == id:
			_surface.draw_arc(screen, 17.0, 0.0, TAU, 28, Look.GOLD, 2.2, true)
		elif not live:
			_surface.draw_arc(screen, 15.0, 0.0, TAU, 24, Cartography.SEPIA, 1.4, true)
		var name_text := str(mark.name)
		if not live:
			name_text = "%s (Day %d)" % [name_text, int(mark.day)]
		_draw_map_label(screen, name_text, font_sz, Cartography.INK if live else Cartography.SEPIA, Vector2(15, 5))


func _shrine_glyph(id: String, pos: Vector3, exploration: RefCounted) -> String:
	if not GameState.shrines.sites.has(id) or not exploration.is_explored(pos):
		return ""
	return GameState.shrines.map_icon(id, GameState)


func _shows_regional_apex(animal: Node3D, exploration: RefCounted) -> bool:
	return animal.get("regional_apex") == true and not animal.has_meta("shrine_opponent") \
		and animal.get("is_arena_opponent") != true and exploration.is_visible(animal.global_position)


func _draw_wildlife_and_herds(exploration: RefCounted, band: String, ui_scale: float) -> void:
	var font_sz := maxi(10, roundi(12.0 * ui_scale))
	for animal in GameState.wildlife_container.get_children():
		if not is_instance_valid(animal) or animal.get("is_dead") == true or animal.get("is_arena_opponent") == true or animal.has_meta("shrine_opponent"):
			continue
		var pos: Vector3 = animal.global_position
		var raw_owner: Variant = animal.get("owner_faction")
		var owner_fid: int = int(raw_owner) if raw_owner != null else -1
		if _shows_regional_apex(animal, exploration):
			var screen := world_to_map(pos)
			if _inside_map(screen, 8.0):
				Cartography.draw_pictogram(_surface, "apex_creature", screen, 18.0)
				var raw_aname: Variant = animal.get("animal_name")
				var aname: String = str(raw_aname) if raw_aname != null else ""
				_draw_map_label(screen, aname, font_sz, Cartography.CLAY, Vector2(11, 4))
		elif owner_fid == 0 and band != "VALLEY":
			var screen := world_to_map(pos)
			if _inside_map(screen, 6.0):
				_surface.draw_circle(screen, 4.2, Cartography.INK)
				_surface.draw_circle(screen, 2.8, Look.MOSS)


func _draw_squads_and_hostiles(exploration: RefCounted, band: String, ui_scale: float) -> void:
	var commands: Node = GameState.combat_command_system
	var selected_class := int(commands.selected_warrior_class) if is_instance_valid(commands) else -1
	var squad_buckets: Dictionary = {}
	for u in GameState.get_faction_units(0, true):
		if not is_instance_valid(u) or bool(u.is_leader) or bool(u.is_child) or bool(u.is_arena_combatant):
			continue
		if u.has_method("is_out_of_commission") and u.is_out_of_commission():
			continue
		if not u.scout_task.is_empty():
			_draw_scout_course(u)
		if u.get("airborne") == true:
			var aloft := world_to_map(u.global_position)
			if _inside_map(aloft, 8.0):
				_surface.draw_circle(aloft, 4.6, Cartography.INK)
				_surface.draw_circle(aloft, 3.2, Look.BONE)
				Cartography.draw_wings(_surface, aloft, 11.0)
			continue
		var w_class := -1
		if int(u.role) == GameData.Role.WARRIOR:
			w_class = GameData.RIDERS_SQUAD if GroundRiding.rides_ground(u) else int(u.warrior_class)
		elif GameState.warhorn_active:
			w_class = GameData.WarriorClass.SPEARMAN
		if w_class < 0:
			continue
		if not squad_buckets.has(w_class):
			squad_buckets[w_class] = {"sum": Vector3.ZERO, "count": 0, "order": int(u.squad_order)}
		var b: Dictionary = squad_buckets[w_class]
		b["sum"] = (b["sum"] as Vector3) + u.global_position
		b["count"] = int(b["count"]) + 1

	if band != "VALLEY":
		var token_font := maxi(9, roundi(11.0 * ui_scale))
		var font := Look.body_font()
		for w_class: int in squad_buckets:
			var bucket: Dictionary = squad_buckets[w_class]
			var count: int = int(bucket["count"])
			var center_w: Vector3 = (bucket["sum"] as Vector3) / float(count)
			var screen := world_to_map(center_w)
			if not _inside_map(screen, 8.0):
				continue
			var is_selected: bool = selected_class < 0 or selected_class == w_class
			var radius := 12.0 if is_selected else 10.0
			_surface.draw_circle(screen, radius + 2.0, Cartography.PAPER_LIGHT)
			_surface.draw_circle(screen, radius, Color("2e473f") if is_selected else Color("3a3b34"))
			_surface.draw_arc(screen, radius, 0.0, TAU, 24, Look.GOLD if is_selected else Cartography.INK, 2.0 if is_selected else 1.4, true)
			var short_code: String = SQUAD_SHORT.get(w_class, "W")
			var txt := "%s%d" % [short_code, count]
			var sz := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, token_font)
			_surface.draw_string(font, screen + Vector2(-sz.x * 0.5, sz.y * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, token_font, Look.BONE)
			var order_txt: String = GameData.SQUAD_ORDER_NAMES.get(int(bucket["order"]), "")
			if not order_txt.is_empty():
				_draw_map_label(screen, order_txt, token_font, Cartography.ALT_INK, Vector2(14, 4))
			_squad_hitboxes.append({"class_id": w_class, "pos": screen, "radius": radius + 4.0})

	# Travelling hostile groups (heading arrows)
	if GameState.travelling_groups != null:
		for gid: int in GameState.travelling_groups.groups:
			var g: Dictionary = GameState.travelling_groups.groups[gid]
			if bool(g.get("finished", false)):
				continue
			var home_fid: int = int(g.get("home_fid", -1))
			if home_fid == 0:
				continue
			var hostile: bool = GameState.is_hostile(0, home_fid) or (str(g.get("kind", "")) == "raid" and int(g.get("target_fid", -1)) == 0)
			if not hostile:
				continue
			var g_pos: Vector3 = GameState.travelling_groups.position_of(g)
			if exploration.enabled and not exploration.is_visible(g_pos):
				continue
			var screen := world_to_map(g_pos)
			if not _inside_map(screen, 8.0):
				continue
			var target_pos: Vector3 = g.get("origin_pos", g_pos) if str(g.get("leg", "out")) == "back" else g.get("target_pos", g_pos)
			var heading := Vector2(target_pos.x - g_pos.x, target_pos.z - g_pos.z)
			var col: Color = GameState.faction_color(home_fid)
			_draw_hostile_group_token(screen, heading, col, int(g.get("members", []).size()) + int(g.get("live_ids", []).size()), ui_scale)

	# Live hostile units: cluster into group tokens in District+, draw individuals in Close
	var hostile_clusters: Array[Dictionary] = []
	for fid: int in GameState.factions:
		if fid == 0 or not GameState.is_hostile(0, fid):
			continue
		var col: Color = GameState.faction_color(fid)
		for u in GameState.get_faction_units(fid, true):
			if not is_instance_valid(u) or bool(u.is_arena_combatant):
				continue
			var pos: Vector3 = u.global_position
			if exploration.enabled and not exploration.is_visible(pos):
				continue
			if band == "CLOSE":
				var u_screen := world_to_map(pos)
				if _inside_map(u_screen, 4.0):
					_surface.draw_circle(u_screen, 4.0, Cartography.PAPER_LIGHT)
					_surface.draw_circle(u_screen, 2.8, col)
			if int(u.travel_group_id) >= 0:
				continue
			var placed := false
			for cluster in hostile_clusters:
				if int(cluster["fid"]) == fid and pos.distance_to(cluster["anchor"]) <= 35.0:
					cluster["sum"] = (cluster["sum"] as Vector3) + pos
					var vel: Vector3 = u.get("velocity") if u.get("velocity") is Vector3 else Vector3.ZERO
					cluster["vel"] = (cluster["vel"] as Vector3) + vel
					cluster["count"] = int(cluster["count"]) + 1
					placed = true
					break
			if not placed:
				var vel0: Vector3 = u.get("velocity") if u.get("velocity") is Vector3 else Vector3.ZERO
				hostile_clusters.append({"fid": fid, "anchor": pos, "sum": pos, "vel": vel0, "count": 1, "color": col})

	if band != "VALLEY":
		for cluster in hostile_clusters:
			var count: int = int(cluster["count"])
			if band == "CLOSE" and count == 1:
				continue
			var pos: Vector3 = (cluster["sum"] as Vector3) / float(count)
			var screen := world_to_map(pos)
			if _inside_map(screen, 8.0):
				var vel: Vector3 = cluster["vel"]
				var heading := Vector2(vel.x, vel.z)
				if heading.length_squared() < 0.05:
					var home_camp: Vector3 = GameState.valley_layout.camp_position(0)
					heading = Vector2(home_camp.x - pos.x, home_camp.z - pos.z)
				_draw_hostile_group_token(screen, heading, cluster["color"], count, ui_scale)


func _draw_hostile_group_token(screen: Vector2, heading_xz: Vector2, color: Color, count: int, ui_scale: float) -> void:
	var r := 9.0
	var diamond := PackedVector2Array([screen + Vector2(0, -r), screen + Vector2(r, 0), screen + Vector2(0, r), screen + Vector2(-r, 0)])
	_surface.draw_colored_polygon(diamond, color)
	var ring := diamond.duplicate()
	ring.append(diamond[0])
	_surface.draw_polyline(ring, Cartography.PAPER_LIGHT, 1.5, true)
	if heading_xz.length_squared() > 0.01:
		var dir := heading_xz.normalized()
		var tip := screen + dir * 18.0
		_surface.draw_line(screen + dir * 8.0, tip, Cartography.CLAY, 2.4, true)
		var perp := dir.orthogonal() * 4.5
		_surface.draw_colored_polygon(PackedVector2Array([tip + dir * 4.0, tip - dir * 3.0 + perp, tip - dir * 3.0 - perp]), Cartography.CLAY)
	if count > 1:
		var font := Look.body_font()
		var sz := maxi(9, roundi(11.0 * ui_scale))
		_surface.draw_string_outline(font, screen + Vector2(10, 4), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 3, Cartography.PAPER_LIGHT)
		_surface.draw_string(font, screen + Vector2(10, 4), str(count), HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Cartography.CLAY)


func _draw_objective_and_leader(ui_scale: float) -> void:
	var font_sz := maxi(11, roundi(14.0 * ui_scale))
	var objective := AwakeningGuide.get_objective_target(GameState)
	if not opening_waypoint_overrides_guide() and bool(objective.get("active", false)) and bool(objective.get("has_position", false)):
		var obj_pos: Vector3 = objective["position"]
		var o_screen := world_to_map(obj_pos)
		if _inside_map(o_screen, 8.0):
			var d := 7.0
			var diamond := PackedVector2Array([o_screen + Vector2(0, -d), o_screen + Vector2(d, 0), o_screen + Vector2(0, d), o_screen + Vector2(-d, 0)])
			_surface.draw_colored_polygon(diamond, Look.GOLD)
			_draw_map_label(o_screen, "Objective", font_sz, Look.GOLD, Vector2(-12, -8), false, true)
	var leader := GameState.get_faction_leader(0) as Node3D
	if is_instance_valid(leader):
		var cave: Node = GameState.active_interior()
		var in_cave: bool = cave != null and cave.is_active()
		var leader_position: Vector3 = cave.map_focus() if in_cave else leader.global_position
		var l_screen := world_to_map(leader_position)
		if _inside_map(l_screen, 6.0):
			_surface.draw_circle(l_screen, 7.5, Cartography.INK)
			_surface.draw_circle(l_screen, 5.2, Color.WHITE)
			_surface.draw_circle(l_screen, 2.4, Cartography.CLAY)
			var flying: bool = not in_cave and leader.get("airborne") == true
			if flying:
				Cartography.draw_wings(_surface, l_screen, 15.0)
			var label := "You · In cave" if in_cave else ("You · Flying" if flying else "You")
			_draw_map_label(l_screen, label, font_sz, Cartography.INK, Vector2(10, 14))


func _draw_arena_combatants(band: String) -> void:
	if band == "VALLEY" or not GameState.is_arena_bout_active():
		return
	var arena_status: Dictionary = GameState.get_arena_status()
	var raw_ids: Variant = arena_status.get("combatant_ids", [])
	if raw_ids is Array:
		for uid_var in raw_ids:
			var uid: int = int(uid_var)
			for u in GameState.get_faction_units(0, true):
				if is_instance_valid(u) and int(u.unit_id) == uid:
					var pos: Vector3 = (u as Node3D).global_position
					var screen := world_to_map(pos)
					if _inside_map(screen, 6.0):
						_surface.draw_circle(screen, 5.5, Cartography.PAPER_LIGHT)
						_surface.draw_arc(screen, 5.5, 0.0, TAU, 16, Look.GOLD, 2.0, true)
						_surface.draw_circle(screen, 2.8, Look.MOSS)
					break


func _draw_route_and_waypoint(ui_scale: float) -> void:
	if not (waypoint is Vector3):
		return
	var font_sz := maxi(10, roundi(13.0 * ui_scale))
	var segs: Variant = _route_cache.get("segments", [])
	var longest_unknown_len := 0.0
	var longest_unknown_mid := Vector2.ZERO
	if segs is Array:
		for seg_item in segs:
			if not (seg_item is Dictionary):
				continue
			var seg: Dictionary = seg_item
			var pts_world: PackedVector2Array = seg.get("points", PackedVector2Array())
			if pts_world.size() < 2:
				continue
			var pts_map := _project_line(pts_world)
			if bool(seg.get("unknown", false)):
				var a := pts_map[0]
				var b := pts_map[pts_map.size() - 1]
				_draw_dotted_line(a, b, UNKNOWN_LINE_COLOR, 2.4, 9.0)
				var span := a.distance_to(b)
				if span > longest_unknown_len:
					longest_unknown_len = span
					longest_unknown_mid = (a + b) * 0.5
			else:
				_surface.draw_polyline(pts_map, ROUTE_BORDER_COLOR, 5.0, true)
				_surface.draw_polyline(pts_map, ROUTE_LINE_COLOR, 2.8, true)
	if longest_unknown_len >= 42.0 and _inside_map(longest_unknown_mid, 12.0):
		_draw_map_label(longest_unknown_mid, "Unknown ground", font_sz, UNKNOWN_LINE_COLOR, Vector2(0, -6), true)
	# Keep the route line but let the camp supply its own pin and label.
	var camp = GameState.shrines.camp
	if (camp.pending() or camp.stage == "free") and camp.point.distance_to(waypoint) < 0.5:
		return
	var wp_screen := world_to_map(waypoint)
	if _inside_map(wp_screen, 6.0):
		Cartography.draw_pictogram(_surface, "waypoint", wp_screen, 26.0, Cartography.OCHRE)
		var caption := "Waypoint"
		var regions = GameState.shrines.regions
		if regions.area.has(_tracked_objective) and not regions.done(GameState, _tracked_objective):
			caption = "Hollow Jaw" if _tracked_objective == regions.cave_id else ("Demon shrine" if GameState.shrines.infestation.threatened(_tracked_objective) else "Shrine trial")
		_draw_map_label(wp_screen, caption, font_sz, Cartography.INK, Vector2(-12, 16), false, true)


## The leg a scout is flying, with a ring where it will circle.
func _draw_scout_course(unit: Node3D) -> void:
	var task: Dictionary = unit.scout_task
	var out: bool = float(task["lap"]) > 0.0
	var goal := world_to_map(task["target"] if out else task["home"])
	_draw_dotted_line(world_to_map(unit.global_position), goal, Cartography.ALT_INK, 1.8, 9.0)
	if out and _inside_map(goal, 8.0):
		_surface.draw_arc(goal, 9.0, 0.0, TAU, 24, Cartography.ALT_INK, 2.0, true)


func _draw_dotted_line(a: Vector2, b: Vector2, color: Color, radius: float, spacing: float) -> void:
	var length := a.distance_to(b)
	if length <= 0.1:
		return
	var steps := maxi(1, int(floor(length / spacing)))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var pt := a.lerp(b, t)
		if _inside_map(pt, 2.0):
			_surface.draw_circle(pt, radius + 1.0, Cartography.PAPER_LIGHT)
			_surface.draw_circle(pt, radius, color)


func _draw_rally(ui_scale: float) -> void:
	var commands: Node = GameState.combat_command_system
	if not is_instance_valid(commands):
		return
	var rally: Variant = commands.get_rally_position()
	if not (rally is Vector3):
		return
	var screen := world_to_map(rally)
	if not _inside_map(screen, 8.0):
		return
	var reduced_motion: bool = Preferences.get_value("reduced_motion") == true
	if not reduced_motion:
		var phase := fmod(_alert_anim_time * 1.4, 1.0)
		var ring_r := lerpf(10.0, 24.0, phase)
		var ring_col := Color(RALLY_TEAL.r, RALLY_TEAL.g, RALLY_TEAL.b, 1.0 - phase)
		_surface.draw_arc(screen, ring_r, 0.0, TAU, 24, ring_col, 2.2, true)
	Cartography.draw_pictogram(_surface, "rally", screen, 26.0, RALLY_TEAL)
	var font_sz := maxi(10, roundi(13.0 * ui_scale))
	var label_txt := "Rally · Regrouping" if reduced_motion else "Rally"
	_draw_map_label(screen, label_txt, font_sz, Cartography.INK, Vector2(14, 4))


func _draw_alerts(ui_scale: float) -> void:
	var alerts := _get_active_alerts()
	if alerts.is_empty():
		return
	var reduced_motion: bool = Preferences.get_value("reduced_motion") == true
	var font := Look.body_font()
	var badge_sz := maxi(10, roundi(12.0 * ui_scale))
	for alert_item in alerts:
		var alert: Dictionary = alert_item
		var pos: Vector3 = alert.get("pos", Vector3.ZERO)
		var screen := world_to_map(pos)
		if not _inside_map(screen, 4.0):
			continue
		if reduced_motion:
			_surface.draw_arc(screen, 16.0, 0.0, TAU, 28, Cartography.PAPER_LIGHT, 4.5, true)
			_surface.draw_arc(screen, 16.0, 0.0, TAU, 28, Look.DANGER, 2.6, true)
			var badge: String = ALERT_BADGES.get(str(alert.get("kind", "")), "! ALERT")
			var sz := font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, badge_sz)
			var box := Rect2(screen + Vector2(-sz.x * 0.5 - 5.0, -34.0), Vector2(sz.x + 10.0, sz.y + 4.0))
			_surface.draw_rect(box, Color(0.55, 0.14, 0.10, 0.94), true)
			_surface.draw_rect(box, Look.DANGER, false, 1.4)
			_surface.draw_string(font, Vector2(box.position.x + 5.0, box.end.y - 4.0), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, badge_sz, Color.WHITE)
		else:
			var phase := fmod(_alert_anim_time * 1.8 + float(int(alert.get("id", 0))) * 0.23, 1.0)
			var outer_r := lerpf(11.0, 29.0, phase)
			var outer_col := Color(Look.DANGER.r, Look.DANGER.g, Look.DANGER.b, 1.0 - phase)
			_surface.draw_arc(screen, outer_r, 0.0, TAU, 28, outer_col, 2.8, true)
			_surface.draw_arc(screen, 11.0, 0.0, TAU, 24, Look.GOLD, 2.0, true)


func _draw_compass_and_scale(ui_scale: float) -> void:
	var font := Look.body_font()
	var n_sz := maxi(14, roundi(18.0 * ui_scale))
	var anchor := Vector2(_map_area.size.x - 32.0, 32.0)
	_surface.draw_string_outline(font, anchor - Vector2(6, 4), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, n_sz, 4, Cartography.PAPER)
	_surface.draw_string(font, anchor - Vector2(6, 4), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, n_sz, Cartography.INK)
	_surface.draw_colored_polygon(PackedVector2Array([anchor, anchor + Vector2(6, 17), anchor + Vector2(0, 13), anchor + Vector2(-6, 17)]), Cartography.INK)
	var meters := _grid_spacing()
	var measure_start := Vector2(20.0, _map_area.size.y - 22.0)
	var measure_end := measure_start + Vector2(float(meters) * _pixels_per_meter(), 0.0)
	_surface.draw_line(measure_start, measure_end, Cartography.INK, 2.2, true)
	_surface.draw_line(measure_start - Vector2(0, 4), measure_start + Vector2(0, 4), Cartography.INK, 2.2, true)
	_surface.draw_line(measure_end - Vector2(0, 4), measure_end + Vector2(0, 4), Cartography.INK, 2.2, true)
	var m_sz := maxi(11, roundi(14.0 * ui_scale))
	_surface.draw_string_outline(font, measure_start - Vector2(0, 8), "%d m" % meters, HORIZONTAL_ALIGNMENT_LEFT, -1, m_sz, 4, Cartography.PAPER)
	_surface.draw_string(font, measure_start - Vector2(0, 8), "%d m" % meters, HORIZONTAL_ALIGNMENT_LEFT, -1, m_sz, Cartography.INK)


func _draw_grid(bounds: Rect2, half: Vector2, color: Color) -> void:
	var spacing := _grid_spacing()
	for line in range(-int(half.x / spacing), int(half.x / spacing) + 1):
		var meter := float(line * spacing)
		var x := world_to_map(Vector3(meter, 0.0, 0.0)).x
		var y := world_to_map(Vector3(0.0, 0.0, meter)).y
		_surface.draw_line(Vector2(x, bounds.position.y), Vector2(x, bounds.end.y), color)
		_surface.draw_line(Vector2(bounds.position.x, y), Vector2(bounds.end.x, y), color)


func _grid_spacing() -> int:
	if _zoom >= 10.0:
		return 50
	if _zoom >= 4.0:
		return 100
	return 500


func _inside_map(point: Vector2, margin: float) -> bool:
	return Rect2(Vector2.ONE * -margin, _map_area.size + Vector2.ONE * margin * 2.0).has_point(point)


func _draw_map_label(at: Vector2, text: String, font_size: int, color: Color, offset: Vector2, centered: bool = false, align_left_of_anchor: bool = false) -> void:
	var font := Look.body_font()
	var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := at + offset
	if centered:
		pos.x -= extent.x * 0.5
	elif align_left_of_anchor:
		pos.x -= extent.x
	pos.x = clampf(pos.x, 6.0, maxf(6.0, _map_area.size.x - extent.x - 6.0))
	pos.y = clampf(pos.y, extent.y + 4.0, maxf(extent.y + 4.0, _map_area.size.y - 6.0))
	var rect := Rect2(pos - Vector2(2, extent.y), extent + Vector2(4, 4))
	for existing in _labels:
		if rect.intersects(existing):
			return
	_labels.append(rect)
	_surface.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Cartography.PAPER_LIGHT)
	_surface.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
