extends Control
## Camera-space announcement and projected champion name.
const Iron = preload("res://scripts/ui/iron_oxblood_theme.gd")
var heading := ""
var fighter := ""
var side := -1
var above := Vector2.INF
var factor := 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	factor = float(Preferences.get_value("ui_scale"))


func _draw() -> void:
	var accent := Iron.GOLD_HOVER if side < 0 else GameState.faction_color(side).lightened(0.18)
	var mid := size.x * 0.5
	var base := size.y - 106.0 * factor
	draw_rect(Rect2(0, 0, size.x, 36), Iron.RECESS)
	draw_rect(Rect2(0, base, size.x, size.y - base), Iron.RECESS)
	draw_line(Vector2(0, base), Vector2(size.x, base), Iron.BRASS, 2)
	var width := minf(size.x * 0.52, 680 * factor)
	var center := Vector2(mid, base)
	for sign_x in [-1, 1]:
		var p := center + Vector2(sign_x * width * 0.5, 0)
		draw_line(p, p + Vector2(sign_x * 94, 0), accent, 4)
		var tip := p + Vector2(sign_x * 114, 0)
		if side == 5:
			draw_rect(Rect2(tip - Vector2(9, 9), Vector2(18, 18)), accent)
		else:
			draw_colored_polygon(PackedVector2Array([tip + Vector2.UP*12, tip + Vector2.RIGHT*10,
				tip + Vector2.DOWN*12, tip + Vector2.LEFT*10]), accent)
	var bevel := Vector2(21, 0)
	var edge := Vector2(width*0.5, 0)
	var rise := Vector2.UP * 22 * factor
	var plate := PackedVector2Array([center-edge, center-edge+bevel+rise, center+edge-bevel+rise,
		center+edge, center+edge-bevel-rise, center-edge+bevel-rise, center-edge])
	draw_colored_polygon(plate, Iron.OXBLOOD_PRESSED)
	draw_polyline(plate, Iron.GOLD, 2, true)
	_line(heading.to_upper(), center, 18, Iron.BONE, false)
	_line(fighter, center + Vector2.DOWN*58*factor, 36, Iron.BONE, true)
	_line("ESC  /  SPACE    Skip", Vector2(size.x - 125*factor, size.y - 33*factor), 16, Iron.ASH, false)
	if above.is_finite():
		var box := Vector2(310, 44) * factor
		var pos := above.clamp(box*0.5 + Vector2(6,40), Vector2(size.x,base) - box*0.5 - Vector2(6,32))
		draw_rect(Rect2(pos-box*0.5, box), Color(Iron.RECESS, 0.92))
		draw_rect(Rect2(pos-box*0.5, box), Iron.GOLD, 2)
		_line(fighter, pos, 22, Iron.BONE, true)


func _line(value: String, pos: Vector2, height: int, tint: Color, display: bool) -> void:
	var font := Iron.display_font() if display else Iron.body_bold_font()
	var px := roundi(height * factor)
	var limit := size.x * 0.58
	while px > 15 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > limit:
		px -= 1
	var origin := pos + Vector2(-limit/2, (font.get_ascent(px)-font.get_descent(px))/2)
	draw_string(font, origin.round(), value, HORIZONTAL_ALIGNMENT_CENTER, limit, px, tint)
