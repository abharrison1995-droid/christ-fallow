extends RefCounted
## Shared controls for the Chieftain's armory and tribesmen's resource upgrades.

const BOW_ICON = preload("res://assets/ui/icons/item_bow.svg")
const Look = preload("res://scripts/ui/fallow_theme.gd")


static func add_selector(parent: Control, field: String, selected: Callable) -> OptionButton:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var label := Look.label(GameData.EQUIPMENT_SLOTS[field]["label"], &"QuietLabel", 14)
	label.custom_minimum_size.x = 92
	row.add_child(label)
	var option := OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.fit_to_longest_item = false
	option.add_theme_constant_override("icon_max_width", 16)
	option.clip_text = true
	option.add_theme_color_override("font_disabled_color", Look.MUTED)
	row.add_child(option)
	option.get_popup().popup_hide.connect(option.release_focus)
	option.item_selected.connect(func(index: int):
		option.release_focus()
		var item_id: String = option.get_item_metadata(index)
		selected.call(field, item_id)
	)
	return option


static func sync_selector(option: OptionButton, unit: Node, field: String, faction: Dictionary) -> void:
	if option.get_popup().visible:
		return
	var catalog: Dictionary = GameData.EQUIPMENT_SLOTS[field]["defs"]
	var current: String = unit.get_equipment_id(field)
	var stock: Dictionary = faction.get("stockpile", {})
	var tier: int = faction.get("tech_tier", 1)
	var weapon: Dictionary = GameData.WEAPON_DEFS.get(unit.get_equipped_weapon_id(), {})
	var paired: bool = field == "equipped_offhand_id" and weapon.get("uses_both_hands") == true
	var cave: Variant = GameState.world_node.get("cave_expedition") if is_instance_valid(GameState.world_node) else null
	var hand_l_loaned: bool = field == "equipped_offhand_id" and unit.is_leader and is_instance_valid(cave) and cave.is_hand_l_loaned(unit)
	var torch_loan_active: bool = unit.is_leader and is_instance_valid(cave) and cave.is_hand_l_loaned(unit)
	var available := {}
	for id: String in catalog:
		var item: Dictionary = catalog[id]
		if field == "equipped_weapon_id" and torch_loan_active and GameData.WEAPON_DEFS.get(id, {}).get("uses_both_hands") == true:
			continue
		if id == "TORCH" and id != current and (not is_instance_valid(cave) or not cave.is_active()):
			continue
		if hand_l_loaned and id != current:
			continue
		var key: String = item["stock_key"]
		var count := int(stock.get(key, 0))
		if not paired and id != current and (key.is_empty() or (count > 0 and int(item["min_tier"]) <= tier)):
			available[id] = count
	var signature := [current, paired, weapon.get("id") if paired else "", available]
	if option.get_meta("gear_signature", []) == signature:
		return
	option.set_meta("gear_signature", signature)
	option.clear()
	var current_item: Dictionary = catalog.get(current, {})
	var name: String = current_item.get("name", "Unarmed / Tool")
	option.add_item("%s [Equipped]" % name if not paired else "Used by %s" % weapon["name"])
	option.set_item_metadata(0, current)
	if current == "HUNTING_BOW":
		option.set_item_icon(0, BOW_ICON)
	for id: String in available:
		var item: Dictionary = catalog[id]
		var text: String = item["name"]
		if int(available[id]) > 0:
			text += " (%d)" % available[id]
		option.add_item(text)
		option.set_item_metadata(option.item_count - 1, id)
		if id == "HUNTING_BOW":
			option.set_item_icon(option.item_count - 1, BOW_ICON)
	option.selected = 0
	option.disabled = option.item_count <= 1
	option.tooltip_text = option.get_item_text(0) if paired else ("Hand.L is loaned to the cave torch until you leave." if hand_l_loaned else "")


static func zone_summary(unit: Node) -> String:
	var zones: Dictionary = unit.zone_armor
	var ratings := PackedStringArray()
	for zone: int in [GameData.HitZone.HEAD, GameData.HitZone.TORSO, GameData.HitZone.ARMS, GameData.HitZone.LEGS]:
		var entry: Dictionary = zones.get(zone, {})
		ratings.append("%s %.0f" % [GameData.HitZone.keys()[zone], float(entry.get("armor", 0.0))])
	return "Armor by zone   " + "  ·  ".join(ratings)


static func add_upgrade(parent: Control, completed: Callable) -> VBoxContainer:
	var control := VBoxContainer.new()
	control.name = "TribesmanGearUpgrade"
	control.add_theme_constant_override("separation", 4)
	parent.add_child(control)
	var action := Button.new()
	action.name = "UpgradeGear"
	action.text = "Upgrade Gear"
	action.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	control.add_child(action)
	action.pressed.connect(func():
		action.release_focus()
		var unit: Node = control.get_meta("unit", null)
		if is_instance_valid(unit) and GameState.upgrade_tribesman_gear(unit):
			completed.call()
	)
	var details := Look.label("", &"QuietLabel", 14)
	details.name = "UpgradeCost"
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	control.add_child(details)
	return control


static func sync_upgrade(control: VBoxContainer, unit: Node) -> void:
	control.visible = is_instance_valid(unit) and unit.faction_id == 0 and not unit.is_leader and not unit.is_child
	if not control.visible:
		return
	control.set_meta("unit", unit)
	var upgrade := GameState.can_upgrade_tribesman_gear(unit)
	var action := control.get_node("UpgradeGear") as Button
	var details := control.get_node("UpgradeCost") as Label
	action.disabled = upgrade["ok"] != true
	action.tooltip_text = upgrade["reason"]
	if not upgrade.has("kit"):
		details.text = upgrade["reason"]
		details.tooltip_text = details.text
		return
	var costs := PackedStringArray()
	for resource: String in upgrade["costs"]:
		costs.append("%d %s" % [upgrade["costs"][resource], resource.capitalize()])
	var kit: Dictionary = upgrade["kit"]
	var item_names := PackedStringArray()
	for field: String in GameData.EQUIPMENT_SLOTS:
		if kit[field] != "NONE":
			item_names.append(GameData.EQUIPMENT_SLOTS[field]["defs"][kit[field]]["name"])
	var text := "Tier %d · %s" % [upgrade["tier"], " · ".join(costs)]
	if not str(upgrade["reason"]).is_empty():
		text += "\n" + upgrade["reason"]
	details.text = text
	action.tooltip_text = text + "\n" + ", ".join(item_names)
	details.tooltip_text = action.tooltip_text


static func sync_batch(action: Button, units: Array) -> void:
	action.disabled = true
	for unit: Node in units:
		if GameState.can_upgrade_tribesman_gear(unit)["ok"] == true:
			action.disabled = false
			break
	action.tooltip_text = "No tribesman can purchase the next tier." if action.disabled else "Purchase one tier for each eligible tribesman while resources last."
