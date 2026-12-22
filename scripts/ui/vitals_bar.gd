extends Range
## One Chieftain vitals bar from the Ochre & Bone vitals pack (Job 36): a recessed stone trough, a 9-slice fill,
## a carved glyph and caption on the left and the value centred. The HP bar keeps an umber ghost that eases down
## after a hit, and below a quarter it switches to the brighter fill with a pulsing rust rim.

const Look = preload("res://scripts/ui/fallow_theme.gd")
const OchreHud = preload("res://scripts/ui/ochre_hud.gd")

const TROUGH = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/vitals_bar_trough_9slice.png")
const GHOST = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/vitals_fill_ghost_ash.png")
const LOW_FILL = preload("res://assets/ui/iron_oxblood/hud_strips_and_vitals/vitals_fill_hp_low.png")
const CRITICAL := Color("#B53E36")
const TEXT := Color("#EFE9DC")
const OUTLINE := Color(0.05, 0.045, 0.04, 0.85)
const GHOST_DELAY := 0.15
const GHOST_SECONDS := 0.35
const PULSE_HZ := 1.6

## The share under which the bar reads as critical; 0 turns the warning off (stamina).
var critical_ratio := 0.0
## Whether a drop leaves the umber ghost trailing behind (HP only).
var trails := false
var caption := ""
var value_label: Label
var _fill: Texture2D
var _icon: Texture2D
var _ghost := -1.0
var _ghost_tween: Tween
var _pulse := 0.0


func _init(fill_texture: Texture2D = null, icon_texture: Texture2D = null, caption_text: String = "", height: float = 24.0) -> void:
	_fill = fill_texture
	_icon = icon_texture
	caption = caption_text
	step = 0.0
	custom_minimum_size = Vector2(120, height)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	value_label = Label.new()
	value_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value_label.add_theme_font_override("font", OchreHud.tabular_bold())
	value_label.add_theme_font_size_override("font_size", 15)
	value_label.add_theme_color_override("font_color", TEXT)
	value_label.add_theme_color_override("font_outline_color", OUTLINE)
	value_label.add_theme_constant_override("outline_size", 4)
	add_child(value_label)
	value_changed.connect(_on_value_changed)
	changed.connect(queue_redraw)


static var _styles := {}


## One shared 9-slice style per texture, so drawing allocates nothing.
static func nine(texture: Texture2D, margins: Array) -> StyleBoxTexture:
	if _styles.has(texture):
		return _styles[texture]
	var style := StyleBoxTexture.new()
	_styles[texture] = style
	style.texture = texture
	style.texture_margin_left = margins[0]
	style.texture_margin_top = margins[1]
	style.texture_margin_right = margins[2]
	style.texture_margin_bottom = margins[3]
	return style


func is_critical() -> bool:
	return critical_ratio > 0.0 and ratio > 0.0 and ratio < critical_ratio


func ghost_value() -> float:
	return maxf(_ghost, value)


func _on_value_changed(next: float) -> void:
	if _ghost < 0.0 or next >= _ghost or not is_inside_tree() or not trails:
		_ghost = next
	elif _ghost_tween == null or not _ghost_tween.is_running():
		# The trailing umber bar waits a beat, then eases down to the new value.
		_ghost_tween = create_tween()
		_ghost_tween.tween_interval(GHOST_DELAY)
		_ghost_tween.tween_method(_set_ghost, _ghost, next, GHOST_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	else:
		_ghost_tween.kill()
		_ghost_tween = create_tween()
		_ghost_tween.tween_method(_set_ghost, _ghost, next, GHOST_SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	set_process(is_critical())
	queue_redraw()


func _set_ghost(next: float) -> void:
	_ghost = next
	queue_redraw()


func _process(delta: float) -> void:
	if not is_critical():
		set_process(false)
		queue_redraw()
		return
	_pulse = fmod(_pulse + delta * PULSE_HZ, 1.0)
	queue_redraw()


func _share(amount: float) -> float:
	var span := max_value - min_value
	return clampf((amount - min_value) / span, 0.0, 1.0) if span > 0.0 else 0.0


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	nine(TROUGH, [8, 6, 8, 6]).draw(get_canvas_item(), rect)
	var inner := rect.grow_individual(-3.0, -3.0, -3.0, -3.0)
	var ghost_share := _share(ghost_value())
	if ghost_share > _share(value) + 0.001:
		_draw_fill(GHOST, inner, ghost_share)
	_draw_fill(LOW_FILL if is_critical() else _fill, inner, _share(value))
	if is_critical():
		var glow := 1.0 if Preferences.get_value("reduced_motion") == true else 0.55 + 0.45 * sin(_pulse * TAU)
		draw_rect(rect.grow(-0.5), Color(CRITICAL, glow), false, 2.0)
	# The carved glyph and caption sit at the left of the bar.
	var x := 9.0
	if _icon != null:
		var side := minf(16.0, size.y - 6.0)
		draw_texture_rect(_icon, Rect2(x, (size.y - side) * 0.5, side, side), false)
		x += side + 5.0
	if not caption.is_empty():
		var font: Font = Look.body_bold_font()
		var fs := 12
		var baseline := (size.y + font.get_ascent(fs) - font.get_descent(fs)) * 0.5
		draw_string_outline(font, Vector2(x, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, OUTLINE)
		draw_string(font, Vector2(x, baseline), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TEXT)


func _draw_fill(texture: Texture2D, inner: Rect2, share: float) -> void:
	if share <= 0.0 or texture == null:
		return
	# Keep the rounded ends whole: very short fills still draw at the width of both caps.
	var width := maxf(inner.size.x * share, minf(12.0, inner.size.x))
	nine(texture, [6, 4, 6, 4]).draw(get_canvas_item(), Rect2(inner.position, Vector2(width, inner.size.y)))
