extends Control
## A hairline meter under one ability hint on the vitals slab (Job 36, side job A7): the roll cooldown refilling,
## or the Hunting Bow's pull with a bone mark at the shortest draw that looses an arrow. It takes no input and
## hides itself while it has nothing to show.

const TROUGH := Color(0.34, 0.286, 0.196, 0.45)
const FILL := Color("#8C231E")
const READY := Color("#A88948")
const MARK := Color("#EFE9DC")
const HEIGHT := 3.0

## 0..1 fill share; below zero hides the tick.
var share := -1.0
## Optional threshold mark as a share (the bow's minimum draw); below zero draws none.
var mark := -1.0
## Draw the fill in the sand stamina tone once it reaches the mark (the bow is ready to loose).
var ready_at_mark := false
var _period := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(0.0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0


## A cooldown that counts down to zero: the tick fills as it recovers, from the longest wait seen since it was last
## ready, and hides once ready.
func show_cooldown(remaining: float) -> void:
	if remaining <= 0.0:
		_period = 0.0
		set_share(-1.0)
		return
	_period = maxf(_period, remaining)
	set_share(1.0 - remaining / _period)


func set_share(next: float, next_mark: float = -1.0) -> void:
	if is_equal_approx(next, share) and is_equal_approx(next_mark, mark):
		return
	share = next
	mark = next_mark
	# Keep the row's height when hidden, so the hints above never jump.
	modulate.a = 1.0 if share >= 0.0 else 0.0
	queue_redraw()


func _draw() -> void:
	if share < 0.0:
		return
	var rect := Rect2(Vector2(0.0, (size.y - HEIGHT) * 0.5), Vector2(size.x, HEIGHT))
	draw_rect(rect, TROUGH)
	var tone := READY if ready_at_mark and mark >= 0.0 and share >= mark else FILL
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(share, 0.0, 1.0), rect.size.y)), tone)
	if mark > 0.0 and mark < 1.0:
		var x := roundf(rect.size.x * mark)
		draw_rect(Rect2(Vector2(x - 1.0, rect.position.y - 1.0), Vector2(2.0, rect.size.y + 2.0)), MARK)
