extends PanelContainer
## An encounter meter below the top status row. All controls pass pointer input through.

const Look = preload("res://scripts/ui/fallow_theme.gd")

var _title: Label
var _phase: Label
var _meter: ProgressBar


func _ready() -> void:
	name = "BossHealthBar"
	mouse_filter = MOUSE_FILTER_IGNORE
	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 5)
	add_child(rows)
	var headings := HBoxContainer.new()
	headings.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_child(headings)
	_title = Look.label("", &"SectionTitle", 18)
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	headings.add_child(_title)
	_phase = Look.label("", &"QuietLabel", 14)
	headings.add_child(_phase)
	_meter = ProgressBar.new()
	_meter.mouse_filter = MOUSE_FILTER_IGNORE
	_meter.custom_minimum_size.y = 9.0
	_meter.show_percentage = false
	_meter.max_value = 1.0
	_meter.step = 0.0
	var background := StyleBoxFlat.new()
	background.bg_color = Color("34231e")
	_meter.add_theme_stylebox_override("background", background)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("a94529")
	_meter.add_theme_stylebox_override("fill", fill)
	rows.add_child(_meter)
	hide()


func add_notch(ratio: float) -> void:
	var notch := ColorRect.new()
	notch.name = "Threshold%d" % roundi(ratio * 100.0)
	notch.color = Color("f2d2a1")
	notch.mouse_filter = MOUSE_FILTER_IGNORE
	notch.anchor_left = ratio
	notch.anchor_right = ratio
	notch.anchor_bottom = 1.0
	notch.offset_left = -1.0
	notch.offset_right = 1.0
	_meter.add_child(notch)


func present(title: String, phase: int, ratio: float, tell: String) -> void:
	_title.text = title
	_phase.text = "Phase %d" % phase if tell.is_empty() else "Phase %d · %s" % [phase, tell]
	_meter.value = ratio
	show()
