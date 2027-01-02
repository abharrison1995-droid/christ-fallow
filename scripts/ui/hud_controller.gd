extends Control

const Data = preload("res://scripts/core/game_data.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const HUDPanels = preload("res://scripts/ui/hud_panels.gd")
const HUDDrawers = preload("res://scripts/ui/hud_drawers.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const CampaignOverlays = preload("res://scripts/ui/campaign_overlays.gd")
const Inspector = preload("res://scripts/ui/unit_inspector.gd")
const WorldMap = preload("res://scripts/ui/world_map_overlay.gd")
const WorldPromptsOverlay = preload("res://scripts/ui/world_prompts_overlay.gd")
const WaypointBeacon = preload("res://scripts/core/waypoint_beacon.gd")
const DRAWERS := {
	"BUILD": preload("res://scripts/ui/drawers/build_drawer.gd"),
	"PACK": preload("res://scripts/ui/drawers/pack_drawer.gd"),
	"COLONY": preload("res://scripts/ui/drawers/colony_drawer.gd"),
	"PERKS": preload("res://scripts/ui/drawers/perks_drawer.gd"),
	"RELIGION": preload("res://scripts/ui/drawers/faith_drawer.gd"),
	"DIPLOMACY": preload("res://scripts/ui/drawers/diplomacy_drawer.gd"),
	"MENU": preload("res://scripts/ui/drawers/command_drawer.gd"),
	"PARTY": preload("res://scripts/ui/drawers/party_drawer.gd"),
}

const DRAWER_LINKS := HUDPanels.DRAWER_LINKS
const TRIBE_TABS := ["COLONY", "PACK", "PERKS", "DIPLOMACY", "MENU", "RELIGION"]

var _overlays: Control
var _world_map: WorldMap
var _world_prompts: CanvasLayer = null
var _event_panel: PanelContainer
var _latest_event: Label
var _prev_event: Label
var _event_fade_timer: float = 0.0
var _event_toggle: Button
var _event_expanded := false
var _resource_values: Dictionary = {}
var _popover_resource_values: Dictionary = {}
var _drawer_links: Dictionary = {}
var _drawer_scroll: ScrollContainer
var _drawer_close: Button
var _drawer_views: Dictionary = {}
var _raid_panel: PanelContainer
var _leader_name_label: Label
var _card_count := -2
var _card_weapon := ""
var _weapon_card: PanelContainer
var _ammo_label: Label
var _leader_weapon_label: Label
var _leader_hp_label: Label

var _top_bar: PanelContainer = null
## The bone clock left of the resource and status strips; the only place the HUD shows the time of day.
var _bone_clock: Control = null
var _boss_bar: PanelContainer = null
var boss_bar_actor: Node3D
var _clock_label: Label = null
var _pop_label: Label = null
var _status_pills_bar: HBoxContainer = null
var _weather_pill_btn: Button = null
var _festival_ceremony_btn: Button = null
var _exhaustion_pill: PanelContainer = null
var _exhaustion_pill_lbl: Label = null
var _stealth_pill: PanelContainer = null
var _stockpile_popover: PanelContainer = null
var _stockpile_toggle_btn: Button = null
var _popover_summary_label: Label = null
var _stock_label: Label = null
var _pause_btn: Button = null
var _objective_panel: PanelContainer = null
var _objective_label: Label = null
var _objective_collapse_btn: Button = null
var _objective_collapsed := false
var _grace_label: Label = null

var _shrine_ribbon: PanelContainer = null
var _shrine_title_label: Label = null
var _shrine_detail_label: Label = null
var _shrine_ribbon_timer: float = 0.0

var _tutorial_panel: PanelContainer = null
var _tutorial_title: Label = null
var _tutorial_body: Label = null
var _tutorial_progress: Label = null
var _tutorial_skip: Button = null
var _tutorial_clips: Button = null
## The Waking Hollow's contextual action, the same as the Interact key where the chieftain stands.
var _tutorial_action: Button = null
var _highlighted_hud_tab: String = ""
var _highlight_style: StyleBoxFlat = null

var _build_banner: PanelContainer = null
var _build_banner_label: Label = null
var _flight_banner: PanelContainer
var _flight_banner_label: Label

var _minimap_panel: PanelContainer = null
var _radar_range_btn: Button = null
var _waypoint_pill: PanelContainer = null
var _waypoint_hud_row: HBoxContainer = null
var _waypoint_dist_label: Label = null
var _auto_travel_hud_label: Label = null
var _waypoint_beacon: Node3D = null
var _raid_banner: Label = null
var _raid_banner_timer: float = 0.0

var _log_box: RichTextLabel = null
var _pack_receipt_totals:Dictionary={}
var _pack_receipt_timer:float=0.0
var _pack_alert_timer:float=0.0
var _pack_alert_text:String=""
var _pack_alert_color:Color=Color.WHITE
var _squad_bar: PanelContainer = null
var _vitals_panel: PanelContainer = null
var _warband_panel: PanelContainer = null
var _squad_row: HBoxContainer = null
var _combat_layout_a := "--combat-layout-a" in OS.get_cmdline_user_args()
var _order_strip_open := false
var _party_strip_btn: Button
var _order_strip_btn: Button
var _squad_status: Label
var _squad_btns: Dictionary = {}
var _order_btns: Dictionary = {}
var _fire_btn: Button = null
var _warhorn_btn: Button = null
var _pov_btn: Button = null
var _fp_reticle: Control = null
var _melee_aim_reticle: Control = null
var _leader_hp_bar: Range = null
var _leader_stamina_bar: Range
var _leader_stamina_label: Label
var _mount_stamina_row: HBoxContainer
var _mount_stamina_bar: ProgressBar
var _mount_stamina_label: Label
var _flight_row: HBoxContainer
var _flight_bar: ProgressBar
var _flight_label: Label
var _leader_wound_readout: TextureRect
var _blessing_label: Label = null
var _javelin_label: Label
var _mobility_label: Label
## The hairline ticks under the roll hint (cooldown) and the throw hint (Hunting Bow pull).
var _roll_tick: Control
var _bow_tick: Control

var _build_hidden: Array[Control] = []
## HUD panels a modal (Pause, Settings, dialogue, report, Conquest, results) hid; owner decision 3 (Job 36).
var _modal_hidden: Array[Control] = []
var _modal_focus := false
var _drawer_panel: PanelContainer = null
var _drawer_title: Label = null
var _drawer_content: VBoxContainer = null
## Top-level navigation bar shown inside the unified Tribe Hub (Colony, Perks, Diplomacy, Warband).
var _tribe_nav_bar: HBoxContainer = null
var _tribe_nav_links: Dictionary = {}
var _last_tribe_tab: String = "COLONY"
var _was_world_input_blocked := false
## The Build skin's header pieces (build_skin.gd); hidden while any other drawer is open.
var _drawer_mark: TextureRect = null
var _drawer_subtitle: Label = null
var _drawer_rule: TextureRect = null
var _drawer_separator: HSeparator = null
var _drawer_panel_style: StyleBox = null
## Set by the Build layout: the preview stage height that keeps Place in view at the current panel height.
var _build_stage_height: float = 214.0
var _active_tab: String = ""
## Godot 4.8 emits `resized` while the upper HUD lays itself out, so a nested call would recurse.
var _aligning_upper_hud := false

var _ui_refresh_timer: float = 0.0
var _inspector_panel: PanelContainer = null


func shows_boss_bar_for(actor: Node) -> bool:
	return actor == boss_bar_actor and is_instance_valid(_boss_bar) and _boss_bar.is_visible_in_tree()


func _ready() -> void:
	GameState.hud_controller = self
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = Look.create()
	_overlays = CampaignOverlays.new()
	_world_prompts = WorldPromptsOverlay.new()
	_world_prompts.bind_hud(self)
	add_child(_world_prompts)

	_build_top_bar()
	HUDPanels.build_boss_bar(self)
	_build_tutorial_panel()
	_build_mode_banner()
	HUDPanels.build_flight_banner(self)
	_build_minimap()
	_build_log_panel()
	_build_squad_bar()
	_build_drawer_panel()
	_build_raid_panel()
	HUDPanels.build_fp_reticle(self)
	HUDPanels.build_melee_aim_reticle(self)
	_inspector_panel = Inspector.new()
	add_child(_inspector_panel)
	_inspector_panel.party_return_requested.connect(_return_to_party_roster)
	_world_map = WorldMap.new()
	add_child(_world_map)
	_world_map.close_requested.connect(_close_world_map_with_sfx)
	_world_map.rally_requested.connect(_rally_squad_on_map)
	_world_map.scout_requested.connect(_scout_on_map)
	_world_map.waypoint_changed.connect(_on_world_waypoint_changed)
	_world_map.diplomacy_requested.connect(_on_world_map_diplomacy_requested)
	_world_map.auto_travel_toggled.connect(_on_world_map_auto_travel_toggled)
	_world_map.radar_range_requested.connect(_on_radar_range_pressed)
	if Preferences != null and Preferences.has_signal("changed"):
		Preferences.changed.connect(_on_preferences_changed)
	_overlays.cover_requested.connect(func():
		_dismiss_open_popup()
		close_stockpile_popover()
		close_drawer()
		_set_hud_visible(false)
	)
	_overlays.uncover_requested.connect(activate_campaign)
	_overlays.modal_state_changed.connect(sync_pov_state)
	add_child(_overlays)
	_world_map.visibility_changed.connect(sync_pov_state)
	_drawer_panel.visibility_changed.connect(sync_pov_state)
	_inspector_panel.visibility_changed.connect(sync_pov_state)
	_stockpile_popover.visibility_changed.connect(sync_pov_state)
	resized.connect(_align_upper_hud)
	_top_bar.resized.connect(_align_upper_hud)
	_raid_panel.minimum_size_changed.connect(_align_build_alert)
	_raid_panel.visibility_changed.connect(_align_build_alert)
	_boss_bar.visibility_changed.connect(_align_build_alert)
	_objective_panel.resized.connect(_align_upper_hud)
	_minimap_panel.resized.connect(_align_upper_hud)
	_squad_bar.resized.connect(_align_upper_hud)
	_build_banner.resized.connect(_align_upper_hud)
	_flight_banner.resized.connect(_align_upper_hud)
	_align_upper_hud.call_deferred()

	GameState.resources_changed.connect(_on_resources_changed)
	GameState.time_changed.connect(_on_time_changed)
	GameState.notification_pushed.connect(_on_notification_pushed)
	GameState.raid_alert.connect(_on_raid_alert)
	GameState.diplomacy_changed.connect(_on_diplomacy_changed)
	GameState.religion_changed.connect(_on_religion_changed)
	GameState.progression_changed.connect(_on_progression_changed)
	GameState.arena_state_changed.connect(_on_arena_state_changed)
	GameState.campaign_loaded.connect(_on_campaign_loaded)
	GameState.festival_changed.connect(_on_festival_changed)
	GameState.game_started.connect(clear_campaign)
	if is_instance_valid(GameState.player_controller):
		GameState.player_controller.mount_changed.connect(_update_squad_bar)
	if GameState.combat_command_system != null:
		GameState.combat_command_system.selection_changed.connect(_on_squad_selection_changed)

	_set_hud_visible(false)


func _align_build_alert() -> void:
	if not _active_tab.is_empty():
		_align_upper_hud.call_deferred()


func _align_upper_hud() -> void:
	if _aligning_upper_hud:
		return
	_aligning_upper_hud = true
	HUDPanels.align_upper_hud(self)
	_aligning_upper_hud = false


func _dismiss_open_popup() -> bool:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if _hide_button_popup(focused):
		return true
	for container in [_drawer_panel, _inspector_panel]:
		if not is_instance_valid(container) or not container.visible:
			continue
		for ctrl in container.find_children("*", "OptionButton", true, false):
			if _hide_button_popup(ctrl):
				return true
		for ctrl in container.find_children("*", "MenuButton", true, false):
			if _hide_button_popup(ctrl):
				return true
	return false


func _hide_button_popup(control: Node) -> bool:
	if control is OptionButton:
		var popup: PopupMenu = (control as OptionButton).get_popup()
		if popup != null and popup.visible:
			popup.hide()
			return true
	elif control is MenuButton:
		var popup: PopupMenu = (control as MenuButton).get_popup()
		if popup != null and popup.visible:
			popup.hide()
			return true
	return false


func _input(event: InputEvent) -> void:
	if not GameState.game_active or not event is InputEventKey or not event.pressed:
		return
	var key_event := event as InputEventKey
	var key: int = key_event.keycode
	if is_instance_valid(GameState.arena_intro) or is_instance_valid(GameState.festival_cutscene) or is_instance_valid(GameState.raid_parley_cutscene):
		return
	if _overlays.captures_gameplay_shortcuts():
		if _overlays.handle_dialogue_key(key_event):
			get_viewport().set_input_as_handled()
			return
		if not key_event.echo and key == KEY_ESCAPE and _overlays.dismiss_confirmation():
			get_viewport().set_input_as_handled()
		return
	if _world_map.visible:
		if not key_event.echo:
			if key == KEY_ESCAPE or key == Preferences.get_keybind("world_map"):
				_play_ui_sfx()
				_world_map.close()
				get_viewport().set_input_as_handled()
				return
			if key == Preferences.get_keybind("pause"):
				_world_map.close()
				_overlays.toggle_pause()
				get_viewport().set_input_as_handled()
				return
			if key == Preferences.get_keybind("quicksave"):
				_overlays.save_campaign()
				get_viewport().set_input_as_handled()
				return
			if key == Preferences.get_keybind("quickload"):
				_overlays.quick_load_campaign()
				get_viewport().set_input_as_handled()
				return
			if key == Preferences.get_keybind("command_drawer") and not key_event.shift_pressed and not (key==KEY_TAB and "--whole-day-accessible-return-review" in OS.get_cmdline_user_args()):
				_world_map.close()
				toggle_tribe_menu()
				get_viewport().set_input_as_handled()
				return
		if _world_map.has_method("handle_shortcut") and _world_map.handle_shortcut(key_event):
			get_viewport().set_input_as_handled()
		return
	if key_event.echo:
		return
	if _handle_orders_key(key):
		get_viewport().set_input_as_handled()
		return
	if key == Preferences.get_keybind("pause"):
		_overlays.toggle_pause()
	elif key == KEY_ESCAPE:
		if _overlays.is_pause_visible():
			_overlays.toggle_pause()
		elif _dismiss_open_popup():
			pass
		elif _drawer_panel.visible:
			_play_ui_sfx()
			close_drawer()
		elif is_instance_valid(GameState.player_controller) and GameState.player_controller.is_build_mode:
			GameState.player_controller.exit_build_mode()
		elif is_instance_valid(_stockpile_popover) and _stockpile_popover.visible:
			close_stockpile_popover()
		elif _inspector_panel.visible:
			_inspector_panel.request_close()
		elif not GameState.is_custom_battle() and is_instance_valid(GameState.player_controller) and GameState.player_controller.is_spectating_arena:
			GameState.player_controller.set_arena_spectate(false)
		else:
			_overlays.toggle_pause()
	elif key == Preferences.get_keybind("quicksave"):
		_overlays.save_campaign()
	elif key == Preferences.get_keybind("quickload"):
		_overlays.quick_load_campaign()
	elif _overlays.is_pause_visible():
		return
	elif key == Preferences.get_keybind("world_map"):
		toggle_world_map()
	elif key == Preferences.get_keybind("pack") and not GameState.is_custom_battle():
		toggle_drawer("PACK")
	elif key == Preferences.get_keybind("command_drawer") and not event.shift_pressed:
		toggle_tribe_menu()
	elif key == Preferences.get_keybind("build_drawer"):
		toggle_drawer("BUILD")
	else:
		return
	get_viewport().set_input_as_handled()


func _handle_orders_key(key: int) -> bool:
	if _combat_layout_a or not _can_open_orders():
		return false
	if key == Preferences.get_keybind("orders"):
		toggle_order_strip()
		return true
	if not _order_strip_open:
		return false
	if key == KEY_ESCAPE:
		close_order_strip()
		return true
	if key >= KEY_1 and key <= KEY_5:
		submit_warband_order(HUDDrawers.TACTICAL_ORDER_SPECS[key - KEY_1]["id"])
		return true
	return key == KEY_6 or key == KEY_7 or key == KEY_8


func _can_open_orders() -> bool:
	if GameState.spectating_battle():
		return false
	var player: Node = GameState.player_controller
	return GameState.game_active and not GameState.is_paused and not GameState.campaign_finished \
		and not blocks_world_input() and is_instance_valid(player) and not player.is_build_mode


func toggle_order_strip() -> void:
	if not _combat_layout_a and _can_open_orders():
		_order_strip_open = not _order_strip_open
		HUDPanels.sync_order_strip(self)
		sync_pov_state()
		_update_tutorial_and_banners()


func close_order_strip() -> void:
	if _order_strip_open:
		_order_strip_open = false
		HUDPanels.sync_order_strip(self)
		sync_pov_state()
		_update_tutorial_and_banners()


func submit_warband_order(order: int) -> void:
	if not _can_open_orders() or not (_combat_layout_a or _order_strip_open):
		return
	var commands := GameState.combat_command_system
	if is_instance_valid(commands):
		GameState.order_for_slot(1, order)
	close_order_strip()


func begin_festival_ceremony() -> bool:
	if blocks_world_input() or not GameState.festival_ceremony_reason().is_empty():
		return false
	var pc: Node = GameState.player_controller
	if not is_instance_valid(pc) or pc.is_build_mode or pc.is_spectating_arena:
		return false
	var host := GameState.festival_host()
	if host == null:
		return false
	var ceremony: Node = preload("res://scripts/systems/festival_cutscene.gd").new()
	GameState.world_node.add_child(ceremony)
	if ceremony.start(self, host):
		return true
	GameState.world_node.remove_child(ceremony)
	ceremony.queue_free()
	return false


func try_shrine_interaction(leader: Node3D) -> bool:
	var id: String = GameState.shrines.nearby_armed(GameState, leader)
	if id.is_empty():
		return false
	_overlays.confirm_shrine(id, leader)
	return true


func blocks_world_input() -> bool:
	return is_instance_valid(GameState.arena_intro) or is_instance_valid(GameState.festival_cutscene) or is_instance_valid(GameState.raid_parley_cutscene) or _world_map.visible or _drawer_panel.visible or _overlays.blocks_world_input()


## A DialogueBox over the HUD (the Waking Hollow's captive). Returns the box, or null without overlays.
func open_dialogue(spec: Dictionary) -> Control:
	return _overlays.open_dialogue(spec) if is_instance_valid(_overlays) else null


func dialogue() -> Control:
	return _overlays.dialogue() if is_instance_valid(_overlays) else null


func close_dialogue() -> void:
	if is_instance_valid(_overlays):
		_overlays.close_dialogue()


func camera_pointer_overlay_open() -> bool:
	return blocks_world_input() or _inspector_panel.visible or _order_strip_open \
		or (is_instance_valid(_stockpile_popover) and _stockpile_popover.visible)


func _play_ui_sfx(cue: String = "ui_click") -> void:
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_ui_sfx(cue, 0.04)


func _close_world_map_with_sfx() -> void:
	if _world_map.visible:
		_play_ui_sfx()
	_world_map.close()


func toggle_world_map() -> void:
	if GameState.spectating_battle():
		return
	if is_instance_valid(_overlays) and _overlays.has_method("close_daily_report"):
		_overlays.close_daily_report()
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished or _overlays.blocks_world_input():
		return
	if _world_map.visible:
		_play_ui_sfx()
		_world_map.close()
		return
	_play_ui_sfx()
	_dismiss_open_popup()
	close_stockpile_popover()
	close_drawer()
	_close_inspector()
	_world_map.open()


func get_world_waypoint() -> Variant:
	return _world_map.waypoint if is_instance_valid(_world_map) else null


func clear_world_waypoint() -> void:
	if is_instance_valid(_world_map):
		_world_map.clear_waypoint()


func get_waypoint_beacon() -> Node3D:
	return _waypoint_beacon


func get_radar_widget() -> Control:
	if not is_instance_valid(_minimap_panel):
		return null
	return _minimap_panel.find_child("RadarWidget", true, false) as Control


func sync_auto_travel_state(active: bool) -> void:
	if is_instance_valid(_world_map) and _world_map.has_method("set_auto_travel_state"):
		_world_map.set_auto_travel_state(active)
	HUDPanels.sync_waypoint_hud(self)


func _on_world_waypoint_changed(point: Variant) -> void:
	_sync_waypoint_beacon(0.0)
	HUDPanels.sync_waypoint_hud(self)
	var pc: Node = GameState.player_controller
	if is_instance_valid(pc) and pc.has_method("on_waypoint_changed"):
		pc.on_waypoint_changed(point)
	var radar := get_radar_widget()
	if radar != null:
		radar.queue_redraw()


func _on_world_map_auto_travel_toggled(enabled: bool) -> void:
	var pc: Node = GameState.player_controller
	if is_instance_valid(pc) and pc.has_method("set_auto_travel"):
		pc.set_auto_travel(enabled)
	else:
		sync_auto_travel_state(false)
	HUDPanels.sync_waypoint_hud(self)


func _on_world_map_diplomacy_requested(faction_id: int) -> void:
	if GameState.is_custom_battle():
		return
	if not GameState.game_active or _overlays.blocks_world_input():
		return
	if _world_map.visible:
		_world_map.close()
	_close_inspector()
	_dismiss_open_popup()
	if _drawer_panel.visible and _active_tab != "DIPLOMACY":
		close_drawer()
	if not _drawer_panel.visible:
		_begin_drawer("DIPLOMACY")
	var drawer := _get_or_create_drawer("DIPLOMACY")
	_drawer_title.text = drawer.title
	drawer.show()
	if drawer.has_method("focus_faction"):
		drawer.focus_faction(faction_id)
	elif drawer.has_method("select_faction"):
		drawer.select_faction(faction_id)
		drawer.refresh()
	_drawer_scroll.set_deferred("scroll_vertical", 0)
	_drawer_close.grab_focus()
	_play_ui_sfx("ui_click")
	sync_pov_state()
	if GameState.game_active:
		_update_tutorial_and_banners()


func _ensure_waypoint_beacon() -> void:
	if is_instance_valid(_waypoint_beacon) and _waypoint_beacon.is_inside_tree():
		return
	var host: Node = GameState.world_node if is_instance_valid(GameState.world_node) else null
	if host == null:
		return
	if is_instance_valid(_waypoint_beacon):
		if _waypoint_beacon.get_parent() != null:
			_waypoint_beacon.get_parent().remove_child(_waypoint_beacon)
		host.add_child(_waypoint_beacon)
	else:
		_waypoint_beacon = WaypointBeacon.new()
		host.add_child(_waypoint_beacon)


func _free_waypoint_beacon() -> void:
	if is_instance_valid(_waypoint_beacon):
		if _waypoint_beacon.get_parent() != null:
			_waypoint_beacon.get_parent().remove_child(_waypoint_beacon)
		_waypoint_beacon.queue_free()
	_waypoint_beacon = null


func _sync_waypoint_beacon(delta: float) -> void:
	if is_instance_valid(_world_map) and _world_map.camp_waypoint_owned and not GameState.shrines.camp.pending():
		_world_map.clear_waypoint()
	var wp: Variant = get_world_waypoint()
	if not (wp is Vector3) or not GameState.game_active or GameState.campaign_finished:
		if is_instance_valid(_waypoint_beacon) and _waypoint_beacon.has_method("hide_beacon"):
			_waypoint_beacon.hide_beacon()
		return
	_ensure_waypoint_beacon()
	if is_instance_valid(_waypoint_beacon) and _waypoint_beacon.has_method("sync_with_state"):
		var reduced_motion: bool = Preferences.get_value("reduced_motion") == true
		_waypoint_beacon.sync_with_state(wp, GameState, delta, reduced_motion)


func _rally_squad_on_map(destination: Vector3) -> void:
	var commands := GameState.combat_command_system
	if not is_instance_valid(commands):
		return
	var feedback: String = GameState.rally_for_slot(1, destination)
	if feedback.is_empty():
		_world_map.close()
	else:
		_world_map.show_rally_error(feedback)


func _scout_on_map(destination: Vector3) -> void:
	var commands := GameState.combat_command_system
	if not is_instance_valid(commands):
		return
	var feedback: String = commands.issue_scout(destination)
	if feedback.is_empty():
		_world_map.close()
	else:
		_world_map.show_rally_error(feedback)


func open_leader_negotiation(faction_id: int) -> void:
	if GameState.is_custom_battle():
		return
	if GameState.is_settled_rival(faction_id) and not blocks_world_input():
		var drawer := _get_or_create_drawer("DIPLOMACY")
		drawer.select_faction(faction_id)
		toggle_drawer("DIPLOMACY")


func open_arena_drawer() -> void:
	_open_colony_section("Arena")


func open_outposts_drawer() -> void:
	_open_colony_section("Outposts")


func open_weapon_bench_drawer(bench: Node3D) -> void:
	_open_colony_section("Crafting", bench)


func open_household_home(hut: Node3D) -> void:
	if is_instance_valid(hut) and not blocks_world_input():
		_open_colony_section("Households",null,hut)


func _open_colony_section(section_name: String, weapon_bench: Node3D = null, home: Node3D = null) -> void:
	if not GameState.game_active or _overlays.blocks_world_input():
		return
	if _world_map.visible:
		_world_map.close()
	_close_inspector()
	_dismiss_open_popup()
	if not _drawer_panel.visible or _active_tab != "COLONY":
		if _drawer_panel.visible:
			close_drawer()
		_begin_drawer("COLONY")
	var drawer := _get_or_create_drawer("COLONY")
	_drawer_title.text = drawer.title
	drawer.show()
	drawer.select_section(section_name, weapon_bench, home)
	_drawer_scroll.set_deferred("scroll_vertical", 0)
	_drawer_close.grab_focus()
	_play_ui_sfx("ui_click")
	sync_pov_state()
	if GameState.game_active:
		_update_tutorial_and_banners()


func _process(delta: float) -> void:
	_sync_modal_focus()
	if "--whole-day-pack-receipt-review" in OS.get_cmdline_user_args():
		_pack_alert_timer=maxf(0.0,_pack_alert_timer-delta)
		if _pack_receipt_timer>0.0:
			_pack_receipt_timer=maxf(0.0,_pack_receipt_timer-delta)
			if _pack_receipt_timer<=0.0:
				_pack_receipt_totals.clear()
				HUDPanels.sync_event_panel_style(self)
	if _raid_banner_timer > 0.0:
		_raid_banner_timer -= delta
		if _raid_banner_timer <= 0.0:
			_raid_panel.hide()
	if _shrine_ribbon_timer > 0.0:
		_shrine_ribbon_timer -= delta
		if _shrine_ribbon_timer <= 0.0 and is_instance_valid(_shrine_ribbon):
			_shrine_ribbon.hide()
			_align_upper_hud()
	if not _event_expanded and is_instance_valid(_latest_event):
		if _event_fade_timer > 0.0:
			_event_fade_timer = maxf(0.0, _event_fade_timer - delta)
		elif Preferences.get_value("reduced_motion") != true:
			_latest_event.self_modulate.a = move_toward(_latest_event.self_modulate.a, 0.42, delta * 0.6)
			if is_instance_valid(_prev_event):
				_prev_event.self_modulate.a = move_toward(_prev_event.self_modulate.a, 0.30, delta * 0.6)

	if not GameState.game_active or not _top_bar.visible:
		return

	_sync_waypoint_beacon(delta)
	HUDPanels.sync_waypoint_hud(self)
	_sync_build_banner()
	HUDPanels.sync_flight_banner(self)
	HUDPanels.sync_mount_stamina(self)
	HUDPanels.sync_ability_ticks(self)
	if _weapon_card.visible and is_instance_valid(GameState.player_controller) and is_instance_valid(GameState.player_controller.leader_unit):
		HUDPanels.sync_weapon_card(self, GameState.player_controller.leader_unit)
	HUDPanels.sync_melee_aim_reticle(self)
	_ui_refresh_timer += delta
	if _ui_refresh_timer >= 0.35:
		_ui_refresh_timer = 0.0
		HUDPanels.sync_festival_button(self)
		HUDPanels.sync_boss_bar(self)
		_update_top_bar()
		_update_squad_bar()
		_update_tutorial_and_banners()
		if _inspector_panel.visible:
			_inspector_panel.update_live_values()
		var view: Control = _drawer_views.get(_active_tab)
		if is_instance_valid(view) and view.has_method("update_live_values"):
			view.update_live_values()


func _make_panel_style(bg: Color = Color(0.08, 0.10, 0.086, 0.96), border: Color = Look.EDGE) -> StyleBoxFlat:
	return HUDPanels.make_panel_style(bg, border)


func _set_hud_visible(vis: bool) -> void:
	HUDPanels.set_hud_visible(self, vis)
	sync_pov_state()


func _build_top_bar() -> void:
	HUDPanels.build_top_bar(self)


func _build_tutorial_panel() -> void:
	HUDPanels.build_tutorial_panel(self)


func _on_skip_tutorial_pressed() -> void:
	var cavern: Node = GameState.opening_cavern()
	if cavern != null and cavern.holds_world() and not GameState.tutorial_skipped:
		_overlays.confirm_opening_skip(_apply_skip_tutorial)
		return
	_apply_skip_tutorial()


func _apply_skip_tutorial() -> void:
	GameState.skip_awakening_guide()
	_tutorial_panel.hide()
	_sync_tutorial_highlights()
	if is_instance_valid(GameState.player_controller) and GameState.player_controller.has_method("_sync_tutorial_beacon"):
		GameState.player_controller._sync_tutorial_beacon(0.0)


func _build_mode_banner() -> void:
	HUDPanels.build_mode_banner(self)


func _sync_build_banner() -> void:
	HUDPanels.sync_build_banner(self)


func _build_minimap() -> void:
	HUDPanels.build_minimap(self)


func _on_radar_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		toggle_world_map()
		_minimap_panel.accept_event()


func _on_radar_range_pressed() -> void:
	if GameState.is_custom_battle():
		return
	var cur: float = 150.0
	if Preferences != null and Preferences.DEFAULTS.has("radar_range_m"):
		cur = float(Preferences.get_value("radar_range_m"))
	var next_range: float = 150.0 if cur < 115.0 else 80.0
	if Preferences != null:
		Preferences.set_value("radar_range_m", next_range)
		Preferences.save()
	HUDPanels.sync_radar_range_button(self)
	_play_ui_sfx()
	if _radar_range_btn != null:
		_radar_range_btn.release_focus()
	var radar := get_radar_widget()
	if radar != null:
		radar.queue_redraw()


func _on_preferences_changed() -> void:
	sync_pov_state()
	_sync_leader_action_hint()
	HUDPanels.sync_drawer_links(self)
	HUDPanels.sync_radar_range_button(self)
	_sync_waypoint_beacon(0.0)
	var radar := get_radar_widget()
	if radar != null:
		radar.queue_redraw()
	if is_instance_valid(_world_prompts):
		_world_prompts.refresh_now()


func get_world_prompts_overlay() -> CanvasLayer:
	return _world_prompts


func _build_log_panel() -> void:
	HUDPanels.build_log_panel(self)


func _toggle_event_log() -> void:
	_event_expanded = not _event_expanded
	_log_box.visible = _event_expanded
	_latest_event.visible = not _event_expanded
	if is_instance_valid(_prev_event):
		_prev_event.visible = not _event_expanded and not _prev_event.text.is_empty()
	_event_toggle.text = "Event Log  −" if _event_expanded else "Event Log  +"
	HUDPanels.sync_event_panel_style(self)
	_align_upper_hud()
	_event_toggle.release_focus()


func toggle_stockpile_popover() -> void:
	if not is_instance_valid(_stockpile_popover):
		return
	_stockpile_popover.visible = not _stockpile_popover.visible
	if is_instance_valid(_stockpile_toggle_btn):
		_stockpile_toggle_btn.set_pressed_no_signal(_stockpile_popover.visible)
	if _stockpile_popover.visible:
		_update_top_bar()
		_align_upper_hud()


func close_stockpile_popover() -> void:
	if is_instance_valid(_stockpile_popover):
		_stockpile_popover.hide()
	if is_instance_valid(_stockpile_toggle_btn):
		_stockpile_toggle_btn.set_pressed_no_signal(false)


func toggle_objective_collapsed() -> void:
	_objective_collapsed = not _objective_collapsed
	if is_instance_valid(_objective_label):
		_objective_label.visible = not _objective_collapsed
	if is_instance_valid(_objective_collapse_btn):
		_objective_collapse_btn.text = "Show" if _objective_collapsed else "Hide"
		_objective_collapse_btn.release_focus()
	_align_upper_hud()


func show_shrine_victory(title: String, detail: String) -> void:
	if not is_instance_valid(_shrine_ribbon):
		return
	_shrine_title_label.text = title
	_shrine_detail_label.text = detail
	_shrine_ribbon.show()
	_shrine_ribbon_timer = 6.0
	_align_upper_hud()


func _build_squad_bar() -> void:
	HUDPanels.build_squad_bar(self)


func _build_drawer_panel() -> void:
	HUDPanels.build_drawer_panel(self)


func _build_raid_panel() -> void:
	HUDPanels.build_raid_panel(self)


func inspect_unit(unit: Node) -> void:
	if GameState.is_custom_battle():
		GameState.push_log("Choose roles and equipment in the battle builder.", "info")
		return
	_inspector_panel.inspect_unit(unit)


func sync_pov_state() -> void:
	var blocked := blocks_world_input()
	if blocked or _inspector_panel.visible:
		close_order_strip()
	var pc := GameState.player_controller
	var can_toggle := false
	if is_instance_valid(pc):
		if blocked and not _was_world_input_blocked and pc.has_method("on_ui_input_blocked"):
			pc.on_ui_input_blocked()
		can_toggle = pc.can_toggle_first_person()
		pc.sync_mouse_capture()
		if not can_toggle:
			pc.cancel_camera_drag()
	_was_world_input_blocked = blocked
	HUDPanels.sync_pov_state(self, can_toggle)


func _sync_leader_action_hint() -> void:
	HUDPanels.sync_leader_action_hint(self)


func activate_campaign() -> void:
	_radar_range_btn.visible = not GameState.is_custom_battle()
	_set_hud_visible(true)
	_update_top_bar()
	_update_squad_bar()
	var command := GameState.combat_command_system
	if is_instance_valid(command):
		_on_squad_selection_changed(command.selected_warrior_class, command.last_issued_order, command.global_fire_at_will, GameState.warhorn_active)
	_update_tutorial_and_banners()
	_align_upper_hud()
	_align_upper_hud.call_deferred()


func _exit_tree() -> void:
	_free_waypoint_beacon()


func clear_campaign() -> void:
	_pack_receipt_totals.clear()
	_pack_receipt_timer=0.0
	_pack_alert_timer=0.0
	_pack_alert_text=""
	close_order_strip()
	_last_tribe_tab = "COLONY"
	_free_waypoint_beacon()
	# On a cold Continue, game_started occurs after native saved camp restore.
	_world_map.clear_campaign(GameState.shrines.camp.wayfinding_review() and GameState.shrines.camp.track_selected)
	HUDPanels.sync_waypoint_hud(self)
	_reset_drawer_views()


func _reset_drawer_views() -> void:
	for view_v: Variant in _drawer_views.values():
		var view := view_v as Control
		if is_instance_valid(view) and view.has_method("reset_campaign_state"):
			view.reset_campaign_state()


func _on_campaign_loaded() -> void:
	close_order_strip()
	close_stockpile_popover()
	_last_tribe_tab = "COLONY"
	_free_waypoint_beacon()
	_overlays.reset()
	_world_map.clear_campaign(true)
	HUDPanels.sync_waypoint_hud(self)
	_raid_panel.hide()
	_raid_banner_timer = 0.0
	if is_instance_valid(_shrine_ribbon):
		_shrine_ribbon.hide()
	_shrine_ribbon_timer = 0.0
	_close_inspector()
	close_drawer()
	_reset_drawer_views()
	_log_box.clear()
	_latest_event.text = ""
	if is_instance_valid(_prev_event):
		_prev_event.text = ""
		_prev_event.hide()
	activate_campaign()


func is_tribe_tab(tab_key: String) -> bool:
	return tab_key in TRIBE_TABS


## Unified Tribe Hub toggle (Tab): opens last-used Tribe tab (Colony by default), or closes immediately if already open.
func toggle_tribe_menu(tab_key: String = "") -> void:
	if GameState.is_custom_battle():
		return
	if _drawer_panel.visible and is_tribe_tab(_active_tab) and tab_key.is_empty():
		_play_ui_sfx()
		close_drawer()
		return
	var target_tab: String = tab_key if not tab_key.is_empty() else _last_tribe_tab
	if target_tab == "RELIGION" and not Data.FAITH_ENABLED:
		target_tab = "COLONY"
	toggle_drawer(target_tab)


func open_tribe_tab(tab_key: String) -> void:
	if GameState.is_custom_battle():
		return
	if tab_key == "RELIGION" and not Data.FAITH_ENABLED:
		return
	if _drawer_panel.visible and _active_tab == tab_key:
		return
	toggle_drawer(tab_key)


func toggle_drawer(tab_key: String) -> void:
	if tab_key=="PARTY" and not preload("res://scripts/core/party_gear_review.gd").enabled():
		var party=preload("res://scripts/core/personal_party_review.gd")
		if not party.roster_link_enabled() or party.members(GameState).is_empty():return
	if GameState.is_custom_battle():
		return
	if tab_key == "TRIBE":
		toggle_tribe_menu()
		return
	if tab_key == "RELIGION" and not Data.FAITH_ENABLED:
		return
	if is_instance_valid(_overlays) and _overlays.has_method("close_daily_report"):
		_overlays.close_daily_report()
	if _overlays.blocks_world_input():
		return
	_play_ui_sfx()
	_dismiss_open_popup()
	close_stockpile_popover()
	if _drawer_panel.visible and _active_tab == tab_key:
		close_drawer()
		return
	_close_inspector()
	close_drawer()
	_begin_drawer(tab_key)
	_refresh_open_drawer()
	_drawer_scroll.set_deferred("scroll_vertical", 0)
	_sync_drawer_rail_pressed()
	_drawer_close.grab_focus()
	sync_pov_state()
	if GameState.game_active:
		_update_tutorial_and_banners()


func _sync_drawer_rail_pressed() -> void:
	for key in _drawer_links:
		var active: bool = (_active_tab == key) or (key == "TRIBE" and is_tribe_tab(_active_tab))
		(_drawer_links[key] as Button).set_pressed_no_signal(active)
	HUDPanels.sync_tribe_nav(self)


## Opens the drawer panel on tab_key after any other drawer has closed. Every opener comes through here.
func _begin_drawer(tab_key: String) -> void:
	_active_tab = tab_key
	if is_tribe_tab(tab_key):
		_last_tribe_tab = tab_key
	# Every drawer is a full panel on the slab: the radar, event log, guide and Chieftain panel step aside.
	BuildSkin.skin_host(self, true)
	_drawer_subtitle.text = str(BuildSkin.SUBTITLES.get(tab_key, ""))
	_set_build_focus(true)
	_align_upper_hud()
	_drawer_panel.show()
	_sync_drawer_rail_pressed()
	sync_pov_state()


## True while a drawer or a modal fills the screen, so the radar, log, guide and Chieftain panel stay hidden.
func full_panel_open() -> bool:
	return not _active_tab.is_empty() or _modal_focus


## A modal over the world hides the rest of the HUD like a drawer does; the top strips and urgent alerts stay.
func _sync_modal_focus() -> void:
	var want: bool = is_instance_valid(_overlays) and _overlays.blocks_world_input()
	if want == _modal_focus:
		return
	_modal_focus = want
	if want:
		for panel in [_objective_panel, _minimap_panel, _event_panel, _squad_bar, _status_pills_bar, _stockpile_toggle_btn, _tutorial_panel, _build_banner, _waypoint_pill]:
			if is_instance_valid(panel) and panel.visible:
				_modal_hidden.append(panel)
				panel.hide()
		sync_pov_state()
		return
	for panel in _modal_hidden:
		if is_instance_valid(panel) and panel != _tutorial_panel and panel != _build_banner and panel != _waypoint_pill:
			panel.visible = _top_bar.visible
	_modal_hidden.clear()
	if GameState.game_active:
		_update_tutorial_and_banners()
	HUDPanels.sync_waypoint_hud(self)
	_align_upper_hud()
	sync_pov_state()


## The top bar, raid strip and boss health stay live while a drawer is open.
func _set_build_focus(active: bool) -> void:
	if active:
		for panel in [_objective_panel, _minimap_panel, _event_panel, _squad_bar, _status_pills_bar, _stockpile_toggle_btn]:
			if panel.visible:
				_build_hidden.append(panel)
				panel.hide()
		_tutorial_panel.hide()
		_build_banner.hide()
		if is_instance_valid(_waypoint_pill):
			_waypoint_pill.hide()
	else:
		for panel in _build_hidden:
			panel.visible = _top_bar.visible
		_build_hidden.clear()
		HUDPanels.sync_waypoint_hud(self)
		_align_upper_hud()


func close_drawer() -> void:
	var vp := get_viewport()
	if vp != null:
		var focused := vp.gui_get_focus_owner()
		if focused != null and (_drawer_panel.is_ancestor_of(focused) or focused in _drawer_links.values()):
			focused.release_focus()
	_drawer_panel.hide()
	var view: Control = _drawer_views.get(_active_tab)
	if is_instance_valid(view):
		if _active_tab == "COLONY":
			view.clear_weapon_bench_focus()
		view.hide()
	for button in _drawer_links.values():
		button.set_pressed_no_signal(false)
	var was_open := not _active_tab.is_empty()
	_active_tab = ""
	if was_open:
		BuildSkin.skin_host(self, false)
		_set_build_focus(false)
		HUDPanels.sync_tribe_nav(self)
		sync_pov_state()
	if GameState.game_active:
		AwakeningGuide.advance(GameState)
		_update_tutorial_and_banners()


func _refresh_open_drawer() -> void:
	if not _drawer_panel.visible:
		return
	var view := _get_or_create_drawer(_active_tab)
	_drawer_title.text = view.title
	view.show()
	view.refresh()


func _get_or_create_drawer(tab: String) -> Control:
	var view: Control = _drawer_views.get(tab)
	if view == null:
		view = DRAWERS[tab].new()
		view.scroll_host = _drawer_scroll
		view.focus_lost.connect(_drawer_close.grab_focus)
		view.close_requested.connect(close_drawer)
		view.navigate_requested.connect(toggle_drawer)
		view.pause_requested.connect(_overlays.toggle_pause)
		view.inspect_requested.connect(func(unit: Node):
			close_drawer()
			inspect_unit(unit)
			if tab=="PARTY" and is_instance_valid(unit) and not unit.has_meta("story_party_locked") and preload("res://scripts/core/party_gear_review.gd").applies(unit):
				_inspector_panel.open_party_equipment()
			if tab=="PARTY" and is_instance_valid(unit) and "--whole-day-accessible-return-review" in OS.get_cmdline_user_args():
				_inspector_panel.set_party_return(int(unit.unit_id))
		)
		_drawer_content.add_child(view)
		_drawer_views[tab] = view
	return view


func _return_to_party_roster(uid:int)->void:
	_close_inspector()
	if not GameState.game_active or GameState.is_custom_battle() or _overlays.blocks_world_input() or _world_map.visible or GameState.is_paused:return
	if preload("res://scripts/core/personal_party_review.gd").members(GameState).is_empty():return
	if _active_tab!="PARTY":toggle_drawer("PARTY")
	call_deferred("_focus_party_member",uid)

func _focus_party_member(uid:int)->void:
	if _active_tab!="PARTY" or not _drawer_panel.visible:return
	var view:Control=_drawer_views.get("PARTY")
	if not is_instance_valid(view):return
	var row:Dictionary=view._rows.get(uid,{})
	if not row.is_empty() and is_instance_valid(row.action) and row.action.is_visible_in_tree():
		row.action.grab_focus()
		_drawer_scroll.ensure_control_visible.call_deferred(row.action)
	else:_drawer_close.grab_focus()

func _close_inspector() -> void:
	_inspector_panel.close()


func _on_resources_changed(_fid: int) -> void:
	_update_top_bar()
	if _active_tab == "BUILD" and _drawer_views.has("BUILD"):
		_drawer_views["BUILD"].update_live_values()


func _on_diplomacy_changed() -> void:
	if _active_tab == "DIPLOMACY":
		_refresh_open_drawer()


func _on_religion_changed(_fid: int) -> void:
	_update_top_bar()
	if _active_tab == "BUILD" and _drawer_views.has("BUILD"):
		_drawer_views["BUILD"].update_live_values()


func _on_progression_changed(fid: int) -> void:
	if fid == 0:
		_update_top_bar()
		if _active_tab == "BUILD" and _drawer_views.has("BUILD"):
			_drawer_views["BUILD"].update_live_values()
		elif _active_tab == "COLONY" and _drawer_views.has("COLONY"):
			_drawer_views["COLONY"].update_live_values()
		elif _active_tab == "PERKS" and _drawer_views.has("PERKS"):
			_drawer_views["PERKS"].update_live_values()
	elif _active_tab == "DIPLOMACY":
		_refresh_open_drawer()


func _on_arena_state_changed() -> void:
	_sync_leader_action_hint()
	if _active_tab == "COLONY" and _drawer_views.has("COLONY"):
		var view: Control = _drawer_views["COLONY"]
		if is_instance_valid(view) and view.has_method("update_live_values"):
			view.update_live_values()
	sync_pov_state()


func _on_festival_changed() -> void:
	HUDPanels.sync_festival_button(self)
	_update_clock()


func _on_time_changed(_t: float, _d: int, _p: int) -> void:
	_update_clock()


func _update_top_bar() -> void:
	HUDPanels.update_top_bar(self)


func _update_clock() -> void:
	HUDPanels.update_clock(self)


func _update_objective_banner(f0: Dictionary) -> void:
	var before := _objective_label.text if is_instance_valid(_objective_label) else ""
	HUDPanels.update_objective_banner(self, f0)
	# A new objective may need the wider corner or a second line (Job 36).
	if is_instance_valid(_objective_label) and _objective_label.text != before:
		_align_upper_hud()


func refresh_awakening_guide() -> void:
	_update_tutorial_and_banners()


func get_highlighted_hud_tab() -> String:
	return _highlighted_hud_tab


func _clear_hud_highlight() -> void:
	HUDPanels.clear_hud_highlight(self)


func _sync_tutorial_highlights() -> void:
	HUDPanels.sync_tutorial_highlights(self)


func _update_tutorial_and_banners() -> void:
	HUDPanels.update_tutorial_and_banners(self)


func _update_squad_bar() -> void:
	HUDPanels.update_squad_bar(self)


func _on_squad_selection_changed(_selected_class: int, _last_order: int, fire_at_will: bool, warhorn: bool) -> void:
	HUDPanels.update_squad_status(self)
	_fire_btn.set_pressed_no_signal(fire_at_will)
	_fire_btn.text = "Fire %s  F5" % ("On" if fire_at_will else "Off")
	_fire_btn.tooltip_text = "Fire at will is on" if fire_at_will else "Fire at will is off"
	_warhorn_btn.set_pressed_no_signal(warhorn)
	_warhorn_btn.text = "Warhorn %s  H" % ("On" if warhorn else "Off")
	_warhorn_btn.tooltip_text = "Warhorn is active" if warhorn else "Raise the warhorn"
	if _drawer_panel.visible and _active_tab == "MENU":
		call_deferred("_refresh_open_drawer")


## Only successful ordinary field-mode pickup callers may display these receipts.
func note_pack_receipt(amounts:Dictionary)->void:
	if not ("--whole-day-pack-receipt-review" in OS.get_cmdline_user_args()) or not is_instance_valid(_latest_event):return
	if _pack_alert_timer>0.0 and not _pack_alert_text.is_empty():
		_latest_event.text=_pack_alert_text
		_latest_event.tooltip_text=_pack_alert_text
		_latest_event.modulate=_pack_alert_color
		_latest_event.self_modulate.a=1.0
		_pack_receipt_totals.clear()
		_pack_receipt_timer=0.0
		HUDPanels.sync_event_panel_style(self)
		return
	for key in amounts:
		_pack_receipt_totals[key]=float(_pack_receipt_totals.get(key,0.0))+float(amounts[key])
	var labels:PackedStringArray=[]
	for k in _pack_receipt_totals:
		labels.append("+%s %s"%[String.num(_pack_receipt_totals[k],1).trim_suffix(".0"),str(k).capitalize()])
	_latest_event.text="Pack: "+" | ".join(labels)
	_latest_event.tooltip_text=_latest_event.text
	_latest_event.modulate=Look.BONE
	_latest_event.self_modulate.a=1.0
	_pack_receipt_timer=3.0
	if is_instance_valid(_prev_event):_prev_event.hide()
	HUDPanels.sync_event_panel_style(self)

func _on_notification_pushed(message: String, severity: String) -> void:
	var color := Look.BONE
	match severity:
		"success": color = Look.MOSS
		"warning": color = Look.GOLD
		"danger": color = Look.DANGER
	if ("--whole-day-pack-receipt-review" in OS.get_cmdline_user_args()) and severity in ["warning","danger"]:
		_pack_alert_timer=3.0
		_pack_alert_text=message
		_pack_alert_color=color
		_pack_receipt_totals.clear()
		_pack_receipt_timer=0.0
	if is_instance_valid(_prev_event) and not _latest_event.text.is_empty():
		_prev_event.text = _latest_event.text
		_prev_event.modulate = _latest_event.modulate
		_prev_event.self_modulate.a = 0.78
		_prev_event.visible = not _event_expanded
	_latest_event.modulate = color
	_latest_event.self_modulate.a = 1.0
	_latest_event.text = message
	_latest_event.tooltip_text = message
	_event_fade_timer = 7.0
	_log_box.push_color(HUDPanels.OchreHud.log_ink(color))
	_log_box.add_text(message)
	_log_box.pop()
	_log_box.newline()
	if _log_box.get_paragraph_count() > 80:
		_log_box.remove_paragraph(0)
	if "--whole-day-pack-receipt-review" in OS.get_cmdline_user_args():HUDPanels.sync_event_panel_style(self)


func open_raid_parley(group: Dictionary) -> void:
	if is_instance_valid(GameState.raid_parley_cutscene) or is_instance_valid(GameState.arena_intro) or is_instance_valid(GameState.festival_cutscene):
		return
	var scene: Node = preload("res://scripts/systems/raid_parley_cutscene.gd").new()
	GameState.world_node.add_child(scene)
	if not scene.start(self, group):
		GameState.world_node.remove_child(scene)
		scene.queue_free()


func open_nomadic_recruitment(survivors: Array) -> void:
	_overlays.open_nomadic_recruitment(survivors)


func _on_raid_alert(_attacker: int, target: int, message: String) -> void:
	if target == 0:
		_align_upper_hud()
		_raid_banner.text = message
		_raid_panel.show()
		_raid_banner_timer = 8.5
