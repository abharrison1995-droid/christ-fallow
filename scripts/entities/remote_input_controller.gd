extends "res://scripts/entities/player_controller.gd"
## Host-side input adapter. No RPC, local input polling or viewport ownership.
## The transport layer must authenticate a peer before it can submit intentions.
var _direction := Vector3.ZERO
var _aim := Vector3.ZERO
var _remaining := 0.0


func _ready() -> void:
	set_process_input(false)
	set_process_unhandled_input(false)
	set_process_unhandled_key_input(false)


func bind_guest() -> bool:
	var guest := GameState.commander(2) as CharacterBody3D
	if guest == null or guest.is_player_controlled or is_instance_valid(leader_unit):
		return false
	leader_unit = guest
	leader_unit.is_player_controlled = true
	return true


func _exit_tree() -> void:
	if is_instance_valid(leader_unit):
		if GameState.game_active and is_instance_valid(GameState.world_node) and GameState.commander(2) == leader_unit:
			var cave := GameState.interior_at(leader_unit.global_position)
			if cave != null and cave.is_hand_l_loaned(leader_unit):
				cave.exit(leader_unit, null)
		leader_unit.is_player_controlled = false
		leader_unit.velocity = Vector3.ZERO
		leader_unit.squad_order = GameData.SquadOrder.HOLD
		leader_unit.hold_position = leader_unit.global_position


func _held_direction() -> Vector3:
	return _direction if _remaining > 0.0 else Vector3.ZERO


func _sprint_held() -> bool:
	return false


func _get_ground_mouse_pos(_screen_pos: Vector2 = Vector2.INF) -> Vector3:
	return _aim


func _update_camera(_delta: float) -> void:
	# The guest owns no host camera.
	pass


func _physics_process(delta: float) -> void:
	if not _has_live_leader() or GameState.commander(2) != leader_unit:
		queue_free()
		return
	_remaining = maxf(0.0, _remaining - delta)
	if not GameState.action_allowed(leader_unit):
		return
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_harvest_cd = maxf(0.0, _harvest_cd - delta)
	_move_leader(delta)


func submit(action: String, value: Variant = null) -> bool:
	if not GameState.action_allowed(leader_unit) or GameState.commander(2) != leader_unit:
		return false
	match action:
		"move":
			if not value is Vector2 or not value.is_finite():
				return false
			_direction = Vector3(value.x, 0, value.y).limit_length()
			_remaining = 0.25
		"order":
			return value is int and GameState.order_for_slot(2, value)
		"rally":
			return value is Vector3 and GameState.rally_for_slot(2, value).is_empty()
		"torch":
			var cave := GameState.interior_at(leader_unit.global_position)
			return cave != null and cave.toggle_torch(leader_unit)
		"interact":
			GameState.actor_interact(self)
		"harvest":
			if not value is String or _harvest_cd > 0.0:
				return false
			var gathering = load("res://scripts/core/player_gathering.gd")
			if not gathering.is_known_id(value):
				return false
			var tool: String = leader_unit.get_equipped_weapon_id()
			if gathering.strike_power(value, gathering.HAND_TOOL) > 0:
				tool = gathering.HAND_TOOL
			_harvest_cd = 0.5
			return GameState.harvest_player_node(value, leader_unit, tool).get("ok", false)
		"attack":
			if not value is Vector3 or not value.is_finite() or _attack_cd > 0.0:
				return false
			_aim = value
			GameState.actor_attack(self, "strike")
			return _attack_cd > 0.0
		"place":
			if not value is Dictionary or not value.get("point") is Vector3 or not value.get("type") is String:
				return false
			var point: Vector3 = value.point
			if not point.is_finite() or not GameData.BUILDINGS.has(value.type) or leader_unit.global_position.distance_to(point) > 12.0:
				return false
			if GameState.interior_at(leader_unit.global_position) != null:
				return false
			blueprint_type = value.type
			_blueprint_ghost = Node3D.new()
			add_child(_blueprint_ghost)
			_blueprint_ghost.global_position = GameState.ground_for_overhaul(point)
			var before := GameState.buildings_container.get_child_count()
			GameState.actor_place(self, Vector2.INF)
			_clear_blueprint_ghost()
			return GameState.buildings_container.get_child_count() > before
		_:
			return false
	return true
