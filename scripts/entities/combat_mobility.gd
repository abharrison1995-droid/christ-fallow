extends RefCounted
## Shared on-foot combat timing, ground contact and blade geometry. Actors own their timers.

const ROLL_COOLDOWN := 2.0
const ROLL_DURATION := 0.42
const ROLL_RECOVERY := 0.17
const ROLL_SPEED_MULT := 2.6
const EVADE_SECONDS := 0.24
const NPC_JUMP_COOLDOWN := 4.0
const JUMP_SPEED := 6.6
const AIR_JUMP_SPEED := 5.7
const GRAVITY := 24.0
const PLUNGE_EXTRA_REACH := 0.45


static func flat_forward(facing: Basis) -> Vector3:
	var forward := -facing.z * Vector3(1, 0, 1)
	return forward.normalized() if forward.length_squared() > 0.001 else Vector3.FORWARD


static func grounded(unit: CharacterBody3D, cave: Node, nav: RefCounted) -> bool:
	if unit.is_on_floor():
		return true
	var at := unit.global_position
	if is_instance_valid(cave) and cave.is_cave_position(at):
		return not cave.rock_hit(at + Vector3.UP * 0.05, at - Vector3.UP * 0.13).is_empty()
	return nav != null and absf(nav.ground(at).y - at.y) <= 0.10


static func plunge_blade(origin: Vector3, facing: Basis, reach: float, sweep: float) -> PackedVector3Array:
	var direction := facing * Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(lerpf(14.0, -75.0, sweep)))
	return PackedVector3Array([origin + direction * 0.26, origin + direction * reach])
