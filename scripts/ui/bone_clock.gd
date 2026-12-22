extends Control
## The bone clock (V4, half-moon horizon arc) left of the top-right strips (Job 36).
## A sky vault for the schedule phase sits under a limestone arch. The sun, the setting dusk orb or the moon rides a
## semicircle over the soot horizon sill, clipped to the vault so it sinks behind the sill. The sill carries the time
## in tabular figures between two dots painted for the phase. Working day 06:00–18:00, dusk hearth 18:00–21:00,
## night 21:00–06:00. The layers are the pack's 2x slices drawn at half size.

const OchreHud = preload("res://scripts/ui/ochre_hud.gd")

const SKIES := {
	"day": preload("res://assets/ui/iron_oxblood/bone_clock_v4/bone_clock_v4_sky_day.png"),
	"dusk": preload("res://assets/ui/iron_oxblood/bone_clock_v4/bone_clock_v4_sky_dusk.png"),
	"night": preload("res://assets/ui/iron_oxblood/bone_clock_v4/bone_clock_v4_sky_night.png"),
}
const ORBS := {
	"day": preload("res://assets/ui/iron_oxblood/bone_clock_v4/bone_clock_v4_celestial_sun.png"),
	"dusk": preload("res://assets/ui/iron_oxblood/bone_clock_v4/bone_clock_v4_celestial_dusk.png"),
	"night": preload("res://assets/ui/iron_oxblood/bone_clock_v4/bone_clock_v4_celestial_moon.png"),
}
const FRAME = preload("res://assets/ui/iron_oxblood/bone_clock_v4/bone_clock_v4_frame.png")

const SIZE := Vector2(128, 66)
const ORBIT_CENTER := Vector2(64, 48)
const ORBIT_RADIUS := 27.0
const ORB_SIZE := 22.0
## The middle of the obsidian sill (rows 96–123 of the 2x frame).
const SILL_Y := 55.0
const FADE_SECONDS := 1.5
const PHASE_NAMES := {"day": "Working Day", "dusk": "Dusk Hearth", "night": "Night"}
const DIGITS := {"day": Color("#EFE9DC"), "dusk": Color("#EFE9DC"), "night": Color("#EFE9DC")}
const DOTS := {"day": Color("#A88948"), "dusk": Color("#B53E36"), "night": Color("#EFE9DC")}

var hour := 7.5
var phase := "day"
var _shown_minute := -1
var _old_sky: TextureRect
var _sky: TextureRect
var _orb: TextureRect
var _readout: Control
var _fade: Tween


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_old_sky = _layer(null)
	_old_sky.modulate.a = 0.0
	_sky = _layer(SKIES["day"])
	# The vault's alpha masks the orb, so a setting sun or moon disappears cleanly at the horizon.
	_sky.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_orb = TextureRect.new()
	_orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_orb.stretch_mode = TextureRect.STRETCH_SCALE
	_orb.size = Vector2(ORB_SIZE, ORB_SIZE)
	_orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_orb.texture = ORBS["day"]
	_sky.add_child(_orb)
	_layer(FRAME)
	_readout = Control.new()
	_readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_readout.size = SIZE
	_readout.draw.connect(_draw_readout)
	add_child(_readout)
	_apply()


func _layer(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.size = SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


## Called from the HUD's clock update. The phase comes from the hour, the same bands the daily schedule uses.
func set_time(value: float, _phase_label: String = "") -> void:
	hour = fposmod(value, 24.0)
	var next := phase_for(hour)
	var minute := int(hour * 60.0)
	if next == phase and minute == _shown_minute:
		return
	_shown_minute = minute
	if next != phase:
		_crossfade(phase)
		phase = next
	_apply()


static func phase_for(value: float) -> String:
	var h := fposmod(value, 24.0)
	if h >= 6.0 and h < 18.0:
		return "day"
	if h >= 18.0 and h < 21.0:
		return "dusk"
	return "night"


## The orb's angle on the arc in degrees: 180 is the left end of the sill and 0 the right.
static func orbit_degrees(value: float) -> float:
	var h := fposmod(value, 24.0)
	match phase_for(h):
		"day":
			return 166.0 - (h - 6.0) / 12.0 * 152.0
		"dusk":
			return 28.0 - (h - 18.0) / 3.0 * 20.0
	return 166.0 - fposmod(h - 21.0, 24.0) / 9.0 * 152.0


static func orbit_point(value: float) -> Vector2:
	var rad := deg_to_rad(orbit_degrees(value))
	return ORBIT_CENTER + Vector2(cos(rad), -sin(rad)) * ORBIT_RADIUS


func time_text() -> String:
	var h := int(hour)
	return "%02d:%02d" % [h, int((hour - float(h)) * 60.0)]


func phase_name() -> String:
	return PHASE_NAMES[phase]


## Hours until the schedule moves on, and the phase it moves to.
func next_phase() -> Array:
	match phase:
		"day":
			return [18.0 - hour, "dusk"]
		"dusk":
			return [21.0 - hour, "night"]
	return [fposmod(6.0 - hour, 24.0), "day"]


func _apply() -> void:
	_sky.texture = SKIES[phase]
	_orb.texture = ORBS[phase]
	_orb.position = orbit_point(hour) - Vector2(ORB_SIZE, ORB_SIZE) * 0.5
	var left: Array = next_phase()
	var minutes := int(ceilf(float(left[0]) * 60.0))
	tooltip_text = "%s · %s\n%dh %02dm until %s" % [phase_name(), time_text(), minutes / 60, minutes % 60, PHASE_NAMES[str(left[1])]]
	_readout.queue_redraw()


## The new sky fades in over the old one when the phase changes, unless reduced motion is on.
func _crossfade(from_phase: String) -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if not is_inside_tree() or Preferences.get_value("reduced_motion") == true:
		_old_sky.modulate.a = 0.0
		_sky.modulate.a = 1.0
		return
	_old_sky.texture = SKIES[from_phase]
	_old_sky.modulate.a = 1.0
	_sky.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(_sky, "modulate:a", 1.0, FADE_SECONDS)
	_fade.tween_property(_old_sky, "modulate:a", 0.0, 0.01)


func _draw_readout() -> void:
	var font: Font = OchreHud.tabular_bold()
	var text := time_text()
	var fs := 12
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := SIZE.x * 0.5 - tw * 0.5
	var baseline := SILL_Y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5 - 0.5
	_readout.draw_string(font, Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DIGITS[phase])
	var dot: Color = DOTS[phase]
	_readout.draw_circle(Vector2(x - 7.0, SILL_Y), 2.0, dot)
	_readout.draw_circle(Vector2(x + tw + 7.0, SILL_Y), 2.0, dot)
