extends "res://scripts/ui/menu_overlay.gd"
## Shared by the title page and the Arena Master's modal stack.
signal closed
signal started(config: Dictionary)

const Trial = preload("res://scripts/core/combat_sandbox.gd")
const Rules = preload("res://scripts/core/arena_rules.gd")
var config: Dictionary
var host: Node3D
var _index := 0
var _enemy: VBoxContainer
var _tabs: HBoxContainer


func open(spec: Dictionary) -> void:
	name = "SandboxBuilder"
	host = spec.get("host")
	config = spec.get("config", Trial.defaults()).duplicate(true)
	setup("Combat Test Sandbox", Vector2(1140, 780))
	var info := Look.label("Choose up to three opponents. Practice uses loaned gear and awards no XP.", &"QuietLabel", 17)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	content.add_child(row)
	var left := _column(row)
	left.add_child(Look.label("Chieftain", &"SectionTitle", 22))
	_choice(left, "Mount", Trial.RIDES, config.mount, func(id): config.mount = id)
	_gear(left, config.kit)
	var right := _column(row)
	_tabs = HBoxContainer.new()
	right.add_child(_tabs)
	_enemy = VBoxContainer.new()
	_enemy.add_theme_constant_override("separation", 8)
	right.add_child(_enemy)
	_refresh()
	footer.add_child(Look.button("Back", closed.emit, &"SootButton"))
	var start := Look.button("Start practice", _start, &"PrimaryButton")
	start.custom_minimum_size = Vector2(215, 46)
	footer.add_child(start)
	start.grab_focus()


func _column(parent: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	return box


func _refresh() -> void:
	for parent in [_tabs, _enemy]:
		for child in parent.get_children():
			parent.remove_child(child)
			child.queue_free()
	for i in config.foes.size():
		var tab := Look.button("Foe %d" % (i+1), _select.bind(i), &"ChipButton")
		tab.toggle_mode = true
		tab.button_pressed = i == _index
		_tabs.add_child(tab)
	if config.foes.size() < 3:
		_tabs.add_child(Look.button("+ Add", _add, &"SootButton"))
	if config.foes.size() > 1:
		_tabs.add_child(Look.button("Remove", _remove, &"SootButton"))
	var foe: Dictionary = config.foes[_index]
	_choice(_enemy, "Opponent", Trial.TYPES, foe.type, func(id):
		foe.type = id
		_refresh()
	)
	_choice(_enemy, "Level", range(1, Trial.Points.MAX_LEVEL+1), foe.level, func(n): foe.level = n)
	if foe.type == "HUMAN":
		_gear(_enemy, foe.kit)
	else:
		var note := Look.label("This creature uses its natural attacks.", &"QuietLabel", 16)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_enemy.add_child(note)


func _gear(parent: Control, kit: Dictionary) -> void:
	var controls := {}
	for field: String in Trial.Points.SLOTS:
		var slot: Dictionary = GameData.EQUIPMENT_SLOTS[field]
		controls[field] = _choice(parent, slot.label, Trial.options(field), kit[field], func(id):
			kit[field] = id
			if field == "equipped_weapon_id":
				_sync_hands(kit, controls.equipped_offhand_id)
		, slot.defs)
	_sync_hands(kit, controls.equipped_offhand_id)


func _sync_hands(kit: Dictionary, offhand: OptionButton) -> void:
	offhand.disabled = GameData.WEAPON_DEFS[kit.equipped_weapon_id].get("uses_both_hands") == true
	if offhand.disabled:
		kit.equipped_offhand_id = "NONE"
		for i in offhand.item_count:
			if offhand.get_item_metadata(i) == "NONE":
				offhand.select(i)


func _choice(parent: Control, caption: String, values: Array, selected: Variant, changed: Callable, defs := {}) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := Look.label(caption, &"QuietLabel", 16)
	label.custom_minimum_size.x = 125
	row.add_child(label)
	var pick := OptionButton.new()
	pick.name = caption.replace(" ", "")
	pick.fit_to_longest_item = false
	pick.custom_minimum_size = Vector2(210, 40)
	pick.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(pick)
	for id in values:
		var title := str(defs.get(id, {}).get("name", str(id).capitalize()))
		pick.add_item(title)
		pick.set_item_metadata(pick.item_count - 1, id)
		if id == selected:
			pick.select(pick.item_count - 1)
	pick.item_selected.connect(func(index): changed.call(values[index]))
	return pick


func _select(index: int) -> void:
	_index = index
	_refresh()


func _add() -> void:
	config.foes.append(config.foes[_index].duplicate(true))
	_select(config.foes.size() - 1)


func _remove() -> void:
	config.foes.remove_at(_index)
	_select(maxi(0, _index - 1))


func handle_key(event: InputEventKey) -> bool:
	if event.keycode != KEY_ESCAPE or not event.pressed or event.echo:
		return false
	closed.emit()
	return true


func _start() -> void:
	if not Trial.valid(config):
		return
	if not GameState.game_active:
		started.emit(config)
		return
	var arena := host
	var settings := config
	closed.emit()
	if not Rules.start_sandbox(GameState, arena, settings):
		GameState.push_log("Return to the Arena Master on foot when ready to practise.", "warning")
