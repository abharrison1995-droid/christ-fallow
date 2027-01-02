extends Node

signal mount_changed

const Data = preload("res://scripts/core/game_data.gd")
const CameraRig = preload("res://scripts/entities/player_camera_rig.gd")
const BuildMode = preload("res://scripts/entities/player_build_mode.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
const SOLID_STEER_REACH := 1.6

var _mounted_animal: Node3D

const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const TacticalCombat = preload("res://scripts/entities/tactical_combat.gd")
const UnitCombatAI = preload("res://scripts/entities/unit_combat_ai.gd")
const BlessingEffects = preload("res://scripts/systems/blessing_effects.gd")
const Projectile3D = preload("res://scripts/entities/projectile_3d.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const TutorialBeacon = preload("res://scripts/core/tutorial_beacon.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Mobility = preload("res://scripts/entities/combat_mobility.gd")
const FirstPersonViewmodel = preload("res://scripts/entities/first_person_viewmodel.gd")
const TerrainFootsteps = preload("res://scripts/core/terrain_footsteps.gd")
# The previous 0.8 m broad-zone target falls between the moving thighs.
const FOOT_SHOT_HEIGHT := 1.10
const PhysicalThrow = preload("res://scripts/entities/physical_throw.gd")
const BowPose = preload("res://scripts/entities/hunting_bow_pose.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")
const DailyCycle = preload("res://scripts/core/daily_cycle.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const MountedSteering = preload("res://scripts/entities/mounted_steering.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const MapRoutePlanner = preload("res://scripts/core/map_route_planner.gd")
const OverhaulRoute = preload("res://scripts/core/overhaul_route_follower.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const PlayerInteraction = preload("res://scripts/entities/player_interaction.gd")
const PlayerCombatSweep = preload("res://scripts/entities/player_combat_sweep.gd")
const FIRST_PERSON_JAVELIN_RELEASE := PlayerCombatSweep.FIRST_PERSON_JAVELIN_RELEASE
const WAYPOINT_ARRIVAL_RADIUS := 6.0
const FLIGHT_ARRIVAL_RADIUS := 20.0
const AUTO_TRAVEL_HOSTILE_RADIUS := 35.0
const AUTO_TRAVEL_WAYPOINT_REACH := 2.4

var leader_unit: CharacterBody3D = null
var camera_pivot: Node3D = null
var camera: Camera3D = null
var _leader_light: OmniLight3D = null
var _tutorial_beacon: Node3D = null
var _fp_viewmodel: FirstPersonViewmodel = null

var cam_yaw: float = 0.0
var cam_pitch: float = 28.0
var cam_distance: float = 12.0
var target_cam_distance: float = 12.0
var is_first_person: bool = false
var fp_pitch: float = -6.0
var target_lock := preload("res://scripts/entities/target_lock.gd").new()
var third_person_combat_look := false
var _first_person_cursor := false
var _mouse_look_active := false
var _window_focused := true
## Whether the desktop taking focus from the window pauses world input. A verifier script drives input itself, so
## focus moving to another desktop window must not drop it; the POV verifier turns this on to check focus handling.
var follow_window_focus: bool = Engine.get_main_loop().get_script() == null
var _look_needs_resume := false
var _saved_third_person_dist: float = 12.0
var _fp_bob_time: float = 0.0
var gallery: RefCounted
var gallery_pending := false
var is_spectating_arena: bool = false
var arena_spectate_center: Vector3 = Vector3.ZERO

var is_build_mode: bool = false
var blueprint_type: String = "CAMPFIRE"
var blueprint_rot_y: float = 0.0
var _blueprint_ghost: Node3D = null

var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _dash_dir: Vector3 = Vector3.ZERO
var _foot_jumps := 0
var _attack_cd: float = 0.0
var held_shot := PhysicalThrow.new()
var _bow_release_label := "LMB"
var _bow_drawing := false
var _bow_release_queued := false
var _bow_draw_elapsed := 0.0
var _bow_screen := Vector2.INF
var _javelin_cd: float = 0.0
var _javelin_time := 0.0
var _javelin_weapon := ""
var _javelin_offhand := ""
var _blessing_cd: float = 0.0
var _footstep_sfx_timer: float = 0.0
var _mount_step_distance := 0.0
var _mount_idle_timer := 0.0
var _mount_audio_rng := RandomNumberGenerator.new()
const MOUNT_IDLE_SPEED := 0.35
const HeldMelee = preload("res://scripts/entities/held_melee.gd")
const SolidWeaponMelee = preload("res://scripts/entities/solid_weapon_melee.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
## Temporary K0 comparison. The isolated trial enables it only on the local controller.
var k0_enabled := false
## K1b solid physical weapon control for fists and Stone Spear (LMB=left, RMB=right, both=2H, T=thrust).
var physical_melee_enabled := true
var k1j_enabled := "--k1j" in OS.get_cmdline_user_args()
var _pad_move := Vector2.ZERO
var _pad_look := Vector2.ZERO
var _pad_triggers := [false, false]
var _pad_device := -1
var _physical_chief := preload("res://scripts/entities/physical_chieftain.gd").new()
var _thrust_key_held := false
var _chieftain_combat := ChieftainCombat.new()
var _layout_a := "--combat-layout-a" in OS.get_cmdline_user_args()

var _interaction_prompts_available := false
var _weapon_bench_prompt: Label3D
var _piece_hold := -1.0
var _harvest_cd: float = 0.0
## Seconds until a tired swing at a player node may warn about exhaustion again.
var _harvest_warn_cd: float = 0.0
var _was_airborne := false

var _rmb_dragging: bool = false
var _rmb_drag_dist: float = 0.0
var _last_cam_pivot := Vector3.INF
var _last_cam_desired := Vector3.INF
var _last_cam_pos := Vector3.INF
var _auto_travel_active: bool = false
var _auto_travel_path: PackedVector3Array = PackedVector3Array()
var _auto_travel_idx: int = 0
var _auto_travel_replan_cd: float = 0.0
var _auto_travel_nav_rev: int = -1
var _auto_travel_route_follower: OverhaulRoute = OverhaulRoute.new()
var _combat_diagnostics: Node = null


func _ready() -> void:
	GameState.player_controller = self
	Input.joy_connection_changed.connect(_pad_connection)
	get_window().focus_exited.connect(_on_window_focus_exited)
	get_window().focus_entered.connect(_on_window_focus_entered)
	if "--combat-debug" in OS.get_cmdline_user_args() and ResourceLoader.exists("res://scripts/debug/combat_diagnostics.gd"):
		var diag_script: Script = load("res://scripts/debug/combat_diagnostics.gd")
		if diag_script != null and diag_script.can_instantiate():
			_combat_diagnostics = diag_script.new()
			add_child(_combat_diagnostics)


func _on_window_focus_exited() -> void:
	if not follow_window_focus:
		return
	_window_focused = false
	_look_needs_resume = _look_needs_resume or _mouse_look_active
	cancel_camera_drag()
	interrupt_leader_attack()
	_refresh_look_hud()


func _on_window_focus_entered() -> void:
	if not follow_window_focus:
		return
	_window_focused = true
	_refresh_look_hud()


func is_mouse_look_active() -> bool:
	return _mouse_look_active


func _wants_mouse_look() -> bool:
	return not is_spectating_arena and (not _first_person_cursor if is_first_person else third_person_combat_look or target_lock.engaged())


## Read-only intent, excluding the modal's temporary visible cursor.
## Lessons use this to teach how to resume the current POV, not change it.
func lesson_requires_mouse_look() -> bool:
	return not _wants_mouse_look() or _look_needs_resume


func _camera_pointer_overlay_open() -> bool:
	var hud: Node = GameState.hud_controller
	return is_instance_valid(hud) and hud.camera_pointer_overlay_open()


func sync_mouse_capture() -> bool:
	if (_chieftain_combat.held != null or _chieftain_combat.guarding) and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_look_needs_resume = true
	var capture: bool = not GameState.arena_bout.get("show_result", false) and _wants_mouse_look() and _window_focused and not _look_needs_resume and not is_build_mode \
		and GameState.game_active and not GameState.is_paused and not GameState.campaign_finished \
		and _has_live_leader() and not _camera_pointer_overlay_open()
	if capture == _mouse_look_active:
		return false
	_mouse_look_active = capture
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	cancel_camera_drag()
	if not capture:
		interrupt_leader_attack()
	return true


func _refresh_look_hud() -> void:
	if is_instance_valid(GameState.hud_controller):
		GameState.hud_controller.sync_pov_state()
	else:
		sync_mouse_capture()


func _toggle_mouse_look() -> void:
	if target_lock.engaged():
		target_lock.clear(self)
		if not _wants_mouse_look():
			return
	if not _window_focused or is_build_mode or _camera_pointer_overlay_open() or is_spectating_arena:
		return
	if _look_needs_resume and _wants_mouse_look():
		_look_needs_resume = false
	elif is_first_person:
		_first_person_cursor = not _first_person_cursor
	else:
		third_person_combat_look = not third_person_combat_look
	cancel_camera_drag()
	interrupt_leader_attack()
	_refresh_look_hud()
	var binding: String = Preferences.keybind_text("combat_look")
	if _mouse_look_active:
		GameState.push_log("Mouse look active. Press [%s] for the cursor." % binding, "info")
	else:
		GameState.push_log("Cursor active. Press [%s] for mouse look." % binding, "info")


func setup(p_leader: CharacterBody3D) -> void:
	CameraRig.initialize(self)
	_ensure_tutorial_beacon()
	attach_leader(p_leader)


func attach_leader(p_leader: CharacterBody3D) -> void:
	if gallery != null:
		set_arena_spectate(false)
	if target_lock.locked:
		target_lock.clear(self)
	var cave := _cave_expedition()
	if cave != null and cave.has_method("handle_leader_change"):
		cave.handle_leader_change(leader_unit, p_leader, self)
	_stop_auto_travel("")
	if is_instance_valid(_mounted_animal):
		dismount_from(_mounted_animal)
	if is_instance_valid(leader_unit) and leader_unit != p_leader:
		_physical_chief.cancel()
		if is_instance_valid(leader_unit._physical_body) and not leader_unit.physical_corpse:
			GameState.physical_tiers.demote_unit(leader_unit)
		leader_unit.is_player_controlled = false
		leader_unit.set_first_person_view(false)
	reset_cooldowns()
	CameraRig.reset_leader_view(self)
	_ensure_tutorial_beacon()
	if not GameState.is_arena_bout_active():
		set_arena_spectate(false)
	leader_unit = p_leader
	if is_instance_valid(_weapon_bench_prompt):
		_weapon_bench_prompt.hide()
	if _has_live_leader():
		leader_unit.is_player_controlled = true
		_adopt_mount()
		if camera_pivot != null:
			camera_pivot.global_position = leader_unit.global_position + Vector3(0.0, 1.4, 0.0)
			_update_camera(0.0)
		leader_unit.set_first_person_view(is_first_person)
	_sync_tutorial_beacon(0.0)
	if is_instance_valid(GameState.hud_controller):
		GameState.hud_controller.sync_pov_state()


## A rider who becomes chieftain keeps the mount under them.
func _adopt_mount() -> void:
	if not leader_unit._mounted or GameState.wildlife_container == null:
		return
	for animal in GameState.wildlife_container.get_children():
		if animal.rider_unit_id == leader_unit.unit_id and not animal.is_dead:
			_mounted_animal = animal
			_reset_mount_audio()
			mount_changed.emit()
			return


func set_arena_spectate(enabled: bool, center: Vector3 = Vector3.ZERO) -> void:
	var cave := _cave_expedition()
	if enabled and is_instance_valid(cave) and cave.is_active():
		GameState.push_log("Arena spectating is unavailable until you leave the cave.", "warning")
		return
	if not enabled and gallery != null:
		gallery.leave(self)
		gallery = null
	CameraRig.set_arena_spectate(self, enabled, center)
	gallery_pending = enabled and is_spectating_arena and GameState.arena_bout.get("mode") == "EXHIBITION"


func _has_live_leader() -> bool:
	return is_instance_valid(leader_unit) and leader_unit.is_inside_tree() and not leader_unit.is_dead


func can_toggle_first_person() -> bool:
	return CameraRig.can_toggle_first_person(self)


func toggle_first_person() -> void:
	CameraRig.toggle_first_person(self)


func set_first_person(enabled: bool, from_scroll: bool = false) -> void:
	CameraRig.set_first_person(self, enabled, from_scroll)


func _apply_first_person(enabled: bool, from_scroll: bool) -> void:
	CameraRig._apply_first_person(self, enabled, from_scroll)


func rotate_first_person_view(yaw_delta_deg: float, pitch_delta_deg: float) -> void:
	CameraRig.rotate_first_person_view(self, yaw_delta_deg, pitch_delta_deg)


func get_tutorial_beacon() -> Node3D:
	return _tutorial_beacon


func _ensure_tutorial_beacon() -> void:
	if is_instance_valid(_tutorial_beacon):
		return
	var host: Node = GameState.world_node if is_instance_valid(GameState.world_node) else get_parent()
	if host == null:
		return
	_tutorial_beacon = TutorialBeacon.new()
	host.add_child(_tutorial_beacon)


func _sync_tutorial_beacon(delta: float) -> void:
	if is_instance_valid(_tutorial_beacon) and _tutorial_beacon.has_method("sync_with_state"):
		_tutorial_beacon.sync_with_state(leader_unit, delta)


func _notify_tutorial_progress() -> void:
	AwakeningGuide.advance(GameState)
	_sync_tutorial_beacon(0.0)
	if is_instance_valid(GameState.hud_controller) and GameState.hud_controller.has_method("refresh_awakening_guide"):
		GameState.hud_controller.refresh_awakening_guide()


func _exit_tree() -> void:
	_physical_chief.cancel()
	if _chieftain_combat != null and _chieftain_combat.solid != null:
		_chieftain_combat.solid.teardown()
		_chieftain_combat.solid = null
	if _mouse_look_active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_auto_travel_active = false
	_auto_travel_path.clear()
	_auto_travel_route_follower.cancel()
	if is_instance_valid(_tutorial_beacon):
		if _tutorial_beacon.get_parent() != null:
			_tutorial_beacon.get_parent().remove_child(_tutorial_beacon)
		_tutorial_beacon.queue_free()
	_tutorial_beacon = null
	if is_instance_valid(_combat_diagnostics):
		if _combat_diagnostics.get_parent() != null:
			_combat_diagnostics.get_parent().remove_child(_combat_diagnostics)
		_combat_diagnostics.queue_free()
	_combat_diagnostics = null


func _play_sfx_3d(cue: String, pos: Vector3, pitch_jitter: float = 0.08, volume_db: float = 0.0) -> void:
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_sfx_3d(cue, pos, pitch_jitter, volume_db)


func _play_ui_sfx(cue: String, pitch_jitter: float = 0.05) -> void:
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_ui_sfx(cue, pitch_jitter)


func reset_cooldowns() -> void:
	_pad_triggers = [false, false]
	_thrust_key_held = false
	_physical_chief.cancel()
	_cancel_hunting_bow()
	_cancel_javelin_throw()
	_chieftain_combat.reset()
	_dash_timer = 0.0
	_dash_cd = 0.0
	_dash_dir = Vector3.ZERO
	_foot_jumps = 0
	_attack_cd = 0.0
	_javelin_cd = 0.0
	_blessing_cd = 0.0
	_harvest_cd = 0.0
	_footstep_sfx_timer = 0.0
	cancel_camera_drag()


func interrupt_leader_attack() -> void:
	_pad_triggers = [false, false]
	_thrust_key_held = false
	if _chieftain_combat.solid != null:
		_chieftain_combat.solid.set_thrust(false)
	_physical_chief.cancel()
	_cancel_hunting_bow()
	_cancel_javelin_throw()
	_chieftain_combat.cancel()
	_dash_timer = 0.0
	if is_first_person and _fp_viewmodel != null:
		_fp_viewmodel.reset_pose()


## Called whenever a menu, drawer, map, or modal blocks world input so held combat/movement cannot stick.
func on_ui_input_blocked() -> void:
	_piece_hold = -1.0
	cancel_camera_drag()
	interrupt_leader_attack()
	if _has_live_leader() and not is_airborne():
		leader_unit.velocity.x = 0.0
		leader_unit.velocity.z = 0.0


func cancel_camera_drag() -> void:
	CameraRig.cancel_camera_drag(self)


func serialize() -> Dictionary:
	return {
		"blessing_cooldown": maxf(0.0, _blessing_cd),
		"stamina_ratio": _chieftain_combat.stamina / ChieftainCombat.MAX_STAMINA,
	}


func restore_from_save(snapshot: Dictionary) -> void:
	clear_foot_mobility()
	_dash_cd = 0.0
	_stop_auto_travel("")
	_cancel_javelin_throw()
	_blessing_cd = maxf(0.0, float(snapshot.get("blessing_cooldown", 0.0)))
	_chieftain_combat.reset()
	_chieftain_combat.stamina *= clampf(float(snapshot.get("stamina_ratio", 1.0)), 0.0, 1.0)
	_sync_tutorial_beacon(0.0)


func enter_build_mode(b_type: String) -> void:
	if GameState.is_custom_battle():
		return
	var cave := _cave_expedition()
	if is_instance_valid(cave) and cave.is_active():
		GameState.push_log("Build mode is unavailable inside the cave.", "warning")
		return
	BuildMode.enter_build_mode(self, b_type)
	_refresh_look_hud()


func exit_build_mode() -> void:
	BuildMode.exit_build_mode(self)
	_refresh_look_hud()


func _rebuild_blueprint_ghost() -> void:
	BuildMode._rebuild_blueprint_ghost(self)


func _clear_blueprint_ghost() -> void:
	BuildMode._clear_blueprint_ghost(self)


func _pad_connection(device: int, connected: bool) -> void:
	if not connected and device == _pad_device:
		_pad_move = Vector2.ZERO
		_pad_look = Vector2.ZERO
		_pad_triggers = [false, false]
		_thrust_key_held = false
		_physical_chief.cancel()
		interrupt_leader_attack()


func _pad_input(event: InputEvent) -> void:
	if not _window_focused or not _has_live_leader() or is_build_mode or _world_input_blocked() or GameState.is_paused or _camera_pointer_overlay_open() or not GameState.game_active or GameState.campaign_finished or leader_unit.knocked_down:
		return
	_pad_device = event.device
	if event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_LEFT_X: _pad_move.x = event.axis_value
			JOY_AXIS_LEFT_Y: _pad_move.y = event.axis_value
			JOY_AXIS_RIGHT_X: _pad_look.x = event.axis_value
			JOY_AXIS_RIGHT_Y: _pad_look.y = event.axis_value
			JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
				var side := int(event.axis == JOY_AXIS_TRIGGER_RIGHT)
				var down: bool = event.axis_value > (0.28 if _pad_triggers[side] else 0.52)
				if _pad_triggers[side] == down:
					return
				_pad_triggers[side] = down
				if down and not _mouse_look_active:
					_toggle_mouse_look()
				if side == 1 and not is_mounted() and leader_unit.projectile_type == "SLING_STONE":
					GameState.actor_attack(self, "held_shot_press" if down else "held_shot_release", get_viewport().get_visible_rect().get_center())
				elif side == 1 and (is_mounted() or is_foot_airborne() or leader_unit.get_equipped_weapon_id() == "HUNTING_BOW" or _bow_drawing or _chieftain_combat.windup):
					if _bow_drawing and not down:
						_bow_release_queued = true
					else:
						GameState.actor_attack(self, "press" if down else "release", get_viewport().get_visible_rect().get_center())
				else:
					_arm_event(side, down)
			_: return
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				var side := int(event.button_index == JOY_BUTTON_RIGHT_SHOULDER)
				if event.pressed:
					_physical_chief.grab(self, side)
				else:
					_physical_chief.release(side)
			JOY_BUTTON_RIGHT_STICK:
				_thrust_key_held = event.pressed
				if _chieftain_combat.solid != null:
					_chieftain_combat.solid.set_thrust(event.pressed)
			_:
				if not event.pressed:
					return
				match event.button_index:
					JOY_BUTTON_A: _try_jump()
					JOY_BUTTON_B: _try_dash()
					JOY_BUTTON_X: _try_interact_or_harvest()
					JOY_BUTTON_Y: _physical_chief.kick(self)
					JOY_BUTTON_DPAD_UP: GameState.actor_attack(self, "throw")
					JOY_BUTTON_DPAD_DOWN: toggle_first_person()
					_: return
	get_viewport().set_input_as_handled()


func _arm_event(side: int, pressed: bool) -> void:
	var arm := "solid_left_" if side == 0 else "solid_right_"
	GameState.actor_attack(self, arm + ("press" if pressed else "release"))


func _input(event: InputEvent) -> void:
	if GameState.gauntlet_launch_hold:
		return
	if gallery != null:
		if gallery.input(self, event):
			get_viewport().set_input_as_handled()
		return
	if _piece_hold >= 0.0 and ((event is InputEventKey and event.keycode == Preferences.get_keybind("interact") and not event.pressed)
			or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_X and not event.pressed)):
		_piece_hold = -1.0
	if GameState.spectating_battle():
		return
	if GameState.arena_bout.has("verdict") and not event is InputEventJoypadMotion:
		return
	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		_pad_input(event)
		return
	if target_lock.handle(self, event):
		get_viewport().set_input_as_handled()
		return
	if _held_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and not event.echo and event.keycode in [Preferences.get_keybind("arm_left"), Preferences.get_keybind("arm_right")]:
		if _solid_melee_ready() and not _world_input_blocked() and _window_focused:
			_arm_event(int(event.keycode == Preferences.get_keybind("arm_right")), event.pressed)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion and _mouse_look_active and _window_focused and not _camera_pointer_overlay_open():
		var motion := event as InputEventMouseMotion
		var relative := motion.screen_relative if not motion.screen_relative.is_zero_approx() else motion.relative
		if _chieftain_combat.solid != null and _chieftain_combat.solid.any_active():
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				sync_mouse_capture()
				return
			# Hold the view still while an arm button is held so mouse movement drives only the weapon.
			_chieftain_combat.solid.drag(relative)
		elif _chieftain_combat.held != null:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				sync_mouse_capture()
				return
			_chieftain_combat.held.drag(relative)
			CameraRig.look(self, relative * HeldMelee.LOOK_SCALE)
		elif not target_lock.engaged():
			CameraRig.look(self, relative)
		if _rmb_dragging:
			_rmb_drag_dist += relative.length()
		if _chieftain_combat.windup:
			_chieftain_combat.move_mouse(relative)
		get_viewport().set_input_as_handled()
		return
	if physical_melee_enabled and event is InputEventKey and not event.pressed:
		if event.keycode == Preferences.get_keybind("blessing"):
			_physical_chief.release(0)
		elif event.keycode == Preferences.get_keybind("interact"):
			_physical_chief.release(1)
	if physical_melee_enabled and not is_build_mode and event is InputEventKey and not event.echo \
			and (event as InputEventKey).keycode == Preferences.get_keybind("thrust"):
		var thrust_pressed := (event as InputEventKey).pressed
		if thrust_pressed and (_world_input_blocked() or GameState.is_paused or not _window_focused):
			return
		_thrust_key_held = thrust_pressed
		if _chieftain_combat.solid != null:
			_chieftain_combat.solid.set_thrust(_thrust_key_held)
		if _solid_melee_ready() or (_chieftain_combat.solid != null and _chieftain_combat.solid.any_active()):
			get_viewport().set_input_as_handled()
			return
	if _chieftain_combat.solid != null and _chieftain_combat.solid.any_active() and event is InputEventMouseButton and not event.pressed:
		var mb_rel := event as InputEventMouseButton
		if mb_rel.button_index == MOUSE_BUTTON_LEFT:
			GameState.actor_attack(self, "solid_left_release")
			get_viewport().set_input_as_handled()
			return
		elif mb_rel.button_index == MOUSE_BUTTON_RIGHT:
			GameState.actor_attack(self, "solid_right_release")
			get_viewport().set_input_as_handled()
			return
	if _chieftain_combat.held != null and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_chieftain_combat.cancel()
		get_viewport().set_input_as_handled()
		return
	if _bow_drawing:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			if _can_use_melee() and not _is_pointer_over_ui():
				_bow_screen = event.position
				_bow_release_queued = true
			else:
				_cancel_hunting_bow()
			get_viewport().set_input_as_handled()
			return
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT) \
				or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and not event.echo):
			_cancel_hunting_bow()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseMotion and not _bow_release_queued:
			_bow_screen = event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _chieftain_combat.windup:
		if _can_use_melee() and not _is_pointer_over_ui():
			GameState.actor_attack(self, "release")
		else:
			_chieftain_combat.cancel()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if gallery != null:
		return
	if GameState.arena_bout.has("verdict"):
		return
	if GameState.spectating_battle():
		return
	if not _window_focused or not GameState.game_active or GameState.campaign_finished or GameState.is_paused or _world_input_blocked():
		cancel_camera_drag()
		return
	if not _has_live_leader() or leader_unit.knocked_down:
		return

	if event is InputEventMouseButton:
		if _wants_mouse_look() and not is_build_mode and not _mouse_look_active:
			return
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			CameraRig.scroll_zoom(self, mb.button_index == MOUSE_BUTTON_WHEEL_UP)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				if _is_pointer_over_ui():
					return
				if _solid_melee_ready() and not k0_enabled:
					GameState.actor_attack(self, "solid_right_press")
					get_viewport().set_input_as_handled()
					return
				_rmb_dragging = true
				_rmb_drag_dist = 0.0
			else:
				var started_in_world := _rmb_dragging
				_rmb_dragging = false
				if started_in_world and _rmb_drag_dist < 6.0 and not _is_pointer_over_ui():
					if is_build_mode:
						exit_build_mode()
					elif _layout_a and not _chieftain_combat.windup and not _chieftain_combat.guarding:
						GameState.actor_attack(self, "throw")
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _is_pointer_over_ui():
				return
			if is_build_mode:
				_try_place_blueprint(mb.position)
			elif _solid_melee_ready() and not k0_enabled:
				GameState.actor_attack(self, "solid_left_press")
				get_viewport().set_input_as_handled()
				return
			elif not _layout_a or is_first_person or not _try_inspect_clicked_unit(mb.position):
				GameState.actor_attack(self, "press", mb.position)

	elif event is InputEventMouseMotion and _chieftain_combat.windup:
		_chieftain_combat.move_mouse(event.relative)
	elif event is InputEventMouseMotion and _rmb_dragging:
		CameraRig.drag_camera(self, event)

	elif event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		if kc == KEY_ESCAPE and is_build_mode:
			exit_build_mode()
		elif kc == KEY_ESCAPE and is_spectating_arena:
			set_arena_spectate(false)
		elif kc == KEY_T and is_build_mode:
			BuildMode.rotate_blueprint(self)
		elif kc == Preferences.get_keybind("combat_look"):
			_toggle_mouse_look()
		elif kc == Preferences.get_keybind("pov_toggle") and not GameState.is_paused:
			if is_spectating_arena:
				set_arena_spectate(false)
			toggle_first_person()
		elif kc == KEY_SPACE and is_mounted():
			_try_take_off()
		elif kc == Preferences.get_keybind("roll"):
			_try_dash()
		elif kc == Preferences.get_keybind("jump"):
			_try_jump()
		elif physical_melee_enabled and not is_build_mode and kc == Preferences.get_keybind("guard"):
			_physical_chief.kick(self)
		elif physical_melee_enabled and kc == Preferences.get_keybind("blessing"):
			_physical_chief.grab(self, 0)
		elif kc == Preferences.get_keybind("interact") and not GameState.is_paused:
			if physical_melee_enabled and not is_mounted() and not is_build_mode and PlayerInteraction.get_active_interact_target(self).is_empty():
				_physical_chief.grab(self, 1)
			else:
				_try_interact_or_harvest()
		elif kc == Preferences.get_keybind("torch") and not GameState.is_paused:
			var cave := _cave_expedition()
			if cave != null:
				cave.toggle_torch(leader_unit)
		elif kc == Preferences.get_keybind("physical_blessing" if physical_melee_enabled else "blessing") and not GameState.is_paused:
			_try_god_blessing()
		elif kc == Preferences.get_keybind("javelin") and not GameState.is_paused:
			GameState.actor_attack(self, "throw")
		elif kc == Preferences.get_keybind("inspect") and not is_build_mode and not _layout_a:
			if is_first_person:
				_try_inspect_aimed_unit(true)
			else:
				_try_inspect_clicked_unit(get_viewport().get_visible_rect().get_center() if _mouse_look_active else get_viewport().get_mouse_position(), false)
		elif kc == Preferences.get_keybind("warhorn") and not GameState.is_paused:
			if GameState.combat_command_system != null:
				GameState.combat_command_system.toggle_warhorn()
		elif kc == Preferences.get_keybind("crouch") and not is_mounted() and not is_airborne():
			toggle_crouch()
		elif kc == Preferences.get_keybind("squad_all"):
			_select_squad(-1)
		elif kc == Preferences.get_keybind("squad_spearman"):
			_select_squad(GameData.WarriorClass.SPEARMAN)
		elif kc == Preferences.get_keybind("squad_knife"):
			_select_squad(GameData.WarriorClass.KNIFE_RAIDER)
		elif kc == Preferences.get_keybind("squad_archer"):
			_select_squad(GameData.WarriorClass.ARCHER)
		elif kc == Preferences.get_keybind("squad_brute"):
			_select_squad(GameData.WarriorClass.BRUTE)
		elif kc == Preferences.get_keybind("squad_javelin"):
			_select_squad(GameData.WarriorClass.JAVELINEER)
		elif kc == Preferences.get_keybind("squad_riders"):
			_select_squad(GameData.RIDERS_SQUAD)
		elif kc == Preferences.get_keybind("squad_slinger"):
			_select_squad(GameData.WarriorClass.SLINGER)
		elif kc == KEY_F1 and _layout_a:
			_issue_order(GameData.SquadOrder.FOLLOW)
		elif kc == KEY_F2 and _layout_a:
			_issue_order(GameData.SquadOrder.HOLD)
		elif kc == KEY_F3 and _layout_a:
			_issue_order(GameData.SquadOrder.CHARGE)
		elif kc == KEY_F4 and _layout_a:
			_issue_order(GameData.SquadOrder.RETREAT)
		elif kc == KEY_F5:
			if GameState.combat_command_system != null:
				GameState.combat_command_system.toggle_fire_at_will()
		elif kc == KEY_F6 and _layout_a:
			_issue_order(GameData.SquadOrder.GUARD_BASE)


func toggle_crouch(force_state: Variant = null) -> bool:
	if not _has_live_leader() or is_mounted() or is_airborne():
		return false
	var next_state: bool = (not leader_unit.is_crouching) if force_state == null else bool(force_state)
	leader_unit.is_crouching = next_state
	if next_state:
		GameState.push_log("Stalking crouched (reduced detection & +35% ambush strike).", "info")
	return leader_unit.is_crouching


func _select_squad(w_class: int) -> void:
	if GameState.combat_command_system != null:
		GameState.combat_command_system.select_squad(w_class)


func _issue_order(order: int) -> void:
	if GameState.combat_command_system != null and leader_unit != null:
		GameState.order_for_slot(GameState.actor_slot(leader_unit), order)


func _is_pointer_over_ui() -> bool:
	return not _mouse_look_active and get_viewport().gui_get_hovered_control() != null


func _world_input_blocked() -> bool:
	var hud := GameState.hud_controller
	return is_instance_valid(hud) and hud.blocks_world_input()


func _non_map_ui_blocked() -> bool:
	var hud := GameState.hud_controller
	if not is_instance_valid(hud):
		return false
	return hud._drawer_panel.visible or hud._overlays.blocks_world_input()


func _is_world_map_open() -> bool:
	var hud := GameState.hud_controller
	return is_instance_valid(hud) and is_instance_valid(hud._world_map) and hud._world_map.visible


func is_auto_travel_active() -> bool:
	return _auto_travel_active


func set_auto_travel(enabled: bool) -> void:
	if not enabled:
		_stop_auto_travel("")
		return
	var cave := _cave_expedition()
	if cave != null and cave.is_active():
		GameState.push_log("Leave the cave before starting a map route.", "warning")
		_sync_auto_travel_ui()
		return
	if not GameState.game_active or GameState.campaign_finished or not _has_live_leader():
		_sync_auto_travel_ui()
		return
	if is_build_mode or is_spectating_arena or leader_unit.is_arena_combatant or leader_unit.is_out_of_commission() or leader_unit.is_staggered():
		GameState.push_log("Auto-travel is unavailable right now.", "warning")
		_sync_auto_travel_ui()
		return
	var wp: Variant = _get_active_waypoint()
	if not (wp is Vector3):
		_sync_auto_travel_ui()
		return
	var target: Vector3 = wp as Vector3
	if _is_within_waypoint_arrival(leader_unit.global_position, target):
		_complete_waypoint_arrival()
		return
	if is_airborne() and _mounted_animal.flight_stamina < Farming.FLIGHT_TRAVEL_STAMINA:
		GameState.push_log("Auto-travel cancelled: low flight stamina.", "warning")
		_sync_auto_travel_ui()
		return
	var danger: String = _auto_travel_danger_reason()
	if not danger.is_empty():
		GameState.push_log("Auto-travel cancelled: %s." % danger, "warning")
		_stop_auto_travel("")
		return
	_plan_auto_travel_route(target)
	_auto_travel_active = true
	_sync_auto_travel_ui()


func on_waypoint_changed(point: Variant) -> void:
	if not (point is Vector3):
		_stop_auto_travel("")
		return
	if _auto_travel_active and _has_live_leader():
		_plan_auto_travel_route(point as Vector3)


func _get_active_waypoint() -> Variant:
	var hud := GameState.hud_controller
	if is_instance_valid(hud) and hud.has_method("get_world_waypoint"):
		return hud.get_world_waypoint()
	return null


func _is_within_waypoint_arrival(pos: Vector3, waypoint: Vector3) -> bool:
	var dx: float = pos.x - waypoint.x
	var dz: float = pos.z - waypoint.z
	var reach := FLIGHT_ARRIVAL_RADIUS if is_airborne() else WAYPOINT_ARRIVAL_RADIUS
	return dx * dx + dz * dz <= reach * reach


func _complete_waypoint_arrival() -> void:
	var waypoint: Variant = _get_active_waypoint()
	if _auto_travel_active and is_airborne() and waypoint is Vector3:
		_mounted_animal.flight.circle = waypoint
	_auto_travel_active = false
	_auto_travel_path.clear()
	_auto_travel_idx = 0
	_auto_travel_route_follower.cancel()
	var hud := GameState.hud_controller
	if is_instance_valid(hud) and hud.has_method("clear_world_waypoint"):
		hud.clear_world_waypoint()
	_sync_auto_travel_ui()
	GameState.push_log("Arrived at waypoint.", "info")


func _stop_auto_travel(reason: String) -> void:
	var was_active: bool = _auto_travel_active
	_auto_travel_active = false
	_auto_travel_path.clear()
	_auto_travel_idx = 0
	_auto_travel_route_follower.cancel()
	if was_active and not reason.is_empty():
		GameState.push_log("Auto-travel stopped: %s." % reason, "warning")
	_sync_auto_travel_ui()


func _sync_auto_travel_ui() -> void:
	var hud := GameState.hud_controller
	if is_instance_valid(hud) and hud.has_method("sync_auto_travel_state"):
		hud.sync_auto_travel_state(_auto_travel_active)


func _plan_auto_travel_route(target: Vector3) -> void:
	var plan: Dictionary = MapRoutePlanner.plan_route(GameState, leader_unit.global_position, target)
	var planned: Variant = plan.get("world_path")
	if planned is PackedVector3Array and (planned as PackedVector3Array).size() >= 2:
		_auto_travel_path = (planned as PackedVector3Array).duplicate()
		_auto_travel_idx = 1
	else:
		_auto_travel_path = PackedVector3Array([leader_unit.global_position, target])
		_auto_travel_idx = 1
	_auto_travel_replan_cd = 1.2
	_auto_travel_nav_rev = GameState.valley_nav.revision if GameState.valley_nav != null else -1
	_auto_travel_route_follower.cancel()


func _auto_travel_danger_reason() -> String:
	if GameState.get("map_alerts") != null and GameState.map_alerts.has_method("has_active_alert"):
		if GameState.map_alerts.has_active_alert(GameState.is_arena_bout_active()):
			return "map alert active"
	if not _has_live_leader() or GameState.spatial_index == null:
		return ""
	var lpos: Vector3 = leader_unit.global_position
	for u in GameState.spatial_index.query_units_in_radius(lpos, AUTO_TRAVEL_HOSTILE_RADIUS):
		if not is_instance_valid(u) or u == leader_unit:
			continue
		if u.get("is_dead") == true or u.get("is_wounded") == true:
			continue
		if u.has_method("is_out_of_commission") and u.is_out_of_commission():
			continue
		if u.get("is_arena_combatant") == true or u.get("is_arena_opponent") == true or u.get("is_child") == true:
			continue
		var u_fid: int = int(u.get("faction_id"))
		if u_fid == 0 or not GameState.is_hostile(0, u_fid):
			continue
		if lpos.distance_to((u as Node3D).global_position) <= AUTO_TRAVEL_HOSTILE_RADIUS:
			return "hostile nearby"
	for w in GameState.spatial_index.query_wildlife_in_radius(lpos, AUTO_TRAVEL_HOSTILE_RADIUS):
		if not is_instance_valid(w) or w.get("is_dead") == true:
			continue
		if w.get("is_aggro") != true or w.get("is_arena_opponent") == true:
			continue
		if int(w.get("owner_faction")) == 0:
			continue
		if w.has_method("is_protected_from") and w.is_protected_from(0):
			continue
		if lpos.distance_to((w as Node3D).global_position) <= AUTO_TRAVEL_HOSTILE_RADIUS:
			return "aggressive wildlife nearby"
	return ""


func _step_auto_travel_dir(delta: float) -> Vector3:
	var wp_v: Variant = _get_active_waypoint()
	if not (wp_v is Vector3):
		_stop_auto_travel("")
		return Vector3.ZERO
	var target: Vector3 = wp_v as Vector3
	if _is_within_waypoint_arrival(leader_unit.global_position, target):
		_complete_waypoint_arrival()
		return Vector3.ZERO
	var nav: RefCounted = leader_unit.agent_navigation()
	_auto_travel_replan_cd -= delta
	var nav_rev: int = GameState.valley_nav.revision if GameState.valley_nav != null else -1
	if _auto_travel_path.is_empty() or _auto_travel_nav_rev != nav_rev or (_auto_travel_replan_cd <= 0.0 and (nav == null or nav.idle())):
		_plan_auto_travel_route(target)
	while _auto_travel_idx < _auto_travel_path.size() - 1:
		var node_pt: Vector3 = _auto_travel_path[_auto_travel_idx]
		var d2: float = Vector2(node_pt.x - leader_unit.global_position.x, node_pt.z - leader_unit.global_position.z).length_squared()
		if d2 <= AUTO_TRAVEL_WAYPOINT_REACH * AUTO_TRAVEL_WAYPOINT_REACH:
			_auto_travel_idx += 1
		else:
			break
	var step_target: Vector3 = _auto_travel_path[_auto_travel_idx] if _auto_travel_idx < _auto_travel_path.size() else target
	if nav != null and nav.is_ready() and not nav.can_traverse(leader_unit.global_position, step_target):
		_auto_travel_route_follower.advance(delta)
		var steered: Vector3 = _auto_travel_route_follower.waypoint(nav, leader_unit.global_position, step_target)
		if Vector2(steered.x - leader_unit.global_position.x, steered.z - leader_unit.global_position.z).length_squared() > 0.04:
			step_target = steered
	var flat_dir := Vector3(step_target.x - leader_unit.global_position.x, 0.0, step_target.z - leader_unit.global_position.z)
	if flat_dir.length_squared() < 0.0001:
		return Vector3.ZERO
	return flat_dir.normalized()


func _physics_process(delta: float) -> void:
	if GameState.spectating_battle():
		return
	if sync_mouse_capture() and is_instance_valid(GameState.hud_controller):
		GameState.hud_controller.sync_pov_state()
	if not GameState.game_active or camera_pivot == null or camera == null:
		return

	if delta == 0.0 or (not GameState.tutorial_completed and not GameState.tutorial_skipped and Engine.get_physics_frames() % 6 == 0):
		_sync_tutorial_beacon(delta * 6.0 if delta > 0.0 else 0.0)
	elif is_instance_valid(_tutorial_beacon) and _tutorial_beacon.visible and (GameState.tutorial_completed or GameState.tutorial_skipped):
		_sync_tutorial_beacon(0.0)
	if self == GameState.player_controller and _has_live_leader():
		GameState.ammo.sync_rack(leader_unit, is_first_person)
	var sim_running := not GameState.is_paused and not GameState.campaign_finished
	if not sim_running or is_airborne() or is_mounted():
		_footstep_sfx_timer = 0.0
	if sim_running:
		_dash_cd = maxf(0.0, _dash_cd - delta)
		_attack_cd = maxf(0.0, _attack_cd - delta)
		_javelin_cd = maxf(0.0, _javelin_cd - delta)
		_blessing_cd = maxf(0.0, _blessing_cd - delta)
		_harvest_cd = maxf(0.0, _harvest_cd - delta)
		_harvest_warn_cd = maxf(0.0, _harvest_warn_cd - delta)

	if gallery_pending and sim_running and not is_instance_valid(GameState.arena_intro):
		gallery_pending = false
		var candidate := preload("res://scripts/entities/arena_gallery.gd").new()
		if GameState.is_arena_bout_active() and candidate.begin(self, GameState.arena_bout.get("arena")):
			gallery = candidate
	if gallery != null:
		if gallery.valid(self):
			if sim_running:
				gallery.update(self, delta)
			return
		set_arena_spectate(false)
	if is_spectating_arena and not GameState.is_arena_bout_active():
		set_arena_spectate(false)

	var pointer_modal := _wants_mouse_look() and not is_build_mode and (_look_needs_resume or _camera_pointer_overlay_open())
	var has_world_input := sim_running and _window_focused and not _world_input_blocked() and not pointer_modal
	var can_auto_travel := sim_running and not _non_map_ui_blocked()
	var has_leader := _has_live_leader()
	if GameState.arena_bout.has("verdict"):
		has_world_input = has_world_input and GameState.arena_bout.verdict and not is_spectating_arena
		can_auto_travel = false
	if target_lock.locked:
		target_lock.advance(self, delta, has_world_input and has_leader)
	if has_leader and physical_melee_enabled and sim_running:
		_physical_chief.advance(self, delta, has_world_input)
		if leader_unit.knocked_down:
			has_world_input = false
			can_auto_travel = false
	if has_world_input and has_leader and not is_build_mode and _pad_look.length() > 0.18:
		var offset := _pad_look.limit_length() * (900.0 * delta)
		if held_shot.active():
			held_shot.drag(offset)
		elif _chieftain_combat.guarding:
			_chieftain_combat.solid.drag(offset)
		else:
			if not target_lock.engaged():
				CameraRig.look(self, offset)
	if not has_world_input or not has_leader:
		_pad_triggers[0] = false
		_pad_triggers[1] = false
		_pad_move = Vector2.ZERO
		_pad_look = Vector2.ZERO
		_thrust_key_held = false
		_physical_chief.cancel()
		_cancel_hunting_bow()
		_cancel_javelin_throw()
		_chieftain_combat.cancel()
	if _rmb_dragging and (not has_world_input or not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		cancel_camera_drag()
	if sim_running and has_leader:
		var active_wp: Variant = _get_active_waypoint()
		if active_wp is Vector3 and _is_within_waypoint_arrival(leader_unit.global_position, active_wp as Vector3):
			if _auto_travel_active or not _is_world_map_open():
				_complete_waypoint_arrival()
	if has_leader:
		_chieftain_combat.recovery_scale = DailyCycle.stamina_recovery(GameState)
		var gait := Vector3.ZERO
		if is_airborne():
			if sim_running:
				_fly_leader(delta, has_world_input, can_auto_travel)
				gait = leader_unit.velocity
				_chieftain_combat.recover(delta)
		elif has_world_input:
			gait = _move_leader(delta, true)
			_update_chieftain_combat(delta)
		elif can_auto_travel and _auto_travel_active:
			gait = _move_leader(delta, false)
			_chieftain_combat.recover(delta)
		elif sim_running:
			_chieftain_combat.recover(delta)
			if _foot_jumps > 0 or _dash_timer > 0.0:
				gait = _move_leader(delta, false)
			if is_mounted():
				leader_unit._mount_steering.stop()
				leader_unit.velocity = Vector3.ZERO
				MountedCombat.advance_gallop(leader_unit, _mounted_animal, false, delta)
		if sim_running and is_mounted():
			_mounted_animal.sync_ridden_transform(leader_unit, gait, delta)
			if not is_airborne():
				_update_ground_mount_audio(Vector2(gait.x, gait.z).length(), delta)
				if gait.length_squared() > 0.0:
					MountedCombat.advance_impacts(leader_unit, _mounted_animal)
		_sync_flight_change()
		var release_javelin := _advance_javelin_throw(delta)
		_update_camera(delta if sim_running else 0.0)
		if sim_running and delta > 0.0:
			held_shot.advance(self, delta)
		if release_javelin:
			_release_throw(true)
		_update_hunting_bow(delta)
		CameraRig.update_leader_light(self)
		if has_world_input and is_build_mode and _blueprint_ghost != null:
			_update_blueprint_ghost()
	if not is_instance_valid(GameState.world_node):
		return
	var can_interact := has_leader and has_world_input and not is_build_mode and not is_mounted() and not is_spectating_arena
	if GameState.valley_layout.obsidian_cache_position != null and not GameState.obsidian_cache_claimed:
		GameState.world_node.set_obsidian_cache_prompt(can_interact and GameState.can_claim_obsidian_cache(leader_unit))
	if _piece_hold >= 0.0:
		if not can_interact or not sim_running or not _window_focused:
			_piece_hold = -1.0
		else:
			_piece_hold += delta
			if _piece_hold >= 0.32:
				_piece_hold = -1.0
				PlayerInteraction.collect_pieces(self, true)
	if can_interact != _interaction_prompts_available or Engine.get_physics_frames() % 6 == 0:
		_interaction_prompts_available = can_interact
		var prompt_leader: Node3D = leader_unit if can_interact else null
		GameState.world_node.update_signature_prompts(prompt_leader)
		GameState.world_node.update_shrine_prompt(prompt_leader)
		_update_weapon_bench_prompt(prompt_leader)


func _update_weapon_bench_prompt(leader: Node3D) -> void:
	PlayerInteraction.update_weapon_bench_prompt(self, leader)


## The held movement keys as a direction relative to the camera.
func _sprint_held() -> bool:
	return Input.is_key_pressed(Preferences.get_keybind("sprint_gallop"))


func _held_direction() -> Vector3:
	var input_vec := _pad_move if _pad_move.length() > 0.2 else Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input_vec.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input_vec.x += 1.0
	if input_vec.length() <= 0.01:
		return Vector3.ZERO
	var yaw_rad := deg_to_rad(cam_yaw)
	var forward := Vector3(-sin(yaw_rad), 0.0, -cos(yaw_rad))
	var right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	return (forward * -input_vec.y + right * input_vec.x).normalized()


func _turn_view_toward(direction: Vector3, delta: float) -> void:
	if is_first_person and not _rmb_dragging and not _mouse_look_active:
		var desired_yaw: float = atan2(-direction.x, -direction.z)
		cam_yaw = rad_to_deg(lerp_angle(deg_to_rad(cam_yaw), desired_yaw, minf(1.0, 6.0 * delta)))


func is_airborne() -> bool:
	return is_mounted() and _has_live_leader() and leader_unit.airborne


## One flight tick. It runs while drawers and the World Map hold the input.
func _fly_leader(delta: float, has_input: bool, can_auto_travel: bool) -> void:
	var wanted := _held_direction() if has_input else Vector3.ZERO
	var lift := 0.0
	if has_input:
		lift = float(Input.is_key_pressed(KEY_SPACE)) - float(Input.is_key_pressed(KEY_SHIFT))
	if wanted != Vector3.ZERO:
		if _auto_travel_active:
			_stop_auto_travel("movement input")
	elif _auto_travel_active and can_auto_travel:
		wanted = _flight_travel_direction()
		if wanted != Vector3.ZERO:
			_turn_view_toward(wanted, delta)
	_mounted_animal.flight.step(_mounted_animal, leader_unit, wanted, lift, delta)


func _flight_travel_direction() -> Vector3:
	var waypoint: Variant = _get_active_waypoint()
	if not waypoint is Vector3:
		_stop_auto_travel("")
		return Vector3.ZERO
	var reason := _auto_travel_danger_reason()
	if _mounted_animal.flight.forced():
		reason = "forced landing"
	elif _mounted_animal.flight_stamina < Farming.FLIGHT_TRAVEL_STAMINA:
		reason = "low flight stamina"
	if not reason.is_empty():
		_stop_auto_travel(reason)
		return Vector3.ZERO
	var target: Vector3 = waypoint
	return Vector3(target.x - leader_unit.global_position.x, 0.0, target.z - leader_unit.global_position.z).normalized()


## True when the key was spent on a flyer, even if it cannot leave the ground here.
func _try_take_off() -> bool:
	if not is_mounted() or not Flight.is_flyer(_mounted_animal):
		return false
	if is_airborne() or is_spectating_arena or leader_unit.is_staggered() or leader_unit.is_out_of_commission():
		return true
	var reason := Flight.takeoff_refusal(_mounted_animal)
	if not reason.is_empty():
		GameState.push_log("%s." % reason, "warning")
		return true
	if is_build_mode:
		exit_build_mode()
	_chieftain_combat.cancel()
	_mounted_animal.flight.take_off(_mounted_animal, leader_unit)
	_sync_flight_change()
	return true


func _try_land() -> void:
	var reason: String = _mounted_animal.flight.request_landing(_mounted_animal, leader_unit)
	if not reason.is_empty():
		GameState.push_log("%s." % reason, "warning")
	elif _auto_travel_active:
		_stop_auto_travel("landing")


## Refresh prompts and the reticle when the flyer leaves or meets the ground.
func _sync_flight_change() -> void:
	if is_airborne() == _was_airborne:
		return
	_was_airborne = is_airborne()
	_reset_mount_audio()
	_chieftain_combat.cancel()
	if _fp_viewmodel != null:
		_fp_viewmodel.reset_pose()
	mount_changed.emit()
	if is_instance_valid(GameState.hud_controller):
		GameState.hud_controller.sync_pov_state()


## The flyer's stamina, height and prompts for the HUD. Empty without a flyer.
func get_flight_status() -> Dictionary:
	if not is_mounted() or not _has_live_leader() or not Flight.is_flyer(_mounted_animal):
		return {}
	var flight: Flight = _mounted_animal.flight
	var refusal := ""
	if not is_airborne():
		refusal = Flight.takeoff_refusal(_mounted_animal)
	elif flight.phase == Flight.Phase.CRUISE:
		refusal = Flight.landing_refusal(_mounted_animal, leader_unit.global_position, leader_unit)
	return {
		"airborne": is_airborne(),
		"stamina": float(_mounted_animal.flight_stamina),
		"height": Flight.height(leader_unit.global_position),
		"landing": flight.phase == Flight.Phase.LANDING,
		"cause": flight.cause,
		"refusal": refusal,
	}


## World-space air flow relative to the rider. Length is the relative strength.
func flight_airflow() -> Vector3:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished or not is_airborne():
		return Vector3.ZERO
	var flight: Flight = _mounted_animal.flight
	var airspeed := inverse_lerp(Farming.FLIGHT_GLIDE_SPEED, Farming.FLIGHT_SPEED, flight.speed)
	var altitude := inverse_lerp(Farming.FLIGHT_MIN_HEIGHT, Farming.FLIGHT_MAX_HEIGHT, Flight.height(leader_unit.global_position))
	var climb := clampf(flight.climb / Farming.FLIGHT_DESCENT, -1.0, 1.0)
	var strength := clampf(0.22 + airspeed * 0.47 + clampf(altitude, 0.0, 1.0) * 0.14
		+ (-climb * 0.20 if climb < 0.0 else climb * 0.08), 0.14, 1.0)
	var course := flight.forward() * flight.speed + Vector3.UP * flight.climb
	return -course.normalized() * strength if not course.is_zero_approx() else -flight.forward() * strength


## Current normal grounded target speed (walk, sprint, crouch or guard), used to cap mobility handoff without speed stacking.
func ground_target_speed(allow_player_input: bool, move_dir: Vector3) -> float:
	if not _has_live_leader():
		return 0.0
	var cave := _cave_expedition()
	var in_cave: bool = is_instance_valid(cave) and cave.is_active()
	var spd: float = leader_unit.move_speed * leader_unit.hit_movement_multiplier()
	if in_cave:
		spd *= float(cave.movement_multiplier(leader_unit.global_position))
	elif is_instance_valid(GameState.world_node) and GameState.world_node.has_method("landmark_movement_multiplier"):
		spd *= GameState.world_node.landmark_movement_multiplier(leader_unit)
	var wants_sprint: bool = (allow_player_input and _sprint_held() and not is_mounted()
		and not leader_unit.is_staggered() and move_dir != Vector3.ZERO
		and not _chieftain_combat.guarding and not _chieftain_combat.windup and not _chieftain_combat.active()
		and _chieftain_combat.stamina >= ChieftainCombat.SPRINT_MIN)
	if wants_sprint:
		spd *= GameData.LEADER_SPRINT_MULT
	elif leader_unit.is_crouching:
		spd *= 0.58
	elif _chieftain_combat.guarding or _chieftain_combat.windup:
		spd *= 0.70
	return spd


func _move_leader(delta: float, allow_player_input: bool = true) -> Vector3:
	var cave := _cave_expedition()
	var in_cave: bool = is_instance_valid(cave) and cave.is_active()
	var move_dir := _held_direction() if allow_player_input else Vector3.ZERO
	var auto_moving := false
	if move_dir != Vector3.ZERO:
		if _auto_travel_active:
			_stop_auto_travel("movement input")
		if is_spectating_arena:
			set_arena_spectate(false)
	elif _auto_travel_active:
		if is_build_mode or is_spectating_arena or leader_unit.is_arena_combatant or leader_unit.is_out_of_commission():
			_stop_auto_travel("interrupted")
		else:
			var danger: String = _auto_travel_danger_reason()
			if not danger.is_empty():
				_stop_auto_travel(danger)
			else:
				move_dir = _steer_around_solids(_step_auto_travel_dir(delta), in_cave)
				auto_moving = move_dir.length_squared() > 0.01
				if auto_moving:
					_turn_view_toward(move_dir, delta)

	var spd: float = leader_unit.move_speed * leader_unit.hit_movement_multiplier()
	if in_cave:
		spd *= float(cave.movement_multiplier(leader_unit.global_position))
	elif is_instance_valid(GameState.world_node) and GameState.world_node.has_method("landmark_movement_multiplier"):
		spd *= GameState.world_node.landmark_movement_multiplier(leader_unit)
	var pace_key := allow_player_input and _sprint_held()
	var wants_gallop := false
	var sprinting: bool = (not auto_moving and not is_mounted() and not leader_unit.is_staggered() and _dash_timer <= 0.0
		and move_dir != Vector3.ZERO and pace_key and not _chieftain_combat.guarding
		and not _chieftain_combat.windup and not _chieftain_combat.active()
		and _chieftain_combat.stamina >= ChieftainCombat.SPRINT_MIN)
	if is_mounted():
		leader_unit.is_crouching = false
		spd *= float(_mounted_animal.mount_profile["speed_mult"])
		wants_gallop = pace_key and not auto_moving and move_dir != Vector3.ZERO and not leader_unit.is_staggered()
		if wants_gallop and MountedCombat.can_gallop(leader_unit, _mounted_animal):
			spd *= Farming.GALLOP_MULT
	elif sprinting:
		leader_unit.is_crouching = false
		var footwear: Dictionary = GameData.FEET_DEFS[leader_unit.equipped_feet_id]
		_chieftain_combat.spend(delta * ChieftainCombat.SPRINT_DRAIN * float(footwear.get("sprint_cost_mult", 1.0)))
		spd *= GameData.LEADER_SPRINT_MULT
	elif leader_unit.is_crouching:
		spd *= 0.58
	elif _chieftain_combat.guarding or _chieftain_combat.windup:
		spd *= 0.70

	if leader_unit.is_staggered():
		leader_unit.velocity.x = 0.0
		leader_unit.velocity.z = 0.0
	elif _dash_timer > 0.0:
		if _dash_timer > Mobility.ROLL_RECOVERY:
			leader_unit.velocity.x = _dash_dir.x * spd * Mobility.ROLL_SPEED_MULT
			leader_unit.velocity.z = _dash_dir.z * spd * Mobility.ROLL_SPEED_MULT
		else:
			# Keep dodge recovery lock intact while preserving sensible exit momentum when movement is held,
			# and braking cleanly to a stop when movement is released.
			var cur_horiz := Vector3(leader_unit.velocity.x, 0.0, leader_unit.velocity.z)
			if move_dir.length() > 0.05:
				var roll_sprint: bool = (not auto_moving and not is_mounted() and pace_key
					and not _chieftain_combat.guarding and not _chieftain_combat.windup and not _chieftain_combat.active()
					and _chieftain_combat.stamina >= ChieftainCombat.SPRINT_MIN)
				var exit_spd := spd * GameData.LEADER_SPRINT_MULT if roll_sprint else spd
				if roll_sprint:
					var fw_roll: Dictionary = GameData.FEET_DEFS[leader_unit.equipped_feet_id]
					_chieftain_combat.spend(delta * ChieftainCombat.SPRINT_DRAIN * float(fw_roll.get("sprint_cost_mult", 1.0)))
				var t_rec := clampf(1.0 - _dash_timer / Mobility.ROLL_RECOVERY, 0.0, 1.0)
				# Taper excess roll burst smoothly into walk/sprint pace without stacking above target exit speed.
				var max_rec_spd := lerpf(minf(cur_horiz.length(), exit_spd * 1.18), exit_spd, smoothstep(0.0, 0.65, t_rec))
				var desired_horiz := move_dir * maxf(exit_spd, max_rec_spd)
				var next_horiz := cur_horiz.move_toward(desired_horiz, exit_spd * 12.0 * delta).limit_length(maxf(exit_spd, max_rec_spd))
				leader_unit.velocity.x = next_horiz.x
				leader_unit.velocity.z = next_horiz.z
			else:
				var decel := cur_horiz.move_toward(Vector3.ZERO, spd * 15.0 * delta)
				leader_unit.velocity.x = decel.x
				leader_unit.velocity.z = decel.z
		_dash_timer = maxf(0.0, _dash_timer - delta)
	elif is_mounted():
		leader_unit._mount_steering.drive(leader_unit, move_dir * spd, _mounted_animal.animal_type, delta)
		if not is_first_person:
			leader_unit.rotation.y = leader_unit._mount_steering.heading
	elif move_dir.length() > 0.05:
		leader_unit.velocity.x = move_dir.x * spd
		leader_unit.velocity.z = move_dir.z * spd
		if not is_first_person and not _mouse_look_active and not _chieftain_combat.windup and not _chieftain_combat.active() and not _chieftain_combat.guarding:
			var look_target := leader_unit.global_position + move_dir
			leader_unit.look_at(look_target, Vector3.UP)
	else:
		leader_unit.velocity.x = lerpf(leader_unit.velocity.x, 0.0, 14.0 * delta)
		leader_unit.velocity.z = lerpf(leader_unit.velocity.z, 0.0, 14.0 * delta)

	if is_first_person or (_mouse_look_active and not is_mounted() and not _chieftain_combat.windup
			and not _chieftain_combat.active() and not _chieftain_combat.guarding and not _bow_drawing):
		if is_first_person or _dash_timer <= 0.0:
			leader_unit.rotation.y = deg_to_rad(cam_yaw)

	if not leader_unit.is_on_floor() or _foot_jumps > 0:
		leader_unit.velocity.y -= Mobility.GRAVITY * delta
	else:
		leader_unit.velocity.y = 0.0

	if leader_unit.is_on_floor() and _foot_jumps == 0 and _dash_timer <= 0.0 and Vector2(leader_unit.velocity.x, leader_unit.velocity.z).length_squared() < 0.0004:
		leader_unit.velocity = Vector3.ZERO

	if physical_melee_enabled and is_instance_valid(leader_unit._physical_body):
		_physical_chief.follow_body(leader_unit, delta, move_dir)
	var before := leader_unit.global_position
	if in_cave:
		leader_unit.move_and_slide()
	else:
		# Trees, rocks and logs block the Chieftain on foot and mounted. Their bodies stream in around the leader.
		if (leader_unit.collision_mask & SolidProps.LAYER) == 0:
			leader_unit.collision_mask |= SolidProps.LAYER
		if GameState.world_node != null:
			GameState.world_node.focus_solid_props(leader_unit.global_position)
		leader_unit.move_on_ground(delta)
		leader_unit.global_position.x = clampf(leader_unit.global_position.x, -GameState.valley_layout.unit_half_extent, GameState.valley_layout.unit_half_extent)
		leader_unit.global_position.z = clampf(leader_unit.global_position.z, -GameState.valley_layout.unit_half_extent, GameState.valley_layout.unit_half_extent)

	if physical_melee_enabled and _foot_jumps == 0:
		_physical_chief.after_move(leader_unit)
	if leader_unit.is_on_floor():
		_foot_jumps = 0
	var gait := (leader_unit.global_position - before) / delta if delta > 0.0 else Vector3.ZERO
	if is_mounted():
		var moving := Vector2(gait.x, gait.z).length() >= MOUNT_IDLE_SPEED
		MountedCombat.advance_gallop(leader_unit, _mounted_animal, wants_gallop and moving, delta)

	# The physical body can settle or slide after input stops. Only count deliberate strides.
	var striding := move_dir.length() > 0.05 or _dash_timer > 0.0
	_update_footsteps(gait if striding else Vector3.ZERO, sprinting, delta)
	return gait


func _update_footsteps(gait: Vector3, sprinting: bool, delta: float) -> void:
	var moving := Vector2(gait.x, gait.z).length_squared() > 0.8 * 0.8
	if not moving or is_mounted() or is_airborne():
		_footstep_sfx_timer = 0.0
		return
	# A lost floor contact over uneven ground must not restart the step on landing.
	_footstep_sfx_timer = maxf(0.0, _footstep_sfx_timer - delta)
	# Walkable slopes can follow the sampled terrain without a slide collision.
	# Use the same ground test as jumping, including its active jump exclusion.
	if _footstep_sfx_timer > 0.0 or is_foot_airborne():
		return
	# Only the sound follows this cadence. Actual movement and stealth use the existing gait.
	var crouched: bool = leader_unit.is_crouching
	if _dash_timer > 0.0:
		_footstep_sfx_timer = 0.18
	elif sprinting:
		_footstep_sfx_timer = 0.28
	else:
		_footstep_sfx_timer = 0.55 if crouched else 0.42
	var cave := _cave_expedition()
	if cave != null and cave.is_active():
		cave.play_footstep(leader_unit.global_position, crouched)
		return
	var cue := TerrainFootsteps.cue_at(GameState, leader_unit)
	if not _play_footstep(cue):
		_play_footstep("footstep_grass")


func _play_footstep(cue: String) -> bool:
	if SoundManager._get_sfx_stream(cue) == null:
		return false
	# Per-surface trims live in variant_groups.json.
	_play_sfx_3d(cue, leader_unit.global_position, 0.06, -15.0 if leader_unit.is_crouching else -10.0)
	return true


func _reset_mount_audio() -> void:
	_mount_step_distance = 0.0
	_mount_idle_timer = 0.0


func _update_ground_mount_audio(speed: float, delta: float) -> void:
	var species: String = _mounted_animal.animal_type
	var flyer := Flight.is_flyer(_mounted_animal)
	var heavy := Farming.is_large_mount(species) and not flyer
	var at := _mounted_animal.global_position
	if speed < MOUNT_IDLE_SPEED:
		_mount_step_distance = 0.0
		if _mount_idle_timer <= 0.0:
			_mount_idle_timer = _mount_audio_rng.randf_range(4.5, 9.0)
		_mount_idle_timer -= delta
		if _mount_idle_timer <= 0.0:
			var cue := "mount_idle_flyer" if flyer else ("mount_idle_large" if heavy else "mount_idle_small")
			_play_sfx_3d(cue, at, 0.08, -8.0)
		return

	_mount_idle_timer = 0.0
	var galloping: bool = leader_unit._mount_steering.galloping
	var stride := 2.85 if heavy else 2.05
	if galloping:
		stride *= 1.12
	_mount_step_distance += speed * delta
	if _mount_step_distance >= stride:
		_mount_step_distance = fmod(_mount_step_distance, stride)
		var cue := "mount_stomp_heavy" if heavy else "mount_hoof_light"
		if galloping:
			cue = "mount_gallop_heavy" if heavy else "mount_gallop_light"
		_play_sfx_3d(cue, at, 0.12, -7.0 if galloping else -10.0)


func _update_camera(delta: float) -> void:
	CameraRig._update_camera(self, delta)


func _get_third_person_pivot() -> Vector3:
	return CameraRig._get_third_person_pivot(self)


func _get_ground_mouse_pos(screen_pos: Vector2 = Vector2.INF) -> Vector3:
	return CameraRig._get_ground_mouse_pos(self, screen_pos)


## Auto-travel follows navigation routes, which do not know about trees and boulders. A knee-high ray on the
## solid prop layer turns a head-on approach along the obstacle's face so the Chieftain walks around it.
func _steer_around_solids(direction: Vector3, in_cave: bool) -> Vector3:
	if in_cave or direction == Vector3.ZERO or not _has_live_leader():
		return direction
	var from := leader_unit.global_position + Vector3.UP * 0.5
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * SOLID_STEER_REACH, SolidProps.LAYER)
	var hit := leader_unit.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return direction
	var normal: Vector3 = hit["normal"]
	normal.y = 0.0
	if normal.length_squared() < 0.0001:
		return direction
	normal = normal.normalized()
	var along := direction - normal * direction.dot(normal)
	if along.length_squared() < 0.04:
		along = Vector3.UP.cross(normal)
	return (along.normalized() + normal * 0.25).normalized()


## The interior the chieftain is in (Waking Hollow or Hollow Jaw), else Hollow Jaw's inactive manager.
func _cave_expedition() -> Node:
	return GameState.active_interior(leader_unit)


func _update_blueprint_ghost() -> void:
	BuildMode._update_blueprint_ghost(self)


## Places the blueprint at the clicked screen point, or where the ghost stands when none is given.
func _try_place_blueprint(screen_pos: Vector2 = Vector2.INF) -> void:
	GameState.actor_place(self, screen_pos)


func resolve_placement(screen_pos: Vector2) -> void:
	BuildMode._try_place_blueprint(self, screen_pos)


func blueprint_placement_message() -> String:
	return BuildMode.blueprint_placement_message(self)

func _try_dash() -> void:
	if _dash_cd > 0.0 or not _can_use_melee() or is_mounted() or is_foot_airborne():
		return
	if not _chieftain_combat.spend(ChieftainCombat.DASH_COST):
		return
	_stop_auto_travel("rolled")
	_cancel_hunting_bow()
	_chieftain_combat.cancel()
	_cancel_javelin_throw()
	if _fp_viewmodel != null:
		_fp_viewmodel.reset_pose()
	_dash_cd = Mobility.ROLL_COOLDOWN * PerkSystem.get_leader_dash_cd_mult(GameState.factions.get(0, {}))
	_dash_timer = Mobility.ROLL_DURATION
	_dash_dir = _held_direction()
	if _dash_dir.is_zero_approx():
		_dash_dir = Mobility.flat_forward(leader_unit.global_basis)
	leader_unit.is_crouching = false
	if not is_first_person:
		leader_unit.look_at(leader_unit.global_position + _dash_dir)


func is_dodge_evading() -> bool:
	return _dash_timer > Mobility.ROLL_DURATION - Mobility.EVADE_SECONDS


func is_foot_airborne() -> bool:
	return not is_mounted() and (_foot_jumps > 0 or not Mobility.grounded(leader_unit, _cave_expedition(), GameState.get_overhaul_navigation()))


func _try_jump() -> void:
	if not _can_use_melee() or is_mounted() or _dash_timer > 0.0 or _foot_jumps >= 2:
		return
	_foot_jumps = 2 if is_foot_airborne() else 1
	_stop_auto_travel("jumped")
	leader_unit.is_crouching = false
	leader_unit.velocity.y = Mobility.JUMP_SPEED if _foot_jumps == 1 else Mobility.AIR_JUMP_SPEED


func clear_foot_mobility() -> void:
	_foot_jumps = 0
	_dash_timer = 0.0


func recover_festival_stamina(amount: float) -> void:
	_chieftain_combat.stamina = minf(ChieftainCombat.MAX_STAMINA, _chieftain_combat.stamina + amount)


func get_stamina() -> float:
	return _chieftain_combat.stamina


func _can_use_melee() -> bool:
	return (not GameState.arena_bout.has("verdict") and GameState.game_active and not GameState.is_paused and not GameState.campaign_finished
		and _window_focused and not _world_input_blocked() and not (_wants_mouse_look() and (_look_needs_resume or _camera_pointer_overlay_open()))
		and _has_live_leader() and not is_build_mode
		and not is_spectating_arena and not leader_unit.is_out_of_commission() and not leader_unit.is_staggered() and not is_airborne())


func _fighter_weapon() -> Dictionary:
	return GameData.resolve_weapon_def(leader_unit.get_equipped_weapon_id(), int(leader_unit.role), int(leader_unit.warrior_class), true, false)


func _combat_facing(screen_pos: Vector2 = Vector2.INF) -> Basis:
	if is_first_person:
		return camera.global_basis.orthonormalized()
	if physical_melee_enabled or third_person_combat_look:
		return Basis(Vector3.UP, deg_to_rad(cam_yaw))
	var direction := _get_ground_mouse_pos(screen_pos) - leader_unit.global_position
	direction.y = 0.0
	return Basis.looking_at(direction.normalized()) if direction.length_squared() >= 0.04 else leader_unit.global_basis.orthonormalized()


func has_solid_melee_weapon_out() -> bool:
	if not _has_live_leader() or is_mounted() or is_foot_airborne() or is_build_mode or is_spectating_arena:
		return false
	var wid: String = leader_unit.get_equipped_weapon_id()
	if wid.is_empty():
		wid = "UNARMED"
	return WeaponGeometry.is_melee(wid)


func _solid_melee_ready() -> bool:
	return (not held_shot.active() and physical_melee_enabled and _can_use_melee() and _mouse_look_active
		and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and has_solid_melee_weapon_out()
		and _dash_timer <= 0.0 and _javelin_time <= 0.0 and not _bow_drawing)


func _solid_arm_input(side: int, pressed: bool) -> void:
	if not pressed:
		if _chieftain_combat.solid != null:
			_chieftain_combat.solid.set_arm(side, false)
		return
	if not _solid_melee_ready() or _physical_chief.holding(side) or leader_unit.knocked_down:
		return
	cancel_camera_drag()
	_chieftain_combat.windup = false
	_chieftain_combat.held = null
	if _chieftain_combat.solid == null:
		_chieftain_combat.solid = SolidWeaponMelee.new()
		_chieftain_combat.solid.k1j = k1j_enabled
	var wid: String = leader_unit.get_equipped_weapon_id()
	if wid.is_empty():
		wid = "UNARMED"
	_chieftain_combat.weapon = _fighter_weapon().duplicate()
	_chieftain_combat.swing_basis = _combat_facing()
	if not _chieftain_combat.guarding:
		_chieftain_combat.guard_age = 0.0
	_chieftain_combat.solid.offhand_free = leader_unit.get_equipped_offhand_id() == "NONE"
	_chieftain_combat.solid.set_arm(side, true, wid)
	_chieftain_combat.solid.set_thrust(_thrust_key_held)


func _begin_directional_attack(screen_pos: Vector2) -> void:
	if not _can_use_melee():
		if _layout_a and is_first_person:
			_try_inspect_aimed_unit()
		return
	var weapon := _fighter_weapon()
	if weapon.get("id") == "HUNTING_BOW":
		_begin_hunting_bow(_layout_a and is_first_person, screen_pos)
		return
	if _layout_a and is_first_person and not is_foot_airborne() and _get_cleave_targets().is_empty() and not _aims_at_player_node() \
			and _try_inspect_aimed_unit():
		return
	if _attack_cd > 0.0 or _dash_timer > 0.0 or _javelin_time > 0.0 or _chieftain_combat.guarding or _chieftain_combat.windup or _chieftain_combat.active():
		return
	var facing := _combat_facing(screen_pos)
	cancel_camera_drag()
	if k0_enabled and _mouse_look_active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED \
			and not is_mounted() and not is_foot_airborne() and weapon.id in ["UNARMED", "STONE_SPEAR"]:
		var combat := _chieftain_combat
		combat.held = HeldMelee.new()
		combat.swing_basis = facing
		combat.weapon = weapon.duplicate()
		combat.reach = 1.75 if weapon.id == "UNARMED" else 2.55
		combat.impact_age = INF
		combat.impact_kind = ""
		return
	# Only a saddle attack or an airborne plunge follows an authored clip.
	if not is_mounted() and not is_foot_airborne():
		if has_solid_melee_weapon_out() and not _mouse_look_active:
			_toggle_mouse_look()
			_solid_arm_input(0, true)
		return
	_chieftain_combat.begin_windup(facing)
	if not is_first_person and not is_mounted():
		leader_unit.global_basis = facing


func _begin_hunting_bow(inspect_if_clear: bool, screen_pos: Vector2) -> bool:
	if _bow_drawing or _attack_cd > 0.0 or _dash_timer > 0.0 or _javelin_time > 0.0 or _chieftain_combat.guarding or not _can_use_melee():
		return false
	if inspect_if_clear and _get_first_person_aim_point(true) == Vector3.INF and _try_inspect_aimed_unit():
		return false
	cancel_camera_drag()
	_bow_release_label = "LMB"
	_bow_drawing = true
	_bow_release_queued = false
	_bow_draw_elapsed = 0.0
	_bow_screen = screen_pos
	_update_hunting_bow(0.0)
	return true


func _cancel_hunting_bow() -> void:
	if not _bow_drawing:
		return
	_bow_drawing = false
	_bow_release_queued = false
	_bow_draw_elapsed = 0.0
	if is_instance_valid(leader_unit):
		leader_unit.bow_draw_ratio = -1.0
		leader_unit.bow_recoil_time = -1.0


func _update_hunting_bow(delta: float) -> void:
	if not _bow_drawing:
		return
	if not _can_use_melee() or _chieftain_combat.guarding or leader_unit.get_equipped_weapon_id() != "HUNTING_BOW":
		_cancel_hunting_bow()
		return
	_bow_draw_elapsed = minf(BowPose.FULL_DRAW_SECONDS, _bow_draw_elapsed + delta)
	var aim: Vector3
	if is_first_person:
		aim = _get_first_person_aim_point()
	else:
		aim = _get_ground_mouse_pos(_bow_screen) + Vector3.UP * (0.8 if is_mounted() else FOOT_SHOT_HEIGHT)
		if not is_mounted():
			leader_unit._face_point(aim)
	var pull := _bow_draw_elapsed / BowPose.FULL_DRAW_SECONDS
	leader_unit.bow_aim_point = aim
	leader_unit.bow_draw_ratio = pull
	leader_unit.bow_recoil_time = -1.0
	if not _bow_release_queued or _bow_draw_elapsed < BowPose.MINIMUM_DRAW_SECONDS:
		return
	_bow_drawing = false
	_bow_release_queued = false
	_fire_hunting_bow(aim, pull)


func _fire_hunting_bow(aim: Vector3, pull: float) -> void:
	var cd_mult: float = float(_fighter_weapon().get("cooldown_mult", 1.0)) * leader_unit.wound_attack_cooldown_multiplier()
	_attack_cd = 0.48 * cd_mult * PerkSystem.get_leader_attack_cd_mult(GameState.factions.get(0, {}))
	GameState.tutorial_cleaved = true
	_notify_tutorial_progress()
	var origin: Vector3 = leader_unit.hunting_bow_origin(aim, pull)
	leader_unit.play_attack_animation("BOW_SHOT", 0.36)
	leader_unit.show_bow_release(aim, pull)
	if is_first_person and _fp_viewmodel != null:
		_fp_viewmodel.pose_hunting_bow(pull, 0.0)
	var tier: int = int(GameState.factions[0].get("tech_tier", 1))
	var damage: float = float(leader_unit.attack_damage) * 1.25
	if Data.patron_of(GameState.factions[0]) == GameData.PatronGod.SOL_KAR and GameState.is_daytime():
		damage *= 1.20
	if Projectile3D.spawn(leader_unit, 0, origin, aim, damage, 34.0, "ARROW", tier, false) != null:
		_play_sfx_3d("bow_release", origin, 0.08, 0.0)


func _release_directional_attack() -> void:
	if not _chieftain_combat.windup or (not is_mounted() and not is_foot_airborne()):
		_chieftain_combat.cancel()
		return
	var weapon := _fighter_weapon()
	if weapon.get("id") == "HUNTING_BOW":
		_chieftain_combat.cancel()
		return
	_chieftain_combat.release(weapon, _melee_base_damage())
	if is_mounted():
		_chieftain_combat.reach += MountedSteering.extra_reach(_mounted_animal)
		if not is_first_person:
			_chieftain_combat.swing_basis = MountedCombat.saddle_facing(leader_unit, _chieftain_combat.swing_basis, _chieftain_combat.reach)
	elif not is_first_person:
		_chieftain_combat.swing_basis = MountedCombat.ground_facing(leader_unit, _chieftain_combat.swing_basis, _chieftain_combat)
	if is_foot_airborne():
		_chieftain_combat.aerial = true
		_chieftain_combat.strike = ChieftainCombat.Strike.OVERHEAD
		_chieftain_combat.swing_basis = Basis.looking_at(Mobility.flat_forward(_chieftain_combat.swing_basis))
		_chieftain_combat.reach += Mobility.PLUNGE_EXTRA_REACH
	_commit_melee(weapon, _chieftain_combat.duration, true)


func _melee_base_damage() -> float:
	var damage: float = leader_unit.attack_damage * 1.25
	if Data.patron_of(GameState.factions[0]) == GameData.PatronGod.SOL_KAR and GameState.is_daytime():
		damage *= 1.20
	return damage


func _commit_melee(weapon: Dictionary, swing_time: float, play_clip: bool) -> void:
	var cooldown := float(weapon.get("cooldown_override", 0.48 * float(weapon.get("cooldown_mult", 1.0))))
	cooldown *= leader_unit.wound_attack_cooldown_multiplier()
	_attack_cd = maxf(swing_time, cooldown * PerkSystem.get_leader_attack_cd_mult(GameState.factions.get(0, {})))
	GameState.tutorial_cleaved = true
	_notify_tutorial_progress()
	if play_clip:
		leader_unit.play_attack_animation("AIR_ATTACK" if _chieftain_combat.aerial else str(weapon.get("attack_anim", "LEADER_CLEAVE")), swing_time)
	_play_sfx_3d("melee_swing", leader_unit.global_position, 0.08, 0.0)
	var forward := -_chieftain_combat.swing_basis.z
	var heavy: bool = weapon.get("id") != "UNARMED" and (weapon.get("attack_anim") == "HEAVY_SMASH" or _chieftain_combat.force >= 1.2)
	for target: Node3D in GameState.spatial_index.query_units_in_radius(leader_unit.global_position, _chieftain_combat.reach + 0.8):
		if (target != leader_unit and forward.dot(target.global_position - leader_unit.global_position) > 0.0
				and ArenaRules.allows_attack(leader_unit, target) and _can_target_human(target)):
			UnitCombatAI.prepare_melee_defense(target, leader_unit, swing_time * ChieftainCombat.CONTACT_END + 0.04, heavy)


func _update_chieftain_combat(delta: float) -> void:
	var combat := _chieftain_combat
	var rig: Node = leader_unit._skinned_trial
	combat.advance_feedback(delta)
	if not _can_use_melee():
		combat.cancel()
		combat.recover(delta)
		_set_rig_strike_phase(rig, -1.0)
		return
	combat.recover(delta)
	if combat.guarding:
		combat.guard_age += delta
	if combat.solid != null:
		if not physical_melee_enabled or is_mounted() or is_foot_airborne() or not has_solid_melee_weapon_out():
			combat.solid.release_all()
			if rig != null and rig.has_method("sync_solid_weapon_scale"):
				rig.sync_solid_weapon_scale(false)
		else:
			combat.solid.advance(self, combat, delta)
			if combat.solid.any_active():
				if not is_first_person and rig != null and rig.has_method("pose_solid_melee"):
					rig.pose_solid_melee(combat)
				return
	if rig != null and rig.has_method("sync_solid_weapon_scale"):
		rig.sync_solid_weapon_scale(physical_melee_enabled and has_solid_melee_weapon_out())
	if combat.held != null:
		if is_mounted() or is_foot_airborne() or not k0_enabled or leader_unit.get_equipped_weapon_id() != combat.weapon.id:
			combat.cancel()
			return
		combat.held.advance(self, combat, delta)
		if combat.held != null and not is_first_person and rig != null and rig.has_method("pose_held_melee"):
			rig.pose_held_melee(combat)
		return
	if combat.windup:
		combat.advance_windup(delta)
		_pose_rig_windup(rig, combat)
	if not combat.active():
		_set_rig_strike_phase(rig, -1.0)
		return
	var previous_phase := combat.elapsed / combat.duration
	combat.advance_swing(delta)
	var phase := minf(1.0, combat.elapsed / combat.duration)
	var origin := MountedCombat.chest_point(leader_unit)
	var next_blade := combat.sample_blade(origin, phase)
	if rig != null and combat.weapon.get("id") != "UNARMED":
		_set_rig_strike_phase(rig, phase)
		var axis := next_blade[1] - next_blade[0]
		var recoil := combat.impact_recoil()
		if recoil > 0.0 and axis.length_squared() > 0.0001:
			# Contact kicks the point up and back, harder off rock than flesh.
			axis = axis.rotated(axis.cross(Vector3.UP).normalized(), deg_to_rad(14.0 * recoil))
		rig.pose_chieftain_weapon(axis, ChieftainCombat.pose_weight(phase) * 0.80)
	if previous_phase <= ChieftainCombat.CONTACT_END and phase >= ChieftainCombat.CONTACT_START and not combat.contact_closed:
		var before := combat.sample_blade(origin, previous_phase) if combat.blade.is_empty() else combat.blade
		combat.blade = next_blade
		_sweep_chieftain_weapon(origin, before, combat.blade)
		if combat.active() and not combat.contact_closed:
			_check_blade_glance(before, combat.blade)
	else:
		combat.blade.clear()
	if combat.active() and combat.elapsed >= combat.duration:
		combat.finish_swing()
		_set_rig_strike_phase(rig, -1.0)


## Time the world rig's authored attack clip from the shared swing clock so both views meet contact together.
func _set_rig_strike_phase(rig: Node, phase: float) -> void:
	if rig != null and rig.get("timed_attack_phase") != null:
		rig.timed_attack_phase = phase


## Third-person windup: the weapon cocks back along the opening gesture while the attack is held.
func _pose_rig_windup(rig: Node, combat: RefCounted) -> void:
	if rig == null or leader_unit.get_equipped_weapon_id() in ["UNARMED", "HUNTING_BOW"]:
		return
	var cock: float = combat.windup_cock()
	if cock <= 0.0:
		return
	leader_unit._fp_anim_idle_time = 0.0
	var gesture: Vector2 = combat.windup_gesture()
	var facing: Basis = combat.swing_basis
	var forward: Vector3 = -facing.z
	var right: Vector3 = facing.x
	# The point rises and swings opposite to the coming strike, so the commit direction reads before release.
	var axis: Vector3 = (forward * 0.75 + Vector3.UP * (0.42 + gesture.y * 0.35) - right * gesture.x * 0.55).normalized()
	rig.pose_chieftain_weapon(axis, 0.55 * cock)


func _check_blade_glance(before: PackedVector3Array, blade: PackedVector3Array) -> void:
	PlayerCombatSweep.check_blade_glance(self, before, blade)


func _sweep_chieftain_weapon(origin: Vector3, before: PackedVector3Array, blade: PackedVector3Array) -> void:
	PlayerCombatSweep.sweep_chieftain_weapon(self, origin, before, blade)


func _credit_solo_harvest() -> void:
	PlayerCombatSweep.credit_solo_harvest(self)


func _aims_at_player_node() -> bool:
	return PlayerCombatSweep.aims_at_player_node(self)


func _blade_contact(target: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	return PlayerCombatSweep.blade_contact(self, target, from, to)


func try_deflect_melee(attacker: Node3D, enemy_blade: PackedVector3Array) -> bool:
	var blade := _chieftain_combat.blade
	if blade.size() != 2 or enemy_blade.size() != 2 or _chieftain_combat.weapon.get("id") == "UNARMED" or not _can_use_melee():
		return false
	var nearest := Geometry3D.get_closest_points_between_segments(blade[0], blade[1], enemy_blade[0], enemy_blade[1])
	if nearest[0].distance_squared_to(nearest[1]) > 0.14 * 0.14:
		return false
	_chieftain_combat.spend(minf(_chieftain_combat.stamina, ChieftainCombat.GUARD_COST))
	_chieftain_combat.register_impact("GUARDED")
	leader_unit._stagger_remaining = maxf(leader_unit._stagger_remaining, 0.18)
	leader_unit._interrupt_attack_for_stagger()
	attacker._stagger_remaining = maxf(attacker._stagger_remaining, 0.22)
	attacker._interrupt_attack_for_stagger()
	_play_sfx_3d("shield_block", nearest[0])
	CombatVFX.spawn_damage_popup(leader_unit, "DEFLECT", Color(0.92, 0.83, 0.57))
	return true


func defend_melee(attacker: Node3D, contact: Dictionary, wildlife_attack: bool = false) -> float:
	if not _chieftain_combat.guarding or not _can_use_melee():
		return 1.0
	if not wildlife_attack and not GameState.is_hostile(0, int(attacker.faction_id)) and not FeralRecruitment.is_hostile_feral(attacker):
		return 1.0
	var point: Vector3 = contact.get("point", MountedCombat.chest_point(leader_unit))
	var shield := TacticalCombat.shield_def(leader_unit)
	var surface := _chieftain_combat.intercept(attacker.global_position + Vector3.UP * 1.22, point, shield)
	var unarmed := surface == "ARM"
	var factor := _chieftain_combat.defend(surface, shield)
	if factor < 1.0:
		var cue := "melee_hit" if unarmed else "shield_block"
		if surface == "SHIELD":
			cue = preload("res://scripts/entities/impact_audio.gd").shield(3 if factor == 0.0 else 2)
		_play_sfx_3d(cue, leader_unit.global_position)
		CombatVFX.spawn_damage_popup(leader_unit, "PARRY" if factor == 0.0 else "GUARD", Color(0.92, 0.83, 0.57))
		if factor == 0.0 and attacker.has_method("_interrupt_attack_for_stagger"):
			attacker._stagger_remaining = maxf(attacker._stagger_remaining, 0.48)
			attacker._interrupt_attack_for_stagger()
	return factor


func _get_cleave_targets(reach_scale: float = 1.0) -> Array[Node3D]:
	return PlayerCombatSweep.get_cleave_targets(self, reach_scale)


func _can_target_human(unit: Node) -> bool:
	return PlayerCombatSweep.can_target_human(self, unit)


func _get_first_person_aim_point(require_hostile: bool = false, aim_range: float = 32.0) -> Vector3:
	return PlayerCombatSweep.get_first_person_aim_point(self, require_hostile, aim_range)


func _held_input(event: InputEvent) -> bool:
	if not is_instance_valid(leader_unit) or is_mounted() or is_build_mode:
		return false
	var key: bool = event is InputEventKey and not event.echo and event.keycode == Preferences.get_keybind("held_shot")
	var button: bool = event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_MIDDLE or (
		event.button_index == MOUSE_BUTTON_LEFT and leader_unit.projectile_type == "SLING_STONE"))
	if held_shot.active():
		if event is InputEventMouseMotion:
			held_shot.drag(event.screen_relative if not event.screen_relative.is_zero_approx() else event.relative)
			return true
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			held_shot.cancel(self)
			return true
		if event is InputEventMouseButton and not button:
			return true
	if not key and not button:
		return false
	if not can_throw_javelin() and leader_unit.projectile_type not in ["SLING_STONE", "ARROW"]:
		return false
	if not _can_use_melee() or (event.pressed and _is_pointer_over_ui()):
		return false
	var at: Vector2 = event.position if button else get_viewport().get_visible_rect().get_center()
	var starting_bow: bool = event.pressed and not _bow_drawing
	GameState.actor_attack(self, "held_shot_press" if event.pressed else "held_shot_release", at)
	if starting_bow and _bow_drawing:
		_bow_release_label = Preferences.keybind_text("held_shot") if key else "MMB"
	return true


func _begin_held_shot(at: Vector2) -> void:
	if not _can_use_melee() or is_foot_airborne() or is_mounted() or _dash_timer > 0.0 or _attack_cd > 0.0 or _bow_drawing or held_shot.active() or _chieftain_combat.guarding or _chieftain_combat.active():
		return
	if leader_unit.get_equipped_weapon_id() == "HUNTING_BOW":
		_begin_hunting_bow(false, at)
		return
	if not _has_ammo(can_throw_javelin()):
		return
	if _javelin_cd > 0.0 or _javelin_time > 0.0 or _physical_chief.holding(1) or (not can_throw_javelin() and leader_unit.projectile_type != "SLING_STONE"):
		return
	var target := _get_first_person_aim_point() if is_first_person else _get_ground_mouse_pos(at) + Vector3.UP * FOOT_SHOT_HEIGHT
	leader_unit._face_point(target)
	held_shot.begin(self, target)


func _release_held_shot() -> void:
	if _bow_drawing:
		_bow_release_queued = true
	elif held_shot.active():
		held_shot.release_requested = true


func _javelin_damage() -> float:
	var jav_dmg: float = float(leader_unit.ranged_attack_damage) * 1.25
	var patron: int = Data.patron_of(GameState.factions[0])
	if patron == GameData.PatronGod.VALK_TOR:
		jav_dmg *= 1.25
	elif patron == GameData.PatronGod.SOL_KAR and GameState.is_daytime():
		jav_dmg *= 1.20
	if not is_mounted() and leader_unit.projectile_type == "JAVELIN":
		jav_dmg *= float(_fighter_weapon().get("dmg_mult", 1.0))
	return jav_dmg


func _has_ammo(spear: bool) -> bool:
	if self != GameState.player_controller:
		return true
	if leader_unit.empty_bundle():
		return false
	return GameState.ammo.spears > 0 if spear else GameState.ammo.stones > 0


func _spawn_throw(origin: Vector3, target: Vector3, damage: float, speed: float, kind: String, tier := 1) -> bool:
	if GameState.is_gauntlet_review():
		return false
	var spear := kind == "JAVELIN"
	if not _has_ammo(spear):
		return false
	var shot := Projectile3D.spawn(leader_unit, 0, origin, target, damage, speed, kind, tier, false)
	if shot == null:
		return false
	if self == GameState.player_controller:
		GameState.ammo.spend(leader_unit, shot, spear)
	GameState.tutorial_thrown = true
	_notify_tutorial_progress()
	return true


func _loose_physical_throw(origin: Vector3, target: Vector3, speed: float, sling: bool) -> void:
	var kind := "SLING_STONE" if sling else "JAVELIN"
	var power := clampf(speed / (32.0 if sling else 29.0), 0.35, 1.35)
	var damage: float = (leader_unit.attack_damage * 1.25 if sling else _javelin_damage()) * power
	var tier := int(GameState.factions[0].get("tech_tier", 1))
	if not _spawn_throw(origin, target, damage, speed, kind, tier):
		return
	_javelin_cd = (0.82 if sling else 1.15) * PerkSystem.get_leader_attack_cd_mult(GameState.factions[0]) * leader_unit.wound_attack_cooldown_multiplier()
	leader_unit.play_attack_animation("SLING_THROW" if sling else "JAVELIN_THROW", 0.28)
	_play_sfx_3d("sling_whiz" if sling else "javelin_throw", origin, 0.08, 0.0)


func can_throw_javelin() -> bool:
	return _has_live_leader() and leader_unit.get_equipped_weapon_id() in GameData.JAVELIN_THROW_WEAPONS


func _try_throw_javelin() -> void:
	if GameState.is_gauntlet_review():
		return
	if held_shot.active() or _javelin_cd > 0.0 or _javelin_time > 0.0 or not _can_use_melee() or GameState.projectiles_container == null:
		return
	if _dash_timer > 0.0 or _chieftain_combat.guarding or _chieftain_combat.windup or _chieftain_combat.active():
		return
	_cancel_hunting_bow()
	var javelin := can_throw_javelin()
	if not _has_ammo(javelin):
		return
	_javelin_cd = (1.15 if javelin else 0.68) * PerkSystem.get_leader_attack_cd_mult(GameState.factions.get(0, {})) * leader_unit.wound_attack_cooldown_multiplier()
	if javelin:
		_javelin_weapon = leader_unit.get_equipped_weapon_id()
		_javelin_offhand = leader_unit.get_equipped_offhand_id()
		_javelin_time = ChieftainCombat.JAVELIN_CAST_SECONDS
		if not is_first_person and not is_mounted():
			leader_unit.global_basis = _combat_facing()
		leader_unit.pose_player_javelin(true, true)
		leader_unit.play_attack_animation(ChieftainCombat.JAVELIN_CAST, ChieftainCombat.JAVELIN_CAST_SECONDS)
		if is_first_person and _fp_viewmodel != null:
			_fp_viewmodel.trigger_action(ChieftainCombat.JAVELIN_CAST, ChieftainCombat.JAVELIN_CAST_SECONDS)
		return
	leader_unit.play_attack_animation("JAVELIN_THROW", 0.36)
	leader_unit._unarmed_punch_vis_timer = 0.36
	leader_unit._set_hand_mounts_visible(false)
	if is_first_person and _fp_viewmodel != null:
		_fp_viewmodel.trigger_action("PEBBLE", 0.36)
	_release_throw(false)


func is_javelin_held() -> bool:
	return _javelin_time > ChieftainCombat.JAVELIN_CAST_SECONDS * (1.0 - ChieftainCombat.JAVELIN_RELEASE_PHASE)


func _advance_javelin_throw(delta: float) -> bool:
	if _javelin_time <= 0.0:
		return false
	if not _can_use_melee() or GameState.projectiles_container == null or leader_unit.get_equipped_weapon_id() != _javelin_weapon \
			or leader_unit.get_equipped_offhand_id() != _javelin_offhand:
		_cancel_javelin_throw()
		return false
	var was_held := is_javelin_held()
	_javelin_time = maxf(0.0, _javelin_time - delta)
	if _javelin_time <= 0.0:
		leader_unit.pose_player_javelin(false, false)
		_javelin_weapon = ""
		_javelin_offhand = ""
	elif was_held and not is_javelin_held():
		leader_unit.pose_player_javelin(true, false)
	return was_held and not is_javelin_held()


func _cancel_javelin_throw() -> void:
	held_shot.cancel(self)
	if _javelin_time <= 0.0:
		return
	if is_javelin_held():
		_javelin_cd = 0.0
	_javelin_time = 0.0
	_javelin_weapon = ""
	_javelin_offhand = ""
	if is_instance_valid(leader_unit):
		leader_unit.pose_player_javelin(false, false)
		if leader_unit._active_attack_anim == ChieftainCombat.JAVELIN_CAST:
			leader_unit._animator.cancel_attack()
			leader_unit._swing_timer = 0.0
	if _fp_viewmodel != null:
		_fp_viewmodel.reset_pose()


func _release_throw(javelin: bool) -> void:
	var origin := leader_unit.global_position + Vector3(0.0, 1.5 + leader_unit._rider_lift, 0.0)
	var target_pos: Vector3
	if is_first_person and camera != null:
		origin = camera.global_position - camera.global_basis.z * FIRST_PERSON_JAVELIN_RELEASE
		target_pos = _get_first_person_aim_point(false, 32.0 if javelin else GameData.PEBBLE_RANGE)
	else:
		var aim := _get_ground_mouse_pos()
		var dir := aim - leader_unit.global_position
		dir.y = 0.0
		if dir.length() > 0.2 and not is_mounted():
			leader_unit.look_at(leader_unit.global_position + dir.normalized(), Vector3.UP)
		target_pos = aim + Vector3.UP * (FOOT_SHOT_HEIGHT if javelin and not is_mounted() else 0.8)

	if not javelin:
		target_pos = origin + (target_pos - origin).limit_length(GameData.PEBBLE_RANGE)
		if not _spawn_throw(origin, target_pos, GameData.PEBBLE_DAMAGE, 20.0, "PEBBLE"):
			return
		_play_sfx_3d("sling_whiz", leader_unit.global_position, 0.08, -5.0)
		return

	var tier := int(GameState.factions[0].get("tech_tier", 1))
	var jav_dmg := _javelin_damage()
	if not _spawn_throw(origin, target_pos, jav_dmg, 32.0, "JAVELIN", tier):
		return
	_play_sfx_3d("javelin_throw", leader_unit.global_position, 0.08, 0.0)


func _try_inspect_aimed_unit(include_rivals: bool = false) -> bool:
	return PlayerInteraction.try_inspect_aimed_unit(self, include_rivals)


func _try_inspect_clicked_unit(screen_pos: Vector2, avoid_combat_targets: bool = true) -> bool:
	return PlayerInteraction.try_inspect_clicked_unit(self, screen_pos, avoid_combat_targets)


func _try_interact_or_harvest() -> void:
	GameState.actor_interact(self)


func resolve_interaction() -> void:
	PlayerInteraction.try_interact_or_harvest(self)


func is_mounted() -> bool:
	return is_instance_valid(_mounted_animal) and not _mounted_animal.is_dead


## Share of the mount's gallop pool, or -1 on foot and on a flyer.
func get_mount_stamina() -> float:
	return _mounted_animal.mount_stamina if is_mounted() and not Flight.is_flyer(_mounted_animal) else -1.0


func is_mount_galloping() -> bool:
	return is_mounted() and _has_live_leader() and leader_unit._mount_steering.galloping


func get_mount_name() -> String:
	return _mounted_animal.animal_name if is_mounted() else ""


## The reason a large mount refused the last step, such as "Too steep for a Triceratops".
func get_mount_refusal() -> String:
	if not is_mounted():
		return ""
	var reason: String = leader_unit.ground_refusal()
	if reason.is_empty():
		return ""
	var species: String = _mounted_animal.animal_type.capitalize()
	return "Too %s for %s %s" % [reason, "an" if species.left(1) in "AEIOU" else "a", species]


func _mount_livestock(animal: Node3D, silent: bool = false) -> void:
	_cancel_hunting_bow()
	_cancel_javelin_throw()
	_chieftain_combat.cancel()
	_mounted_animal = animal
	_reset_mount_audio()
	clear_foot_mobility()
	leader_unit.add_collision_exception_with(animal)
	leader_unit.global_position = animal.global_position
	leader_unit.rotation.y = deg_to_rad(cam_yaw) if is_first_person else animal.rotation.y
	leader_unit.velocity = Vector3.ZERO
	GameState.spatial_index.update_unit(leader_unit)
	animal.set_rider(leader_unit.unit_id)
	leader_unit.set_mounted(animal.get_mount_shape(), animal.mount_profile["leg_spread"], animal.animal_type)
	animal.sync_ridden_transform(leader_unit, Vector3.ZERO, 0.0)
	if is_first_person:
		_update_camera(0.0)
	mount_changed.emit()
	if not silent:
		var mount_cue: String = "animal_roar" if animal.animal_type in ["MAMMOTH", "BOAR", "SLATEBACK_BOAR"] else "blessing_cast"
		_play_sfx_3d(mount_cue, animal.global_position, 0.06, -1.0)
	GameState.push_log("Mounted %s." % animal.animal_name, "info")


func _try_dismount() -> void:
	var animal := _mounted_animal
	var side := leader_unit.global_basis.x
	var back := leader_unit.global_basis.z
	var stride := maxf(1.4, animal.get_mount_shape().radius + 0.5)
	var extent := GameState.valley_layout.unit_half_extent
	var nav := GameState.get_overhaul_navigation()
	for direction in [side, -side, back, -back]:
		var point: Vector3 = animal.global_position + direction * stride
		if nav != null:
			point = nav.ground(point)
			if not nav.can_traverse(animal.global_position, point):
				continue
			# The foot capsule needs a little room above an inclined collider for the fit test.
			point.y += 0.22
		if absf(point.x) > extent or absf(point.z) > extent or not leader_unit.can_stand_at(point, animal.get_rid()):
			continue
		leader_unit.global_position = point
		leader_unit.velocity = Vector3.ZERO
		GameState.spatial_index.update_unit(leader_unit)
		dismount_from(animal)
		return
	GameState.push_log("Move to a clear spot to dismount.", "info")


func dismount_from(animal: Node3D) -> void:
	if animal != _mounted_animal:
		return
	_cancel_javelin_throw()
	_mounted_animal = null
	_reset_mount_audio()
	_was_airborne = false
	animal.set_rider(0)
	if is_instance_valid(leader_unit):
		leader_unit.airborne = false
		leader_unit.remove_collision_exception_with(animal)
		leader_unit.set_mounted(null)
		if is_first_person and _has_live_leader():
			_update_camera(0.0)
	mount_changed.emit()


func restore_mount_from_save() -> void:
	if leader_unit == null or GameState.wildlife_container == null:
		return
	for animal in GameState.wildlife_container.get_children():
		if animal.rider_unit_id == leader_unit.unit_id:
			if animal.is_trained_mount(0):
				_mount_livestock(animal, true)
			else:
				animal.set_rider(0)
			return


func _try_god_blessing() -> void:
	if not _has_live_leader() or leader_unit.is_out_of_commission() or leader_unit.is_staggered() or is_mounted():
		return
	if _blessing_cd > 0.0 or leader_unit == null:
		if _blessing_cd > 0.0:
			GameState.push_log("Divine Blessing recharging (%.0fs left)." % _blessing_cd, "warning")
		return
	_cancel_javelin_throw()
	_blessing_cd = BlessingEffects.PLAYER_COOLDOWN * PerkSystem.get_blessing_cd_mult(GameState.factions.get(0, {}))
	if is_first_person and _fp_viewmodel != null:
		_fp_viewmodel.trigger_action("BLESSING", 0.45)
	BlessingEffects.trigger_leader_blessing(leader_unit, 0, true)
