extends SceneTree
## Measure the baked walking surface before choosing O10 crossing treatments.

const Layout = preload("res://scripts/core/world_layout.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Heightfield = preload("res://scripts/core/overhaul_heightfield.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const APPROACH_M := 10.0
const LANE_OFFSETS_M := [-4.0, 0.0, 4.0]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var tile_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--height-dir="):
			tile_dir = arg.trim_prefix("--height-dir=").replace("\\", "/")
	var field := Heightfield.new()
	var error := field.load_tiles(tile_dir, Layout.DEFAULT_ID)
	if error != OK:
		push_error("Could not load Crown Ridges height tiles: " + error_string(error))
		quit(1)
		return
	var layout := Layout.new(field)
	var river := layout.source.item_by_id(layout.source.barriers, "fallow_river")
	var surface_y: float = river["surface_y_m"]
	var walkability := Walkability.new(layout.source, field)
	walkability.bake()
	var span := ceili(layout.river_width * 0.5 + APPROACH_M)
	var crossings := layout.river_crossings()
	var total_samples := 0
	var wet_edge_samples := 0
	var failures := 0
	print("FORD AUDIT | 1 m samples | lanes across river at -4 m, 0 m, +4 m | max wade %.2f m" % Walkability.MAX_WADE_DEPTH)
	for crossing in crossings:
		var frame := layout.river_frame(crossing["pos"])
		for offset in LANE_OFFSETS_M:
			var deepest := 0.0
			var wet_samples := 0
			var deep_samples := 0
			for x in range(-span, span + 1):
				var sample := _point(frame, float(x), offset)
				if not World.barrier_contains(river, sample):
					continue
				var depth := maxf(0.0, surface_y - field.height_at(sample))
				if depth == 0.0:
					continue
				wet_samples += 1
				deepest = maxf(deepest, depth)
				var is_deep := depth > Walkability.MAX_WADE_DEPTH
				if is_deep:
					deep_samples += 1
				var flags := walkability.contact_flags(sample)
				var expected := Walkability.DEEP_WATER if is_deep else Walkability.SHALLOWS
				if (flags & (Walkability.DEEP_WATER | Walkability.SHALLOWS)) != expected:
					# A thin shoreline film can straddle the quantized 2 m terrain samples.
					if flags == 0 and depth <= 2.0 * Heightfield.HEIGHT_UNIT:
						wet_edge_samples += 1
						continue
					failures += 1
					print("  Water flags disagree at ", sample, " depth ", depth, " flags ", flags)
			var open := walkability.line_open(_point(frame, -span, offset), _point(frame, span, offset), {})
			var treatment := "walkway or grade adjustment" if deep_samples > 0 else "shallow-bed dressing"
			print("%s | lane %+0.0f m | depth %.3f m | %d wet, %d deep | straight nav %s | %s" %
				[crossing["id"], offset, deepest, wet_samples, deep_samples, "open" if open else "closed", treatment])
			if wet_samples == 0:
				failures += 1
			total_samples += wet_samples
	print("FORD AUDIT %s | %d fords | %d wet samples | %d shoreline films | %d failures" %
		["PASS" if failures == 0 and not crossings.is_empty() else "FAIL",
		crossings.size(), total_samples, wet_edge_samples, failures])
	quit(0 if failures == 0 and not crossings.is_empty() else 1)


func _point(frame: Transform3D, cross: float, along: float) -> Vector2:
	var point := frame * Vector3(cross, 0.0, along)
	return Vector2(point.x, point.z)
