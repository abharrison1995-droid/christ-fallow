extends RefCounted
## Seeded approaches on dry ground, clear of the camp's built footprint.

const Placement = preload("res://scripts/core/world_placement.gd")


static func approach(state: Node, camp: Vector3, rng: RandomNumberGenerator, minimum: float, maximum: float) -> Array[Vector3]:
	var nav: RefCounted = state.get_overhaul_navigation()
	if nav == null or not nav.is_ready():
		return []
	var phase := rng.randf_range(0.0, TAU)
	for i in range(32):
		var direction := Vector3.FORWARD.rotated(Vector3.UP, phase + TAU * i / 32.0)
		var spawn: Vector3 = nav.ground(camp + direction * rng.randf_range(minimum, maximum))
		var approach_point: Vector3 = nav.ground(camp + direction * 9.0)
		if not open(nav, spawn) or not open(nav, approach_point):
			continue
		if not nav.can_traverse(spawn, approach_point):
			var route: PackedVector3Array = nav.find_path(spawn, approach_point)
			if route.is_empty() or route[-1].distance_to(approach_point) > 4.0:
				continue
		return [spawn, approach_point]
	return []


static func open(nav: RefCounted, point: Vector3) -> bool:
	return Placement.is_dry(nav, point) and not nav.is_cell_blocked(nav.world_to_cell(point))
