extends RefCounted
## Regional ground tint and depth haze for the Crown Ridges terrain scene.

const Layout = preload("res://scripts/core/overhaul_world_layout.gd")
const CampaignLayout = preload("res://scripts/core/world_layout.gd")
const FordBed = preload("res://scripts/core/ford_bed.gd")
const Walkability = preload("res://scripts/core/overhaul_walkability.gd")
const TERRAIN_SHADER = preload("res://scripts/shaders/psx_overhaul_terrain.gdshader")
const WATER_SHADER = preload("res://scripts/shaders/overhaul_shallow_water.gdshader")
const TINT_RESOLUTION := 192
const ROAD_RESOLUTION := 1000
const SNOW_RESOLUTION := 512
const SNOWLINE_START_M := 380.0
const SNOWLINE_FULL_M := 495.0
const SNOW_VISIBLE_THRESHOLD := 0.5
const SNOW_VISIBLE_FULL := 0.75
## 6R R1: the Earthroot highlands hold snow lower than Crown Peaks, so winter reaches the camp-to-ridge road.
## The mask's green channel carries the drop per pixel; shader and footsteps read the same mask.
const SNOWLINE_DROP_M := {"highlands": 130.0, "mountain": 0.0}
const SNOWLINE_DROP_MAX_M := 160.0
## Seasonal ground on green biomes: [rgb multiplier, desaturation, rime]. Summer is the shipped ground.
const SEASON_GROUND := [
	[Color(0.98, 1.04, 0.95), -0.08, 0.0],
	[Color(1.0, 1.0, 1.0), 0.0, 0.0],
	[Color(1.10, 1.0, 0.80), 0.22, 0.0],
	[Color(1.05, 0.99, 0.88), 0.52, 0.22],
]
## Winter haze over the snow biomes: cooler and darker than the summer peak air, so the snow, the haze and the
## sky no longer merge into one white.
const WINTER_SNOW_HAZE := {
	"highlands": [Color("#7f7d62"), Color("#8f99a4"), 280.0, 3000.0],
	"mountain": [Color("#7a807f"), Color("#86919e"), 260.0, 3000.0],
}
const STYLE := {
	"valley": [Color("#829456"), Color("#aba997"), 180.0, 2450.0],
	"forest": [Color("#647842"), Color("#889b86"), 135.0, 2250.0],
	"shore": [Color("#8f9668"), Color("#a8b8b3"), 145.0, 2450.0],
	"highlands": [Color("#86816a"), Color("#a7acb6"), 240.0, 2750.0],
	"volcanic": [Color("#766457"), Color("#ae907d"), 175.0, 2525.0],
	"canyon": [Color("#967452"), Color("#baa097"), 215.0, 2700.0],
	"mountain": [Color("#7b807d"), Color("#a1a9b0"), 225.0, 2750.0],
	"marsh": [Color("#71845b"), Color("#99a89b"), 120.0, 2300.0],
}

## Dressed palette. Valley and Forest are the approved Gate GV values. The other six are the O10 Candidate B
## "Waymarks and Weather" haze: humid lake air, clear highland distance, warm ash, canyon dust, thin cold peak
## air and close marsh mist.
const GV_STYLE := {
	"valley": [Color("#79865b"), Color("#a8a793"), 165.0, 2380.0],
	"forest": [Color("#4d654b"), Color("#819383"), 65.0, 1380.0],
	"shore": [Color("#86916a"), Color("#a3b6b6"), 110.0, 2050.0],
	"highlands": [Color("#7f7d62"), Color("#a9b2bd"), 260.0, 3000.0],
	"volcanic": [Color("#6e5c50"), Color("#a08474"), 95.0, 1750.0],
	"canyon": [Color("#9a7550"), Color("#c0a284"), 150.0, 2250.0],
	"mountain": [Color("#7a807f"), Color("#b4bfca"), 200.0, 2650.0],
	"marsh": [Color("#667a55"), Color("#92a194"), 55.0, 1250.0],
}

var _layout: Layout
var _dressed_slice := false
var _region_biomes: Dictionary = {}
var _snow_biome_image: Image
var _haze_initialized := false
var _last_haze_point := Vector2.INF
var _cached_biome := "valley"
var _season := 1


func _init(layout: Layout, dressed_slice: bool = false) -> void:
	_layout = layout
	_dressed_slice = dressed_slice
	for region in layout.regions:
		_region_biomes[region["id"]] = region["biome"]


func surface(grit: Texture2D, layout: CampaignLayout = null, fords: Array[FordBed.Bed] = []) -> ShaderMaterial:
	var tint := Image.create(TINT_RESOLUTION, TINT_RESOLUTION, false, Image.FORMAT_RGBA8)
	var world := _layout.bounds()
	var step := world.size.x / float(TINT_RESOLUTION)
	for z in range(TINT_RESOLUTION):
		for x in range(TINT_RESOLUTION):
			var point := world.position + Vector2(x + 0.5, z + 0.5) * step
			var biome := _biome_at(point)
			var ground: Color = _style_for(biome)[0]
			ground.a = 1.0 if has_snow_biome(_layout, point) else 0.0
			tint.set_pixel(x, z, ground)
	_snow_biome_image = Image.create(SNOW_RESOLUTION, SNOW_RESOLUTION, false, Image.FORMAT_RG8)
	var snow_step := world.size.x / float(SNOW_RESOLUTION)
	for z in range(SNOW_RESOLUTION):
		for x in range(SNOW_RESOLUTION):
			var point := world.position + Vector2(x + 0.5, z + 0.5) * snow_step
			var drop := snowline_drop_at(_layout, point)
			_snow_biome_image.set_pixel(x, z, Color(1.0, drop / SNOWLINE_DROP_MAX_M, 0.0) if has_snow_biome(_layout, point) else Color.BLACK)
	var material := ShaderMaterial.new()
	material.shader = TERRAIN_SHADER
	material.set_shader_parameter("grit", grit)
	material.set_shader_parameter("regional_ground", ImageTexture.create_from_image(tint))
	material.set_shader_parameter("snow_biome", ImageTexture.create_from_image(_snow_biome_image))
	material.set_shader_parameter("feature_mask", _feature_mask(world))
	material.set_shader_parameter("world_min", world.position)
	material.set_shader_parameter("world_size", world.size.x)
	material.set_shader_parameter("snowline_start", SNOWLINE_START_M)
	material.set_shader_parameter("snowline_full", SNOWLINE_FULL_M)
	material.set_shader_parameter("snow_visible_threshold", SNOW_VISIBLE_THRESHOLD)
	material.set_shader_parameter("snow_visible_full", SNOW_VISIBLE_FULL)
	material.set_shader_parameter("snowline_drop", SNOWLINE_DROP_MAX_M)
	if layout != null and not fords.is_empty():
		var gravel := FordBed.gravel_mask(layout, fords)
		var area: Rect2 = gravel["area"]
		material.set_shader_parameter("ford_gravel", gravel["texture"])
		material.set_shader_parameter("gravel_origin", area.position)
		material.set_shader_parameter("gravel_extent", area.size)
	return material


func _feature_mask(world: Rect2) -> ImageTexture:
	var mask := Image.create(ROAD_RESOLUTION, ROAD_RESOLUTION, false, Image.FORMAT_RG8)
	var step := world.size.x / float(ROAD_RESOLUTION)
	var last := Vector2i.ONE * (ROAD_RESOLUTION - 1)
	for route in _layout.routes:
		var line: PackedVector2Array = route["line"]
		var half_width := 8.0 if route["kind"] != "alternate" else 4.0
		var fade := half_width + 6.0
		for i in range(1, line.size()):
			var a := line[i - 1]
			var b := line[i]
			var expanded := Rect2(a, Vector2.ZERO).expand(b).grow(fade)
			var first_pixel := Vector2i(((expanded.position - world.position) / step).floor()).max(Vector2i.ZERO)
			var last_pixel := Vector2i(((expanded.end - world.position) / step).ceil()).min(last)
			for z in range(first_pixel.y, last_pixel.y + 1):
				for x in range(first_pixel.x, last_pixel.x + 1):
					var point := world.position + Vector2(x + 0.5, z + 0.5) * step
					var nearest := Geometry2D.get_closest_point_to_segment(point, a, b)
					var weight := 1.0 - smoothstep(half_width - 3.0, fade, point.distance_to(nearest))
					if weight > mask.get_pixel(x, z).r:
						mask.set_pixel(x, z, Color(weight, 0.0, 0.0))
	for barrier in _layout.barriers:
		if barrier["kind"] != "lava":
			continue
		var outline: PackedVector2Array = barrier.get("outline", barrier.get("line", PackedVector2Array()))
		var bounds := Rect2(outline[0], Vector2.ZERO)
		for vertex in outline:
			bounds = bounds.expand(vertex)
		bounds = bounds.grow(float(barrier.get("half_width_m", 0.0)) + step)
		var first_pixel := Vector2i(((bounds.position - world.position) / step).floor()).max(Vector2i.ZERO)
		var last_pixel := Vector2i(((bounds.end - world.position) / step).ceil()).min(last)
		for z in range(first_pixel.y, last_pixel.y + 1):
			for x in range(first_pixel.x, last_pixel.x + 1):
				var point := world.position + Vector2(x + 0.5, z + 0.5) * step
				if Layout.barrier_contains(barrier, point):
					mask.set_pixel(x, z, Color(mask.get_pixel(x, z).r, 1.0, 0.0))
	mask.generate_mipmaps()
	return ImageTexture.create_from_image(mask)


func apply_haze(environment: Environment, point: Vector2, delta: float) -> void:
	if not _haze_initialized or point.distance_squared_to(_last_haze_point) >= 4.0:
		_last_haze_point = point
		_cached_biome = _biome_at(point)
	var style := _style_for(_cached_biome)
	var weight := 1.0 - exp(-2.3 * delta) if _haze_initialized else 1.0
	if not _haze_initialized:
		_haze_initialized = true
		environment.fog_enabled = true
		environment.fog_mode = Environment.FOG_MODE_DEPTH
		environment.fog_density = 0.80
		environment.fog_depth_curve = 1.4
		# Godot 4.8 also fogs the sky's reflected light, so the daytime haze colour lit the ground
		# at night. The haze is drawn as the background colour instead, as 4.3's fully fogged sky
		# looked, while ambient light and reflections still come from the unfogged sky.
		environment.fog_sky_affect = 0.0
		environment.background_mode = Environment.BG_COLOR
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if not environment.fog_light_color.is_equal_approx(style[1]):
		environment.fog_light_color = environment.fog_light_color.lerp(style[1], weight)
		environment.background_color = environment.fog_light_color
	if not is_equal_approx(environment.fog_depth_begin, style[2]):
		environment.fog_depth_begin = lerpf(environment.fog_depth_begin, style[2], weight)
	if not is_equal_approx(environment.fog_depth_end, style[3]):
		environment.fog_depth_end = lerpf(environment.fog_depth_end, style[3], weight)


func _style_for(biome: String) -> Array:
	if _season == 3 and WINTER_SNOW_HAZE.has(biome):
		return WINTER_SNOW_HAZE[biome]
	return GV_STYLE.get(biome, STYLE[biome]) if _dressed_slice else STYLE[biome]


## Sets the calendar season (0 spring .. 3 winter) for the haze and the terrain material's seasonal ground.
func apply_season(season: int, material: ShaderMaterial) -> void:
	_season = clampi(season, 0, 3)
	if material == null:
		return
	var ground: Array = SEASON_GROUND[_season]
	var tint: Color = ground[0]
	material.set_shader_parameter("season_ground", Vector4(tint.r, tint.g, tint.b, float(ground[1])))
	material.set_shader_parameter("season_rime", float(ground[2]))
	material.set_shader_parameter("winter_snow_enabled", _season == 3)


func _biome_at(point: Vector2) -> String:
	return _region_biomes.get(_layout.region_at(point), "valley")


static func has_snow_biome(layout, point: Vector2) -> bool:
	for region: Dictionary in layout.regions:
		if Geometry2D.is_point_in_polygon(point, region["outline"]):
			return str(region.get("biome", "")) in ["highlands", "mountain"]
	return false


static func snowline_drop_at(layout, point: Vector2) -> float:
	for region: Dictionary in layout.regions:
		if Geometry2D.is_point_in_polygon(point, region["outline"]):
			return float(SNOWLINE_DROP_M.get(str(region.get("biome", "")), 0.0))
	return 0.0



func snow_coverage_at(point: Vector2, elevation: float) -> float:
	if _snow_biome_image == null:
		return 0.0
	var world := _layout.bounds()
	if not world.has_point(point):
		return 0.0
	var uv: Vector2 = (point - world.position) / world.size
	var pixel := Vector2i(
		clampi(floori(uv.x * SNOW_RESOLUTION), 0, SNOW_RESOLUTION - 1),
		clampi(floori(uv.y * SNOW_RESOLUTION), 0, SNOW_RESOLUTION - 1)
	)
	var mask := _snow_biome_image.get_pixelv(pixel)
	if mask.r < 0.5:
		return 0.0
	var drop := mask.g * SNOWLINE_DROP_MAX_M
	return smoothstep(SNOWLINE_START_M - drop, SNOWLINE_FULL_M - drop, elevation)


func has_visible_snow_at(point: Vector2, elevation: float) -> bool:
	return snow_coverage_at(point, elevation) >= SNOW_VISIBLE_THRESHOLD


func add_water(parent: Node3D) -> void:
	var water := ShaderMaterial.new()
	water.shader = WATER_SHADER
	water.set_shader_parameter("shallow_tint", Color("518f8b"))
	water.set_shader_parameter("deep_tint", Color("355d69"))
	water.set_shader_parameter("wading_limit", Walkability.MAX_WADE_DEPTH)
	var bounds := _layout.bounds()
	var world := PackedVector2Array([bounds.position, Vector2(bounds.end.x, bounds.position.y),
		bounds.end, Vector2(bounds.position.x, bounds.end.y)])
	for barrier in _layout.barriers:
		var outlines: Array[PackedVector2Array] = []
		match barrier["kind"]:
			"river":
				outlines = Geometry2D.offset_polyline(barrier["line"], barrier["half_width_m"],
					Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
			"lake":
				outlines.append(barrier["shore"])
		for outline in outlines:
			for clipped in Geometry2D.intersect_polygons(outline, world):
				var y: float = barrier["surface_y_m"]
				var polygon := _water_mesh(clipped, y)
				if polygon != null:
					var instance := MeshInstance3D.new()
					instance.name = barrier["id"]
					instance.mesh = polygon
					instance.material_override = water
					instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					parent.add_child(instance)


static func _water_mesh(outline: PackedVector2Array, height: float) -> ArrayMesh:
	var triangles := Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty():
		return null
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	for point in outline:
		vertices.append(Vector3(point.x, height, point.y))
		normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
