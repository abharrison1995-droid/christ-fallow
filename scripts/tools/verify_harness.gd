extends RefCounted
## Shared helpers for SceneTree verifiers. Stateless: load with
## `const Harness = preload("res://scripts/tools/verify_harness.gd")` and keep the verifier's own counters and state.


## True when APPDATA and CHRIST_FALLOW_QA_APPDATA point the user data folder at an isolated scratch directory.
static func isolated_user_data() -> bool:
	var scratch := OS.get_environment("CHRIST_FALLOW_QA_APPDATA").replace("\\", "/").rstrip("/")
	return not scratch.is_empty() and OS.get_user_data_dir().replace("\\", "/").begins_with(scratch + "/")


## Fixed FPS advances simulation time without pacing the render loop. A static
## title can spend all 60,000 frames before the terrain thread finishes.
static func wait_for_launch(tree: SceneTree, title: Node) -> bool:
	var deadline := Time.get_ticks_msec() + 120000
	while title._launching:
		if Time.get_ticks_msec() >= deadline:
			return false
		OS.delay_msec(4)
		await tree.process_frame
	return true


## Presses or releases a key through the input pipeline and records it in `held` while pressed.
static func hold_key(held: Dictionary, code: Key, pressed: bool) -> void:
	if pressed:
		held[code] = true
	else:
		held.erase(code)
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


## Re-presses every key in `held` that Godot released, for example when the visible test window lost desktop focus.
## Connect it to the SceneTree's `physics_frame` signal.
static func keep_held_keys(held: Dictionary) -> void:
	for code: Key in held:
		if not Input.is_key_pressed(code):
			var event := InputEventKey.new()
			event.keycode = code
			event.pressed = true
			Input.parse_input_event(event)


## Moves a unit onto the ground and updates the spatial index so same-frame queries see it.
static func place_unit(state: Node, unit: Node3D, point: Vector3) -> void:
	unit.global_position = state.ground_for_overhaul(point)
	state.spatial_index.update_unit(unit)


## Finds a live unit by its stable ID, or null.
static func find_unit(state: Node, unit_id: int) -> Node:
	for unit in state.units_container.get_children():
		if int(unit.unit_id) == unit_id:
			return unit
	return null


## Gives a human unit fixed base stats and clears transient reactions, so damage-reaction checks do not depend on the
## random stats rolled at spawn. A long stun immunity keeps the random hit-stun roll out of typed reaction checks;
## `verify_tactical_combat` covers the stun chance with controlled rolls.
static func steady_reaction_target(unit: Node, base_hp: float = 100.0, base_melee: float = 12.0, base_ranged: float = 11.0) -> void:
	unit.base_hp_stat = base_hp
	unit.base_melee_stat = base_melee
	unit.base_ranged_stat = base_ranged
	unit.combat_wounds.clear()
	unit.recalculate_stats(true)
	unit._stun_remaining = 0.0
	unit._stagger_remaining = 0.0
	unit._pinned_remaining = 0.0
	unit._stun_immunity_remaining = 1000.0

## Real held input, including chambering before the drive. Callers own placement and aim.
static func arm(tree: SceneTree, pressed: bool, side := MOUSE_BUTTON_RIGHT) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = side
	event.pressed = pressed
	event.position = tree.root.get_visible_rect().get_center()
	tree.root.push_input(event, true)


static func drag_arm(tree: SceneTree, delta: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = delta
	event.screen_relative = delta
	event.position = tree.root.get_visible_rect().get_center()
	tree.root.push_input(event, true)


static func thrust_key(tree: SceneTree, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = tree.root.get_node("Preferences").get_keybind("thrust")
	event.pressed = pressed
	tree.root.push_input(event, true)


static func thrust(tree: SceneTree) -> void:
	arm(tree, true)
	thrust_key(tree, true)
	for frame in 20:
		drag_arm(tree, Vector2(0.0, 14.0 if frame < 6 else -34.0))
		await tree.physics_frame
	arm(tree, false)
	thrust_key(tree, false)
