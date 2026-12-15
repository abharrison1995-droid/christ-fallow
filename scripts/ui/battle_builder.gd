extends PanelContainer
## Both columns edit the same army format used by BattleFill and the field.
## Job 36 (side job A7): the builder wears the Ochre & Bone limestone slab like the Build drawer, with the tally and
## Barlow title, borderless unit rows that take the sand wash once picked, soot secondary buttons and a red ochre Start.

signal closed
signal started(setup: Dictionary)

const Look = preload("res://scripts/ui/fallow_theme.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
const OchreHud = preload("res://scripts/ui/ochre_hud.gd")
const Points = preload("res://scripts/core/battle_points.gd")
const Fill = preload("res://scripts/core/battle_fill.gd")

const SUBTITLE := "Two armies, one field"

var setup: Dictionary
var _columns := {}
var _roster := Points.roster()
var _chiefs := Points.chieftain_presets()
var _cap := SpinBox.new()
var _mode := Button.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Look.create_bone_ledger()
	var backdrop := StyleBoxFlat.new()
	backdrop.bg_color = Look.LEDGER_BG
	backdrop.set_content_margin_all(18)
	add_theme_stylebox_override("panel", backdrop)
	var slab := PanelContainer.new()
	slab.add_theme_stylebox_override("panel", BuildSkin.slab_style())
	add_child(slab)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	slab.add_child(stack)
	_make_header(stack)
	var sides := HBoxContainer.new()
	sides.size_flags_vertical = SIZE_EXPAND_FILL
	sides.add_theme_constant_override("separation", 22)
	stack.add_child(sides)
	for side in ["player", "cpu"]:
		if side == "cpu":
			var rule := ColorRect.new()
			rule.color = Color(BuildSkin.RULE, 0.8)
			rule.custom_minimum_size.x = 2
			rule.mouse_filter = MOUSE_FILTER_IGNORE
			sides.add_child(rule)
		_make_side(sides, side)
		_refresh(side)
	stack.add_child(_rule())
	var foot := HBoxContainer.new()
	stack.add_child(foot)
	var back := Look.button("Back to Title", closed.emit, &"SootButton")
	back.custom_minimum_size = Vector2(170, 42)
	foot.add_child(back)
	var help := Look.label("First Chieftain to fall loses.   ·   Lowering the cap clears armies over budget.", &"", 16)
	BuildSkin.style_text(help, Look.body_font(), 16, Look.LEDGER_MUTED)
	help.size_flags_horizontal = SIZE_EXPAND_FILL
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(help)
	var start := Look.button("Start", _start, &"PrimaryButton")
	start.custom_minimum_size = Vector2(170, 42)
	start.add_theme_font_override("font", BuildSkin.display_font())
	start.add_theme_font_size_override("font_size", 21)
	foot.add_child(start)
	start.grab_focus()


## The tally and title, the cap and mode controls on the right, then the subtitle and the charcoal rule.
func _make_header(stack: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	stack.add_child(head)
	var mark := TextureRect.new()
	mark.texture = BuildSkin.TALLY
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.custom_minimum_size = Vector2(50, 46)
	mark.size_flags_vertical = SIZE_SHRINK_CENTER
	head.add_child(mark)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", -4)
	head.add_child(titles)
	var heading := Look.label("Custom Battle", &"", 38)
	heading.uppercase = true
	BuildSkin.style_text(heading, BuildSkin.display_font(), 38, BuildSkin.INK)
	titles.add_child(heading)
	var subtitle := Look.label(SUBTITLE, &"", 20)
	subtitle.uppercase = true
	BuildSkin.style_text(subtitle, BuildSkin.display_font(false), 20, BuildSkin.HEADING_INK)
	titles.add_child(subtitle)
	head.add_child(_caption("Points per side"))
	_cap.max_value = Points.MAX_CAP
	_cap.value = setup.cap
	_cap.custom_minimum_size.x = 140
	_cap.size_flags_vertical = SIZE_SHRINK_CENTER
	_cap.value_changed.connect(_change_cap)
	var field := _cap.get_line_edit()
	field.add_theme_font_override("font", OchreHud.tabular_bold())
	field.add_theme_font_size_override("font_size", 18)
	head.add_child(_cap)
	head.add_child(_caption("Switch mode"))
	_mode.toggle_mode = true
	_mode.theme_type_variation = &"SootButton"
	_mode.button_pressed = setup.get("spectate", false)
	_mode.text = "CPU vs CPU" if _mode.button_pressed else "Player vs CPU"
	_mode.tooltip_text = "Switch between Player vs CPU and CPU vs CPU"
	_mode.custom_minimum_size = Vector2(160, 40)
	_mode.size_flags_vertical = SIZE_SHRINK_CENTER
	_mode.toggled.connect(_change_mode)
	# A toggled soot button keeps its soot face; the theme's pressed style is for momentary presses.
	_mode.add_theme_stylebox_override("hover_pressed", theme.get_stylebox("hover", &"SootButton"))
	_mode.add_theme_stylebox_override("pressed", theme.get_stylebox("normal", &"SootButton"))
	head.add_child(_mode)
	stack.add_child(_rule())


func _make_side(parent: HBoxContainer, side: String) -> void:
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation", 8)
	parent.add_child(stack)
	var heading := Look.label("", &"", 24)
	heading.uppercase = true
	BuildSkin.style_text(heading, BuildSkin.display_font(), 24, BuildSkin.HEADING_INK)
	stack.add_child(heading)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	stack.add_child(actions)
	var tier := OptionButton.new()
	for chief in _chiefs:
		tier.add_item("Chieftain T%d   ·   %d pts" % [chief.tier, chief.cost])
	tier.item_selected.connect(_tier_changed.bind(side))
	tier.size_flags_horizontal = SIZE_EXPAND_FILL
	tier.custom_minimum_size.y = 38
	for slot in ["normal", "hover", "pressed", "hover_pressed"]:
		tier.add_theme_stylebox_override(slot, _trough(slot != "normal"))
	tier.add_theme_color_override("font_pressed_color", Look.LEDGER_INK)
	tier.add_theme_color_override("font_hover_pressed_color", Look.LEDGER_INK)
	actions.add_child(tier)
	for spec in [["Random Fill", _fill.bind(side, false)], ["Reroll", _fill.bind(side, true)], ["Clear", _clear.bind(side)]]:
		var button := Look.button(spec[0], spec[1], &"SootButton")
		button.custom_minimum_size.y = 38
		actions.add_child(button)
	var summary := Look.label("", &"", 17)
	BuildSkin.style_text(summary, Look.body_bold_font(), 17, BuildSkin.INK)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(summary)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	BuildSkin.style_scrollbar(scroll.get_v_scroll_bar())
	stack.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	scroll.add_child(list)
	var rows := {}
	for preset in _roster:
		var band := PanelContainer.new()
		band.mouse_filter = MOUSE_FILTER_IGNORE
		list.add_child(band)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		band.add_child(row)
		var unit_name := str(preset.id).capitalize().replace(" T ", " T")
		var label := Look.label("%s   ·   Lv %d   ·   %d pts" % [unit_name, preset.level, preset.cost], &"", 16)
		BuildSkin.style_text(label, Look.body_bold_font(), 16, BuildSkin.INK)
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		label.clip_text = true
		row.add_child(label)
		var minus := Look.button("−", _step.bind(side, preset.id, -1))
		var plus := Look.button("+", _step.bind(side, preset.id, 1))
		var count := Look.label("", &"", 18)
		BuildSkin.style_text(count, OchreHud.tabular_bold(), 18, BuildSkin.INK)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for control in [minus, count, plus]:
			control.custom_minimum_size.x = 40
			if control is Button:
				OchreHud.strip_button(control, 20)
			row.add_child(control)
		rows[preset.id] = {"minus": minus, "plus": plus, "count": count, "band": band}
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
		row.band.add_theme_stylebox_override("panel", _band(n > 0))


## A picked unit's row takes the sand wash and the red ochre mark down its left edge; the rest stay bare on the slab.
static func _band(picked: bool) -> StyleBoxFlat:
	var style := BuildSkin.row_style(Look.SAND_WASH if picked else Color.TRANSPARENT)
	style.content_margin_left = 14
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	if picked:
		style.border_color = Look.OCHRE_RED
		style.border_width_left = 4
	return style


## The recessed field the pack gives inputs: a deeper sand with a darker top lip.
static func _trough(lit: bool) -> StyleBoxFlat:
	var style := Look.panel(Look.SAND_HOVER if lit else Color("e4d8c4"), Color("b9a98f"), 9, 3)
	style.set_border_width_all(1)
	style.border_width_top = 2
	style.content_margin_left = 12
	return style


static func _caption(text: String) -> Label:
	var label := Look.label(text, &"", 17)
	label.uppercase = true
	BuildSkin.style_text(label, BuildSkin.display_font(false), 17, BuildSkin.HEADING_INK)
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	return label


static func _rule() -> TextureRect:
	var rule := TextureRect.new()
	rule.texture = BuildSkin.DIVIDER
	rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rule.stretch_mode = TextureRect.STRETCH_SCALE
	rule.custom_minimum_size.y = 5
	rule.modulate = Color(1, 1, 1, 0.42)
	rule.mouse_filter = MOUSE_FILTER_IGNORE
	return rule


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
