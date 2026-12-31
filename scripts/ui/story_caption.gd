extends Label
## Caption source stays plain text, including the authored speaker newline and pauses.
const Iron = preload("res://scripts/ui/iron_oxblood_theme.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
var speaker := ""
var _last := ""
var _last_speaker := ""
var explicit_speaker := false
var _panel: PanelContainer
var _name: Label
var _line: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	self_modulate.a = 0.0
	clip_text = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.theme = Iron.shared()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", Iron.slice_style("panel_obsidian_double_brass_9slice", [34,16,34,18]))
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_bottom = -38
	_panel.offset_top = -38
	_panel.hide()
	var box := VBoxContainer.new()
	_panel.add_child(box)
	_name = Look.label("", &"SectionTitle", 22)
	_name.add_theme_stylebox_override("normal", Iron.slice_style("panel_subcard_9slice", [16,4,16,4]))
	_name.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_color_override("font_color", Color("edc57d"))
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_name)
	_line = Look.label("", &"Body", 30)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_color_override("font_color", Color("fff2d6"))
	box.add_child(_line)
	resized.connect(_size_plate)
	_size_plate()


func _size_plate() -> void:
	var half := minf(size.x * 0.42, 555.0)
	# Bound a centred nameplate as well as the wrapping body.
	_name.custom_minimum_size.x = minf(half * 2 - 76, 42 + _name.get_theme_font("font").get_string_size(
		_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _name.get_theme_font_size("font_size")).x)
	_panel.offset_left = -half
	_panel.offset_right = half
	_panel.offset_top = -38


func _process(delta: float) -> void:
	if text != _last or speaker != _last_speaker:
		_last_speaker = speaker
		_last = text
		_panel.visible = not text.is_empty()
		var split := -1 if explicit_speaker else text.find("\n")
		_name.text = text.left(split) if split >= 0 else speaker
		_name.visible = not _name.text.is_empty()
		_line.text = text.substr(split+1)
		_size_plate()
		_panel.modulate.a = 1.0 if Preferences.get_value("reduced_motion") == true else 0.4
	_panel.modulate.a = 1.0 if Preferences.get_value("reduced_motion") == true else minf(1.0, _panel.modulate.a + delta * 6.0)
