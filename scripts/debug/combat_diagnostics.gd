extends Node
## Optional developer diagnostics for K1j physical combat and Tier A physical bodies.
## Mounted by PlayerController ONLY when --combat-debug is present in user args.
## Strictly read-only: never alters combat physics, damage, stamina, AI or save data.

const DrawAdapter = preload("res://scripts/debug/debug_draw_adapter.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
const TacticalCombat = preload("res://scripts/entities/tactical_combat.gd")

const LAYER_ORDER := ["weapon", "trail", "contact", "limits", "body"]
const LAYER_LABELS := {
	"weapon": "1:Weapon/Target",
	"trail": "2:Trail/Vel",
	"contact": "3:Contact/Block",
	"limits": "4:Limits/Err",
	"body": "5:Body/Joints",
}

## Consistent colour scheme (mirrored verbatim in the screen-space legend).
const COL_TARGET := Color("ffe14d")       # Mouse target / intended aim
const COL_HAND := Color("39e58c")         # Actual physical hand / grip
const COL_SHAFT := Color("f2f6fa")        # Achieved weapon shaft & CoM
const COL_INTENDED := Color("ffb84d")     # Intended vs achieved lag / error
const COL_TRAIL_INPUT := Color("29e3ff")  # Tip trajectory during mouse input
const COL_TRAIL_FOLLOW := Color("ffae33") # Tip trajectory during follow-through
const COL_TRAIL_GUARD := Color("5e9cff")  # Tip trajectory during slow guard
const COL_VELOCITY := Color("ff4de1")     # Weapon head velocity arrow
const COL_HAND_VEL := Color("a86bff")     # Physical hand velocity
const COL_CONTACT := Color("ff3b3b")      # Contact point & collision normal
const COL_BLOCK := Color("ff6b2b")        # Blocked movement (wall/shield/guard)
const COL_LIMIT := Color("b86bff")        # Reach / joint limits
const COL_LIMIT_HIT := Color("ff2e63")    # At reach limit or high joint gap
const COL_BODY_CHIEF := Color("4ce0b3")   # Chieftain physical capsules
const COL_BODY_NPC := Color("63a4ff")     # Tier A NPC physical capsules
const COL_ALIGN := Color("ffeb75")        # Skeleton vs physical alignment offset
const COL_JOINT := Color("7ce8ff")        # Joint connections & constraints
const COL_SLACK := Color("ff8a5b")        # Hit-induced muscle slack

const TRAIL_MAX_POINTS := 36
const CONTACT_MARKER_TICKS := 32
const TRAIL_VEL_SCALE := 0.045
const BODY_VEL_SCALE := 0.08
const MAX_DIAG_NPCS := 6
const BODY_DIAG_RADIUS_M := 12.0

enum HudMode { FULL = 0, COMPACT = 1, HIDDEN = 2 }
enum SideView { OFF = 0, RIGHT = 1, LEFT = 2 }

var _adapter := DrawAdapter.new()
var _controller: Node = null

var overlay_visible := true
var hud_mode: int = HudMode.FULL
var side_view: int = SideView.OFF
var xray_depth := false
var trace_enabled := false

var layers: Dictionary = {
	"weapon": true,
	"trail": true,
	"contact": true,
	"limits": true,
	"body": true,
}

## Ring buffers per arm (0 = left, 1 = right): entries are {"pos": Vector3, "phase": String, "tick": int}.
var _trails: Array = [[], []]
## Fading contact / block events: {"point": Vector3, "normal": Vector3, "kind": String, "part": String, "pen_m": float, "tick": int, "tip": Vector3, "intended": Vector3}.
var _events: Array[Dictionary] = []
var _last_seen_contact_tick := -1
var _last_hud_tick := -1
var _stroke_peak_speed := 0.0
var _was_active := false

## Latest sampled snapshot (populated in _physics_process, drawn in _process).
var _snap: Dictionary = {}

## Screen-space HUD / legend (CanvasLayer layer 50, never intercepts mouse input).
var _ui_layer: CanvasLayer = null
var _panel: PanelContainer = null
var _title_lbl: Label = null
var _telemetry_lbl: Label = null
var _layers_lbl: Label = null
var _legend_box: VBoxContainer = null
var _keys_lbl: Label = null

## Read-only side-view inspection camera (never alters pc.cam_yaw or combat basis).
var _side_cam: Camera3D = null


func _ready() -> void:
	name = "CombatDiagnostics"
	process_physics_priority = 50
	process_priority = 50
	_controller = get_parent()
	_parse_args()
	_adapter.ensure_loaded()
	_build_hud()
	_update_hud_visibility()


func _exit_tree() -> void:
	_restore_camera()
	_adapter.clear_all()
	if is_instance_valid(_side_cam):
		if _side_cam.get_parent() != null:
			_side_cam.get_parent().remove_child(_side_cam)
		_side_cam.queue_free()
	_side_cam = null
	if is_instance_valid(_ui_layer):
		if _ui_layer.get_parent() != null:
			_ui_layer.get_parent().remove_child(_ui_layer)
		_ui_layer.queue_free()
	_ui_layer = null


func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg == "--combat-debug-xray":
			xray_depth = true
		elif arg == "--combat-debug-trace":
			trace_enabled = true
		elif arg == "--combat-debug-hidden":
			overlay_visible = false
		elif arg.begins_with("--combat-debug-side="):
			var v := arg.get_slice("=", 1).to_lower()
			if v == "right":
				side_view = SideView.RIGHT
			elif v == "left":
				side_view = SideView.LEFT
		elif arg.begins_with("--combat-debug-hud="):
			var hv := arg.get_slice("=", 1).to_lower()
			if hv == "compact":
				hud_mode = HudMode.COMPACT
			elif hv == "off" or hv == "hidden":
				hud_mode = HudMode.HIDDEN
			else:
				hud_mode = HudMode.FULL
		elif arg.begins_with("--combat-debug-layers="):
			var raw := arg.get_slice("=", 1).to_lower()
			for k: String in LAYER_ORDER:
				layers[k] = false
			if raw == "all":
				for k: String in LAYER_ORDER:
					layers[k] = true
			elif raw != "none" and not raw.is_empty():
				for tok in raw.split(",", false):
					var key := tok.strip_edges()
					if layers.has(key):
						layers[key] = true


func set_layer(layer_name: String, enabled: bool) -> void:
	if layers.has(layer_name):
		layers[layer_name] = enabled
		_last_hud_tick = -1


func set_only_layer(layer_name: String) -> void:
	for k: String in LAYER_ORDER:
		layers[k] = (k == layer_name)
	_last_hud_tick = -1


func set_all_layers(enabled: bool) -> void:
	for k: String in LAYER_ORDER:
		layers[k] = enabled
	_last_hud_tick = -1


func set_side_view(mode: int) -> void:
	side_view = clampi(mode, SideView.OFF, SideView.LEFT)
	_last_hud_tick = -1
	if side_view == SideView.OFF:
		_restore_camera()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var kc: int = ke.keycode
	if kc == KEY_F11 or kc == KEY_BACKSLASH:
		_last_hud_tick = -1
		if ke.shift_pressed:
			hud_mode = (hud_mode + 1) % 3
			_update_hud_visibility()
		else:
			overlay_visible = not overlay_visible
			if not overlay_visible:
				_adapter.clear_all()
				_restore_camera()
			_update_hud_visibility()
		get_viewport().set_input_as_handled()
		return
	if kc == KEY_F12:
		_last_hud_tick = -1
		if ke.shift_pressed:
			xray_depth = not xray_depth
		else:
			side_view = (side_view + 1) % 3
			if side_view == SideView.OFF:
				_restore_camera()
		get_viewport().set_input_as_handled()
		return
	if ke.ctrl_pressed and not ke.alt_pressed:
		_last_hud_tick = -1
		match kc:
			KEY_F1:
				layers["weapon"] = not bool(layers["weapon"])
				get_viewport().set_input_as_handled()
			KEY_F2:
				layers["trail"] = not bool(layers["trail"])
				get_viewport().set_input_as_handled()
			KEY_F3:
				layers["contact"] = not bool(layers["contact"])
				get_viewport().set_input_as_handled()
			KEY_F4:
				layers["limits"] = not bool(layers["limits"])
				get_viewport().set_input_as_handled()
			KEY_F5:
				layers["body"] = not bool(layers["body"])
				get_viewport().set_input_as_handled()
			KEY_F6:
				var any_off := false
				for k: String in LAYER_ORDER:
					if not bool(layers[k]):
						any_off = true
						break
				set_all_layers(any_off)
				get_viewport().set_input_as_handled()


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_controller):
		return
	var leader: CharacterBody3D = _controller.leader_unit
	if not is_instance_valid(leader) or not leader.is_inside_tree():
		_snap.clear()
		return
	var combat: RefCounted = _controller._chieftain_combat
	var solid: RefCounted = combat.solid if combat != null else null
	var tick := Engine.get_physics_frames()

	var weapon_id: String = leader.get_equipped_weapon_id()
	if weapon_id.is_empty():
		weapon_id = "UNARMED"
	var spec := WeaponGeometry.spec_for(weapon_id)
	var k1j_on: bool = _controller.k1j_enabled == true
	var active: bool = solid != null and solid.any_active()
	var primary: int = solid.primary_side() if solid != null else 1

	if not active:
		_was_active = false
		_stroke_peak_speed = 0.0
		for s in 2:
			(_trails[s] as Array).clear()
	elif not _was_active:
		_was_active = true
		_stroke_peak_speed = 0.0
		for s in 2:
			(_trails[s] as Array).clear()

	# Sample active arms and compute truthful telemetry.
	var arms_data: Array[Dictionary] = []
	var max_speed := 0.0
	var max_hand_err := 0.0
	var max_pin_gap := 0.0
	var max_shaft_lag_deg := 0.0
	var any_at_limit := false
	var any_rock_closed := false
	var live_band := WeaponGeometry.StrengthBand.NONE
	var live_band_name := "NONE"
	var live_momentum := 0.0

	if solid != null and active:
		var sides := [1] if solid.two_handed else [0, 1]
		var level := WeaponGeometry.chieftain_level(leader, GameState)
		for side in sides:
			if not solid.arm_active[side] or not solid.world_ready[side]:
				continue
			var eff_id: String = solid.active_weapon_for_side(side)
			var eff_spec := WeaponGeometry.spec_for(eff_id)
			var grip: Vector3 = solid.world_grip[side]
			var tip: Vector3 = solid.world_tip[side]
			var butt: Vector3 = solid.world_butt[side]
			var speed: float = float(solid.stroke_speed[side])
			var head_vel: Vector3 = combat.swing_basis * (solid.tip_vel_local[side] as Vector3)
			var hand_vel: Vector3 = combat.swing_basis * (solid.hand_vel_local[side] as Vector3)
			var target_hand := grip
			var target_tip: Vector3 = solid.last_aim_world
			var shoulder := leader.global_position + Vector3.UP * 1.35
			var reach := float(eff_spec.get("arm_reach_m", 0.5))
			var at_limit := false
			var effort := 0.0
			var pin_gap := 0.0
			var shaft_lag_deg := 0.0
			var weapon_com := Vector3.INF
			var intended_dir := (tip - grip).normalized()
			var achieved_dir := (tip - grip).normalized()
			var hand_body_pos := grip
			var is_haft := false
			var is_fist := false

			var fist: RefCounted = solid.fists[side]
			var drive: RefCounted = solid.drive_for(side)
			if fist != null and is_instance_valid(fist.body):
				is_fist = true
				shoulder = fist.shoulder
				reach = fist.reach
				target_hand = fist.goal
				target_tip = fist.goal
				hand_body_pos = fist.body.global_position
				head_vel = fist.incident if fist.incident.length_squared() > 0.0001 else fist.body.linear_velocity
				hand_vel = fist.body.linear_velocity
				at_limit = fist.at_limit
				effort = fist.effort
			elif drive != null and is_instance_valid(drive.weapon) and is_instance_valid(drive.hand.body) and eff_id == weapon_id:
				is_haft = true
				shoulder = drive.hand.shoulder
				reach = drive.hand.reach
				target_hand = drive.hand.goal
				intended_dir = drive.aim.normalized()
				achieved_dir = drive.weapon.global_basis.y.normalized()
				var tip_ahead := float(eff_spec.tip_ahead_m) - float(solid.grip_slide)
				target_tip = target_hand + intended_dir * tip_ahead
				hand_body_pos = drive.hand.body.global_position
				head_vel = drive.velocity_at(tip)
				hand_vel = drive.hand.body.linear_velocity
				weapon_com = drive.weapon.to_global(drive.weapon.center_of_mass)
				at_limit = drive.hand.at_limit
				effort = drive.hand.effort
				pin_gap = hand_body_pos.distance_to(grip)
				if intended_dir.is_normalized() and achieved_dir.is_normalized():
					shaft_lag_deg = rad_to_deg(achieved_dir.angle_to(intended_dir))

			var hand_err := target_hand.distance_to(hand_body_pos)
			max_speed = maxf(max_speed, speed)
			max_hand_err = maxf(max_hand_err, hand_err)
			max_pin_gap = maxf(max_pin_gap, pin_gap)
			max_shaft_lag_deg = maxf(max_shaft_lag_deg, shaft_lag_deg)
			any_at_limit = any_at_limit or at_limit
			any_rock_closed = any_rock_closed or bool(solid.stroke_closed_rock[side])

			var ev := WeaponGeometry.evaluate_impact(eff_id, speed, solid.two_handed, solid.thrust_held, solid.stroke_supply[side], level)
			var b_val: int = int(ev.get("band", WeaponGeometry.StrengthBand.NONE))
			if b_val >= live_band:
				live_band = b_val
				live_band_name = str(ev.get("band_name", "NONE"))
				live_momentum = float(ev.get("momentum", 0.0))

			var phase_arm := _classify_phase(solid, combat, tick, speed, side)
			var trail: Array = _trails[side]
			if trail.is_empty() or (trail[-1]["pos"] as Vector3).distance_squared_to(tip) > 0.00008:
				trail.append({"pos": tip, "phase": phase_arm, "tick": tick})
				while trail.size() > TRAIL_MAX_POINTS:
					trail.pop_front()

			arms_data.append({
				"side": side,
				"weapon_id": eff_id,
				"is_fist": is_fist,
				"is_haft": is_haft,
				"shoulder": shoulder,
				"reach": reach,
				"at_limit": at_limit,
				"effort": effort,
				"grip": grip,
				"support_grip": solid.world_grip[0] if solid.two_handed else Vector3.INF,
				"hand_body": hand_body_pos,
				"tip": tip,
				"butt": butt,
				"weapon_com": weapon_com,
				"target_hand": target_hand,
				"target_tip": target_tip,
				"intended_dir": intended_dir,
				"achieved_dir": achieved_dir,
				"head_vel": head_vel,
				"hand_vel": hand_vel,
				"speed": speed,
				"hand_err": hand_err,
				"pin_gap": pin_gap,
				"shaft_lag_deg": shaft_lag_deg,
				"head_radius": float(eff_spec.get("head_radius", 0.05)),
				"haft_radius": float(eff_spec.get("haft_radius", 0.025)),
				"phase": phase_arm,
			})

	_stroke_peak_speed = maxf(_stroke_peak_speed, max_speed)

	# Record fresh contact / block events once per contact tick.
	if solid != null and solid.last_contact_tick > _last_seen_contact_tick and solid.last_stop_kind != "":
		_last_seen_contact_tick = solid.last_contact_tick
		var tip_at: Vector3 = solid.world_tip[primary] if solid.world_ready[primary] else solid.last_stop_point
		_events.append({
			"point": solid.last_stop_point,
			"normal": solid.last_stop_normal,
			"kind": solid.last_stop_kind,
			"part": solid.last_part,
			"pen_m": solid.last_penetration_m,
			"tick": solid.last_contact_tick,
			"tip": tip_at,
			"intended": solid.last_aim_world,
		})
	for i in range(_events.size() - 1, -1, -1):
		if tick - int(_events[i]["tick"]) > CONTACT_MARKER_TICKS:
			_events.remove_at(i)

	var overall_phase := "IDLE"
	if not arms_data.is_empty():
		overall_phase = str(arms_data[0]["phase"])
		for ad in arms_data:
			var p_str: String = str(ad["phase"])
			if p_str in ["CONTACT", "BLOCKED", "HITSTOP"]:
				overall_phase = p_str
				break

	var pb: Node = leader.get("_physical_body")
	var pb_valid: bool = is_instance_valid(pb) and pb.built == true
	var max_joint_gap := 0.0
	var max_skel_offset := float(_snap.get("body_align_mm", 0.0)) * 0.001
	if pb_valid:
		max_joint_gap = _measure_body_gap(pb)

	var wall_blocked := leader.is_on_wall()
	var wall_normal := leader.get_wall_normal() if wall_blocked else Vector3.ZERO

	_snap = {
		"tick": tick,
		"weapon_id": weapon_id,
		"k1j": k1j_on,
		"two_handed": solid != null and solid.two_handed,
		"thrust": solid != null and solid.thrust_held,
		"grip_slide": float(solid.grip_slide) if solid != null else 0.0,
		"active": active,
		"phase": overall_phase,
		"speed": max_speed,
		"peak_speed": _stroke_peak_speed,
		"live_band": live_band_name,
		"live_momentum": live_momentum,
		"last_band": solid.last_band_name if solid != null else "NONE",
		"last_contact_speed": float(solid.last_head_speed) if solid != null else 0.0,
		"last_stop_kind": solid.last_stop_kind if solid != null else "",
		"last_part": solid.last_part if solid != null else "",
		"last_landing": solid.last_landing if solid != null else "",
		"last_pen_mm": (float(solid.last_penetration_m) * 1000.0) if solid != null else 0.0,
		"last_damage": float(solid.last_damage) if solid != null else 0.0,
		"hit_count": int(solid.hit_count) if solid != null else 0,
		"glance_count": int(solid.glance_count) if solid != null else 0,
		"wall_stops": int(solid.wall_stop_count) if solid != null else 0,
		"shield_stops": int(solid.shield_stop_count) if solid != null else 0,
		"contact_recent": solid != null and solid.last_contact_tick >= 0 and (tick - solid.last_contact_tick) <= 12,
		"stamina": float(combat.stamina) if combat != null else 0.0,
		"arm_strength": float(_controller._physical_chief.arm_strength) if _controller._physical_chief != null else 1.0,
		"hitstop": float(combat.hitstop_remaining) if combat != null else 0.0,
		"hand_err_mm": max_hand_err * 1000.0,
		"pin_gap_mm": max_pin_gap * 1000.0,
		"shaft_lag_deg": max_shaft_lag_deg,
		"at_limit": any_at_limit,
		"rock_closed": any_rock_closed,
		"wall_blocked": wall_blocked,
		"wall_normal": wall_normal,
		"leader_pos": leader.global_position,
		"tier_a_npcs": GameState.physical_tiers.active_tier_a_count() if GameState.physical_tiers != null else 0,
		"body_gap_mm": max_joint_gap * 1000.0,
		"body_max_stretch_mm": (float(pb.max_stretch) * 1000.0) if pb_valid else 0.0,
		"body_align_mm": max_skel_offset * 1000.0,
		"body_blowups": int(pb.blowups) if pb_valid else 0,
		"arms": arms_data,
		"first_person": _controller.is_first_person == true,
	}

	if trace_enabled and active:
		print("DIAG_TRACE %s" % JSON.stringify({
			"tick": tick,
			"weapon": weapon_id,
			"phase": overall_phase,
			"speed": snappedf(max_speed, 0.001),
			"band": live_band_name,
			"last_band": _snap["last_band"],
			"dmg": snappedf(float(_snap["last_damage"]), 0.001),
			"hits": _snap["hit_count"],
			"stop": _snap["last_stop_kind"],
			"part": _snap["last_part"],
			"stamina": snappedf(float(_snap["stamina"]), 0.01),
			"err_mm": snappedf(max_hand_err * 1000.0, 0.1),
			"lag_deg": snappedf(max_shaft_lag_deg, 0.1),
		}))


func _classify_phase(solid: RefCounted, combat: RefCounted, tick: int, speed: float, side: int) -> String:
	if solid.last_contact_tick == tick and not solid.last_stop_kind.is_empty():
		if solid.last_stop_kind in ["ROCK", "SHIELD", "GUARD", "PARRY", "GLANCE"]:
			return "BLOCKED"
		return "CONTACT"
	if combat.hitstop_remaining > 0.0:
		return "HITSTOP"
	if solid.last_contact_tick >= 0 and (tick - solid.last_contact_tick) <= 2:
		if solid.last_stop_kind in ["ROCK", "SHIELD", "GUARD", "PARRY", "GLANCE"]:
			return "BLOCKED"
		if not solid.last_stop_kind.is_empty():
			return "CONTACT"
	if solid.stroke_closed_rock[side]:
		return "BLOCKED"
	var drag_age: int = tick - int(solid.last_drag_tick) if int(solid.last_drag_tick) >= 0 else 999
	if drag_age <= 1:
		return "THRUST" if solid.thrust_held else "INPUT"
	if speed >= 0.85:
		return "FOLLOW-THROUGH"
	return "GUARD"


func _process(_delta: float) -> void:
	if not is_instance_valid(_controller) or _snap.is_empty():
		return
	if not overlay_visible:
		return
	var leader: CharacterBody3D = _controller.leader_unit
	if is_instance_valid(leader):
		var pb: Node = leader.get("_physical_body")
		if is_instance_valid(pb) and pb.built == true:
			var metrics := _measure_body(pb)
			_snap["body_gap_mm"] = float(metrics["max_gap"]) * 1000.0
			_snap["body_align_mm"] = float(metrics["max_align"]) * 1000.0
	_update_side_view_camera()
	if _adapter.available():
		_draw_all_layers()
	_refresh_hud_text()


func _draw_all_layers() -> void:
	var no_depth := xray_depth
	var arms: Array = _snap.get("arms", [])
	var is_fp: bool = _snap.get("first_person", false) == true
	var scale_t := 0.65 if is_fp else 1.0

	if bool(layers["weapon"]):
		_draw_weapon_layer(arms, scale_t, no_depth)
	if bool(layers["trail"]):
		_draw_trail_layer(arms, scale_t, no_depth)
	if bool(layers["contact"]):
		_draw_contact_layer(arms, scale_t, no_depth)
	if bool(layers["limits"]):
		_draw_limits_layer(arms, scale_t, no_depth)
	if bool(layers["body"]):
		_draw_body_layer(no_depth)


func _draw_weapon_layer(arms: Array, scale_t: float, no_depth: bool) -> void:
	for ad: Dictionary in arms:
		var grip: Vector3 = ad["grip"]
		var hand_body: Vector3 = ad["hand_body"]
		var tip: Vector3 = ad["tip"]
		var butt: Vector3 = ad["butt"]
		var target_hand: Vector3 = ad["target_hand"]
		var target_tip: Vector3 = ad["target_tip"]
		var phase: String = str(ad["phase"])

		# 1. Mouse-driven target position (yellow sphere + intended shaft ghost).
		_adapter.draw_sphere(target_hand, 0.032 * scale_t, COL_TARGET, 0.008 * scale_t, no_depth)
		if bool(ad["is_haft"]):
			_adapter.draw_sphere(target_tip, 0.026 * scale_t, COL_TARGET, 0.007 * scale_t, no_depth)
			_adapter.draw_line(target_hand, target_tip, Color(COL_TARGET, 0.65), 0.006 * scale_t, no_depth)

		# 2. Actual physical hand & grip position (emerald green).
		_adapter.draw_sphere(grip, 0.036 * scale_t, COL_HAND, 0.009 * scale_t, no_depth)
		if hand_body.distance_squared_to(grip) > 0.000016:
			_adapter.draw_sphere(hand_body, 0.024 * scale_t, Color("7cffb2"), 0.007 * scale_t, no_depth)
		var sup: Vector3 = ad["support_grip"]
		if sup.is_finite():
			_adapter.draw_sphere(sup, 0.030 * scale_t, COL_HAND, 0.008 * scale_t, no_depth)

		# 3. Achieved weapon shaft / fist head & centre of mass.
		var shaft_col := COL_TRAIL_FOLLOW if phase == "FOLLOW-THROUGH" else COL_SHAFT
		if bool(ad["is_haft"]):
			_adapter.draw_line(butt, tip, shaft_col, 0.011 * scale_t, no_depth)
			_adapter.draw_sphere(tip, float(ad["head_radius"]) * 0.65, shaft_col, 0.007 * scale_t, no_depth)
			var com: Vector3 = ad["weapon_com"]
			if com.is_finite():
				_adapter.draw_sphere(com, 0.024 * scale_t, Color("a8d8ff"), 0.007 * scale_t, no_depth)
		else:
			_adapter.draw_sphere(tip, float(ad["head_radius"]) * 0.85, shaft_col, 0.008 * scale_t, no_depth)

		# 4. Intended vs achieved movement vector (orange-gold bridge).
		if hand_body.distance_to(target_hand) > 0.015:
			_adapter.draw_arrow(hand_body, target_hand, COL_INTENDED, 0.045 * scale_t, 0.009 * scale_t, no_depth)
		if bool(ad["is_haft"]) and tip.distance_to(target_tip) > 0.025:
			_adapter.draw_line(tip, target_tip, Color(COL_INTENDED, 0.7), 0.007 * scale_t, no_depth)


func _draw_trail_layer(arms: Array, scale_t: float, no_depth: bool) -> void:
	for s in 2:
		var trail: Array = _trails[s]
		if trail.size() >= 2:
			for i in range(1, trail.size()):
				var a: Vector3 = trail[i - 1]["pos"]
				var b: Vector3 = trail[i]["pos"]
				var ph: String = str(trail[i]["phase"])
				var col := COL_TRAIL_INPUT
				if ph == "FOLLOW-THROUGH":
					col = COL_TRAIL_FOLLOW
				elif ph == "GUARD":
					col = COL_TRAIL_GUARD
				elif ph in ["CONTACT", "HITSTOP"]:
					col = COL_CONTACT
				elif ph == "BLOCKED":
					col = COL_BLOCK
				var frac := float(i) / float(trail.size())
				var thick := lerpf(0.004, 0.014, frac) * scale_t
				_adapter.draw_line(a, b, col, thick, no_depth)

	for ad: Dictionary in arms:
		var tip: Vector3 = ad["tip"]
		var grip: Vector3 = ad["grip"]
		var head_vel: Vector3 = ad["head_vel"]
		var hand_vel: Vector3 = ad["hand_vel"]
		if head_vel.length() > 0.25:
			var vel_end := tip + head_vel * TRAIL_VEL_SCALE
			_adapter.draw_arrow(tip, vel_end, COL_VELOCITY, 0.065 * scale_t, 0.013 * scale_t, no_depth)
		if bool(ad["is_haft"]) and hand_vel.length() > 0.25:
			var h_end := grip + hand_vel * TRAIL_VEL_SCALE
			_adapter.draw_arrow(grip, h_end, COL_HAND_VEL, 0.045 * scale_t, 0.009 * scale_t, no_depth)


func _draw_contact_layer(arms: Array, scale_t: float, no_depth: bool) -> void:
	var tick: int = int(_snap.get("tick", 0))
	for ev: Dictionary in _events:
		var age := tick - int(ev["tick"])
		var fade := clampf(1.0 - float(age) / float(CONTACT_MARKER_TICKS), 0.2, 1.0)
		var pt: Vector3 = ev["point"]
		var n: Vector3 = ev["normal"]
		var kind: String = str(ev["kind"])
		var blocked := kind in ["ROCK", "SHIELD", "GUARD", "PARRY", "GLANCE"]
		var col := COL_BLOCK if blocked else COL_CONTACT
		_adapter.draw_sphere(pt, 0.045 * scale_t * (0.7 + 0.3 * fade), col, 0.010 * scale_t, true)
		if n.length_squared() > 0.01:
			var n_dir := n.normalized()
			_adapter.draw_arrow(pt, pt + n_dir * (0.34 * scale_t), col, 0.070 * scale_t, 0.013 * scale_t, true)
			_adapter.draw_circle(pt, n_dir, 0.095 * scale_t, col, 16, 0.007 * scale_t, no_depth)
		if blocked:
			var intended: Vector3 = ev["intended"]
			var tip_at: Vector3 = ev["tip"]
			if intended.is_finite() and tip_at.distance_to(intended) > 0.03:
				_adapter.draw_line(tip_at, intended, COL_BLOCK, 0.009 * scale_t, true)

	# Active blocked capsule wall (on-foot movement blocked against world/cave rock).
	if bool(_snap.get("wall_blocked", false)):
		var wn: Vector3 = _snap["wall_normal"]
		var lp: Vector3 = _snap["leader_pos"] + Vector3.UP * 0.95
		if wn.length_squared() > 0.01:
			_adapter.draw_arrow(lp, lp + wn.normalized() * 0.45, COL_BLOCK, 0.08, 0.013, true)

	# Show active closed-rock state on currently held arms.
	for ad: Dictionary in arms:
		if str(ad["phase"]) == "BLOCKED":
			_adapter.draw_sphere(ad["tip"], 0.055 * scale_t, COL_BLOCK, 0.010 * scale_t, true)


func _draw_limits_layer(arms: Array, scale_t: float, no_depth: bool) -> void:
	for ad: Dictionary in arms:
		var shoulder: Vector3 = ad["shoulder"]
		var reach: float = float(ad["reach"])
		var hand_body: Vector3 = ad["hand_body"]
		var grip: Vector3 = ad["grip"]
		var at_limit: bool = bool(ad["at_limit"])
		var lim_col := COL_LIMIT_HIT if at_limit else COL_LIMIT

		# Shoulder origin & arm reach boundary ring (skip full horizontal circle in FP to keep view clear).
		var is_fp: bool = _snap.get("first_person", false) == true
		_adapter.draw_sphere(shoulder, 0.022 * scale_t, lim_col, 0.0, no_depth)
		var arm_vec := hand_body - shoulder
		var arm_dist := arm_vec.length()
		var ratio := arm_dist / maxf(reach, 0.01)
		_adapter.draw_line(shoulder, hand_body, lim_col if ratio > 0.88 else Color(lim_col, 0.5), 0.0, no_depth)
		if ratio > 0.72 or at_limit:
			if not is_fp:
				var plane_n := Vector3.UP
				_adapter.draw_circle(shoulder, plane_n, reach, lim_col, 24, 0.010 if at_limit else 0.0, no_depth)
			if at_limit and arm_dist > 0.01:
				var limit_pt := shoulder + arm_vec.normalized() * reach
				_adapter.draw_sphere(limit_pt, 0.042 * scale_t, COL_LIMIT_HIT, 0.010, true)

		# Hand-to-pin separation error (haft joint stretch).
		if bool(ad["is_haft"]) and float(ad["pin_gap"]) > 0.003:
			var g_col := COL_LIMIT_HIT if float(ad["pin_gap"]) > 0.015 else COL_INTENDED
			_adapter.draw_line(hand_body, grip, g_col, 0.012 * scale_t, true)

		# Angular lag arc between achieved shaft and intended aim.
		if bool(ad["is_haft"]) and float(ad["shaft_lag_deg"]) > 3.0:
			var a_dir: Vector3 = ad["achieved_dir"]
			var i_dir: Vector3 = ad["intended_dir"]
			var cross := a_dir.cross(i_dir)
			if cross.length_squared() > 0.0001:
				var ortho := cross.normalized().cross(a_dir).normalized()
				var ang := a_dir.angle_to(i_dir)
				_adapter.draw_arc(grip, a_dir, ortho, 0.34 * scale_t, 0.0, ang, COL_INTENDED, 12, 0.009 * scale_t, no_depth)

	# Highlight any physical body joint gaps > 4 mm or active muscle slack on Chieftain.
	var leader: CharacterBody3D = _controller.leader_unit
	if is_instance_valid(leader):
		var pb: Node = leader.get("_physical_body")
		if is_instance_valid(pb) and pb.built == true:
			_draw_body_limit_errors(pb, no_depth)


func _draw_body_limit_errors(pb: Node, no_depth: bool) -> void:
	for i in range(1, pb.parts.size()):
		var par: int = pb.parent_of[i]
		if par < 0:
			continue
		var p_anchor: Vector3 = pb.parts[par].global_transform * (pb.anchor_parent[i] as Vector3)
		var c_anchor: Vector3 = pb.parts[i].global_transform * (pb.anchor_child[i] as Vector3)
		var gap := p_anchor.distance_to(c_anchor)
		if gap > 0.004:
			var col := COL_LIMIT_HIT if gap > 0.020 else COL_INTENDED
			_adapter.draw_line(p_anchor, c_anchor, col, 0.012, true)
			_adapter.draw_sphere(c_anchor, 0.022, col, 0.008, true)
		var sl: float = float(pb.slack[i])
		if sl > 0.05:
			_adapter.draw_sphere(c_anchor, 0.025 + sl * 0.03, COL_SLACK, 0.008, no_depth)


func _draw_body_layer(no_depth: bool) -> void:
	var leader: CharacterBody3D = _controller.leader_unit
	var leader_pos := leader.global_position if is_instance_valid(leader) else Vector3.ZERO
	var is_fp: bool = _controller.is_first_person == true

	# 1. Chieftain physical body (skip head/upper torso capsules right in front of FP camera so view stays clear).
	if is_instance_valid(leader):
		var pb: Node = leader.get("_physical_body")
		if is_instance_valid(pb) and pb.built == true:
			_draw_physical_body(pb, COL_BODY_CHIEF, is_fp, no_depth)
		_draw_chieftain_constraints(leader, no_depth)

	# 2. Active Tier A NPCs within BODY_DIAG_RADIUS_M.
	if GameState.physical_tiers != null:
		var drawn := 0
		for u in GameState.physical_tiers.active_units:
			if drawn >= MAX_DIAG_NPCS:
				break
			if not is_instance_valid(u) or u == leader:
				continue
			if u.global_position.distance_to(leader_pos) > BODY_DIAG_RADIUS_M:
				continue
			var npb: Node = u.get("_physical_body")
			if is_instance_valid(npb) and npb.built == true:
				_draw_physical_body(npb, COL_BODY_NPC, false, no_depth)
				_draw_shield_box(u, no_depth)
				drawn += 1


func _draw_physical_body(pb: Node, base_col: Color, skip_near_fp: bool, no_depth: bool) -> void:
	var sk: Skeleton3D = pb.skeleton
	var has_sk := is_instance_valid(sk) and sk.is_inside_tree()
	var sk_xf := sk.global_transform if has_sk else Transform3D.IDENTITY
	var count: int = pb.parts.size()

	for i in count:
		if skip_near_fp and (i == pb._i_head or i == pb._i_chest):
			continue
		var part: RigidBody3D = pb.parts[i]
		if not is_instance_valid(part):
			continue
		var xf := part.global_transform
		var a: Vector3 = xf * (pb.anchor_child[i] as Vector3)
		var b: Vector3 = xf * (pb.tail_local[i] as Vector3)
		var r: float = float(pb.part_radius[i])
		var sl: float = float(pb.slack[i])
		var cap_col := base_col.lerp(COL_SLACK, clampf(sl, 0.0, 1.0))

		# Collision capsule shape (slight +10 mm visual clearance so wireframe stays visible on mesh surface).
		_adapter.draw_capsule_ab(a, b, r + 0.010, cap_col, 0.0, no_depth)

		# Joint connection & ConeTwist constraint axis.
		var par: int = pb.parent_of[i]
		if par >= 0 and is_instance_valid(pb.parts[par]):
			var p_xf: Transform3D = pb.parts[par].global_transform
			var p_anchor: Vector3 = p_xf * (pb.anchor_parent[i] as Vector3)
			var is_motor: bool = pb.motor_of[i] != null
			var j_col := COL_JOINT if is_motor else Color("8aa6c1")
			_adapter.draw_sphere(p_anchor, 0.020, j_col, 0.0, true)
			if p_anchor.distance_to(a) > 0.003:
				_adapter.draw_line(p_anchor, a, COL_LIMIT_HIT if p_anchor.distance_to(a) > 0.018 else COL_INTENDED, 0.009, true)
			# Draw parent constraint axis & swing cone ring for arms/head/chest.
			if is_motor:
				var j_rot: Quaternion = p_xf.basis.get_rotation_quaternion() * (pb.joint_in_parent[i] as Quaternion)
				var swing_axis := (j_rot * Vector3.RIGHT).normalized()
				var span_rad: float = float((pb.joint_span[i] as Vector2).x)
				var cone_len := 0.12
				var cone_r := sin(minf(span_rad * 0.5, 1.15)) * cone_len
				_adapter.draw_line(p_anchor, p_anchor + swing_axis * cone_len, Color(j_col, 0.65), 0.005, no_depth)
				_adapter.draw_circle(p_anchor + swing_axis * (cos(minf(span_rad * 0.5, 1.15)) * cone_len), swing_axis, cone_r, Color(COL_LIMIT, 0.55), 14, 0.005, no_depth)

		# Skeleton vs physical body alignment comparison.
		if has_sk:
			var bone_idx: int = int(pb.bone_of[i])
			if bone_idx >= 0:
				var sk_pos := sk_xf * sk.get_bone_global_pose(bone_idx).origin
				if sk_pos.distance_to(xf.origin) > 0.006:
					_adapter.draw_line(sk_pos, xf.origin, COL_ALIGN, 0.008, no_depth)

		# Limb velocity vector (draw when moving meaningfully).
		var lv := part.linear_velocity
		if lv.length() > 0.45:
			var com_w: Vector3 = xf * (pb.com_local[i] as Vector3)
			_adapter.draw_arrow(com_w, com_w + lv * BODY_VEL_SCALE, COL_VELOCITY, 0.045, 0.008, no_depth)

	# Core CoM and CoM velocity.
	var com_pos: Vector3 = pb._last_com_pos
	var com_vel: Vector3 = pb._last_com_vel
	if com_pos != Vector3.ZERO:
		_adapter.draw_sphere(com_pos, 0.036, COL_TARGET, 0.008, true)
		if com_vel.length() > 0.15:
			_adapter.draw_arrow(com_pos, com_pos + com_vel * 0.18, COL_HAND, 0.06, 0.011, true)
	# Active catch-up step foot target.
	if int(pb._step_side) >= 0:
		var sp: Vector3 = pb._step_pos
		_adapter.draw_sphere(sp, 0.045, COL_INTENDED, 0.009, no_depth)


func _draw_chieftain_constraints(leader: CharacterBody3D, no_depth: bool) -> void:
	var pc_chief: RefCounted = _controller._physical_chief
	if pc_chief == null:
		return
	var pb: Node = leader.get("_physical_body")
	if not is_instance_valid(pb) or pb.built != true:
		return
	for side in 2:
		if pc_chief.holding(side):
			var g: Dictionary = pc_chief.grips[side]
			var hand_pos: Vector3 = pb.hand_l_world_transform().origin if side == 0 else pb.hand_r_world_transform().origin
			if g.get("kind") != "item" and is_instance_valid(g.get("part")):
				var part: RigidBody3D = g["part"]
				var pt := part.to_global(g["local"] as Vector3)
				_adapter.draw_line(hand_pos, pt, COL_LIMIT_HIT, 0.012, true)
				_adapter.draw_sphere(pt, 0.035, COL_LIMIT_HIT, 0.009, true)
	if pc_chief.kicking():
		_adapter.draw_sphere(pc_chief.foot_goal, 0.05, COL_TARGET, 0.010, no_depth)


func _draw_shield_box(unit: Node3D, no_depth: bool) -> void:
	if unit.get("knocked_down") == true or not TacticalCombat.has_shield(unit):
		return
	var rig: Node = unit.get("_skinned_trial")
	if rig == null or not (rig.get("_skeleton") is Skeleton3D):
		return
	var sk: Skeleton3D = rig.get("_skeleton")
	var slot := sk.get_node_or_null("Offhand") as Node3D
	if slot == null or not slot.visible:
		return
	for node in slot.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null:
			continue
		var aabb := mi.get_aabb()
		var center_local := aabb.get_center()
		var sz := aabb.size
		var xf := mi.global_transform * Transform3D(Basis.from_scale(sz), center_local)
		_adapter.draw_box_xf(xf, COL_BLOCK, true, 0.008, no_depth)
		break


func _measure_body_gap(pb: Node) -> float:
	var max_gap := 0.0
	for i in range(1, pb.parts.size()):
		var part: RigidBody3D = pb.parts[i]
		var par: int = pb.parent_of[i]
		if par >= 0 and is_instance_valid(part) and is_instance_valid(pb.parts[par]):
			var p_anchor: Vector3 = pb.parts[par].global_transform * (pb.anchor_parent[i] as Vector3)
			var c_anchor: Vector3 = part.global_transform * (pb.anchor_child[i] as Vector3)
			max_gap = maxf(max_gap, p_anchor.distance_to(c_anchor))
	return max_gap


func _measure_body(pb: Node) -> Dictionary:
	var max_gap := 0.0
	var max_align := 0.0
	var sk: Skeleton3D = pb.skeleton
	var has_sk := is_instance_valid(sk) and sk.is_inside_tree()
	var sk_xf := sk.global_transform if has_sk else Transform3D.IDENTITY
	for i in pb.parts.size():
		var part: RigidBody3D = pb.parts[i]
		if not is_instance_valid(part):
			continue
		var xf := part.global_transform
		var par: int = pb.parent_of[i]
		if par >= 0 and is_instance_valid(pb.parts[par]):
			var p_anchor: Vector3 = pb.parts[par].global_transform * (pb.anchor_parent[i] as Vector3)
			var c_anchor: Vector3 = xf * (pb.anchor_child[i] as Vector3)
			max_gap = maxf(max_gap, p_anchor.distance_to(c_anchor))
		if has_sk:
			var bone_idx: int = int(pb.bone_of[i])
			if bone_idx >= 0:
				var sk_pos := sk_xf * sk.get_bone_global_pose(bone_idx).origin
				max_align = maxf(max_align, sk_pos.distance_to(xf.origin))
	return {"max_gap": max_gap, "max_align": max_align}


func _update_side_view_camera() -> void:
	if side_view == SideView.OFF or _controller.is_first_person == true:
		_restore_camera()
		return
	var leader: CharacterBody3D = _controller.leader_unit
	if not is_instance_valid(leader):
		_restore_camera()
		return
	if not is_instance_valid(_side_cam):
		_side_cam = Camera3D.new()
		_side_cam.name = "CombatDebugSideCamera"
		_side_cam.fov = 48.0
		_side_cam.near = 0.05
		_side_cam.far = 400.0
		get_tree().root.add_child(_side_cam)
	var yaw_r := deg_to_rad(float(_controller.cam_yaw))
	var fwd := Vector3(-sin(yaw_r), 0.0, -cos(yaw_r))
	var right := Vector3(cos(yaw_r), 0.0, -sin(yaw_r))
	var side_sign := 1.0 if side_view == SideView.RIGHT else -1.0
	var focus := leader.global_position + Vector3.UP * 1.08 + fwd * 0.42
	# If a nearby combatant/partner stands in front, centre slightly between both for clear before/contact framing.
	if GameState.spatial_index != null:
		var best_d := 3.6
		var partner: Node3D = null
		for u in GameState.spatial_index.query_units_in_radius(leader.global_position, 3.6):
			if u != leader and is_instance_valid(u) and not u.is_dead:
				var d := leader.global_position.distance_to(u.global_position)
				if d < best_d:
					best_d = d
					partner = u
		if partner != null:
			focus = leader.global_position.lerp(partner.global_position, 0.45) + Vector3.UP * 1.05
	# Shift framing slightly toward camera-right so both adult fighters sit cleanly left of the HUD panel.
	var cam_right := fwd * side_sign
	var framed_focus := focus + cam_right * 0.42
	var cam_pos := framed_focus + right * (2.95 * side_sign) + Vector3.UP * 0.22 - fwd * 0.08
	_side_cam.global_position = cam_pos
	_side_cam.look_at(framed_focus, Vector3.UP)
	if not _side_cam.current:
		_side_cam.current = true


func _restore_camera() -> void:
	if is_instance_valid(_side_cam) and _side_cam.current:
		_side_cam.current = false
		if is_instance_valid(_controller) and is_instance_valid(_controller.camera):
			_controller.camera.current = true


func _build_hud() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "CombatDiagnosticsLayer"
	_ui_layer.layer = 50
	add_child(_ui_layer)

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.offset_top = 104.0
	_panel.offset_right = -18.0
	_panel.custom_minimum_size = Vector2(332.0, 0.0)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.06, 0.84)
	style.border_color = Color(0.84, 0.69, 0.43, 0.65)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	_panel.add_theme_stylebox_override("panel", style)
	_ui_layer.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 5)
	_panel.add_child(vbox)

	_title_lbl = _make_label(13, Color("ffd791"))
	vbox.add_child(_title_lbl)

	_telemetry_lbl = _make_label(12, Color("f3efe6"))
	vbox.add_child(_telemetry_lbl)

	_layers_lbl = _make_label(11, Color("b9d7ea"))
	vbox.add_child(_layers_lbl)

	_legend_box = VBoxContainer.new()
	_legend_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend_box.add_theme_constant_override("separation", 2)
	vbox.add_child(_legend_box)
	_populate_legend()

	_keys_lbl = _make_label(10, Color("bfb6a4"))
	_keys_lbl.text = "F11 / \\ Overlay  |  Shift+F11 HUD  |  F12 Side  |  Shift+F12 X-Ray\nCtrl+F1..F5 Layers  |  Ctrl+F6 All Layers"
	vbox.add_child(_keys_lbl)


func _make_label(font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 2)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	return l


func _populate_legend() -> void:
	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend_box.add_child(sep)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 2)
	_legend_box.add_child(grid)

	var items := [
		[COL_TARGET, "Mouse Target"],
		[COL_HAND, "Physical Hand/Grip"],
		[COL_TRAIL_INPUT, "Trail (Input)"],
		[COL_TRAIL_FOLLOW, "Trail (Follow-Thru)"],
		[COL_VELOCITY, "Head Velocity"],
		[COL_INTENDED, "Intended->Achieved"],
		[COL_CONTACT, "Contact & Normal"],
		[COL_BLOCK, "Blocked / Shield"],
		[COL_LIMIT, "Reach / Joint Limit"],
		[COL_BODY_CHIEF, "Physical Capsules"],
		[COL_ALIGN, "Skel-Body Offset"],
		[COL_JOINT, "Joints / Slack"],
	]
	for item: Array in items:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 5)
		var swatch := ColorRect.new()
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.color = item[0]
		swatch.custom_minimum_size = Vector2(10, 10)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)
		var lbl := _make_label(11, Color("e8e2d5"))
		lbl.text = str(item[1])
		row.add_child(lbl)
		grid.add_child(row)


func _update_hud_visibility() -> void:
	if not is_instance_valid(_panel):
		return
	_panel.visible = overlay_visible and hud_mode != HudMode.HIDDEN
	if is_instance_valid(_legend_box):
		_legend_box.visible = (hud_mode == HudMode.FULL)
	if is_instance_valid(_keys_lbl):
		_keys_lbl.visible = (hud_mode == HudMode.FULL)


func _refresh_hud_text() -> void:
	if not is_instance_valid(_panel) or not _panel.visible:
		return
	var cur_tick: int = int(_snap.get("tick", -1))
	if cur_tick == _last_hud_tick:
		return
	_last_hud_tick = cur_tick
	var hud_node: Node = GameState.hud_controller
	if is_instance_valid(hud_node):
		var tb: Variant = hud_node.get("_top_bar")
		if tb is Control and (tb as Control).visible:
			var clear_top := (tb as Control).get_global_rect().end.y + 10.0
			if absf(_panel.offset_top - clear_top) > 1.0:
				_panel.offset_top = maxf(104.0, clear_top)
	var drive_str := "K1j" if bool(_snap["k1j"]) else "Legacy"
	var view_str := "FP" if bool(_snap["first_person"]) else ("Side-R" if side_view == SideView.RIGHT else ("Side-L" if side_view == SideView.LEFT else "TP"))
	var depth_str := "X-Ray" if xray_depth else "Depth"
	_title_lbl.text = "COMBAT DIAGNOSTICS  [%s | %s | %s | %s]" % [_adapter.backend_status(), drive_str, view_str, depth_str]

	var grip_tag := "2H" if bool(_snap["two_handed"]) else "1H"
	if float(_snap["grip_slide"]) > 0.01:
		grip_tag += " choke %.0fcm" % (float(_snap["grip_slide"]) * 100.0)
	var stop_str: String = str(_snap["last_stop_kind"])
	if stop_str.is_empty():
		stop_str = "CLEAR"
	else:
		var part_s: String = str(_snap["last_part"])
		var land_s: String = str(_snap["last_landing"])
		if not part_s.is_empty():
			stop_str += " (%s%s)" % [part_s, ("/" + land_s) if not land_s.is_empty() else ""]
		stop_str += " pen %.1fmm" % float(_snap["last_pen_mm"])

	if hud_mode == HudMode.COMPACT:
		_telemetry_lbl.text = "%s (%s) | %s | %.2f m/s (pk %.2f) | Band %s\nContact: %s | Dmg %.1f | Stam %.0f | Tick %d" % [
			str(_snap["weapon_id"]), grip_tag, str(_snap["phase"]),
			float(_snap["speed"]), float(_snap["peak_speed"]), str(_snap["live_band"]),
			stop_str, float(_snap["last_damage"]), float(_snap["stamina"]), int(_snap["tick"])
		]
		_layers_lbl.visible = false
	else:
		_layers_lbl.visible = true
		var lines := PackedStringArray([
			"Weapon:   %s (%s)%s" % [str(_snap["weapon_id"]), grip_tag, " [THRUST]" if bool(_snap["thrust"]) else ""],
			"Phase:    %s%s" % [str(_snap["phase"]), "  [REACH LIMIT]" if bool(_snap["at_limit"]) else ""],
			"Speed:    %.2f m/s  (peak %.2f | hit %.2f)" % [float(_snap["speed"]), float(_snap["peak_speed"]), float(_snap["last_contact_speed"])],
			"Strength: %s (live) / %s (last)  mom %.1f" % [str(_snap["live_band"]), str(_snap["last_band"]), float(_snap["live_momentum"])],
			"Contact:  %s" % stop_str,
			"Damage:   %.2f HP  (hits %d | gl %d | wall %d | sh %d)" % [float(_snap["last_damage"]), int(_snap["hit_count"]), int(_snap["glance_count"]), int(_snap["wall_stops"]), int(_snap["shield_stops"])],
			"Stamina:  %.1f / 100  (arm x%.2f)" % [float(_snap["stamina"]), float(_snap["arm_strength"])],
			"Tracking: err %.1fmm | pin %.1fmm | lag %.1f deg" % [float(_snap["hand_err_mm"]), float(_snap["pin_gap_mm"]), float(_snap["shaft_lag_deg"])],
			"Body:     gap %.1fmm (max %.1f) | align %.1fmm | TierA %d" % [float(_snap["body_gap_mm"]), float(_snap["body_max_stretch_mm"]), float(_snap["body_align_mm"]), int(_snap["tier_a_npcs"])],
			"Tick:     #%d  |  %d FPS" % [int(_snap["tick"]), roundi(Engine.get_frames_per_second())],
		])
		_telemetry_lbl.text = "\n".join(lines)
		var l_parts := PackedStringArray()
		for k: String in LAYER_ORDER:
			l_parts.append(("[%s]" if bool(layers[k]) else " %s ") % str(LAYER_LABELS[k]))
		_layers_lbl.text = "Layers: " + " ".join(l_parts)
