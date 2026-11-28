extends RefCounted
## Shared crossing footprint for the gravel on the ground and the stones above it.

const Layout = preload("res://scripts/core/world_layout.gd")
const World = preload("res://scripts/core/overhaul_world_layout.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const BANK_RUNOUT := 6.0
const MASK_SPACING := 1.0
const MAX_HALF_WIDTH := 4.4


class Bed:
	var id: String
	var frame: Transform3D
	var half_length: float
	var phase: float

	func center(x: float) -> float:
		return sin(x * 0.074 + phase) * 1.12 + sin(x * 0.20 + phase * 1.9) * 0.34

	func half_width(x: float) -> float:
		var banks := smoothstep(half_length - 13.0, half_length - 4.0, absf(x))
		return 2.85 + banks * 0.60 + sin(x * 0.17 + phase) * 0.46 + sin(x * 0.38 - phase) * 0.24

	func weight(x: float, z: float) -> float:
		var edge := absf(z - center(x)) / half_width(x)
		var taper := 1.0 - smoothstep(half_length - BANK_RUNOUT, half_length, absf(x))
		return (1.0 - smoothstep(0.34, 1.0, edge)) * taper

	func bounds() -> Rect2:
		var first := frame * Vector3(-half_length, 0.0, -MAX_HALF_WIDTH - 1.5)
		var area := Rect2(Vector2(first.x, first.z), Vector2.ZERO)
		for x in [-half_length, half_length]:
			for z in [-MAX_HALF_WIDTH - 1.5, MAX_HALF_WIDTH + 1.5]:
				var point := frame * Vector3(x, 0.0, z)
				area = area.expand(Vector2(point.x, point.z))
		return area.grow(MASK_SPACING)


static func beds(layout: Layout) -> Array[Bed]:
	var result: Array[Bed] = []
	for crossing in layout.river_crossings():
		var bed := Bed.new()
		bed.id = crossing["id"]
		bed.frame = layout.river_frame(crossing["pos"])
		bed.half_length = layout.river_width * 0.5 + BANK_RUNOUT
		bed.phase = float(bed.id.hash() % 1001) / 1001.0 * TAU
		result.append(bed)
	return result


static func gravel_mask(layout: Layout, paths: Array[Bed]) -> Dictionary:
	if paths.is_empty():
		return {}
	var total := paths[0].bounds()
	for bed in paths:
		total = total.merge(bed.bounds())
	var pixels := Vector2i((total.size / MASK_SPACING).ceil())
	total.size = Vector2(pixels) * MASK_SPACING
	var image := Image.create(pixels.x, pixels.y, false, Image.FORMAT_R8)
	var river := layout.source.item_by_id(layout.source.barriers, "fallow_river")
	for bed in paths:
		_paint_bed(layout, river, bed, total.position, image)
	image.generate_mipmaps()
	return {"area": total, "texture": ImageTexture.create_from_image(image)}


static func _paint_bed(layout: Layout, river: Dictionary, bed: Bed, origin: Vector2, image: Image) -> void:
	var area := bed.bounds()
	var low := Vector2i(((area.position - origin) / MASK_SPACING).floor())
	var high := Vector2i(((area.end - origin) / MASK_SPACING).ceil())
	var inverse := bed.frame.affine_inverse()
	var surface_y: float = river["surface_y_m"]
	for y in range(low.y, high.y):
		for x in range(low.x, high.x):
			var point := origin + (Vector2(x, y) + Vector2(0.5, 0.5)) * MASK_SPACING
			var local := inverse * Vector3(point.x, bed.frame.origin.y, point.y)
			var strength := bed.weight(local.x, local.z)
			if strength <= 0.0:
				continue
			if surface_y - layout.heightfield.height_at(point) > Walkability.MAX_WADE_DEPTH \
					and World.barrier_contains(river, point):
				continue
			image.set_pixel(x, y, Color(maxf(strength, image.get_pixel(x, y).r), 0.0, 0.0))
