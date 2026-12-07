extends Node

signal mount_changed

const CameraRig = preload("res://scripts/entities/player_camera_rig.gd")
const BuildMode = preload("res://scripts/entities/player_build_mode.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
const SOLID_STEER_REACH := 1.6
const Husbandry = preload("res://scripts/entities/wildlife_husbandry.gd")
const Layout = preload("res://scripts/core/world_layout.gd")

var _mounted_animal: Node3D

const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const TacticalCombat = preload("res://scripts/entities/tactical_combat.gd")
const UnitCombatAI = preload("res://scripts/entities/unit_combat_ai.gd")
const BlessingEffects = preload("res://scripts/systems/blessing_effects.gd")
const Projectile3D = preload("res://scripts/entities/projectile_3d.gd")
const ProjectileImpact = preload("res://scripts/entities/projectile_impact.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const TutorialBeacon = preload("res://scripts/core/tutorial_beacon.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const FirstPersonViewmodel = preload("res://scripts/entities/first_person_viewmodel.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const TerrainFootsteps = preload("res://scripts/core/terrain_footsteps.gd")
const BowPose = preload("res://scripts/entities/hunting_bow_pose.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")
## World layer 1 and the cave's rock layer 2. A strike that meets a near-vertical static face inside its reach glances.
const STRIKE_OBSTACLE_MASK := 3
const STRIKE_WALL_NORMAL_Y := 0.6
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const MountedSteering = preload("res://scripts/entities/mounted_steering.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const Gathering = preload("res://scripts/core/gathering_rules.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const MapRoutePlanner = preload("res://scripts/core/map_route_planner.gd")
const OverhaulRoute = preload("res://scripts/core/overhaul_route_follower.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const FIRST_PERSON_JAVELIN_RELEASE := 0.22
const GUARD_KEY := KEY_X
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
var is_spectating_arena: bool = false
var arena_spectate_center: Vector3 = Vector3.ZERO

var is_build_mode: bool = false
var blueprint_type: String = "CAMPFIRE"
var blueprint_rot_y: float = 0.0
var _blueprint_ghost: Node3D = null

var _dash_timer: float = 0.0
var _dash_cd: float = 0.0
var _dash_dir: Vector3 = Vector3.ZERO
var _attack_cd: float = 0.0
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
var _chieftain_combat := ChieftainCombat.new()
var _layout_a := "--combat-layout-a" in OS.get_cmdline_user_args()

const HARVEST_YIELD_TABLE := {
	"BERRY_BUSH": {"res": "food", "amount": 5.0, "label": "+5 Food", "verb": "Foraged", "col": Color(0.95, 0.55, 0.65)},
	"TREE": {"res": "wood", "amount": 5.0, "label": "+5 Wood", "verb": "Chopped", "col": Color(0.82, 0.62, 0.36)},
	"STONE": {"res": "stone", "amount": 5.0, "label": "+5 Stone", "verb": "Mined", "col": Color(0.78, 0.78, 0.82)},
	"FLINT": {"res": "flint", "amount": 4.0, "label": "+4 Flint", "verb": "Knapped", "col": Color(0.65, 0.85, 1.0)},
}
var _interaction_prompts_available := false
var _weapon_bench_prompt: Label3D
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


func _ready() -> void:
	GameState.player_controller = self
	get_window().focus_exited.connect(_on_window_focus_exited)
	get_window().focus_entered.connect(_on_window_focus_entered)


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
	return not is_spectating_arena and (not _first_person_cursor if is_first_person else third_person_combat_look)


func _camera_pointer_overlay_open() -> bool:
	var hud: Node = GameState.hud_controller
	return is_instance_valid(hud) and hud.camera_pointer_overlay_open()


func sync_mouse_capture() -> bool:
	var capture := _wants_mouse_look() and _window_focused and not _look_needs_resume and not is_build_mode \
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
	var cave := _cave_expedition()
	if cave != null and cave.has_method("handle_leader_change"):
		cave.handle_leader_change(leader_unit, p_leader, self)
	_stop_auto_travel("")
	if is_instance_valid(_mounted_animal):
		dismount_from(_mounted_animal)
	if is_instance_valid(leader_unit) and leader_unit != p_leader:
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
	CameraRig.set_arena_spectate(self, enabled, center)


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


func _play_sfx_3d(cue: String, pos: Vector3, pitch_jitter: float = 0.08, volume_db: float = 0.0) -> void:
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_sfx_3d(cue, pos, pitch_jitter, volume_db)


func _play_ui_sfx(cue: String, pitch_jitter: float = 0.05) -> void:
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_ui_sfx(cue, pitch_jitter)


func reset_cooldowns() -> void:
	_cancel_hunting_bow()
	_cancel_javelin_throw()
	_chieftain_combat.reset()
	_dash_timer = 0.0
	_dash_cd = 0.0
	_dash_dir = Vector3.ZERO
	_attack_cd = 0.0
	_javelin_cd = 0.0
	_blessing_cd = 0.0
	_harvest_cd = 0.0
	_footstep_sfx_timer = 0.0
	cancel_camera_drag()


func interrupt_leader_attack() -> void:
	_cancel_hunting_bow()
	_cancel_javelin_throw()
	_chieftain_combat.cancel()
	_dash_timer = 0.0
	if is_first_person and _fp_viewmodel != null:
		_fp_viewmodel.reset_pose()


func cancel_camera_drag() -> void:
	CameraRig.cancel_camera_drag(self)


func serialize() -> Dictionary:
	return {
		"blessing_cooldown": maxf(0.0, _blessing_cd),
		"stamina_ratio": _chieftain_combat.stamina / ChieftainCombat.MAX_STAMINA,
	}


func restore_from_save(snapshot: Dictionary) -> void:
	_stop_auto_travel("")
	_cancel_javelin_throw()
	_blessing_cd = maxf(0.0, float(snapshot.get("blessing_cooldown", 0.0)))
	_chieftain_combat.reset()
	_chieftain_combat.stamina *= clampf(float(snapshot.get("stamina_ratio", 1.0)), 0.0, 1.0)
	_sync_tutorial_beacon(0.0)


func enter_build_mode(b_type: String) -> void:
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


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _mouse_look_active and _window_focused and not _camera_pointer_overlay_open():
		var motion := event as InputEventMouseMotion
		var relative := motion.screen_relative if not motion.screen_relative.is_zero_approx() else motion.relative
		CameraRig.look(self, relative)
		if _rmb_dragging:
			_rmb_drag_dist += relative.length()
		if _chieftain_combat.windup:
			_chieftain_combat.move_mouse(relative)
		elif _chieftain_combat.guarding:
			_chieftain_combat.guard_basis = _combat_facing()
			if not is_first_person and not is_mounted():
				leader_unit.global_basis = _chieftain_combat.guard_basis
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
			_release_directional_attack()
		else:
			_chieftain_combat.cancel()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.keycode == Preferences.get_keybind("guard") and not event.pressed and _chieftain_combat.guarding:
		_chieftain_combat.end_guard()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _window_focused or not GameState.game_active or GameState.campaign_finished or GameState.is_paused or _world_input_blocked():
		cancel_camera_drag()
		return
	if not _has_live_leader():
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
				_rmb_dragging = true
				_rmb_drag_dist = 0.0
			else:
				var started_in_world := _rmb_dragging
				_rmb_dragging = false
				if started_in_world and _rmb_drag_dist < 6.0 and not _is_pointer_over_ui():
					if is_build_mode:
						exit_build_mode()
					elif _layout_a and not _chieftain_combat.windup and not _chieftain_combat.guarding:
						_try_throw_javelin()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _is_pointer_over_ui():
				return
			if is_build_mode:
				_try_place_blueprint()
			elif not _layout_a or is_first_person or not _try_inspect_clicked_unit(mb.position):
				_begin_directional_attack(mb.position)

	elif event is InputEventMouseMotion and (_chieftain_combat.windup or _chieftain_combat.guarding):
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
		elif kc == KEY_SPACE and not GameState.is_paused:
			if not _try_take_off():
				_try_dash()
		elif kc == Preferences.get_keybind("interact") and not GameState.is_paused:
			_try_interact_or_harvest()
		elif kc == Preferences.get_keybind("torch") and not GameState.is_paused:
			var cave := _cave_expedition()
			if cave != null:
				cave.toggle_torch(leader_unit)
		elif kc == Preferences.get_keybind("blessing") and not GameState.is_paused:
			_try_god_blessing()
		elif kc == Preferences.get_keybind("javelin") and not GameState.is_paused:
			_try_throw_javelin()
		elif kc == Preferences.get_keybind("inspect") and not is_build_mode and not _layout_a:
			if is_first_person:
				_try_inspect_aimed_unit(true)
			else:
				_try_inspect_clicked_unit(get_viewport().get_visible_rect().get_center() if _mouse_look_active else get_viewport().get_mouse_position(), false)
		elif kc == Preferences.get_keybind("guard") and _can_use_melee() and not _chieftain_combat.active() and _javelin_time <= 0.0:
			if not _chieftain_combat.windup and _dash_timer <= 0.0 and _chieftain_combat.begin_guard(_combat_facing()):
				cancel_camera_drag()
				if not is_first_person and not is_mounted():
					leader_unit.global_basis = _chieftain_combat.guard_basis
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
		GameState.combat_command_system.issue_player_order(order)
		GameState.note_awakening_order()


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
	if sync_mouse_capture() and is_instance_valid(GameState.hud_controller):
		GameState.hud_controller.sync_pov_state()
	if not GameState.game_active or camera_pivot == null or camera == null:
		return

	if delta == 0.0 or (not GameState.tutorial_completed and not GameState.tutorial_skipped and Engine.get_physics_frames() % 6 == 0):
		_sync_tutorial_beacon(delta * 6.0 if delta > 0.0 else 0.0)
	elif is_instance_valid(_tutorial_beacon) and _tutorial_beacon.visible and (GameState.tutorial_completed or GameState.tutorial_skipped):
		_sync_tutorial_beacon(0.0)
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

	if is_spectating_arena and not GameState.is_arena_bout_active():
		set_arena_spectate(false)

	var pointer_modal := _wants_mouse_look() and not is_build_mode and (_look_needs_resume or _camera_pointer_overlay_open())
	var has_world_input := sim_running and _window_focused and not _world_input_blocked() and not pointer_modal
	var can_auto_travel := sim_running and not _non_map_ui_blocked()
	var has_leader := _has_live_leader()
	if not has_world_input or not has_leader:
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
	if can_interact != _interaction_prompts_available or Engine.get_physics_frames() % 6 == 0:
		_interaction_prompts_available = can_interact
		var prompt_leader: Node3D = leader_unit if can_interact else null
		GameState.world_node.update_signature_prompts(prompt_leader)
		GameState.world_node.update_shrine_prompt(prompt_leader)
		_update_weapon_bench_prompt(prompt_leader)


func _update_weapon_bench_prompt(leader: Node3D) -> void:
	var bench := GameState.nearby_weapon_bench(leader)
	if bench == null:
		if is_instance_valid(_weapon_bench_prompt):
			_weapon_bench_prompt.hide()
		return
	if not is_instance_valid(_weapon_bench_prompt):
		_weapon_bench_prompt = Label3D.new()
		_weapon_bench_prompt.name = "WeaponBenchPrompt"
		_weapon_bench_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_weapon_bench_prompt.font_size = 40
		_weapon_bench_prompt.pixel_size = 0.005
		_weapon_bench_prompt.outline_size = 9
		add_child(_weapon_bench_prompt)
	_weapon_bench_prompt.global_position = bench.global_position + Vector3.UP * 1.9
	_weapon_bench_prompt.text = "[%s] Weapon Crafting Station" % Preferences.keybind_text("interact")
	_weapon_bench_prompt.show()


## The held movement keys as a direction relative to the camera.
func _held_direction() -> Vector3:
	var input_vec := Vector2.ZERO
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
	var pace_key := allow_player_input and Input.is_key_pressed(Preferences.get_keybind("sprint_gallop"))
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
		_dash_timer -= delta
		leader_unit.velocity.x = _dash_dir.x * spd * 2.6
		leader_unit.velocity.z = _dash_dir.z * spd * 2.6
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
		leader_unit.rotation.y = deg_to_rad(cam_yaw)

	if not leader_unit.is_on_floor():
		leader_unit.velocity.y -= 24.0 * delta
	else:
		leader_unit.velocity.y = 0.0

	if leader_unit.is_on_floor() and _dash_timer <= 0.0 and Vector2(leader_unit.velocity.x, leader_unit.velocity.z).length_squared() < 0.0004:
		leader_unit.velocity = Vector3.ZERO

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

	var gait := (leader_unit.global_position - before) / delta if delta > 0.0 else Vector3.ZERO
	if is_mounted():
		var moving := Vector2(gait.x, gait.z).length() >= MOUNT_IDLE_SPEED
		MountedCombat.advance_gallop(leader_unit, _mounted_animal, wants_gallop and moving, delta)

	_update_footsteps(gait, sprinting, delta)
	return gait


func _update_footsteps(gait: Vector3, sprinting: bool, delta: float) -> void:
	var moving := Vector2(gait.x, gait.z).length_squared() > 0.8 * 0.8
	if not moving or is_mounted() or is_airborne() or not leader_unit.is_on_floor():
		_footstep_sfx_timer = 0.0
		return
	_footstep_sfx_timer -= delta
	if _footstep_sfx_timer > 0.0:
		return
	_footstep_sfx_timer = 0.16 if _dash_timer > 0.0 else (0.26 if sprinting else 0.38)
	var cave := _cave_expedition()
	if cave != null and cave.is_active():
		cave.play_footstep(leader_unit.global_position)
		return
	var cue := TerrainFootsteps.cue_at(GameState, leader_unit)
	if not _play_footstep(cue):
		_play_footstep("footstep_grass")


func _play_footstep(cue: String) -> bool:
	if SoundManager._get_sfx_stream(cue) == null:
		return false
	_play_sfx_3d(cue, leader_unit.global_position, 0.10, -10.0)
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
	return GameState.active_interior()


func _update_blueprint_ghost() -> void:
	BuildMode._update_blueprint_ghost(self)


func _try_place_blueprint() -> void:
	BuildMode._try_place_blueprint(self)


func blueprint_placement_message() -> String:
	return BuildMode.blueprint_placement_message(self)

func _try_dash() -> void:
	_cancel_hunting_bow()
	if _dash_cd > 0.0 or leader_unit == null or leader_unit.is_staggered() or is_mounted():
		return
	if not _chieftain_combat.spend(ChieftainCombat.DASH_COST):
		return
	_chieftain_combat.cancel()
	_cancel_javelin_throw()
	_dash_cd = 2.0 * PerkSystem.get_leader_dash_cd_mult(GameState.factions.get(0, {}))
	_dash_timer = 0.20
	var fwd := -leader_unit.global_transform.basis.z
	fwd.y = 0.0
	_dash_dir = fwd.normalized() if fwd.length() > 0.05 else Vector3.FORWARD
	if is_first_person and _fp_viewmodel != null:
		_fp_viewmodel.trigger_action("DASH", 0.24)


func recover_festival_stamina(amount: float) -> void:
	_chieftain_combat.stamina = minf(ChieftainCombat.MAX_STAMINA, _chieftain_combat.stamina + amount)


func get_stamina() -> float:
	return _chieftain_combat.stamina


func _can_use_melee() -> bool:
	return (GameState.game_active and not GameState.is_paused and not GameState.campaign_finished
		and _window_focused and not _world_input_blocked() and not (_wants_mouse_look() and (_look_needs_resume or _camera_pointer_overlay_open()))
		and _has_live_leader() and not is_build_mode
		and not is_spectating_arena and not leader_unit.is_out_of_commission() and not leader_unit.is_staggered() and not is_airborne())


func _fighter_weapon() -> Dictionary:
	return GameData.resolve_weapon_def(leader_unit.get_equipped_weapon_id(), int(leader_unit.role), int(leader_unit.warrior_class), true, false)


func _combat_facing(screen_pos: Vector2 = Vector2.INF) -> Basis:
	if is_first_person:
		return camera.global_basis.orthonormalized()
	var direction := _get_ground_mouse_pos(screen_pos) - leader_unit.global_position
	direction.y = 0.0
	return Basis.looking_at(direction.normalized()) if direction.length_squared() >= 0.04 else leader_unit.global_basis.orthonormalized()


func _begin_directional_attack(screen_pos: Vector2) -> void:
	if not _can_use_melee():
		if _layout_a and is_first_person:
			_try_inspect_aimed_unit()
		return
	var weapon := _fighter_weapon()
	if weapon.get("id") == "HUNTING_BOW":
		_begin_hunting_bow(_layout_a and is_first_person, screen_pos)
		return
	if _layout_a and is_first_person and _get_cleave_targets().is_empty() and not _aims_at_player_node() \
			and _try_inspect_aimed_unit():
		return
	if _attack_cd > 0.0 or _dash_timer > 0.0 or _javelin_time > 0.0 or _chieftain_combat.guarding or _chieftain_combat.windup or _chieftain_combat.active():
		return
	var facing := _combat_facing(screen_pos)
	cancel_camera_drag()
	_chieftain_combat.begin_windup(facing)
	if not is_first_person and not is_mounted():
		leader_unit.global_basis = facing


func _begin_hunting_bow(inspect_if_clear: bool, screen_pos: Vector2) -> bool:
	if _bow_drawing or _attack_cd > 0.0 or _dash_timer > 0.0 or _javelin_time > 0.0 or _chieftain_combat.guarding or not _can_use_melee():
		return false
	if inspect_if_clear and _get_first_person_aim_point(true) == Vector3.INF and _try_inspect_aimed_unit():
		return false
	cancel_camera_drag()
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
		aim = _get_ground_mouse_pos(_bow_screen) + Vector3.UP * 0.8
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
	if GameState.factions[0].get("patron_god") == GameData.PatronGod.SOL_KAR and GameState.is_daytime():
		damage *= 1.20
	if Projectile3D.spawn(leader_unit, 0, origin, aim, damage, 34.0, "ARROW", tier, false) != null:
		_play_sfx_3d("bow_release", origin, 0.08, 0.0)


func _release_directional_attack() -> void:
	var weapon := _fighter_weapon()
	if weapon.get("id") == "HUNTING_BOW":
		_chieftain_combat.cancel()
		return
	var damage: float = leader_unit.attack_damage * 1.25
	if GameState.factions[0].get("patron_god") == GameData.PatronGod.SOL_KAR and GameState.is_daytime():
		damage *= 1.20
	_chieftain_combat.release(weapon, damage)
	if is_mounted():
		_chieftain_combat.reach += MountedSteering.extra_reach(_mounted_animal)
		if not is_first_person:
			_chieftain_combat.swing_basis = MountedCombat.saddle_facing(leader_unit, _chieftain_combat.swing_basis, _chieftain_combat.reach)
	elif not is_first_person:
		_chieftain_combat.swing_basis = MountedCombat.ground_facing(leader_unit, _chieftain_combat.swing_basis, _chieftain_combat)
	var swing_time: float = _chieftain_combat.duration
	var cooldown := float(weapon.get("cooldown_override", 0.48 * float(weapon.get("cooldown_mult", 1.0))))
	cooldown *= leader_unit.wound_attack_cooldown_multiplier()
	_attack_cd = maxf(swing_time, cooldown * PerkSystem.get_leader_attack_cd_mult(GameState.factions.get(0, {})))
	GameState.tutorial_cleaved = true
	_notify_tutorial_progress()
	leader_unit.play_attack_animation(str(weapon.get("attack_anim", "LEADER_CLEAVE")), swing_time)
	_play_sfx_3d("melee_swing", leader_unit.global_position, 0.08, 0.0)
	var forward := -_chieftain_combat.swing_basis.z
	for target: Node3D in GameState.spatial_index.query_units_in_radius(leader_unit.global_position, _chieftain_combat.reach + 0.8):
		if (target != leader_unit and forward.dot(target.global_position - leader_unit.global_position) > 0.0
				and ArenaRules.allows_attack(leader_unit, target) and _can_target_human(target)):
			UnitCombatAI.prepare_melee_defense(target, leader_unit, swing_time * ChieftainCombat.CONTACT_END + 0.04)


func _update_chieftain_combat(delta: float) -> void:
	var combat := _chieftain_combat
	var rig: Node = leader_unit._skinned_trial
	combat.advance_feedback(delta)
	if not _can_use_melee():
		combat.cancel()
		combat.recover(delta)
		_set_rig_strike_phase(rig, -1.0)
		return
	if combat.guarding:
		combat.advance_guard(delta)
		if combat.guarding and rig != null:
			leader_unit._fp_anim_idle_time = 0.0
			var guard_axis := Vector3.UP.cross(combat.guard_direction()).normalized()
			# An absorbed blow shoves the guard back toward the body for a moment.
			guard_axis = guard_axis.rotated(guard_axis.cross(Vector3.UP).normalized(), deg_to_rad(-16.0 * combat.guard_recoil())) \
				if guard_axis.length_squared() > 0.01 else guard_axis
			rig.pose_chieftain_weapon(guard_axis + Vector3.UP * 0.35, 0.70)
	else:
		combat.recover(delta)
	if combat.windup and combat.advance_windup(delta):
		_release_directional_attack()
	if combat.windup:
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


## A blade that meets standing rock inside its reach stops there: contact closes, the arm recoils and stone rings.
func _check_blade_glance(before: PackedVector3Array, blade: PackedVector3Array) -> void:
	var hit := _strike_obstacle(blade[0], blade[1])
	if hit.is_empty() and before.size() == 2:
		hit = _strike_obstacle(before[1], blade[1])
	if hit.is_empty():
		return
	_chieftain_combat.register_impact("ROCK")
	_chieftain_combat.blade = PackedVector3Array([blade[0], hit["position"]])
	_play_sfx_3d("stone_mine", hit["position"], 0.12, -4.0)
	GameState.notify_combat_audio(10.0)


func _strike_obstacle(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, STRIKE_OBSTACLE_MASK, [leader_unit.get_rid()])
	query.hit_back_faces = false
	var hit := leader_unit.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {}
	var collider: Object = hit.get("collider")
	# Units, animals, mounts and damageable buildings are targets, and floors and gentle slopes are not walls.
	if not collider is StaticBody3D or collider.has_method("take_damage") or absf((hit["normal"] as Vector3).y) > STRIKE_WALL_NORMAL_Y:
		return {}
	return hit


func _sweep_chieftain_weapon(origin: Vector3, before: PackedVector3Array, blade: PackedVector3Array) -> void:
	var reach: float = _chieftain_combat.reach + 0.8
	for target: Node3D in GameState.spatial_index.query_units_in_radius(origin, reach):
		if target != leader_unit and ArenaRules.allows_attack(leader_unit, target) and _can_target_human(target):
			var enemy_swing: RefCounted = target._npc_melee_swing
			if enemy_swing != null and not enemy_swing._connected and try_deflect_melee(target, enemy_swing.contact_blade()):
				return
			_try_swing_contact(target, origin, before, blade)
			if not _chieftain_combat.active():
				return
	for target: Node3D in GameState.spatial_index.query_wildlife_in_radius(origin, reach + 1.2):
		if ArenaRules.allows_attack(leader_unit, target) and not target.is_protected_from(0):
			_try_swing_contact(target, origin, before, blade)
	if leader_unit.is_arena_combatant:
		return
	for target: Node3D in GameState.spatial_index.query_buildings_in_radius(origin, reach):
		if target.hp > 0.0 and GameState.is_hostile(0, target.faction_id):
			_try_swing_contact(target, origin, before, blade)
	_sweep_harvest_nodes(origin, before, blade)


## Swing harvesting, a sibling of the combat sweep: the blade or fist strikes a player tree or rock through its
## proxy, never through creature damage. Arena bouts, interiors and saddles do not harvest.
func _sweep_harvest_nodes(origin: Vector3, before: PackedVector3Array, blade: PackedVector3Array) -> void:
	var combat := _chieftain_combat
	if not combat.active() or combat.contact_closed or leader_unit.is_arena_combatant or is_mounted():
		return
	var interior := _cave_expedition()
	if interior != null and interior.is_active():
		return
	if not is_instance_valid(GameState.world_node) or not GameState.world_node.has_method("player_nodes"):
		return
	var reach: float = combat.reach + 0.8 + PlayerGathering.ROCK_RADIUS
	for node: Node3D in GameState.world_node.player_nodes():
		var id := str(node.get_meta("player_node_id"))
		if combat.hit_ids.has(node.get_instance_id()) or PlayerGathering.is_felled(GameState, id):
			continue
		if Vector2(node.global_position.x - origin.x, node.global_position.z - origin.z).length() > reach:
			continue
		var point := _harvest_contact(node, before, blade)
		if point == Vector3.INF:
			continue
		var query := PhysicsRayQueryParameters3D.create(origin, point, 1, [leader_unit.get_rid()])
		if not leader_unit.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		# One swing, one credit: the node is spent for this stroke whatever the authority answers.
		combat.hit_ids[node.get_instance_id()] = true
		_strike_player_node(node, point)
		return


func _harvest_contact(node: Node3D, previous: PackedVector3Array, current: PackedVector3Array) -> Vector3:
	var point := PlayerGathering.strike_contact(node, current[0], current[1])
	if point == Vector3.INF and previous.size() == 2:
		point = PlayerGathering.strike_contact(node, previous[1], current[1])
		if point == Vector3.INF:
			point = PlayerGathering.strike_contact(node, previous[0].lerp(current[0], 0.5), previous[1].lerp(current[1], 0.5))
	return point


func _strike_player_node(node: Node3D, point: Vector3) -> void:
	var combat := _chieftain_combat
	var data := PlayerGathering.class_data(str(node.get_meta("player_node_class")))
	var tool_id := str(combat.weapon.get("id", "UNARMED"))
	var fist := PlayerGathering.harvest_power(tool_id) == PlayerGathering.FIST_POWER
	combat.register_impact(str(data["impact"]), 0.55 if fist else 1.0)
	if combat.blade.size() == 2:
		combat.blade = PackedVector3Array([combat.blade[0], point])
	_play_sfx_3d(str(data["cue"]), point, 0.08, -5.0 if fist else -2.0)
	var result := GameState.harvest_player_node(str(node.get_meta("player_node_id")), leader_unit, tool_id)
	if result.get("ok") != true:
		if result.get("reason") == "exhausted" and _harvest_warn_cd <= 0.0:
			_harvest_warn_cd = 3.0
			GameState.push_log(load("res://scripts/core/daily_cycle.gd").exhaustion_message("harvest"), "warning")
		return
	if result.get("granted") == true:
		_credit_solo_harvest()
		var label := "+%d %s" % [int(result["amount"]), str(data["label"])]
		CombatVFX.spawn_damage_popup(leader_unit, label, data["color"], 0.95)
		GameState.push_log("%s %s." % [str(data["verb"]), label], "info")
	if result.get("felled") == true:
		GameState.push_log("The tree comes down." if result.get("node_class") == "TREE" else "The rock breaks apart.", "success")
	if result.get("granted") == true:
		_notify_tutorial_progress()


## A granted yield counts toward the first guide step and the early solo-gathering XP, by swing or by hand.
func _credit_solo_harvest() -> void:
	GameState.tutorial_harvested = true
	GameState.tutorial_harvest_count += 1
	if GameState.tutorial_harvest_count <= FeralRecruitment.SOLO_HARVEST_MILESTONES:
		GameState.award_milestone_xp(0, "solo_harvest:%d" % GameState.tutorial_harvest_count, FeralRecruitment.SOLO_HARVEST_XP, "Solo gathering")


## First-person aim at a standing player node counts as a swing target, so the attack chops instead of inspecting.
func _aims_at_player_node() -> bool:
	if camera == null or not is_instance_valid(GameState.world_node) or not GameState.world_node.has_method("player_nodes"):
		return false
	var forward := -camera.global_basis.z
	for node: Node3D in GameState.world_node.player_nodes():
		if PlayerGathering.is_felled(GameState, str(node.get_meta("player_node_id"))):
			continue
		var to_node := PlayerGathering.aim_point(node) - camera.global_position
		if to_node.length() <= 4.5 and forward.dot(to_node.normalized()) >= 0.82:
			return true
	return false


func _try_swing_contact(target: Node3D, origin: Vector3, previous: PackedVector3Array, current: PackedVector3Array) -> void:
	var combat := _chieftain_combat
	var id := target.get_instance_id()
	if combat.hit_ids.has(id):
		return
	var contact := _swing_contact(target, previous, current)
	if contact.is_empty():
		return
	# One swing meets a rider or their mount, whichever surface is nearer.
	var mount := MountedCombat.mount_of(target)
	var rider: CharacterBody3D = MountedCombat.rider_of(target) if target.has_method("projectile_hit_center") else null
	if mount != null and not mount.is_protected_from(0):
		var mount_contact := _swing_contact(mount, previous, current)
		if not mount_contact.is_empty() and origin.distance_squared_to(mount_contact.get("entry", mount_contact["point"])) < origin.distance_squared_to(contact["point"]):
			rider = target as CharacterBody3D
			target = mount
			contact = mount_contact
	elif rider != null and combat.hit_ids.has(rider.get_instance_id()):
		return
	var query := PhysicsRayQueryParameters3D.create(origin, contact["point"], 1, [leader_unit.get_rid()])
	var obstacle := leader_unit.get_world_3d().direct_space_state.intersect_ray(query)
	if not obstacle.is_empty() and obstacle.get("collider") != target and (rider == null or obstacle.get("collider") != rider):
		return
	combat.hit_ids[id] = true
	combat.hit_ids[target.get_instance_id()] = true
	if rider != null:
		combat.hit_ids[rider.get_instance_id()] = true
	contact["direction"] = current[1] - previous[1]
	contact["facing"] = -combat.swing_basis.z
	var heavy: bool = combat.weapon.get("id") != "UNARMED" and (combat.weapon.get("attack_anim") == "HEAVY_SMASH" or combat.force >= 1.2)
	var damage := UnitCombatAI.resolve_melee_defense(target, leader_unit, combat.damage, combat.weapon, heavy)
	combat.register_impact("GUARDED" if damage < combat.damage * 0.99 else "HIT")
	if damage > 0.0:
		UnitCombatAI.apply_melee_damage(leader_unit, target, damage, 0, combat.weapon, heavy, 0.0, contact)
	GameState.notify_combat_audio(14.0)


func _swing_contact(target: Node3D, previous: PackedVector3Array, current: PackedVector3Array) -> Dictionary:
	var contact := _blade_contact(target, current[0], current[1])
	if contact.is_empty():
		contact = _blade_contact(target, previous[1], current[1])
	if contact.is_empty():
		contact = _blade_contact(target, previous[0].lerp(current[0], 0.5), previous[1].lerp(current[1], 0.5))
	return contact


func _blade_contact(target: Node3D, from: Vector3, to: Vector3) -> Dictionary:
	if target.has_method("projectile_contact"):
		return target.projectile_contact(from, to)
	if target is StaticBody3D:
		var query := PhysicsRayQueryParameters3D.create(from, to, target.collision_layer)
		var result := target.get_world_3d().direct_space_state.intersect_ray(query)
		return {"point": result["position"]} if result.get("collider") == target else {}
	if target._skinned_trial != null:
		return target._skinned_trial.resolve_body_contact(from, to, 0.06)
	var point: Variant = ProjectileImpact.sphere_contact(from, to, target.projectile_aim_point(), 0.5)
	return {"point": point, "zone": target.projectile_hit_zone(point)} if point is Vector3 else {}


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
	var incoming := attacker.global_position - leader_unit.global_position
	if contact.has("point"):
		var point: Vector3 = contact["point"]
		incoming.y += clampf(point.y - MountedCombat.chest_point(leader_unit).y, -0.5, 0.5)
	var unarmed: bool = leader_unit.get_equipped_weapon_id() == "UNARMED"
	var factor := _chieftain_combat.defend(incoming, unarmed, TacticalCombat.shield_def(leader_unit))
	if factor < 1.0:
		_play_sfx_3d("melee_hit" if unarmed else "shield_block", leader_unit.global_position)
		CombatVFX.spawn_damage_popup(leader_unit, "PARRY" if factor == 0.0 else "GUARD", Color(0.92, 0.83, 0.57))
		if factor == 0.0 and attacker.has_method("_interrupt_attack_for_stagger"):
			attacker._stagger_remaining = maxf(attacker._stagger_remaining, 0.48)
			attacker._interrupt_attack_for_stagger()
	return factor


func _try_melee_cleave(inspect_if_clear: bool = false, screen_pos: Vector2 = Vector2.INF) -> void:
	if not _has_live_leader():
		return
	if leader_unit.is_out_of_commission() or leader_unit.is_staggered() or is_airborne():
		if inspect_if_clear:
			_try_inspect_aimed_unit()
		return
	if _javelin_time > 0.0 or (_attack_cd > 0.0 and not inspect_if_clear):
		return

	var wid: String = leader_unit.get_equipped_weapon_id() if leader_unit.has_method("get_equipped_weapon_id") else str(leader_unit.get("equipped_weapon_id"))
	var wdef: Dictionary = GameData.resolve_weapon_def(wid, int(leader_unit.role), int(leader_unit.warrior_class), true, false)
	var eff_wid: String = str(wdef.get("id", "GREAT_SPEAR"))
	var cd_mult: float = float(wdef.get("cooldown_mult", 1.0)) * leader_unit.wound_attack_cooldown_multiplier()

	if eff_wid == "HUNTING_BOW":
		if _begin_hunting_bow(inspect_if_clear, screen_pos):
			_bow_release_queued = true
		return

	if not is_first_person:
		var aim := _get_ground_mouse_pos(screen_pos)
		var dir := aim - leader_unit.global_position
		dir.y = 0.0
		if dir.length() > 0.2 and not is_mounted():
			leader_unit.look_at(leader_unit.global_position + dir.normalized(), Vector3.UP)
	var r_over: float = float(wdef.get("range_override", 2.95))
	var reach_scale: float = clampf(r_over / 2.95, 0.72, 1.25) if r_over > 0.0 else 1.0
	var targets := _get_cleave_targets(reach_scale)
	if inspect_if_clear and targets.is_empty() and _try_inspect_aimed_unit():
		return
	if _attack_cd > 0.0:
		return
	_attack_cd = 0.48 * cd_mult * PerkSystem.get_leader_attack_cd_mult(GameState.factions.get(0, {}))
	GameState.tutorial_cleaved = true
	_notify_tutorial_progress()
	var anim_name: String = str(wdef.get("attack_anim", "LEADER_CLEAVE"))
	leader_unit.play_attack_animation(anim_name, 0.40)
	var heavy := anim_name == "HEAVY_SMASH"
	var show_swing := not heavy or targets.is_empty()
	if show_swing:
		_play_sfx_3d("melee_swing", leader_unit.global_position, 0.08, 0.0)
	if is_first_person and _fp_viewmodel != null:
		var vm_action := "HEAVY_SMASH" if anim_name == "HEAVY_SMASH" else ("DUAL_SLASH" if anim_name == "DUAL_SLASH" else "CLEAVE")
		_fp_viewmodel.trigger_action(vm_action, 0.40)

	var vfx_host: Node = GameState.world_node if GameState.world_node != null else leader_unit.get_parent()
	if is_first_person and camera != null:
		CombatVFX.spawn_first_person_slash_arc(vfx_host, camera, Color(1.0, 0.90, 0.45, 0.92))
	elif show_swing:
		CombatVFX.spawn_slash_arc(
			vfx_host,
			leader_unit.global_position,
			-leader_unit.global_transform.basis.z,
			Color(1.0, 0.90, 0.45, 0.92),
			1.25 * reach_scale
		)

	var dmg: float = float(leader_unit.attack_damage) * 1.25
	if GameState.factions[0].get("patron_god") == GameData.PatronGod.SOL_KAR and GameState.is_daytime():
		dmg *= 1.20
	for target in targets:
		var is_building := target is StaticBody3D
		if not is_building and target.get("is_child") != true and (target.get("faction_id") != null or target.get("is_aggro") == true or target.get("is_boss") == true):
			GameState.notify_combat_audio(14.0)
		UnitCombatAI.apply_melee_damage(leader_unit, target, dmg, 0, wdef, heavy, 0.0)
		if is_building:
			GameState.notify_combat_audio(14.0)


func _get_cleave_targets(reach_scale: float = 1.0) -> Array[Node3D]:
	var center := leader_unit.global_position - leader_unit.global_basis.z * (1.6 * reach_scale)
	if is_first_person:
		center = camera.global_position - camera.global_basis.z * (1.85 * reach_scale)
	var unit_reach := 3.2 * reach_scale
	var wild_reach := 3.6 * reach_scale
	var targets: Array[Node3D] = []
	for u in GameState.spatial_index.query_units_in_radius(center, unit_reach):
		if not ArenaRules.allows_attack(leader_unit, u) or u == leader_unit or not _can_target_human(u):
			continue
		var point: Vector3 = u.projectile_aim_point() if is_first_person else u.global_position
		if _cleave_reaches(center, point, unit_reach):
			targets.append(u)

	for w in GameState.spatial_index.query_wildlife_in_radius(center, wild_reach):
		if not ArenaRules.allows_attack(leader_unit, w) or w.is_protected_from(0):
			continue
		var point: Vector3 = w.projectile_hit_center() if is_first_person else w.global_position
		if _cleave_reaches(center, point, (3.6 if w.is_boss else 2.8) * reach_scale):
			targets.append(w)
	if not targets.is_empty() or leader_unit.is_arena_combatant:
		return targets

	for b in GameState.spatial_index.query_buildings_in_radius(center, wild_reach):
		if b.hp <= 0.0 or not GameState.is_hostile(0, b.faction_id):
			continue
		var point: Vector3 = b.global_position + (Vector3.UP * 1.2 if is_first_person else Vector3.ZERO)
		if _cleave_reaches(center, point, wild_reach):
			targets.append(b)
	return targets


func _can_target_human(unit: Node) -> bool:
	if unit.is_wounded:
		return unit.can_receive_finisher(0)
	return GameState.is_hostile(0, unit.faction_id) or FeralRecruitment.is_wild_feral(unit)


func _cleave_reaches(center: Vector3, point: Vector3, radius: float) -> bool:
	if center.distance_squared_to(point) > radius * radius:
		return false
	if not is_first_person:
		return true
	var from_eye := point - camera.global_position
	# Limit the swing to 60 degrees on either side of the 3D look direction.
	return from_eye.dot(-camera.global_basis.z) >= from_eye.length() * 0.5


func _get_first_person_aim_point(require_hostile: bool = false, aim_range: float = 32.0) -> Vector3:
	var ray_orig := camera.global_position
	var ray_dir := -camera.global_basis.z
	var aim_limit := aim_range
	var nav := GameState.get_overhaul_navigation()
	var cave := _cave_expedition()
	if is_instance_valid(cave) and cave.is_active():
		var rock: Dictionary = cave.rock_hit(ray_orig, ray_orig + ray_dir * aim_limit)
		if not rock.is_empty():
			aim_limit = ray_orig.distance_to(rock["position"])
	elif nav != null:
		var terrain_hit: Variant = nav.ground_ray(ray_orig, ray_dir, aim_limit)
		if terrain_hit is Vector3:
			aim_limit = ray_orig.distance_to(terrain_hit)
	elif ray_dir.y < -0.001 and ray_orig.y > 0.0:
		aim_limit = minf(aim_limit, ray_orig.y / -ray_dir.y)
	var best_t := aim_limit
	var best_point := Vector3.INF if require_hostile else ray_orig + ray_dir * minf(24.0, aim_limit)
	for u in GameState.spatial_index.query_units_in_radius(ray_orig, aim_limit + Projectile3D.UNIT_HIT_RADIUS):
		if not ArenaRules.allows_attack(leader_unit, u) or u == leader_unit or not _can_target_human(u):
			continue
		var tgt: Vector3 = u.projectile_aim_point()
		var proj := (tgt - ray_orig).dot(ray_dir)
		var radius := Projectile3D.DOWNED_HIT_RADIUS if u.is_wounded else Projectile3D.UNIT_HIT_RADIUS
		if proj > FIRST_PERSON_JAVELIN_RELEASE and proj < best_t:
			if tgt.distance_squared_to(ray_orig + ray_dir * proj) <= radius * radius:
				best_t = proj
				best_point = tgt
	for w in GameState.spatial_index.query_wildlife_in_radius(ray_orig, aim_limit + 2.0):
		if not ArenaRules.allows_attack(leader_unit, w) or w.is_protected_from(0):
			continue
		var tgt_w: Vector3 = w.projectile_hit_center()
		var proj_w := (tgt_w - ray_orig).dot(ray_dir)
		if proj_w > FIRST_PERSON_JAVELIN_RELEASE and proj_w < best_t:
			var radius: float = w.projectile_hit_radius
			if tgt_w.distance_squared_to(ray_orig + ray_dir * proj_w) <= radius * radius:
				best_t = proj_w
				best_point = tgt_w
	return best_point


func can_throw_javelin() -> bool:
	return _has_live_leader() and leader_unit.get_equipped_weapon_id() in GameData.JAVELIN_THROW_WEAPONS


func _try_throw_javelin() -> void:
	if _javelin_cd > 0.0 or _javelin_time > 0.0 or not _can_use_melee() or GameState.projectiles_container == null:
		return
	if _dash_timer > 0.0 or _chieftain_combat.guarding or _chieftain_combat.windup or _chieftain_combat.active():
		return
	_cancel_hunting_bow()
	var javelin := can_throw_javelin()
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
	GameState.tutorial_thrown = true
	_notify_tutorial_progress()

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
		target_pos = aim + Vector3(0.0, 0.8, 0.0)

	if not javelin:
		target_pos = origin + (target_pos - origin).limit_length(GameData.PEBBLE_RANGE)
		Projectile3D.spawn(leader_unit, 0, origin, target_pos, GameData.PEBBLE_DAMAGE, 20.0, "PEBBLE")
		_play_sfx_3d("sling_whiz", leader_unit.global_position, 0.08, -5.0)
		return

	var tier := int(GameState.factions[0].get("tech_tier", 1))
	var jav_dmg: float = float(leader_unit.ranged_attack_damage) * 1.25
	var patron: int = int(GameState.factions[0].get("patron_god", GameData.PatronGod.NONE))
	if patron == GameData.PatronGod.VALK_TOR:
		jav_dmg *= 1.25
	elif patron == GameData.PatronGod.SOL_KAR and GameState.is_daytime():
		jav_dmg *= 1.20
	Projectile3D.spawn(leader_unit, 0, origin, target_pos, jav_dmg, 32.0, "JAVELIN", tier, false)
	_play_sfx_3d("javelin_throw", leader_unit.global_position, 0.08, 0.0)


func _try_inspect_aimed_unit(include_rivals: bool = false) -> bool:
	if not is_instance_valid(GameState.hud_controller) or GameState.units_container == null:
		return false
	var origin := camera.global_position
	var end := origin - camera.global_basis.z * 6.0
	var query := PhysicsRayQueryParameters3D.create(origin, end, 1, [leader_unit.get_rid()])
	var obstacle := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if not obstacle.is_empty():
		var hit_unit := obstacle.get("collider") as Node3D
		if hit_unit != null and GameState.units_container.is_ancestor_of(hit_unit):
			if not _can_inspect_field_unit(hit_unit, include_rivals):
				return false
			_inspect_field_unit(hit_unit)
			return true
		end = obstacle["position"]
	var nearest: Node3D
	var best := origin.distance_squared_to(end)
	for unit: Node3D in GameState.spatial_index.query_units_in_radius(origin, 6.0):
		if not _can_inspect_field_unit(unit, include_rivals):
			continue
		var contact := _blade_contact(unit, origin, end)
		if not contact.is_empty():
			var distance := origin.distance_squared_to(contact["point"])
			if distance < best:
				best = distance
				nearest = unit
	if nearest == null:
		return false
	_inspect_field_unit(nearest)
	return true


func _try_inspect_clicked_unit(screen_pos: Vector2, avoid_combat_targets: bool = true) -> bool:
	if GameState.units_container == null or GameState.hud_controller == null:
		return false
	var click_pos := _get_ground_mouse_pos(screen_pos)
	# Do not hijack click if enemy hostile or nearby wildlife is right next to cursor
	for u in GameState.spatial_index.query_units_in_radius(click_pos, Layout.SCAN_RANGE_INSPECT_ENEMY + 0.5) if avoid_combat_targets else []:
		if _can_target_human(u) and click_pos.distance_to((u as Node3D).global_position) <= Layout.SCAN_RANGE_INSPECT_ENEMY:
			return false
	for w in GameState.spatial_index.query_wildlife_in_radius(click_pos, Layout.SCAN_RANGE_INSPECT_BOSS + 0.5) if avoid_combat_targets else []:
		if w.get("is_dead") != true:
			var check_r := Layout.SCAN_RANGE_INSPECT_BOSS if w.get("is_boss") == true else Layout.SCAN_RANGE_INSPECT_WILDLIFE
			if click_pos.distance_to((w as Node3D).global_position) <= check_r:
				return false
	var best_u: Node = null
	var best_d := Layout.SCAN_RANGE_INSPECT
	for u in GameState.spatial_index.query_units_in_radius(click_pos, Layout.SCAN_RANGE_INSPECT + 0.5):
		if u.get("is_dead") != true:
			var u_fid: int = int(u.get("faction_id"))
			if not avoid_combat_targets or u_fid == 0 or (u.get("is_wounded") and int(u.get("original_faction_id")) == 0):
				var d := click_pos.distance_to((u as Node3D).global_position)
				if d < best_d:
					best_d = d
					best_u = u
	if best_u != null and GameState.hud_controller.has_method("inspect_unit"):
		_inspect_field_unit(best_u)
		return true
	return false


func _inspect_field_unit(unit: Node) -> void:
	GameState.hud_controller.inspect_unit(unit)
	if unit.faction_id == 0:
		unit.play_voice("voice_interact")


func _can_inspect_field_unit(unit: Node, include_rivals: bool) -> bool:
	return unit != leader_unit and not unit.is_dead and (include_rivals or unit.faction_id == 0
		or (unit.is_wounded and unit.original_faction_id == 0))


func _can_harvest_node(node: Node3D) -> bool:
	return Gathering.can_harvest(node, GameState)


func _try_interact_or_harvest() -> void:
	if not _has_live_leader():
		return
	if is_airborne():
		_try_land()
		return
	if is_mounted():
		_try_dismount()
		return
	var cave := _cave_expedition()
	if cave != null:
		if cave.is_active():
			cave.interact(leader_unit, self)
			return
		var opening := GameState.opening_cavern()
		if opening != null and opening.try_interact_outside(leader_unit, self):
			return
		if cave.try_interact_outside(leader_unit, self):
			return
	if not is_build_mode and not is_spectating_arena and is_instance_valid(GameState.hud_controller):
		var bench := GameState.nearby_weapon_bench(leader_unit)
		if bench != null:
			GameState.hud_controller.open_weapon_bench_drawer(bench)
			_update_weapon_bench_prompt(null)
			return
	var arena := ArenaRules.get_arena_building(GameState)
	if is_instance_valid(arena) and is_instance_valid(GameState.hud_controller) and leader_unit.global_position.distance_to(arena.global_position) <= 7.2:
		GameState.hud_controller.open_arena_drawer()
		return
	if is_instance_valid(GameState.hud_controller):
		for b in GameState.spatial_index.query_buildings_in_radius(leader_unit.global_position, 6.5):
			if int(b.get("faction_id")) == 0 and b.get("building_type") == "OUTPOST" and b.get("is_constructed") == true and b.get("is_destroyed") != true:
				GameState.hud_controller.open_outposts_drawer()
				return
	if leader_unit.is_arena_combatant or leader_unit.is_out_of_commission():
		return
	if not is_build_mode and not is_spectating_arena and GameState.claim_obsidian_cache(leader_unit):
		_play_sfx_3d("stone_mine", leader_unit.global_position, 0.08, -2.0)
		CombatVFX.spawn_damage_popup(leader_unit, "+%d Flint  ·  +%d Obsidian" % [
			GameData.OBSIDIAN_CACHE_FLINT, GameData.OBSIDIAN_CACHE_STONE,
		], Color(0.86, 0.78, 0.57), 0.95)
		return
	if not is_build_mode and not is_spectating_arena and is_instance_valid(GameState.hud_controller):
		if GameState.can_interact_with_festival(leader_unit) and GameState.hud_controller.begin_festival_ceremony():
			return
		if GameState.hud_controller.try_shrine_interaction(leader_unit):
			return
	var representative := GameState.nearby_rival_leader(leader_unit.global_position)
	if representative != null and is_instance_valid(GameState.hud_controller):
		var other: int = representative.faction_id
		GameState.award_milestone_xp(0, "contact:%d" % other, 36.0, "First contact")
		GameState.award_milestone_xp(other, "contact:0", 36.0, "First contact")
		GameState.hud_controller.open_leader_negotiation(representative.faction_id)
		representative.play_voice("voice_interact")
		return
	# 0. Rescue a nearby wounded member of the player tribe, deliver a subdued feral, or feed a captive
	var shacks: Array = GameState.get_faction_buildings(0, "SHAMAN_SHACK", true)
	for u in GameState.spatial_index.query_units_in_radius(leader_unit.global_position, Layout.SCAN_RANGE_FIELD_AID + 0.5):
		if leader_unit.global_position.distance_to((u as Node3D).global_position) > Layout.SCAN_RANGE_FIELD_AID:
			continue
		if FeralRecruitment.is_subdued_feral(u):
			var cap_res: Dictionary = FeralRecruitment.deliver_to_shack(GameState, u)
			if bool(cap_res.get("ok", false)):
				_play_ui_sfx("ui_click", 0.04)
			return
		if FeralRecruitment.is_captive(u):
			var feed_res: Dictionary = FeralRecruitment.feed_captive(GameState, u)
			if bool(feed_res.get("ok", false)):
				_play_ui_sfx("ui_click", 0.04)
				_notify_tutorial_progress()
			return
		if u.is_wounded and not u.is_healing_in_shack and u.original_faction_id == 0:
			if not shacks.is_empty():
				var best_shack: Node3D = shacks[0] as Node3D
				var best_sd: float = (u as Node3D).global_position.distance_squared_to(best_shack.global_position)
				for s in shacks:
					var s3d := s as Node3D
					if s3d != null:
						var sd: float = (u as Node3D).global_position.distance_squared_to(s3d.global_position)
						if sd < best_sd:
							best_sd = sd
							best_shack = s3d
				u.send_to_shaman_shack(best_shack.global_position, true)
				_play_ui_sfx("ui_click", 0.04)
				GameState.push_log("Sent wounded %s to the Shaman Shack for healing!" % str(u.get("unit_name")), "success")
			else:
				if u.has_method("apply_field_aid") and u.apply_field_aid():
					u.play_voice("voice_interact")
					_play_ui_sfx("ui_click", 0.04)
					GameState.push_log("Applied field aid to %s (+20s). Build a Shaman's Healing Shack ([B]) so they can recover!" % str(u.get("unit_name")), "warning")
				else:
					GameState.push_log("%s needs a constructed Shaman's Healing Shack ([B]) to recover!" % str(u.get("unit_name")), "warning")
			return

	if _try_livestock_interaction():
		return

	# 0.5 Physical Sleep at Sleeping Hut or Campfire bedroll when Exhausted (O14A)
	var daily_cycle_script := load("res://scripts/core/daily_cycle.gd")
	if GameState.is_exhausted and daily_cycle_script != null:
		var sleep_spot: Dictionary = daily_cycle_script.find_sleep_spot(GameState, leader_unit.global_position)
		if not sleep_spot.is_empty():
			var sleep_res: Dictionary = GameState.sleep_until_dawn()
			if bool(sleep_res.get("ok", false)):
				_play_ui_sfx("ui_click", 0.04)
			return

	# 1. Direct assist on unfinished blueprint nearby (takes priority over roaming ferals)
	for b in GameState.spatial_index.query_buildings_in_radius(leader_unit.global_position, Layout.SCAN_RANGE_CONSTRUCTION_ASSIST + 0.5):
		if int(b.get("faction_id")) == 0 and b.get("is_constructed") != true:
			if leader_unit.global_position.distance_to((b as Node3D).global_position) <= Layout.SCAN_RANGE_CONSTRUCTION_ASSIST:
				if daily_cycle_script != null and not daily_cycle_script.can_perform_progression_action(GameState, 0):
					GameState.push_log(daily_cycle_script.exhaustion_message("build"), "warning")
					return
				if _harvest_cd > 0.0:
					return
				_cancel_javelin_throw()
				_harvest_cd = 0.45
				var bdir := (b as Node3D).global_position - leader_unit.global_position
				bdir.y = 0.0
				if bdir.length() > 0.1:
					leader_unit.look_at(leader_unit.global_position + bdir.normalized(), Vector3.UP)
				leader_unit.play_attack_animation("TOOL_SWING", 0.30)
				if is_first_person and _fp_viewmodel != null:
					_fp_viewmodel.trigger_action("WORK", 0.30)
				b.advance_construction(1.6 * PerkSystem.get_build_speed_mult(GameState.factions.get(0, {})))
				_play_sfx_3d("build_hammer", (b as Node3D).global_position, 0.08, -2.0)
				CombatVFX.spawn_damage_popup(b as Node3D, "+Build", Color(0.55, 0.90, 1.0), 0.95, 2.2)
				_notify_tutorial_progress()
				return

	# 1.5 Offer Food to nearest wary/roaming feral tribesman (O17 Path A)
	var feral_reach: float = 4.2
	var nearest_feral: Node = null
	var nearest_distance := INF
	for u in GameState.spatial_index.query_units_in_radius(leader_unit.global_position, feral_reach + 0.5):
		if u.get("is_dead") != true and int(u.get("faction_id")) == -1 and str(u.get("feral_state")) in ["", "roaming", "wary"]:
			var distance := leader_unit.global_position.distance_squared_to((u as Node3D).global_position)
			if distance <= feral_reach * feral_reach and distance < nearest_distance:
				nearest_distance = distance
				nearest_feral = u
	var closer_resource := false
	if nearest_feral != null and not FeralRecruitment.can_peaceful_recruit(GameState) and GameState.resources_container != null:
		for rn in GameState.resources_container.get_children():
			if _can_harvest_node(rn):
				if leader_unit.global_position.distance_squared_to((rn as Node3D).global_position) < nearest_distance:
					closer_resource = true
					break
	if nearest_feral != null and not closer_resource:
		var offer_res: Dictionary = FeralRecruitment.offer_food(GameState, nearest_feral)
		if bool(offer_res.get("ok", false)):
			_play_ui_sfx("ui_click", 0.04)
			if bool(offer_res.get("joined", false)):
				_notify_tutorial_progress()
		return

	# 2. Direct harvest nearby resource node
	if _harvest_cd > 0.0:
		return
	if GameState.resources_container != null:
		var best_node: Node = null
		var best_d := Layout.SCAN_RANGE_HARVEST
		for n in GameState.resources_container.get_children():
			if not _can_harvest_node(n):
				continue
			var d := leader_unit.global_position.distance_to(n.global_position)
			if d < best_d:
				best_d = d
				best_node = n
		if best_node != null:
			if daily_cycle_script != null and not daily_cycle_script.can_perform_progression_action(GameState, 0):
				GameState.push_log(daily_cycle_script.exhaustion_message("harvest"), "warning")
				return
			_cancel_javelin_throw()
			_harvest_cd = 0.45
			_credit_solo_harvest()
			var ndir := (best_node as Node3D).global_position - leader_unit.global_position
			ndir.y = 0.0
			if ndir.length() > 0.1:
				leader_unit.look_at(leader_unit.global_position + ndir.normalized(), Vector3.UP)
			leader_unit.play_attack_animation("TOOL_SWING", 0.30)
			if is_first_person and _fp_viewmodel != null:
				_fp_viewmodel.trigger_action("WORK", 0.30)
			var nt: String = best_node.get_meta("node_type", "BERRY_BUSH")
			if nt == "SIGNATURE_DEPOSIT":
				if GameState.collect_signature_sample(leader_unit, best_node):
					var resource: String = str(best_node.get_meta("signature_resource", ""))
					_play_sfx_3d("stone_mine", best_node.global_position, 0.08, -2.0)
					CombatVFX.spawn_damage_popup(leader_unit, "+%d %s" % [
						int(GameData.SIGNATURE_SAMPLE_AMOUNT), GameData.resource_label(resource),
					], Color(0.86, 0.78, 0.57), 0.95)
			elif nt == "SEASONAL_DEPOSIT":
				if GameState.collect_seasonal_deposit(leader_unit, best_node):
					_play_sfx_3d("stone_mine" if Seasonal.DEPOSITS[best_node.get_meta("deposit_id")][1] != "food" else "wood_chop",
						best_node.global_position, 0.08, -2.0)
			elif HARVEST_YIELD_TABLE.has(nt):
				var hy: Dictionary = HARVEST_YIELD_TABLE[nt]
				GameState.add_resource(0, str(hy["res"]), float(hy["amount"]))
				var harvest_cue: String = "stone_mine" if (nt == "STONE" or nt == "FLINT") else "wood_chop"
				_play_sfx_3d(harvest_cue, (best_node as Node3D).global_position, 0.08, -2.0)
				CombatVFX.spawn_damage_popup(leader_unit, str(hy["label"]), hy["col"], 0.95)
				GameState.push_log("%s %s." % [hy["verb"], hy["label"]], "info")
			_notify_tutorial_progress()
			return

	# 3. Evening / Night Sleep at Sleeping Hut or Campfire bedroll (O14A)
	if daily_cycle_script != null:
		var evening_spot: Dictionary = daily_cycle_script.find_sleep_spot(GameState, leader_unit.global_position)
		if not evening_spot.is_empty():
			var sleep_err: String = daily_cycle_script.can_sleep_now(GameState)
			if sleep_err.is_empty():
				var ev_res: Dictionary = GameState.sleep_until_dawn()
				if bool(ev_res.get("ok", false)):
					_play_ui_sfx("ui_click", 0.04)
			elif float(GameState.time_of_day) >= 17.0:
				GameState.push_log(sleep_err, "info")


func _try_livestock_interaction() -> bool:
	var nearest: Node = null
	var best := Layout.SCAN_RANGE_LIVESTOCK
	for animal in GameState.spatial_index.query_wildlife_in_radius(leader_unit.global_position, best):
		if animal.can_interact(0):
			var d: float = leader_unit.global_position.distance_to(animal.global_position)
			if d < best:
				nearest = animal
				best = d
	if nearest == null:
		return false
	if nearest.can_mount(0):
		_mount_livestock(nearest)
	elif nearest.is_trained_mount(0):
		GameState.push_log("%s · %s." % [nearest.animal_name, Husbandry.mount_refusal(nearest)], "info")
	elif nearest.attempt_tame(leader_unit):
		var tame_cue: String = "animal_roar" if nearest.animal_type in ["MAMMOTH", "BOAR", "SLATEBACK_BOAR"] else "blessing_cast"
		_play_sfx_3d(tame_cue, nearest.global_position, 0.06, -1.0)
	return true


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
	_dash_timer = 0.0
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
