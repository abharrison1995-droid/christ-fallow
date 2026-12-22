extends PanelContainer
## The encounter meter below the top status row (Job 36, side job A7): the boss's name in the display face and
## its phase on a slim limestone slab, over the Chieftain's own ochre HP bar with the umber ghost trailing hits
## and bone notches at the phase thresholds. The active tell reads in red ochre. All controls pass pointer input
## through.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const OchreHud = preload("res://scripts/ui/ochre_hud.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")
const VitalsBar = preload("res://scripts/ui/vitals_bar.gd")
const SLAB = preload("res://assets/ui/iron_oxblood/panels_and_frames/panel_subcard_9slice.png")
const FILL = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/vitals_fill_hp_oxblood.png")

const SLAB_OPACITY := 0.94
const METER_HEIGHT := 16.0
const NOTCH := Color("#A88948")
const NOTCH_SHADOW := Color(0.05, 0.045, 0.04, 0.80)
const TELL_INK := Color("#B53E36")

var _title: Label
var _phase: Label
var _meter: VitalsBar


func _ready() -> void:
	name = "BossHealthBar"
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", BuildSkin.texture_style(SLAB, [12, 12, 12, 12], [16, 7, 16, 9]))
	self_modulate = Color(1, 1, 1, SLAB_OPACITY)
	var rows := VBoxContainer.new()
	rows.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 4)
	add_child(rows)
	var headings := HBoxContainer.new()
	headings.mouse_filter = MOUSE_FILTER_IGNORE
	headings.add_theme_constant_override("separation", 10)
	rows.add_child(headings)
	_title = Label.new()
	_title.uppercase = true
	_title.mouse_filter = MOUSE_FILTER_IGNORE
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_title.clip_text = true
	BuildSkin.style_text(_title, BuildSkin.display_font(), 19, BuildSkin.INK)
	headings.add_child(_title)
	_phase = Label.new()
	_phase.mouse_filter = MOUSE_FILTER_IGNORE
	_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_phase.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_phase.size_flags_vertical = SIZE_FILL
	BuildSkin.style_text(_phase, Look.body_bold_font(), 14, OchreHud.UMBER)
	headings.add_child(_phase)
	_meter = VitalsBar.new(FILL, null, "", METER_HEIGHT)
	_meter.trails = true
	_meter.max_value = 1.0
	_meter.value = 1.0
	_meter.value_label.hide()
	rows.add_child(_meter)
	hide()


## A bone tick at a phase threshold, as a share of the bar.
func add_notch(ratio: float) -> void:
	var notch := ColorRect.new()
	notch.name = "Threshold%d" % roundi(ratio * 100.0)
	notch.color = NOTCH
	notch.mouse_filter = MOUSE_FILTER_IGNORE
	notch.anchor_left = ratio
	notch.anchor_right = ratio
	notch.anchor_top = 0.0
	notch.anchor_bottom = 1.0
	notch.offset_left = -1.0
	notch.offset_right = 1.0
	notch.offset_top = 2.0
	notch.offset_bottom = -2.0
	var shadow := ColorRect.new()
	shadow.color = NOTCH_SHADOW
	shadow.mouse_filter = MOUSE_FILTER_IGNORE
	shadow.show_behind_parent = true
	shadow.set_anchors_preset(Control.PRESET_FULL_RECT)
	shadow.offset_left = 1.0
	shadow.offset_right = 2.0
	notch.add_child(shadow)
	_meter.add_child(notch)


func present(title: String, phase: int, ratio: float, tell: String) -> void:
	_title.text = title
	_phase.text = "Phase %d" % phase if tell.is_empty() else "Phase %d · %s" % [phase, tell]
	_phase.add_theme_color_override("font_color", OchreHud.UMBER if tell.is_empty() else TELL_INK)
	_meter.value = ratio
	show()
