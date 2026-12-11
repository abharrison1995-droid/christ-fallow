extends PanelContainer
## Both columns edit the same army format used by BattleFill and the field.

signal closed
signal started(setup: Dictionary)

const Look = preload("res://scripts/ui/fallow_theme.gd")
const Points = preload("res://scripts/core/battle_points.gd")
const Fill = preload("res://scripts/core/battle_fill.gd")

var setup: Dictionary
var _columns := {}
var _roster := Points.roster()
var _chiefs := Points.chieftain_presets()
var _cap := SpinBox.new()
var _mode := Button.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Look.create_bone_ledger()
	var stack := VBoxContainer.new()
	add_child(stack)
	var head := HBoxContainer.new()
	stack.add_child(head)
	var heading := Look.label("Custom Battle", &"SectionTitle", 32)
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	head.add_child(heading)
	head.add_child(Look.label("Points per side", &"", 18))
	_cap.max_value = Points.MAX_CAP
	_cap.value = setup.cap
	_cap.custom_minimum_size.x = 140
	_cap.value_changed.connect(_change_cap)
	head.add_child(_cap)
	_mode.toggle_mode = true
	_mode.button_pressed = setup.get("spectate", false)
	_mode.text = "CPU vs CPU" if _mode.button_pressed else "Player vs CPU"
	_mode.tooltip_text = "Switch between Player vs CPU and CPU vs CPU"
	_mode.toggled.connect(_change_mode)
	head.add_child(Look.label("Switch mode", &"", 18))
	head.add_child(_mode)
	var sides := HBoxContainer.new()
	sides.size_flags_vertical = SIZE_EXPAND_FILL
	stack.add_child(sides)
	for side in ["player", "cpu"]:
		_make_side(sides, side)
		_refresh(side)
	var foot := HBoxContainer.new()
	stack.add_child(foot)
	foot.add_child(Look.button("Back to Title", closed.emit))
	var help := Look.label("First Chieftain to fall loses.   ·   Lowering the cap clears armies over budget.", &"QuietLabel", 16)
	help.size_flags_horizontal = SIZE_EXPAND_FILL
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(help)
	var start := Look.button("Start", _start)
	start.custom_minimum_size.x = 160
	foot.add_child(start)
	start.grab_focus()


func _make_side(parent: HBoxContainer, side: String) -> void:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", Look.panel(Look.LEDGER_SURFACE, Look.LEDGER_EDGE, 14))
	parent.add_child(panel)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	var heading := Look.label("", &"SectionTitle", 23)
	stack.add_child(heading)
	var actions := HBoxContainer.new()
	stack.add_child(actions)
	var tier := OptionButton.new()
	for chief in _chiefs:
		tier.add_item("Chieftain T%d   ·   %d pts" % [chief.tier, chief.cost])
	tier.item_selected.connect(_tier_changed.bind(side))
	tier.size_flags_horizontal = SIZE_EXPAND_FILL
	actions.add_child(tier)
	actions.add_child(Look.button("Random Fill", _fill.bind(side, false)))
	actions.add_child(Look.button("Reroll", _fill.bind(side, true)))
	actions.add_child(Look.button("Clear", _clear.bind(side)))
	var summary := Look.label("", &"", 18)
	stack.add_child(summary)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	var rows := {}
	for preset in _roster:
		var row := HBoxContainer.new()
		list.add_child(row)
		var label := Look.label("%s   ·   Lv %d   ·   %d pts" % [str(preset.id).capitalize(), preset.level, preset.cost], &"", 16)
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(label)
		var minus := Look.button("−", _step.bind(side, preset.id, -1))
		var plus := Look.button("+", _step.bind(side, preset.id, 1))
		var count := Look.label("", &"", 18)
		count.custom_minimum_size.x = 42
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for control in [minus, count, plus]:
			control.custom_minimum_size.x = 48
			row.add_child(control)
		rows[preset.id] = {"minus": minus, "plus": plus, "count": count}
	_columns[side] = {"heading": heading, "tier": tier, "summary": summary, "rows": rows}


func _refresh(side: String) -> void:
	var army: Dictionary = setup[side]
	var col: Dictionary = _columns[side]
	col.heading.text = ("First army" if side == "player" else "Second army") if _mode.button_pressed else ("Player" if side == "player" else "CPU")
	col.summary.text = "%s    ·    %d / %d warriors" % [Fill.summary(army), army.units, Points.MAX_ARMY_UNITS]
	col.tier.select(army.chieftain_tier)
	for chief in _chiefs:
		col.tier.set_item_disabled(chief.tier, chief.cost > army.remaining + _chiefs[army.chieftain_tier].cost)
	for preset in _roster:
		var row: Dictionary = col.rows[preset.id]
		var n := int(army.counts.get(preset.id, 0))
		row.count.text = str(n)
		row.minus.disabled = n == 0
		row.plus.disabled = army.units >= Points.MAX_ARMY_UNITS or army.remaining < preset.cost


func _manual(side: String, tier: int, counts: Dictionary) -> void:
	var army := {"cap": setup.cap, "chieftain_tier": tier, "chieftain_id": _chiefs[tier].id,
		"counts": counts, "seed": setup[side].seed, "units": 0}
	var cost := Points.army_cost(army)
	if cost >= 0 and cost <= setup.cap:
		for n in counts.values():
			army.units += n
		army.spent = cost
		army.remaining = setup.cap - cost
		setup[side] = army
	_refresh(side)


func _change_mode(spectate: bool) -> void:
	setup.spectate = spectate
	_mode.text = "CPU vs CPU" if spectate else "Player vs CPU"
	for side in _columns:
		_refresh(side)


func _change_cap(value: float) -> void:
	setup.cap = Points.clamp_cap(int(value))
	for side in _columns:
		var army: Dictionary = setup[side]
		if army.spent > setup.cap:
			_clear(side)
		else:
			_manual(side, army.chieftain_tier, army.counts)


func _tier_changed(index: int, side: String) -> void:
	_manual(side, index, setup[side].counts)


func _step(side: String, id: String, delta: int) -> void:
	var counts: Dictionary = setup[side].counts.duplicate()
	counts[id] = int(counts.get(id, 0)) + delta
	if counts[id] == 0:
		counts.erase(id)
	_manual(side, setup[side].chieftain_tier, counts)


func _clear(side: String) -> void:
	_manual(side, 0, {})


func _fill(side: String, reroll: bool) -> void:
	var army: Dictionary = setup[side]
	setup[side] = Fill.reroll(army) if reroll else Fill.random_fill(setup.cap, randi_range(1, 999999))
	_refresh(side)


func _start() -> void:
	_cap.apply()
	started.emit(setup)
