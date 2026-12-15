extends "res://scripts/ui/drawers/feature_drawer.gd"

const Data = preload("res://scripts/core/game_data.gd")
const Options = preload("res://scripts/ui/hud_drawers.gd")

var _squad_buttons: Dictionary = {}
var _order_buttons: Dictionary = {}
var _orders_status: Label
var _fire_button: Button
var _warhorn_button: Button


func _init() -> void:
	title = "Tribal Command"


func build_content() -> void:
	var sections := GridContainer.new()
	sections.columns = 2
	self.add_child(sections)
	for entry in [
		["Build   B", "Found your settlement and place structures.", "BUILD"],
		["Colony   C", "Manage your roster, workforce, and crafting queue.", "COLONY"],
		["Perks   K", "Spend skill points on Masonry, Might, and Kinship perks.", "PERKS"],
	] + ([["Faith   R", "Choose a patron and sacred tenets.", "RELIGION"]] if Data.FAITH_ENABLED else []) + [
		["Diplomacy   V", "Read relations and send envoys to rival tribes.", "DIPLOMACY"],
	]:
		var tab: String = entry[2]
		var button := Look.button(entry[0], func(): navigate_requested.emit(tab), &"MenuButtonRow")
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.tooltip_text = entry[1]
		button.custom_minimum_size.y = 52
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag(button, tab)
		sections.add_child(button)
	_populate_menu_warband_card()
	self.add_child(Look.button("Campaign Pause Menu   P", func(): pause_requested.emit()))


func _populate_menu_warband_card() -> void:
	var war_panel: PanelContainer = _card(self)
	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 8)
	war_panel.add_child(wvb)

	var w_hdr := Look.label("Warband Squads & Combat Orders", &"SectionTitle")
	wvb.add_child(w_hdr)

	var ccs: Node = GameState.combat_command_system
	var is_faw: bool = bool(ccs.global_fire_at_will) if ccs != null else true

	var sq_row := HBoxContainer.new()
	sq_row.add_theme_constant_override("separation", 8)
	wvb.add_child(sq_row)
	for sq in Options.SQUAD_CLASS_SPECS:
		# Job 36: squads read as a row of tabs, the chosen one underlined in ochre, not as boxed chips.
		var btn := Button.new()
		btn.theme_type_variation = &"TabLink"
		btn.toggle_mode = true
		btn.add_theme_font_size_override("font_size", 15)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sid: int = int(sq["id"])
		btn.pressed.connect(func():
			if GameState.combat_command_system != null:
				GameState.combat_command_system.select_squad(sid)
		)
		tag(btn, "squad:%d" % sid)
		sq_row.add_child(btn)
		_squad_buttons[sid] = btn

	_orders_status = Look.label("", &"QuietLabel")
	wvb.add_child(_orders_status)

	var ord_row := HBoxContainer.new()
	ord_row.add_theme_constant_override("separation", 8)
	wvb.add_child(ord_row)
	for o in Options.TACTICAL_ORDER_SPECS:
		# The standing order wears the pressed ochre face, like an On toggle in Settings.
		var btn := Button.new()
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = str(o["full"])
		var oid: int = int(o["id"])
		btn.pressed.connect(func():
			if GameState.combat_command_system != null:
				GameState.order_for_slot(1, oid)
		)
		tag(btn, "order:%d" % oid)
		ord_row.add_child(btn)
		_order_buttons[oid] = btn

	var st_row := HBoxContainer.new()
	st_row.add_theme_constant_override("separation", 8)
	wvb.add_child(st_row)

	var faw_btn := Button.new()
	faw_btn.toggle_mode = true
	faw_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	faw_btn.text = "Archers: Fire at Will" if is_faw else "Archers: Hold Fire"
	faw_btn.set_pressed_no_signal(is_faw)
	_fire_button = faw_btn
	faw_btn.pressed.connect(func():
		if GameState.combat_command_system != null:
			GameState.combat_command_system.toggle_fire_at_will()
	)
	tag(faw_btn, "fire")
	st_row.add_child(faw_btn)

	var horn_btn := Button.new()
	horn_btn.toggle_mode = true
	horn_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	horn_btn.text = "Tribal Warhorn: ON (Militia Raised)" if GameState.warhorn_active else "Tribal Warhorn: OFF ([H])"
	horn_btn.set_pressed_no_signal(GameState.warhorn_active)
	_warhorn_button = horn_btn
	horn_btn.pressed.connect(func():
		if GameState.combat_command_system != null:
			GameState.combat_command_system.toggle_warhorn()
	)
	tag(horn_btn, "warhorn")
	st_row.add_child(horn_btn)
	update_live_values()


func update_live_values() -> void:
	var commands := GameState.combat_command_system
	if not is_instance_valid(commands) or not is_instance_valid(_orders_status):
		return
	var report: Dictionary = commands.get_squad_status()
	for spec in Options.SQUAD_CLASS_SPECS:
		var id: int = spec["id"]
		var button: Button = _squad_buttons[id]
		button.text = "%s (%d)" % [spec["full"], report["counts"].get(id, 0)]
		button.set_pressed_no_signal(id == commands.selected_warrior_class)
	for id in _order_buttons:
		(_order_buttons[id] as Button).set_pressed_no_signal(id == report["order"])
	if is_instance_valid(_fire_button):
		_fire_button.text = "Archers: Fire at Will" if commands.global_fire_at_will else "Archers: Hold Fire"
		_fire_button.set_pressed_no_signal(commands.global_fire_at_will)
	if is_instance_valid(_warhorn_button):
		_warhorn_button.text = "Tribal Warhorn: ON (Militia Raised)" if GameState.warhorn_active else "Tribal Warhorn: OFF ([H])"
		_warhorn_button.set_pressed_no_signal(GameState.warhorn_active)
	_orders_status.text = report["caption"]
	if report["rally_point"] is Vector3:
		var point: Vector3 = report["rally_point"]
		_orders_status.text += " · %.0f E, %.0f S" % [point.x, point.z]
