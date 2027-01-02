extends "res://scripts/ui/drawers/feature_drawer.gd"

const Pack = preload("res://scripts/core/chieftain_inventory.gd")
const Iron = preload("res://scripts/ui/iron_oxblood_theme.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
var _icons := {}
var selected := 0
var message := ""
var _store_scroll := 0
var _seen := -1


func _init() -> void:
	title = "Chieftain’s Pack"
	set_meta("iron_oxblood", true)


func reset_campaign_state() -> void:
	selected = 0
	message = ""
	_store_scroll = 0
	_seen = -1


func _text(parent: Control, value: String, size := 17, color := Iron.BONE, heading := false) -> Label:
	var line := Label.new()
	line.text = value
	BuildSkin.style_text(line, Iron.display_font() if heading else Iron.body_font(), size, color)
	parent.add_child(line)
	return line


func _button(parent: Control, caption: String, key: String, callback: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 36
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_stylebox_override("normal", BuildSkin.button_style(BuildSkin.OCHRE_BUTTON if primary else BuildSkin.SOOT_BUTTON))
	button.add_theme_stylebox_override("hover", BuildSkin.button_style(BuildSkin.OCHRE_BUTTON_HOVER if primary else BuildSkin.SOOT_BUTTON_ALT))
	button.add_theme_stylebox_override("pressed", BuildSkin.button_style(BuildSkin.OCHRE_BUTTON_PRESSED))
	button.add_theme_stylebox_override("focus", BuildSkin.focus_style())
	BuildSkin.style_text(button, Iron.body_bold_font(), 16, Iron.BONE)
	button.pressed.connect(callback)
	tag(button, "pack:" + key)
	parent.add_child(button)
	return button


func _column(parent: Control, heading: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Iron.flat_box(Iron.RECESS, Iron.BRASS_DIM, 1, [14, 12, 14, 12]))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	panel.add_child(box)
	_text(box, heading, 18, Iron.GOLD_HOVER, true)
	return box


func _icon(key: String) -> Texture2D:
	if Pack.material(key):
		return Iron.resource_icon(key)
	if key == "bows":
		return Look.icon_texture("item_bow")
	var weapon: bool = Pack.gear()[key].field == "equipped_weapon_id"
	if not _icons.has(weapon):
		var shape := """<path fill="#925637" d="M6 54L44 16L49 21L11 59Z"/>
			<path fill="#acafb0" d="M19 7L39 10L55 25L44 43L35 35L38 24L26 19Z"/>
			<path fill="#faf0d1" d="M19 7L39 10L55 25L51 30L37 15Z"/>
			<path d="M10 48L16 54M15 43L21 49M20 38L26 44" />"""
		if not weapon:
			shape = """<path fill="#985637" d="M22 6L7 13L10 28L17 25L14 55L31 59L50 55L47 25L54 28L57 13L42 6Q32 25 22 6Z"/>
				<path fill="#542e25" d="M16 36H48V43H16Z"/>
				<path fill="#e1a54a" d="M28 35H36V44H28Z"/>
				<path d="M22 7L32 24L42 7M29 26L35 30M35 26L29 30M20 49L44 49"/>"""
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 64 64"><g fill="none" stroke="#f4d7a1" stroke-width="2.2" stroke-linejoin="round">%s</g></svg>' % shape
		var icon := Image.new()
		icon.load_svg_from_string(svg)
		_icons[weapon] = ImageTexture.create_from_image(icon)
	return _icons[weapon]


func _quantity(amount: float) -> String:
	if amount == floorf(amount):
		return str(int(amount))
	return "<0.01" if amount > 0 and amount < 0.01 else String.num(amount, 2)


func _choose(index: int) -> void:
	selected = index
	message = ""
	refresh()


func _act(action: String) -> void:
	var pack := GameState.chieftain_inventory
	if _seen != pack.revision:
		refresh()
		return
	var ok := false
	match action:
		"keep":
			pack.keep_finds = not pack.keep_finds
			message = "New finds go to your pack." if pack.keep_finds else "New finds go to the tribe."
			refresh()
			return
		"all":
			ok = pack.deposit_all(GameState)
		_:
			ok = pack.act(GameState, selected, action)
	if ok:
		message = {"split": "Stack split.", "eat": "Ate one Food.", "equip": "Equipped. Replaced gear returned to tribe.",
			"drop": "Bundle dropped nearby.", "all": "Pack deposited.", "deposit": "Stack deposited."}[action]
	else:
		message = {"drop": "Drop outdoors with room nearby.", "equip": "Check tier, hand slots and current gear.",
			"eat": "Requires missing health and one Food."}.get(action, "That action is unavailable.")
	refresh()


func _take(key: String) -> void:
	var stock: Dictionary = GameState.factions[0].resources if Pack.material(key) else GameState.factions[0].stockpile
	var amount := minf(5 if Pack.material(key) else 1, float(stock.get(key, 0)))
	var pack := GameState.chieftain_inventory
	if pack.withdraw(GameState, key, amount):
		message = "Packed %s × %s." % [Pack.label(key), _quantity(amount)]
		selected = pack.last_stored
	else:
		message = "Check available stock and free space."
	refresh()


func build_content() -> void:
	var pack := GameState.chieftain_inventory
	_seen = pack.revision
	if not pack.available(GameState):
		_text(self, "The pack is unavailable during this encounter.")
		return
	var leader := GameState.commander(1)
	var physical := Pack.physical_review()
	var can_transfer: bool = pack.can_transfer(GameState)
	var depot: Node3D = pack.nearby_depot(GameState) if physical else null
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	add_child(columns)
	var left := _column(columns, "Pack    %d / %d" % [pack.stacks.size(), Pack.SLOTS])
	var center := _column(columns, "Selected stack")
	var right := _column(columns, "Tribal stores")
	selected = clampi(selected, 0, maxi(0, pack.stacks.size() - 1))
	var grid := GridContainer.new()
	grid.columns = 4
	left.add_child(grid)
	for i in Pack.SLOTS:
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(65, 46)
		slot.add_theme_constant_override("icon_max_width", 24)
		var used := i < pack.stacks.size()
		var active := used and i == selected
		var style := Iron.flat_box(Iron.OXBLOOD_PRESSED if active else Iron.SUBCARD,
			Iron.GOLD_HOVER if active else Iron.BRASS_DIM, 2 if active else 1, [4, 2, 4, 2])
		slot.add_theme_stylebox_override("normal", style)
		slot.add_theme_stylebox_override("disabled", Iron.flat_box(Iron.SLAB, Iron.ROW_LIFT, 1))
		slot.add_theme_stylebox_override("hover", Iron.flat_box(Iron.IRON_HOVER, Iron.GOLD, 1))
		slot.add_theme_stylebox_override("focus", BuildSkin.focus_style())
		slot.disabled = not used
		if used:
			var entry: Dictionary = pack.stacks[i]
			slot.icon = _icon(entry.key)
			slot.text = _quantity(entry.amount)
			slot.add_theme_font_size_override("font_size", 13 if slot.text.length() > 3 else 16)
			slot.tooltip_text = Pack.label(entry.key)
			slot.pressed.connect(_choose.bind(i))
			tag(slot, "pack:slot%d" % i)
		grid.add_child(slot)
	if physical:
		_text(left, "Field materials   %s / %d" % [_quantity(pack.material_load()), Pack.FIELD_CAP], 16, Iron.ASH)
		_text(left, "Ordinary gathering stays in your pack.", 15, Iron.ASH).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		_button(left, "Keep finds   ·   " + ("On" if pack.keep_finds else "Off"), "keep", _act.bind("keep"), pack.keep_finds)
		_text(left, "Gathering, hunts and loot", 15, Iron.ASH)
	if pack.stacks.is_empty():
		_text(center, "Your pack is empty", 20)
		var hint := _text(center, "Gather materials and return to a finished campfire, mound or lodge. Full packs leave ordinary finds in the world." if physical else "Turn on Keep finds to carry what you gather, or take supplies from tribal stores.\n\nOverflow goes to the tribe.", 17, Iron.ASH)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		var item: Dictionary = pack.stacks[selected]
		var key: String = item.key
		var preview := TextureRect.new()
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.custom_minimum_size.y = 62
		preview.texture = _icon(key)
		center.add_child(preview)
		var name_line := _text(center, "%s  × %s" % [Pack.label(key), _quantity(item.amount)], 20)
		name_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if key == "food":
			_button(center, "Eat one   ·   +8 HP", "eat", _act.bind("eat"), true).disabled = item.amount < 1 or leader.hp >= leader.max_hp
		elif not Pack.material(key):
			_button(center, "Equip", "equip", _act.bind("equip"), true)
		else:
			_text(center, "Crafting material", 16, Iron.ASH).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if physical and Pack.material(key) and "--whole-day-interaction-review" in OS.get_cmdline_user_args():
			var custody := _text(center, "Field find: credited at deposit." if item.get("uncredited", false) else "Carried stock: no new production credit.", 14, Iron.ASH)
			custody.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var row := HBoxContainer.new()
		center.add_child(row)
		_button(row, "Split", "split", _act.bind("split")).disabled = item.amount <= 1 or pack.stacks.size() == Pack.SLOTS
		_button(row, "Drop", "drop", _act.bind("drop"))
		_button(center, "Deposit stack", "deposit", _act.bind("deposit")).disabled = not can_transfer
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(spacer)
	_text(center, "Health   %d / %d" % [leader.hp, leader.max_hp], 16, Iron.ASH)
	var destination := "Tribe"
	for mound in GameState.get_faction_buildings(0, "STORAGE_PIT", true):
		if leader.global_position.distance_to(mound.global_position) <= 6.5:
			destination = "Storage Mound"
			break
	if physical:
		destination = str(GameData.BUILDINGS[depot.building_type].name) if depot != null else "nearby depot"
		_text(center, "At " + destination if depot != null else "Return to a finished tribal depot.", 15, Iron.ASH).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(center, "Deposit all to " + destination, "all", _act.bind("all"), true).disabled = pack.stacks.is_empty() or not can_transfer
	_text(right, "Take up to 5   ·   Gear one at a time", 15, Iron.ASH)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	right.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for key: String in _stock_keys():
		var stock: Dictionary = GameState.factions[0].resources if Pack.material(key) else GameState.factions[0].stockpile
		var count := float(stock.get(key, 0))
		if count <= 0 and not Pack.material(key):
			continue
		var take := _button(rows, " %s   ·   %s" % [Pack.label(key), _quantity(count)], "take-" + key, _take.bind(key))
		take.icon = _icon(key)
		take.alignment = HORIZONTAL_ALIGNMENT_LEFT
		take.clip_text = true
		take.add_theme_constant_override("icon_max_width", 23)
		take.disabled = count <= 0 or not can_transfer
		take.tooltip_text = "Take " + Pack.label(key)
	scroll.set_deferred("scroll_vertical", _store_scroll)
	scroll.get_v_scroll_bar().value_changed.connect(func(value: float): _store_scroll = int(value))
	_text(self, message if not message.is_empty() else "Select a stack to use or transfer it.   [%s] Close pack" % Preferences.keybind_text("pack"), 16, Iron.GOLD_HOVER)


func _stock_keys() -> Array:
	var keys := GameData.active_resource_keys()
	keys.erase("faith")
	return keys + Pack.gear().keys()
