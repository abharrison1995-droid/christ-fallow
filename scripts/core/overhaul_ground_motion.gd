extends RefCounted
## Ground contact shared by humans, the chieftain's mount, and wildlife.

const Navigation = preload("res://scripts/core/overhaul_navigation.gd")
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const LAVA_DAMAGE := 8.0
const LAVA_TICK := 0.4
const FOOT_CONTACT_M := 0.42
const CAMERA_CLEARANCE_M := 0.55
const BUILD_SLOPE_DEGREES := 12.0
const TERRAIN_HAZARDS := Terrain.CLIFF | Terrain.DEEP_WATER | Terrain.LAVA | Terrain.OUTSIDE
const REST_REFRESH_TICKS := 8

var _lava_remaining := 0.0
var _rest_position := Vector3.INF
var _rest_revision := -1
var _rest_refresh_frame := -1


func move(body: CharacterBody3D, nav: Navigation, delta: float, allow_rest: bool = false) -> void:
	var from := body.global_position
	var velocity := body.velocity
	var resting := allow_rest and velocity.is_zero_approx()
	var frame := Engine.get_physics_frames()
	if resting and from == _rest_position and nav.revision == _rest_revision and frame < _rest_refresh_frame:
		_lava_remaining = maxf(0.0, _lava_remaining - delta)
		return
	var current := nav.contact_flags(from) & TERRAIN_HAZARDS
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var touch := current
	if not horizontal.is_zero_approx():
		var destination := from + horizontal * delta
		touch |= nav.contact_flags(destination) & TERRAIN_HAZARDS
		var terrain := nav.terrain_flags(nav.world_to_cell(destination))
		var surface := nav.ground(from).y
		var rise := nav.ground(destination).y - surface
		var step_limit := tan(deg_to_rad(Terrain.MAX_SLOPE_DEGREES)) * horizontal.length() * delta + 0.01
		if (touch & ~current) != 0 or (not body.is_on_floor() and (terrain & Terrain.SLOPE) != 0 and absf(rise) > step_limit):
			velocity.x = 0.0
			velocity.z = 0.0
			body.velocity = velocity
		elif rise > 0.0 and rise <= step_limit and absf(from.y - surface) <= 0.12:
			# Keep the capsule's motion tangent to a walkable climb. A horizontal sweep
			# from near the sample can otherwise wedge against a heightmap triangle edge.
			body.velocity.y = maxf(velocity.y, rise / delta)
		# The leading edge of the foot can touch lava before the body center crosses it.
		touch |= nav.contact_flags(destination + horizontal.normalized() * 0.24) & Terrain.LAVA
	body.move_and_slide()
	# Distant actors can stand on the sampled surface while focus-local physics streams in.
	var floor := nav.ground(body.global_position)
	if floor.y - body.global_position.y > 0.06:
		body.global_position.y = floor.y
		body.velocity.y = maxf(body.velocity.y, 0.0)
	touch |= nav.contact_flags(body.global_position) & TERRAIN_HAZARDS
	_tick_lava(body, (touch & Terrain.LAVA) != 0, floor.y, delta)
	if resting and touch == 0 and body.is_on_floor() and not body.is_on_wall() \
			and body.get_platform_velocity().is_zero_approx() and absf(from.y - floor.y) <= 0.06 \
			and body.global_position == from:
		# Keep the native contact for moving, displaced or obstructed bodies.
		_rest_refresh_frame = frame + REST_REFRESH_TICKS if _rest_position == from else frame + 1 + body.get_instance_id() % REST_REFRESH_TICKS
		_rest_position = from
		_rest_revision = nav.revision
	else:
		_rest_position = Vector3.INF


## A ridden animal is repositioned by its rider instead of running move_and_slide().
func ridden_contact(body: CharacterBody3D, nav: Navigation, delta: float) -> void:
	var at := body.global_position
	_tick_lava(body, (nav.contact_flags(at) & Terrain.LAVA) != 0, nav.ground(at).y, delta)


func _tick_lava(body: CharacterBody3D, touching: bool, ground_y: float, delta: float) -> void:
	_lava_remaining = maxf(0.0, _lava_remaining - delta)
	if touching and _lava_remaining <= 0.0 and absf(ground_y - body.global_position.y) <= FOOT_CONTACT_M:
		_lava_remaining = LAVA_TICK
		body.take_damage(LAVA_DAMAGE, null, -1)


static func camera_position(nav: Navigation, pivot: Vector3, desired: Vector3) -> Vector3:
	var arm := desired - pivot
	if arm.length_squared() > 0.01:
		var hit: Variant = nav.ground_ray(pivot, arm.normalized(), arm.length())
		if hit is Vector3:
			desired = (hit as Vector3).move_toward(pivot, CAMERA_CLEARANCE_M)
	desired.y = maxf(desired.y, nav.ground(desired).y + CAMERA_CLEARANCE_M)
	return desired


static func placement_message(nav: Navigation, origin: Vector3, radius: float, yaw: float) -> String:
	var center := nav.ground(origin)
	var rings := maxi(1, ceili(radius / 2.0))
	var slope := tan(deg_to_rad(BUILD_SLOPE_DEGREES))
	var rotation := Basis(Vector3.UP, yaw)
	for z in range(-rings, rings + 1):
		for x in range(-rings, rings + 1):
			var sample := center + rotation * Vector3(x * radius / rings, 0.0, z * radius / rings)
			var flags := nav.contact_flags(sample)
			if (flags & (TERRAIN_HAZARDS | Terrain.SHALLOWS)) != 0:
				return "Choose dry, open ground for this building."
			if absf(nav.ground(sample).y - center.y) > maxf(0.18, sample.distance_to(center) * slope):
				return "The ground is too steep. Move to a level site."
	return ""
