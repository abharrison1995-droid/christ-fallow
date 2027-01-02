extends RefCounted
## Ground contact shared by humans, the chieftain's mount, and wildlife.

const Navigation = preload("res://scripts/core/overhaul_navigation.gd")
const Terrain = preload("res://scripts/core/overhaul_walkability.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
const PenReview=preload("res://scripts/core/modular_pen_review.gd")
const LAVA_DAMAGE := 8.0
const LAVA_TICK := 0.4
const FOOT_CONTACT_M := 0.42
const CAMERA_CLEARANCE_M := 0.55
## Camera-only physics layer (bit 4) carried by large landmark rock; no unit, query or projectile mask includes it.
const CAMERA_OCCLUDER_LAYER := 1 << 3
const CAMERA_ROCK_PADDING_M := 0.22
const CAMERA_MIN_BOOM_M := 0.08
const BUILD_SLOPE_DEGREES := 12.0
const TERRAIN_HAZARDS := Terrain.CLIFF | Terrain.DEEP_WATER | Terrain.LAVA | Terrain.OUTSIDE
const REST_REFRESH_TICKS := 24
const NPC_MIN_SEP := 0.74
const NPC_MIN_SEP_SQ := NPC_MIN_SEP * NPC_MIN_SEP
const NPC_BLD_CLEARANCE := 0.38
const STEEP_PROBE_M := 1.0
const REFUSAL_FRAMES := 90
## How far beyond its own body a mount looks for units, animals and solid props, and how long that look lasts.
const RIDER_NEAR_MARGIN := 3.0
const RIDER_NEAR_TICKS := 6
const RIDER_PROBE_M := 1.4
const RIDER_PROBE_MARGIN := 1.6
const RIDER_PROBE_RESULTS := 64
## Capsule radius plus one step of travel beyond a building collider's reach.
const BUILDING_CONTACT_MARGIN := 1.2

static var _tan_foot_slope := -1.0
static var _tan_large_slope := -1.0

var _lava_remaining := 0.0
var _rest_position := Vector3.INF
var _rest_revision := -1
var _rest_refresh_frame := -1
var _wall_ray: PhysicsRayQueryParameters3D
var _open_rest_pos := Vector3.INF
var _open_rest_rev := -1
var _last_ray_pos := Vector3.INF
var _last_ground_y := NAN
var _refusal := ""
var _refusal_frame := -REFUSAL_FRAMES
var _near: Array[Node3D] = []
var _near_until := -1
var _probe: PhysicsShapeQueryParameters3D
var _probed_at := Vector3.INF
var _solid_shape: Shape3D
var _solid_r := -1.0


func move_open_ground_npc(body: CharacterBody3D, nav: Navigation, delta: float, spatial_index: RefCounted = null) -> bool:
	var from := body.global_position
	if body.velocity.x == 0.0 and body.velocity.z == 0.0:
		if from == _open_rest_pos and nav.revision == _open_rest_rev:
			_lava_remaining = maxf(0.0, _lava_remaining - delta)
			return true
		var stat_surface_y: float = nav.ground(from).y
		if absf(from.y - stat_surface_y) > 0.28 or (nav.contact_flags(from) & TERRAIN_HAZARDS) != 0:
			_open_rest_pos = Vector3.INF
			_last_ground_y = NAN
			return false
		_lava_remaining = maxf(0.0, _lava_remaining - delta)
		if absf(from.y - stat_surface_y) > 0.04:
			body.global_position = Vector3(from.x, stat_surface_y, from.z)
		body.velocity.y = 0.0
		_open_rest_pos = body.global_position
		_open_rest_rev = nav.revision
		_last_ground_y = stat_surface_y
		return true
	_open_rest_pos = Vector3.INF
	var surface_y: float = _last_ground_y if (not is_nan(_last_ground_y) and absf(from.y - _last_ground_y) <= 0.10) else nav.ground(from).y
	if absf(from.y - surface_y) > 0.28:
		_last_ground_y = NAN
		return false
	var solid_r := _walker_radius(body)
	var horiz := _steer_around_solids(body, from, solid_r)
	var horiz_len := horiz.length()
	if horiz_len <= 0.0001:
		_last_ground_y = NAN
		return false
	var dir := horiz / horiz_len
	var next := _clear_solids(body, from + horiz * delta, solid_r)
	var from_cell := nav.world_to_cell(from)
	var next_cell := nav.world_to_cell(next)
	if nav.terrain_flags(from_cell) != 0 or nav.terrain_flags(next_cell) != 0:
		if (nav.contact_flags(from) & TERRAIN_HAZARDS) != 0 \
				or (nav.contact_flags(next) & TERRAIN_HAZARDS) != 0 \
				or (nav.contact_flags(next + dir * 0.24) & Terrain.LAVA) != 0:
			_last_ground_y = NAN
			return false
	if not nav._block_count.is_empty():
		if nav.is_cell_blocked(from_cell) or nav.is_cell_blocked(next_cell):
			_last_ground_y = NAN
			return false
	if (not nav._gates.is_empty() or not nav._pen_obstacles.is_empty()) and not nav.has_gate_clearance(from, next):
		_last_ground_y = NAN
		return false
	if spatial_index != null:
		var cleared: Vector3 = spatial_index.resolve_building_clearance(next, NPC_BLD_CLEARANCE, BUILDING_CONTACT_MARGIN)
		if cleared == Vector3.INF:
			_last_ground_y = NAN
			return false
		if cleared.x != next.x or cleared.z != next.z:
			var clr_cell := nav.world_to_cell(cleared)
			if (nav.terrain_flags(clr_cell) != 0 and (nav.contact_flags(cleared) & TERRAIN_HAZARDS) != 0) \
					or (not nav._block_count.is_empty() and nav.is_cell_blocked(clr_cell)):
				_last_ground_y = NAN
				return false
			next = cleared
	var dest_y: float = nav.ground(next).y
	var rise: float = dest_y - surface_y
	var step_limit: float = tan(deg_to_rad(Terrain.MAX_SLOPE_DEGREES)) * horiz_len * delta + 0.01
	if absf(rise) > step_limit:
		_last_ground_y = NAN
		return false
	if _last_ray_pos == Vector3.INF or from.distance_squared_to(_last_ray_pos) >= 1.00:
		if _wall_ray == null:
			_wall_ray = PhysicsRayQueryParameters3D.new()
			_wall_ray.collide_with_areas = false
			_wall_ray.collide_with_bodies = true
		_wall_ray.collision_mask = body.collision_mask
		_wall_ray.exclude = [body.get_rid()]
		_wall_ray.from = Vector3(from.x, surface_y + 0.9, from.z)
		_wall_ray.to = Vector3(next.x + dir.x * 1.45, dest_y + 0.9, next.z + dir.z * 1.45)
		var hit: Dictionary = body.get_world_3d().direct_space_state.intersect_ray(_wall_ray)
		if not hit.is_empty() and not (hit["collider"] is CharacterBody3D) \
				and (spatial_index == null or not spatial_index.is_analytical_building(hit["collider"])):
			_last_ray_pos = Vector3.INF
			_last_ground_y = NAN
			return false
		_last_ray_pos = from
	var sep: Vector3 = next if spatial_index == null else spatial_index.resolve_unit_separation(body, next, dest_y, NPC_MIN_SEP)
	if sep.x != next.x or sep.z != next.z:
		if spatial_index != null:
			var sep_cleared: Vector3 = spatial_index.resolve_building_clearance(sep, NPC_BLD_CLEARANCE, BUILDING_CONTACT_MARGIN)
			if sep_cleared == Vector3.INF:
				_last_ground_y = NAN
				return false
			sep = sep_cleared
		sep = _clear_solids(body, sep, solid_r)
		var sep_cell := nav.world_to_cell(sep)
		if (nav.terrain_flags(sep_cell) != 0 and (nav.contact_flags(sep) & TERRAIN_HAZARDS) != 0) \
				or (not nav._block_count.is_empty() and nav.is_cell_blocked(sep_cell)):
			_last_ground_y = NAN
			return false
		next = sep
		dest_y = nav.ground(next).y
	body.global_position = Vector3(next.x, dest_y, next.z)
	body.velocity.y = 0.0
	_lava_remaining = maxf(0.0, _lava_remaining - delta)
	_last_ground_y = dest_y
	return true


## A mounted NPC on clear, open ground. Returns false to hand the step to move() whenever the mount is near a solid
## body, a hazard, a steep climb or an edge of the terrain. Bodies in `passing` are ridden through.
func move_open_ground_rider(body: CharacterBody3D, nav: Navigation, delta: float, spatial_index: RefCounted, radius: float,
		large: bool, passing: Dictionary) -> bool:
	if body.velocity.x == 0.0 and body.velocity.z == 0.0:
		return move_open_ground_npc(body, nav, delta, spatial_index)
	_open_rest_pos = Vector3.INF
	var from := body.global_position
	var surface_y: float = _last_ground_y if (not is_nan(_last_ground_y) and absf(from.y - _last_ground_y) <= 0.10) else nav.ground(from).y
	if absf(from.y - surface_y) > 0.28:
		_last_ground_y = NAN
		return false
	var step := _steer_around_solids(body, from, radius) * delta
	var length := step.length()
	if length <= 0.0001:
		_last_ground_y = NAN
		return false
	var next := _clear_solids(body, from + step, radius)
	var lead := next + step / length * (radius + 0.24)
	if not nav._pen_obstacles.is_empty() and not nav.has_pen_mount_clearance(from,next,PenReview.mounted_clearance(radius)):
		_last_ground_y=NAN
		return false
	var has_blocks := not nav._block_count.is_empty()
	var c0 := nav.world_to_cell(from)
	var f0 := nav.terrain_flags(c0)
	if (f0 != 0 and (f0 & ~Terrain.SLOPE) != 0) or (has_blocks and nav.is_cell_blocked(c0)):
		_last_ground_y = NAN
		return false
	var c1 := nav.world_to_cell(next)
	if c1 != c0:
		var f1 := nav.terrain_flags(c1)
		if (f1 != 0 and (f1 & ~Terrain.SLOPE) != 0) or (has_blocks and nav.is_cell_blocked(c1)):
			_last_ground_y = NAN
			return false
	var c2 := nav.world_to_cell(lead)
	if c2 != c1 and c2 != c0:
		var f2 := nav.terrain_flags(c2)
		if (f2 != 0 and (f2 & ~Terrain.SLOPE) != 0) or (has_blocks and nav.is_cell_blocked(c2)):
			_last_ground_y = NAN
			return false
	if (not nav._gates.is_empty() or not nav._pen_obstacles.is_empty()) and not nav.has_gate_clearance(from, lead):
		_last_ground_y = NAN
		return false
	var dest_y: float = nav.ground(next).y
	if _tan_foot_slope < 0.0:
		_tan_foot_slope = tan(deg_to_rad(Terrain.MAX_SLOPE_DEGREES))
		_tan_large_slope = tan(deg_to_rad(Farming.LARGE_MOUNT_SLOPE_DEGREES))
	var slope_tan := _tan_large_slope if large else _tan_foot_slope
	if absf(dest_y - surface_y) > slope_tan * length + 0.01:
		_last_ground_y = NAN
		return false
	var cleared: Vector3 = spatial_index.resolve_building_clearance(next, radius, BUILDING_CONTACT_MARGIN + radius)
	if cleared.x != next.x or cleared.z != next.z:
		_last_ground_y = NAN
		return false
	var frame := Engine.get_physics_frames()
	if frame >= _near_until:
		_near_until = frame + RIDER_NEAR_TICKS
		_near.clear()
		_near.append_array(spatial_index.query_units_in_radius(from, radius + RIDER_NEAR_MARGIN))
		for wild: Node3D in spatial_index.query_wildlife_in_radius(from, radius + RIDER_NEAR_MARGIN):
			if wild.rider_unit_id == 0:
				_near.append(wild)
	var pushed := false
	for other: Variant in _near:
		if not is_instance_valid(other) or other == body or passing.has(other) or (other.collision_layer & body.collision_mask) == 0:
			continue
		var other_pos: Vector3 = other.global_position
		if absf(other_pos.y - next.y) >= 2.5:
			continue
		var shape := other._collider.shape as CapsuleShape3D
		var reach := radius + (shape.radius if shape != null else FOOT_CONTACT_M) + 0.12
		var dx := next.x - other_pos.x
		var dz := next.z - other_pos.z
		var d2 := dx * dx + dz * dz
		if d2 < reach * reach:
			if d2 < 0.0001:
				var ang := float(posmod(int(body.get("unit_id")), 12)) * (TAU / 12.0)
				next.x = other_pos.x + cos(ang) * reach
				next.z = other_pos.z + sin(ang) * reach
			else:
				var inv_d := reach / sqrt(d2)
				next.x = other_pos.x + dx * inv_d
				next.z = other_pos.z + dz * inv_d
			pushed = true
	if pushed:
		var p_dx := next.x - from.x
		var p_dz := next.z - from.z
		var p_d2 := p_dx * p_dx + p_dz * p_dz
		if p_d2 > (length + 0.9) * (length + 0.9):
			_last_ground_y = NAN
			return false
		var pc := nav.world_to_cell(next)
		var pf := nav.terrain_flags(pc)
		if (pf != 0 and (pf & ~Terrain.SLOPE) != 0) or (has_blocks and nav.is_cell_blocked(pc)):
			_last_ground_y = NAN
			return false
		if (not nav._gates.is_empty() or not nav._pen_obstacles.is_empty()) and not nav.has_gate_clearance(from, next):
			_last_ground_y = NAN
			return false
		var p_cleared: Vector3 = spatial_index.resolve_building_clearance(next, radius, BUILDING_CONTACT_MARGIN + radius)
		if p_cleared.x != next.x or p_cleared.z != next.z:
			_last_ground_y = NAN
			return false
		next = _clear_solids(body, next, radius)
		dest_y = nav.ground(next).y
		if absf(dest_y - surface_y) > slope_tan * maxf(sqrt(p_d2), 0.05) + 0.01:
			_last_ground_y = NAN
			return false
	if _probed_at == Vector3.INF or from.distance_squared_to(_probed_at) >= RIDER_PROBE_M * RIDER_PROBE_M:
		_probed_at = Vector3.INF
		if _probe == null:
			_probe = PhysicsShapeQueryParameters3D.new()
			_probe.shape = CylinderShape3D.new()
			(_probe.shape as CylinderShape3D).height = 0.8
		(_probe.shape as CylinderShape3D).radius = radius + RIDER_PROBE_MARGIN
		_probe.collision_mask = body.collision_mask
		_probe.exclude = [body.get_rid()]
		_probe.transform.origin = Vector3(from.x, surface_y + 1.1, from.z)
		var hits := body.get_world_3d().direct_space_state.intersect_shape(_probe, RIDER_PROBE_RESULTS)
		if hits.size() == RIDER_PROBE_RESULTS:
			_last_ground_y = NAN
			return false
		for hit: Dictionary in hits:
			if not hit["collider"] is CharacterBody3D and not spatial_index.is_analytical_building(hit["collider"]):
				_last_ground_y = NAN
				return false
		_probed_at = from
	body.global_position = Vector3(next.x, dest_y, next.z)
	body.velocity.y = 0.0
	_lava_remaining = maxf(0.0, _lava_remaining - delta)
	_last_ground_y = dest_y
	return true


## The ground radius a walker keeps from trees and rocks: its own collider's. Units and animals are not scaled.
static func solid_radius(body: Node) -> float:
	var collider: Variant = body.get("_collider")
	if collider is CollisionShape3D and is_instance_valid(collider):
		return shape_radius((collider as CollisionShape3D).shape)
	return NPC_BLD_CLEARANCE


static func shape_radius(shape: Shape3D) -> float:
	if shape is CapsuleShape3D:
		return (shape as CapsuleShape3D).radius
	if shape is CylinderShape3D:
		return (shape as CylinderShape3D).radius
	if shape is SphereShape3D:
		return (shape as SphereShape3D).radius
	if shape is BoxShape3D:
		var size := (shape as BoxShape3D).size
		return maxf(size.x, size.z) * 0.5
	return NPC_BLD_CLEARANCE


## solid_radius() for the body this mover drives, read again only when its collider's shape changes.
func _walker_radius(body: CharacterBody3D) -> float:
	var collider: Variant = body.get("_collider")
	var shape: Shape3D = (collider as CollisionShape3D).shape if collider is CollisionShape3D and is_instance_valid(collider) else null
	if shape != _solid_shape or _solid_r < 0.0:
		_solid_shape = shape
		_solid_r = shape_radius(shape) if shape != null else NPC_BLD_CLEARANCE
	return _solid_r


## Turns the walker's horizontal velocity around a tree or rock ahead and writes it back, so it also faces its
## new heading. Returns the horizontal velocity.
func _steer_around_solids(body: CharacterBody3D, from: Vector3, radius: float) -> Vector3:
	var horizontal := Vector3(body.velocity.x, 0.0, body.velocity.z)
	if (body.collision_mask & SolidProps.LAYER) != 0:
		return horizontal
	# Walkers name how far their current goal is each frame; a stale value never carries into the next one.
	var goal: Variant = body.get("solid_goal_distance")
	if goal != null:
		body.set("solid_goal_distance", INF)
	var steered := SolidProps.steer(from, horizontal, radius, float(goal) if goal != null else INF)
	if steered.x != horizontal.x or steered.z != horizontal.z:
		body.velocity.x = steered.x
		body.velocity.z = steered.z
	return Vector3(steered.x, 0.0, steered.z)


## Pushes a walker's next position out of trees and rocks. The Chieftain's own capsule collides with them instead.
static func _clear_solids(body: CharacterBody3D, point: Vector3, radius: float) -> Vector3:
	return point if (body.collision_mask & SolidProps.LAYER) != 0 else SolidProps.clearance(point, radius)


## Why the ground last stopped a large mount: "steep", "deep" or "" once the rider has moved on.
func refusal() -> String:
	return _refusal if Engine.get_physics_frames() - _refusal_frame < REFUSAL_FRAMES else ""


func _refuse(reason: String) -> void:
	_refusal = reason
	_refusal_frame = Engine.get_physics_frames()


static func climbs_too_steeply(nav: Navigation, from: Vector3, direction: Vector3) -> bool:
	var rise := nav.ground(from + direction * STEEP_PROBE_M).y - nav.ground(from).y
	return rise > tan(deg_to_rad(Farming.LARGE_MOUNT_SLOPE_DEGREES)) * STEEP_PROBE_M + 0.01


func move(body: CharacterBody3D, nav: Navigation, delta: float, allow_rest: bool = false, velocity_scale: float = 1.0,
		large_mount: bool = false) -> void:
	var from := body.global_position
	var velocity := body.velocity
	var resting := allow_rest and velocity.is_zero_approx()
	var frame := Engine.get_physics_frames()
	if resting and from == _rest_position and nav.revision == _rest_revision and frame < _rest_refresh_frame:
		_lava_remaining = maxf(0.0, _lava_remaining - delta)
		return
	# The Chieftain collides with the streamed solid bodies. Every other walker reads the footprints directly.
	var analytic_solids := (body.collision_mask & SolidProps.LAYER) == 0
	var solid_r := _walker_radius(body) if analytic_solids else 0.0
	if analytic_solids and not resting and (velocity.x != 0.0 or velocity.z != 0.0):
		var steered := _steer_around_solids(body, from, solid_r)
		velocity.x = steered.x
		velocity.z = steered.z
	var wade := Farming.LARGE_MOUNT_WADE_DEPTH if large_mount else Terrain.MAX_WADE_DEPTH
	var current := nav.contact_flags(from, wade) & TERRAIN_HAZARDS
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var touch := current
	var step_dt := delta * velocity_scale
	if not horizontal.is_zero_approx():
		var destination := from + horizontal * step_dt
		if not nav._pen_obstacles.is_empty() and body.get("_mounted")==true:
			var shape:=body.get_node_or_null("CollisionShape3D") as CollisionShape3D
			var envelope:=PenReview.mounted_clearance(float(shape.shape.radius)) if is_instance_valid(shape) and shape.shape is CapsuleShape3D else PenReview.mounted_clearance(0.0)
			if not nav.has_pen_mount_clearance(from,destination,envelope):
				velocity.x=0.0;velocity.z=0.0;body.velocity=velocity;destination=from
		touch |= nav.contact_flags(destination, wade) & TERRAIN_HAZARDS
		var steep := large_mount and climbs_too_steeply(nav, from, horizontal.normalized())
		if large_mount:
			if steep:
				_refuse("steep")
			elif (touch & ~current & Terrain.DEEP_WATER) != 0:
				_refuse("deep")
		var terrain := nav.terrain_flags(nav.world_to_cell(destination))
		var surface := nav.ground(from).y
		var rise := nav.ground(destination).y - surface
		var step_limit := tan(deg_to_rad(Terrain.MAX_SLOPE_DEGREES)) * horizontal.length() * step_dt + 0.01
		if (touch & ~current) != 0 or steep or (not body.is_on_floor() and (terrain & Terrain.SLOPE) != 0 and absf(rise) > step_limit):
			velocity.x = 0.0
			velocity.z = 0.0
			body.velocity = velocity
		elif rise > 0.0 and rise <= step_limit and absf(from.y - surface) <= 0.12:
			# Keep the capsule's motion tangent to a walkable climb. A horizontal sweep
			# from near the sample can otherwise wedge against a heightmap triangle edge.
			body.velocity.y = maxf(velocity.y, rise / delta)
		# The leading edge of the foot can touch lava before the body center crosses it.
		touch |= nav.contact_flags(destination + horizontal.normalized() * 0.24) & Terrain.LAVA
	if velocity_scale != 1.0:
		body.velocity.x *= velocity_scale
		body.velocity.z *= velocity_scale
	body.move_and_slide()
	if velocity_scale != 1.0:
		body.velocity.x /= velocity_scale
		body.velocity.z /= velocity_scale
	# Distant actors can stand on the sampled surface while focus-local physics streams in.
	var after := body.global_position
	if analytic_solids and after != from:
		var cleared := SolidProps.clearance(after, solid_r)
		if cleared.x != after.x or cleared.z != after.z:
			after = cleared
			body.global_position = after
	var floor := nav.ground(after)
	if floor.y - after.y > 0.06:
		after.y = floor.y
		body.global_position = after
		body.velocity.y = maxf(body.velocity.y, 0.0)
	if after != from:
		touch |= nav.contact_flags(after, wade) & TERRAIN_HAZARDS
	_tick_lava(body, (touch & Terrain.LAVA) != 0, floor.y, step_dt)
	if resting and touch == 0 and body.is_on_floor() \
			and body.get_platform_velocity().is_zero_approx() and absf(from.y - floor.y) <= 0.06 \
			and after == from:
		# Keep the native contact for moving, displaced or obstructed bodies.
		_rest_refresh_frame = frame + REST_REFRESH_TICKS if _rest_position == from else frame + 1 + body.get_instance_id() % REST_REFRESH_TICKS
		_rest_position = from
		_rest_revision = nav.revision
	else:
		_rest_position = Vector3.INF


## A ridden animal is repositioned by its rider instead of running move_and_slide().
func ridden_contact(body: CharacterBody3D, nav: Navigation, delta: float) -> void:
	var at := body.global_position
	if nav.terrain_flags(nav.world_to_cell(at)) == 0:
		_lava_remaining = maxf(0.0, _lava_remaining - delta)
		return
	_tick_lava(body, (nav.contact_flags(at) & Terrain.LAVA) != 0, nav.ground(at).y, delta)


## Check lava hazard damage for distant/static bodies skipping move_and_slide().
func tick_static_lava(body: CharacterBody3D, nav: Navigation, delta: float) -> void:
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


## Pulls a terrain-clamped camera in front of landmark rock the pivot-to-camera boom would pass through.
static func camera_rock_clamp(space: PhysicsDirectSpaceState3D, pivot: Vector3, camera_pos: Vector3) -> Vector3:
	if space == null or pivot.distance_squared_to(camera_pos) < 0.0001:
		return camera_pos
	var query := PhysicsRayQueryParameters3D.create(pivot, camera_pos, CAMERA_OCCLUDER_LAYER)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return camera_pos
	var at: Vector3 = hit["position"]
	var dir := (camera_pos - pivot).normalized()
	return pivot + dir * maxf(CAMERA_MIN_BOOM_M, at.distance_to(pivot) - CAMERA_ROCK_PADDING_M)


static func placement_message(nav: Navigation, origin: Vector3, radius: float, yaw: float, grand_arena := false) -> String:
	var center := nav.ground(origin)
	var rings := maxi(1, ceili(radius / 2.0))
	var slope := tan(deg_to_rad(BUILD_SLOPE_DEGREES))
	var rotation := Basis(Vector3.UP, yaw)
	for z in range(-rings, rings + 1):
		for x in range(-rings, rings + 1):
			var sample := center + rotation * Vector3(x * radius / rings, 0.0, z * radius / rings)
			if grand_arena:
				if sample.distance_squared_to(center) > radius * radius:
					continue
				if absf(nav.ground(sample).y - center.y) > 0.30:
					return "The Grand Arena needs level ground across the whole ring."
			var flags := nav.contact_flags(sample)
			if (flags & (TERRAIN_HAZARDS | Terrain.SHALLOWS)) != 0:
				return "Choose dry, open ground for this building."
			if absf(nav.ground(sample).y - center.y) > maxf(0.18, sample.distance_to(center) * slope):
				return "The ground is too steep. Move to a level site."
	return ""
