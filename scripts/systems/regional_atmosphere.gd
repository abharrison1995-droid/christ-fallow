extends Node3D
## Per-region airborne detail around the camera: pollen, forest motes, lake spray, highland seed streaks,
## badland ash and embers, canyon dust, peak snow and marsh mist.
##
## One small GPU particle emitter per region follows the camera and crossfades with the region under the focus.
## Reduced Motion hides the moving particles and leaves the static regional haze.

const Profiles = preload("res://scripts/systems/regional_dressing_profiles.gd")
const FADE_PER_SECOND := 0.5
const KINDS := {
	"pollen": {"amount": 90, "color": Color(1.0, 0.92, 0.55, 0.85), "size": 0.07, "life": 9.0, "gravity": -0.05, "speed": 0.35, "spread": 180.0, "box": Vector3(26, 5, 26), "lift": 2.0},
	"motes": {"amount": 120, "color": Color(1.0, 0.86, 0.5, 0.7), "size": 0.06, "life": 10.0, "gravity": -0.02, "speed": 0.15, "spread": 180.0, "box": Vector3(22, 7, 22), "lift": 3.5},
	"spray": {"amount": 70, "color": Color(0.92, 0.96, 1.0, 0.45), "size": 0.12, "life": 5.0, "gravity": -0.1, "speed": 1.4, "spread": 25.0, "box": Vector3(30, 3, 30), "lift": 1.0},
	"wind": {"amount": 110, "color": Color(0.95, 0.9, 0.72, 0.7), "size": 0.05, "life": 3.5, "gravity": 0.0, "speed": 7.5, "spread": 8.0, "box": Vector3(34, 6, 34), "lift": 2.0, "stretch": 5.0},
	"ash": {"amount": 140, "color": Color(0.32, 0.3, 0.3, 0.85), "size": 0.08, "life": 8.0, "gravity": 0.35, "speed": 0.8, "spread": 40.0, "box": Vector3(30, 10, 30), "lift": 8.0, "ember": Color(1.0, 0.45, 0.12, 1.0)},
	"dust": {"amount": 80, "color": Color(0.86, 0.66, 0.44, 0.35), "size": 0.22, "life": 6.0, "gravity": 0.0, "speed": 2.6, "spread": 20.0, "box": Vector3(34, 2.5, 34), "lift": 0.8},
	"snow": {"amount": 260, "color": Color(0.97, 0.98, 1.0, 0.95), "size": 0.06, "life": 7.0, "gravity": 0.9, "speed": 1.8, "spread": 25.0, "box": Vector3(30, 10, 30), "lift": 9.0},
	"mist": {"amount": 36, "color": Color(0.82, 0.86, 0.8, 0.13), "size": 5.0, "life": 14.0, "gravity": 0.0, "speed": 0.35, "spread": 180.0, "box": Vector3(40, 1.5, 40), "lift": 0.9},
}

## region -> GPUParticles3D
var emitters: Dictionary = {}
var active_region := ""
var reduced_motion := false
var _ratio: Dictionary = {}
var _last_probe := Vector2.INF


func _ready() -> void:
	for region_id: String in Profiles.REGIONS:
		var kind: String = Profiles.REGIONS[region_id]["atmosphere"]
		var emitter := _emitter(kind, region_id)
		emitter.name = "Atmosphere_" + region_id
		add_child(emitter)
		emitters[region_id] = emitter
		_ratio[region_id] = 0.0


func _emitter(kind: String, region_id: String) -> GPUParticles3D:
	var spec: Dictionary = KINDS[kind]
	var particles := GPUParticles3D.new()
	particles.amount = spec["amount"]
	particles.lifetime = spec["life"]
	# No preprocess: restarting an emitter would then simulate its whole lifetime in one frame at every region change.
	# The amount_ratio crossfade already brings the particles in gradually.
	particles.local_coords = false
	particles.emitting = false
	particles.amount_ratio = 0.0
	particles.visibility_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 40, 120))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = Vector3(0.0, spec["lift"], 0.0)
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = spec["box"]
	var yaw := deg_to_rad(float(Profiles.WIND_YAW[region_id]))
	process.direction = Vector3(cos(yaw), 0.05, -sin(yaw))
	process.spread = spec["spread"]
	process.initial_velocity_min = float(spec["speed"]) * 0.6
	process.initial_velocity_max = spec["speed"]
	process.gravity = Vector3(0.0, -float(spec["gravity"]), 0.0)
	process.scale_min = 0.6
	process.scale_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.2, Color.WHITE)
	fade.add_point(0.8, Color.WHITE)
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	if spec.has("ember"):
		var tint := Gradient.new()
		tint.set_color(0, spec["color"])
		tint.set_color(1, spec["color"])
		tint.add_point(0.9, spec["color"])
		tint.add_point(0.93, spec["ember"])
		var initial := GradientTexture1D.new()
		initial.gradient = tint
		process.color_initial_ramp = initial
	else:
		process.color = spec["color"]
	particles.process_material = process
	var quad := QuadMesh.new()
	var size: float = spec["size"]
	quad.size = Vector2(size * float(spec.get("stretch", 1.0)), size)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.disable_receive_shadows = true
	if kind == "mist" or kind == "dust":
		var soft := GradientTexture2D.new()
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		var falloff := Gradient.new()
		falloff.set_color(0, Color.WHITE)
		falloff.set_color(1, Color(1, 1, 1, 0))
		soft.gradient = falloff
		material.albedo_texture = soft
	quad.material = material
	particles.draw_pass_1 = quad
	return particles


func update(layout: RefCounted, focus: Vector3, camera_position: Vector3, delta: float) -> void:
	var point := Vector2(focus.x, focus.z)
	if point.distance_squared_to(_last_probe) >= 4.0:
		_last_probe = point
		active_region = layout.source.region_at(point)
	reduced_motion = Preferences.get_value("reduced_motion") == true
	global_position = Vector3(camera_position.x, focus.y, camera_position.z)
	for region_id: String in emitters:
		var emitter: GPUParticles3D = emitters[region_id]
		var target := 1.0 if region_id == active_region and not reduced_motion else 0.0
		var ratio := move_toward(float(_ratio[region_id]), target, delta * FADE_PER_SECOND)
		if reduced_motion:
			ratio = 0.0
		_ratio[region_id] = ratio
		emitter.amount_ratio = ratio
		emitter.emitting = ratio > 0.01
		emitter.visible = ratio > 0.0 or (emitter.emitting and not reduced_motion)


func ratio(region_id: String) -> float:
	return float(_ratio.get(region_id, 0.0))
