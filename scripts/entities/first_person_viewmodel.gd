extends Node3D
## First-person weapon, javelin, tool, and forearm viewmodel attached to Camera3D.

const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
const Combat = preload("res://scripts/entities/chieftain_combat.gd")

const _REST_RIGHT_POS := Vector3(0.42, -0.36, -0.46)
const _REST_LEFT_POS := Vector3(-0.40, -0.38, -0.44)
const _REST_RIGHT_ROT := Vector3(-10.0, 8.0, -4.0)
const _REST_LEFT_ROT := Vector3(-12.0, -10.0, 8.0)
const _HAND_GRIP := Vector3(0.0, 0.008, -0.02)
const _TORCH_ARM_OFFSET := Vector3(0.025, 0.075, -0.11)
## Both hands on the saddle strap.
const _STRAP_POS := Vector3(0.16, -0.28, -0.52)
const _STRAP_ROT := Vector3(-18.0, 26.0, -6.0)
## The forearm runs back from the hand to the elbow. The upper arm joins the elbow to a shoulder behind the camera
## (camera space; the 0.08 m near plane and 72 degree view keep both shoulders well out of frame).
const FOREARM_LENGTH := 0.25
const ELBOW_RADIUS := 0.044
const _SHOULDER_RIGHT := Vector3(0.24, -0.34, 0.12)
const _SHOULDER_LEFT := Vector3(-0.24, -0.34, 0.12)
## The clenched fist sits just ahead of the wrist, tilted like the old ball fist so weapon mounts keep their grip.
const _FIST_POS := Vector3(0.0, 0.010, -0.030)
const _FIST_ROT := Vector3(-12.0, 0.0, 0.0)

static var _scene_cache: Dictionary = {}
static var _fist_meshes: Dictionary = {} # side (1 or -1) -> ArrayMesh

const BowPose = preload("res://scripts/entities/hunting_bow_pose.gd")
const UnitLook = preload("res://scripts/entities/unit_look.gd")

var _bow_arrow: Node3D
var _right_pivot: Node3D = null
var _left_pivot: Node3D = null
var _right_upper: MeshInstance3D = null
var _left_upper: MeshInstance3D = null
var _knife_rest := Transform3D.IDENTITY
var _weapon_rest := Transform3D.IDENTITY
var _spear_mount: Node3D = null
var _tool_mount: Node3D = null
var _javelin_mount: Node3D = null
var _quick_throw_pose := Transform3D.IDENTITY
var _offhand_mount: Node3D = null
var _torch_light: OmniLight3D
var _torch_flame: MeshInstance3D

var _built_faction_id: int = -999
var _built_lineage: int = -999
var _built_tier: int = -1
var _built_weapon_id: String = ""
var _built_armor_id: String = ""
var _built_offhand_id: String = ""
## The skin tone and face preset the forearms were built in (C2, Job 13).
var _built_look: String = "-"

var _bob_time: float = 0.0
var _idle_time: float = 0.0
var _action_name: String = ""
var _action_timer: float = 0.0
var _action_duration: float = 0.38
var _look_sway_pos: Vector3 = Vector3.ZERO
var _look_sway_rot: Vector3 = Vector3.ZERO
var _idle_settled: bool = false
var _last_pose_mounted: bool = false
var _last_pose_airborne := false
var _last_pose_jav_held: bool = false


static func _get_cached_scene(res_path: String) -> PackedScene:
	if _scene_cache.has(res_path):
		return _scene_cache[res_path] as PackedScene
	if not ResourceLoader.exists(res_path, "PackedScene"):
		return null
	var packed := load(res_path) as PackedScene
	if packed != null:
		_scene_cache[res_path] = packed
	return packed


func get_built_tier() -> int:
	return _built_tier


func has_stale_gear(leader: Node) -> bool:
	if leader == null or _right_pivot == null:
		return true
	var fid: int = int(leader.get("faction_id"))
	var eff_lin: int = GameData.resolve_effective_lineage(int(leader.get("lineage")), leader.get("is_caveman") == true)
	var tier: int = maxi(1, int(leader.get("weapon_tier")))
	var w_id: String = leader.get_equipped_weapon_id() if leader.has_method("get_equipped_weapon_id") else str(leader.get("equipped_weapon_id"))
	var a_id: String = leader.get_equipped_armor_id() if leader.has_method("get_equipped_armor_id") else str(leader.get("equipped_armor_id"))
	var offhand_id: String = leader.get_equipped_offhand_id() if leader.has_method("get_equipped_offhand_id") else "NONE"
	return fid != _built_faction_id or eff_lin != _built_lineage or tier != _built_tier or w_id != _built_weapon_id or a_id != _built_armor_id or offhand_id != _built_offhand_id or _look_of(leader) != _built_look


## The leader's skin tone and face preset, which tint the bare forearms like the body.
static func _look_of(leader: Node) -> String:
	return "%s/%s" % [str(leader.get("skin_tone")), str(leader.get("face_preset"))] if leader != null else "/"


func setup_for_leader(leader: Node) -> void:
	if not has_stale_gear(leader):
		return
	var fid: int = int(leader.get("faction_id")) if leader != null else 0
	var eff_lin: int = GameData.Lineage.CRAG_BORN
	var role_val: int = GameData.Role.WARRIOR
	var wclass_val: int = GameData.WarriorClass.SPEARMAN
	var w_id: String = "GREAT_SPEAR"
	var a_id: String = "BONE_GUARD"
	if leader != null:
		eff_lin = GameData.resolve_effective_lineage(int(leader.get("lineage")), leader.get("is_caveman") == true)
		role_val = int(leader.get("role"))
		wclass_val = int(leader.get("warrior_class"))
		w_id = leader.get_equipped_weapon_id() if leader.has_method("get_equipped_weapon_id") else str(leader.get("equipped_weapon_id"))
		a_id = leader.get_equipped_armor_id() if leader.has_method("get_equipped_armor_id") else str(leader.get("equipped_armor_id"))
	var tier: int = maxi(1, int(leader.get("weapon_tier"))) if leader != null else 1

	_built_faction_id = fid
	_built_lineage = eff_lin
	_built_tier = tier
	_built_weapon_id = w_id
	_built_armor_id = a_id
	_built_offhand_id = leader.get_equipped_offhand_id() if leader != null and leader.has_method("get_equipped_offhand_id") else "NONE"
	_built_look = _look_of(leader)
	_idle_settled = false
	_clear_children()

	var ldata: Dictionary = GameData.LINEAGE_DATA.get(eff_lin, GameData.LINEAGE_DATA[GameData.Lineage.CRAG_BORN])
	var skin_col: Color = ldata.get("skin_color", Color(0.68, 0.50, 0.36))
	if leader != null:
		skin_col = UnitLook.skin_color(skin_col, str(leader.get("skin_tone")), str(leader.get("face_preset")))
	var trim_col: Color = GameData.FACTION_COLORS.get(fid, Color(0.82, 0.64, 0.25))
	var cuff_col: Color = trim_col
	var armored := (a_id != "" and a_id != "NONE")
	if armored:
		match a_id:
			"HIDE_TUNIC":
				cuff_col = trim_col.lerp(Color(0.54, 0.36, 0.22), 0.58)
			"BONE_GUARD":
				cuff_col = trim_col.lerp(Color(0.78, 0.74, 0.64), 0.55)
			"PELT_MANTLE":
				cuff_col = trim_col.lerp(Color(0.68, 0.60, 0.48), 0.62)
			"OBSIDIAN_PLATE":
				cuff_col = Color(0.22, 0.16, 0.30)
	var skin_mat: StandardMaterial3D = MeshFactory.make_mat(skin_col, 0.88, Color.BLACK, 0.0, 1.0, "skin")
	var cuff_mat: StandardMaterial3D = MeshFactory.make_mat(cuff_col, 0.85 if armored else 0.90, cuff_col * 0.15 if a_id == "OBSIDIAN_PLATE" else Color.BLACK, 0.3 if a_id == "OBSIDIAN_PLATE" else 0.0, 1.0, "bone" if a_id in ["BONE_GUARD", "OBSIDIAN_PLATE"] else "hide")
	var strap_mat: StandardMaterial3D = MeshFactory.make_mat(Color(0.36, 0.23, 0.14), 0.94, Color.BLACK, 0.0, 1.0, "hide")

	# Right arm + Equipped Weapon / Build Mallet
	_right_pivot = Node3D.new()
	_right_pivot.name = "RightArmPivot"
	_right_pivot.position = _REST_RIGHT_POS
	_right_pivot.rotation_degrees = _REST_RIGHT_ROT
	add_child(_right_pivot)
	var unarmed := w_id == "UNARMED"
	_build_forearm(_right_pivot, skin_mat, cuff_mat, strap_mat, 1.0, armored, unarmed)

	var wdef: Dictionary = GameData.resolve_weapon_def(w_id, role_val, wclass_val, true, false)
	var eff_w_id: String = str(wdef.get("id", "GREAT_SPEAR"))
	var w_glb: String = str(wdef.get("glb_path", "res://assets/models/gear/leader/great_spear.glb"))
	if eff_w_id == "HUNTING_BOW":
		w_glb = str(wdef.get("offhand_glb", "res://assets/models/gear/archer/bow.glb"))
	var w_tier: int = maxi(tier, 3) if eff_w_id == "OBSIDIAN_CLEAVER" else tier
	var model_id: String = wdef.get("model_id", eff_w_id)
	var is_spear_like: bool = model_id in ["GREAT_SPEAR", "STONE_SPEAR", "BARBED_JAVELIN", ""]
	if eff_w_id == "UNARMED" or (model_id == "WOODEN_CLUB" and not ResourceLoader.exists(w_glb, "PackedScene")):
		_spear_mount = Node3D.new()
		if model_id == "WOODEN_CLUB":
			MeshFactory.build_wooden_club(_spear_mount).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		_spear_mount = _load_gear_or_fallback(w_glb, trim_col, w_tier, is_spear_like)
	_spear_mount.visible = not unarmed
	match model_id:
		"HUNTING_BOW":
			_spear_mount.position = Vector3(-0.04, 0.04, -0.14)
			_spear_mount.rotation_degrees = Vector3(-12.0, 14.0, -10.0)
			_spear_mount.scale = Vector3.ONE * 0.65
		"WOODEN_CLUB", "WAR_CLUB", "OBSIDIAN_CLEAVER":
			_spear_mount.position = Vector3(-0.01, 0.04, -0.12)
			_spear_mount.rotation_degrees = Vector3(-42.0, 8.0, 6.0)
			_spear_mount.scale = Vector3.ONE * 0.64
		"FLINT_DIRK":
			_spear_mount.position = Vector3(0.0, 0.03, -0.09)
			_spear_mount.rotation_degrees = Vector3(-36.0, 10.0, 4.0)
			_spear_mount.scale = Vector3.ONE * 0.78
		_:
			_spear_mount.position = Vector3(-0.02, 0.03, -0.18)
			_spear_mount.rotation_degrees = Vector3(-58.0, 6.0, 4.0)
			_spear_mount.scale = Vector3.ONE * 0.54
	_spear_mount.scale *= float(WeaponGeometry.spec_for(w_id).get("model_scale", 1.0))
	_right_pivot.add_child(_spear_mount)
	_weapon_rest = _spear_mount.transform

	_tool_mount = _load_gear_or_fallback(
		"res://assets/models/gear/builder_crafter/mallet.glb",
		trim_col, tier, false
	)
	_tool_mount.position = Vector3(-0.01, 0.02, -0.08)
	_tool_mount.rotation_degrees = Vector3(-52.0, 8.0, 6.0)
	_tool_mount.scale = Vector3.ONE * 0.70
	_tool_mount.visible = false
	_right_pivot.add_child(_tool_mount)

	# Left arm and offhand
	_left_pivot = Node3D.new()
	_left_pivot.name = "LeftArmPivot"
	_left_pivot.position = _REST_LEFT_POS
	_left_pivot.rotation_degrees = _REST_LEFT_ROT
	add_child(_left_pivot)
	_build_forearm(_left_pivot, skin_mat, cuff_mat, strap_mat, -1.0, armored, unarmed)
	# Bare upper arms, or a sleeve of the worn armour's material.
	var upper_mat: StandardMaterial3D = cuff_mat if armored else skin_mat
	_right_upper = _build_upper_arm(upper_mat, "RightUpperArm")
	_left_upper = _build_upper_arm(upper_mat, "LeftUpperArm")
	_sync_upper_arms()
	if eff_w_id == "HUNTING_BOW":
		_spear_mount.reparent(_left_pivot, false)
		_spear_mount.position = Vector3(0.0, 0.008, -0.02)
		_spear_mount.basis = BowPose.bow_basis(Vector3.FORWARD, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.54)
		BowPose.set_string(_spear_mount, BowPose.REST_NOCK)
		_bow_arrow = _load_gear_or_fallback(wdef["glb_path"], trim_col, tier, false)
		_bow_arrow.name = "HeldArrow"
		_right_pivot.add_child(_bow_arrow)
		_bow_arrow.hide()
	var offhand: Dictionary = GameData.OFFHAND_DEFS.get(_built_offhand_id, {})
	var offhand_path: String = wdef["offhand_glb"] if model_id == "FLINT_DIRK" else str(offhand.get("glb_path", ""))
	if not offhand_path.is_empty():
		_offhand_mount = _load_gear_or_fallback(offhand_path, trim_col, tier, false)
		_offhand_mount.name = "LeftHandGear"
		_offhand_mount.position = offhand.get("fp_offset", Vector3(0.01, 0.035, -0.12))
		_offhand_mount.rotation_degrees = Vector3(-36.0, -10.0, -4.0) if model_id == "FLINT_DIRK" else offhand.get("fp_rot_deg", Vector3(-27.0, -20.0, 12.0))
		_offhand_mount.scale = Vector3.ONE * (0.78 * float(WeaponGeometry.spec_for(w_id).model_scale) if model_id == "FLINT_DIRK" else float(offhand.get("fp_scale", 0.60)))
		_left_pivot.add_child(_offhand_mount)
		_knife_rest = _offhand_mount.transform
		if _built_offhand_id == "TORCH":
			var grip := _offhand_mount.find_child("Grip", true, false) as Marker3D
			if grip != null:
				_offhand_mount.position = _HAND_GRIP - _offhand_mount.basis * grip.position
			_build_torch_fx(_offhand_mount)
			_left_pivot.position += _TORCH_ARM_OFFSET

	if w_id in GameData.JAVELIN_THROW_WEAPONS:
		_javelin_mount = _load_gear_or_fallback(
			"res://assets/models/gear/javelineer/barbed_javelin.glb",
			trim_col, tier, true
		)
		_javelin_mount.name = "ThrowJavelin"
		_javelin_mount.rotation_degrees = Vector3(-78.0, 3.0, 4.0)
		_javelin_mount.scale = Vector3.ONE * 0.52
		_javelin_mount.position = _HAND_GRIP - _javelin_mount.basis * Vector3(0.0, 0.08, 0.0)
	else:
		_javelin_mount = Node3D.new()
	_quick_throw_pose = _javelin_mount.transform
	_javelin_mount.hide()
	_right_pivot.add_child(_javelin_mount)


func notify_look_delta(yaw_delta_deg: float, pitch_delta_deg: float, reduced_motion: bool = false) -> void:
	if reduced_motion:
		return
	_look_sway_pos.x = clampf(_look_sway_pos.x - yaw_delta_deg * 0.0022, -0.045, 0.045)
	_look_sway_pos.y = clampf(_look_sway_pos.y + pitch_delta_deg * 0.0018, -0.038, 0.038)
	_look_sway_rot.y = clampf(_look_sway_rot.y + yaw_delta_deg * 0.16, -6.5, 6.5)
	_look_sway_rot.x = clampf(_look_sway_rot.x - pitch_delta_deg * 0.14, -5.5, 5.5)
	_look_sway_rot.z = clampf(_look_sway_rot.z - yaw_delta_deg * 0.12, -5.0, 5.0)
	_idle_settled = false


func reset_pose() -> void:
	_action_name = ""
	_action_timer = 0.0
	_look_sway_pos = Vector3.ZERO
	_look_sway_rot = Vector3.ZERO
	_bob_time = 0.0
	_idle_time = 0.0
	_idle_settled = false


func trigger_action(action: String, duration: float = 0.38) -> void:
	_action_name = action
	_action_duration = maxf(0.05, duration)
	_action_timer = _action_duration
	_idle_settled = false


func set_torch_lit(lit: bool) -> void:
	if _built_offhand_id != "TORCH" or not is_instance_valid(_offhand_mount):
		return
	if not is_instance_valid(_torch_light):
		_build_torch_fx(_offhand_mount)
	_torch_light.visible = lit
	if is_instance_valid(_torch_flame):
		_torch_flame.visible = lit


func _build_torch_fx(host: Node3D) -> void:
	_torch_light = OmniLight3D.new()
	_torch_light.name = "ViewmodelTorchLight"
	_torch_light.light_color = Color("f1a45b")
	# Matches the world-rig torch in CaveExpedition, so lit and unlit chambers fall off the same way in both views.
	_torch_light.light_energy = 1.75
	_torch_light.omni_range = 9.5
	_torch_light.shadow_enabled = false
	_torch_light.visible = false
	var tip := host.find_child("FlameTip", true, false) as Marker3D
	if tip != null:
		tip.add_child(_torch_light)
	else:
		host.add_child(_torch_light)
	_torch_flame = host.find_child("torch_bone_handle_flame", true, false) as MeshInstance3D
	if is_instance_valid(_torch_flame):
		_torch_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func update_viewmodel(delta: float, speed_ratio: float, mounted: bool, javelin_held: bool, reduced_motion: bool,
		melee: RefCounted = null, airborne: bool = false, roll: float = 0.0) -> void:
	if _right_pivot == null or _left_pivot == null:
		return

	var has_active_action := _action_timer > 0.0
	var strike_recoil: float = melee.impact_recoil() if melee != null else 0.0
	var block_recoil: float = melee.guard_recoil() if melee != null else 0.0
	var melee_pose: bool = melee != null and (melee.windup or melee.active() or strike_recoil > 0.0 or block_recoil > 0.0)
	var sway_active := _look_sway_pos.length_squared() > 0.000004 or _look_sway_rot.length_squared() > 0.01
	var pose_state_changed := mounted != _last_pose_mounted or javelin_held != _last_pose_jav_held or airborne != _last_pose_airborne

	if reduced_motion and not melee_pose and not has_active_action and roll <= 0.0 and speed_ratio <= 0.02 and not sway_active and not pose_state_changed and _idle_settled:
		return

	if delta > 0.0:
		_idle_time += delta
		if speed_ratio > 0.05:
			_bob_time += delta * lerpf(6.5, 11.0, clampf(speed_ratio, 0.0, 1.5))
		var decay: float = minf(1.0, delta * 12.0)
		_look_sway_pos = _look_sway_pos.lerp(Vector3.ZERO, decay)
		_look_sway_rot = _look_sway_rot.lerp(Vector3.ZERO, decay)
		if _look_sway_pos.length_squared() < 0.000004:
			_look_sway_pos = Vector3.ZERO
		if _look_sway_rot.length_squared() < 0.01:
			_look_sway_rot = Vector3.ZERO

	if _action_timer > 0.0:
		_action_timer = maxf(0.0, _action_timer - delta)
		if _action_timer <= 0.0:
			_action_name = ""

	var bob_x := 0.0
	var bob_y := 0.0
	var idle_y := sin(_idle_time * 1.9) * 0.004 if not reduced_motion else 0.0
	if not reduced_motion and speed_ratio > 0.05:
		var amp := minf(speed_ratio, 1.3) * 0.015
		bob_x = cos(_bob_time * 0.5) * amp
		bob_y = absf(sin(_bob_time * 0.5)) * -amp * 1.15

	var mount_y := -0.052 if mounted else 0.0
	var mount_pitch := -7.0 if mounted else 0.0
	var sway_off := _look_sway_pos if not reduced_motion else Vector3.ZERO
	var sway_rot := _look_sway_rot if not reduced_motion else Vector3.ZERO

	var base_r_pos := _REST_RIGHT_POS + Vector3(bob_x, idle_y + bob_y + mount_y, 0.0) + sway_off
	var base_l_pos := _REST_LEFT_POS + Vector3(bob_x * 0.7, idle_y + bob_y * 0.8 + mount_y, 0.0) + sway_off * 0.85
	if _built_offhand_id == "TORCH":
		base_l_pos += _TORCH_ARM_OFFSET
	var base_r_rot := _REST_RIGHT_ROT + Vector3(mount_pitch, 0.0, 0.0) + sway_rot
	var base_l_rot := _REST_LEFT_ROT + Vector3(mount_pitch, 0.0, 0.0) + sway_rot * 0.85

	var r_pos_add := Vector3.ZERO
	var l_pos_add := Vector3.ZERO
	var r_rot_add := Vector3.ZERO
	var l_rot_add := Vector3.ZERO

	var unarmed := _built_weapon_id == "UNARMED"
	var working := (_action_name == "WORK" and _action_timer > 0.0)
	if _spear_mount != null:
		_spear_mount.visible = not unarmed and not working and not javelin_held and _action_name not in ["PEBBLE", Combat.JAVELIN_CAST]
	if _tool_mount != null:
		_tool_mount.visible = working and not javelin_held

	if _offhand_mount != null:
		_offhand_mount.visible = not airborne and not working
	if _javelin_mount != null:
		_javelin_mount.visible = javelin_held and not airborne
		if javelin_held:
			_javelin_mount.transform = _quick_throw_pose

	if _action_timer > 0.0:
		var t: float = clampf(1.0 - _action_timer / _action_duration, 0.0, 1.0)
		match _action_name:
			"HEAVY_SMASH":
				if t < 0.22:
					var k := _ease_out(t / 0.22)
					r_pos_add = Vector3(0.05, 0.18, 0.08) * k
					r_rot_add = Vector3(32.0, -10.0, -14.0) * k
				elif t < 0.54:
					var k := _ease_in_out((t - 0.22) / 0.32)
					r_pos_add = Vector3(0.05, 0.18, 0.08).lerp(Vector3(-0.14, -0.10, -0.28), k)
					r_rot_add = Vector3(32.0, -10.0, -14.0).lerp(Vector3(-28.0, 20.0, 20.0), k)
				else:
					var k := _ease_out((t - 0.54) / 0.46)
					r_pos_add = Vector3(-0.14, -0.10, -0.28).lerp(Vector3.ZERO, k)
					r_rot_add = Vector3(-28.0, 20.0, 20.0).lerp(Vector3.ZERO, k)
			"BOW_SHOT":
				if t < 0.25:
					var k := _ease_out(t / 0.25)
					r_pos_add = Vector3(-0.08, 0.05, 0.06) * k
					r_rot_add = Vector3(4.0, 12.0, 6.0) * k
					l_pos_add = Vector3(0.10, 0.04, -0.08) * k
				else:
					var k := _ease_out((t - 0.25) / 0.75)
					r_pos_add = Vector3(-0.08, 0.05, 0.06).lerp(Vector3.ZERO, k)
					r_rot_add = Vector3(4.0, 12.0, 6.0).lerp(Vector3.ZERO, k)
					l_pos_add = Vector3(0.10, 0.04, -0.08).lerp(Vector3.ZERO, k)
			"CLEAVE", "DUAL_SLASH":
				if t < 0.10:
					var k := _ease_out(t / 0.10)
					r_pos_add = Vector3(0.11, 0.06, 0.08) * k
					r_rot_add = Vector3(12.0, -20.0, -24.0) * k
					l_pos_add = Vector3(-0.04, -0.02, 0.04) * k
				elif t < 0.44:
					var k := _ease_in_out((t - 0.10) / 0.34)
					r_pos_add = Vector3(0.11, 0.06, 0.08).lerp(Vector3(-0.26, 0.02, -0.26), k)
					r_rot_add = Vector3(12.0, -20.0, -24.0).lerp(Vector3(10.0, 42.0, 38.0), k)
					l_pos_add = Vector3(-0.04, -0.02, 0.04).lerp(Vector3(-0.08, -0.04, 0.08), k)
				else:
					var k := _ease_out((t - 0.44) / 0.56)
					r_pos_add = Vector3(-0.26, 0.02, -0.26).lerp(Vector3.ZERO, k)
					r_rot_add = Vector3(10.0, 42.0, 38.0).lerp(Vector3.ZERO, k)
					l_pos_add = Vector3(-0.08, -0.04, 0.08).lerp(Vector3.ZERO, k)
			Combat.JAVELIN_CAST:
				var wind := smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.32, Combat.JAVELIN_RELEASE_PHASE, t))
				var release := smoothstep(0.31, Combat.JAVELIN_RELEASE_PHASE, t) * (1.0 - smoothstep(0.60, 1.0, t))
				r_pos_add = Vector3(-0.045, 0.21, 0.11) * wind + Vector3(-0.14, 0.12, -0.28) * release
				r_rot_add = Vector3(14.0, -9.0, -12.0) * wind + Vector3(-11.0, 8.0, 13.0) * release
			"PEBBLE":
				var wind := smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.32, 0.55, t))
				var release := smoothstep(0.24, 0.56, t) * (1.0 - smoothstep(0.60, 1.0, t))
				r_pos_add = Vector3(0.05, 0.19, 0.12) * wind + Vector3(-0.09, 0.09, -0.30) * release
				r_rot_add = Vector3(24.0, -12.0, 6.0) * wind + Vector3(-16.0, 18.0, 10.0) * release
			"WORK":
				if t < 0.26:
					var k := _ease_out(t / 0.26)
					r_pos_add = Vector3(0.03, 0.15, 0.06) * k
					r_rot_add = Vector3(28.0, -8.0, -10.0) * k
				elif t < 0.58:
					var k := _ease_in_out((t - 0.26) / 0.32)
					r_pos_add = Vector3(0.03, 0.15, 0.06).lerp(Vector3(-0.09, -0.08, -0.22), k)
					r_rot_add = Vector3(28.0, -8.0, -10.0).lerp(Vector3(-22.0, 18.0, 16.0), k)
				else:
					var k := _ease_out((t - 0.58) / 0.42)
					r_pos_add = Vector3(-0.09, -0.08, -0.22).lerp(Vector3.ZERO, k)
					r_rot_add = Vector3(-22.0, 18.0, 16.0).lerp(Vector3.ZERO, k)
			"BLESSING":
				var lift := sin(t * PI)
				r_pos_add = Vector3(-0.04, 0.16, -0.09) * lift
				l_pos_add = Vector3(0.05, 0.16, -0.09) * lift
				r_rot_add = Vector3(26.0, 8.0, 12.0) * lift
				l_rot_add = Vector3(26.0, -8.0, -12.0) * lift
	if roll > 0.0:
		r_pos_add = Vector3(-0.09, -0.17, 0.12) * roll
		l_pos_add = Vector3(0.11, -0.15, 0.08) * roll
		r_rot_add = Vector3(28.0, -12.0, 30.0) * roll
		l_rot_add = Vector3(22.0, 18.0, -24.0) * roll

	var torch_hand := _built_offhand_id == "TORCH"
	if melee_pose:
		if melee.solid != null and melee.solid.any_active():
			var solid: RefCounted = melee.solid
			if solid.is_arm_active(1) or solid.two_handed:
				var axis_r: Vector3 = (solid.fp_tip_local[1] - solid.fp_grip_local[1]).normalized()
				if not axis_r.is_normalized():
					axis_r = Vector3.FORWARD
				r_pos_add = (solid.fp_grip_local[1] as Vector3) - base_r_pos
				r_rot_add = Vector3(axis_r.y * 34.0, -axis_r.x * 38.0, axis_r.x * 12.0) - base_r_rot
			if solid.is_arm_active(0):
				var axis_l: Vector3 = (solid.fp_tip_local[0] - solid.fp_grip_local[0]).normalized()
				if not axis_l.is_normalized():
					axis_l = Vector3.FORWARD
				l_pos_add = (solid.fp_grip_local[0] as Vector3) - base_l_pos
				if solid.two_handed:
					l_rot_add = Vector3(14.0 + axis_l.y * 28.0, -24.0 - axis_l.x * 32.0, 26.0) - base_l_rot
				else:
					l_rot_add = Vector3(axis_l.y * 34.0, -axis_l.x * 38.0, axis_l.x * 12.0) - base_l_rot
		elif melee.held != null:
			var axis: Vector3 = melee.held.direction(melee.held.aim)
			var hand := Vector3(0.105, -0.17, -0.30) + axis * (0.42 if unarmed else 0.32)
			r_pos_add = hand - base_r_pos
			r_rot_add = Vector3(axis.y * 37.0, -axis.x * 42.0, axis.x * 12.0) - base_r_rot
		elif melee.windup:
			var aim: Vector2 = melee.windup_gesture()
			var cock: float = melee.windup_cock()
			r_pos_add = Vector3(0.06 - aim.x * 0.16, 0.05 + aim.y * 0.14, 0.10) * cock
			r_rot_add = Vector3(12.0 + aim.y * 22.0, -18.0 + aim.x * 28.0, -9.0) * cock
			if unarmed and aim.x < 0.0:
				l_pos_add = r_pos_add * Vector3(-1.0, 1.0, 1.0)
				l_rot_add = r_rot_add * Vector3(1.0, -1.0, -1.0)
				r_pos_add = Vector3.ZERO
				r_rot_add = Vector3.ZERO
			elif torch_hand:
				l_pos_add = Vector3(-0.02, 0.02, 0.04) * cock
		elif melee.active():
			var t: float = melee.phase()
			var pose: PackedVector3Array = melee.sample_blade(Vector3.ZERO, t)
			var direction: Vector3 = melee.swing_basis.inverse() * (pose[1] - pose[0]).normalized()
			# The held windup carries into the commit, which pulls back before the drive reaches full extension at contact.
			var carry: float = melee.released_cock * (1.0 - smoothstep(0.0, Combat.CONTACT_START, t))
			var weight := maxf(Combat.pose_weight(t), carry)
			var draw := maxf(Combat.draw_amount(t), carry)
			var drive := Combat.drive_amount(t)
			var push := 0.32 if melee.strike == Combat.Strike.THRUST else 0.24
			r_pos_add = Vector3(direction.x * 0.28, direction.y * 0.26, 0.0) * weight + direction * push * drive \
				+ Vector3(0.05, 0.05, 0.11) * draw
			r_rot_add = Vector3(direction.y * 48.0, -direction.x * 53.0, direction.x * 25.0) * weight \
				+ Vector3(10.0, -16.0, -8.0) * draw
			if unarmed:
				var punch_pos := r_pos_add + Vector3(0.0, 0.10, -0.14) * weight
				if melee.strike == Combat.Strike.SIDE and melee.side < 0.0:
					l_pos_add = punch_pos + Vector3(0.16, 0.0, 0.0) * weight
					l_rot_add = r_rot_add
					r_pos_add = Vector3.ZERO
					r_rot_add = Vector3.ZERO
				else:
					r_pos_add = punch_pos + Vector3(-0.16, 0.0, 0.0) * weight
			elif torch_hand:
				# The torch arm counterbalances the strike, swinging back and out of the spear's line.
				l_pos_add = Vector3(-0.08, -0.03, 0.11) * drive + Vector3(-0.02, 0.02, 0.04) * draw
				l_rot_add = Vector3(-6.0, -14.0, -10.0) * drive
			else:
				# The shield tucks forward to cover the extended arm.
				l_pos_add = Vector3(0.03, 0.0, -0.05) * drive
		if strike_recoil > 0.0:
			var shake := sin(melee.impact_age * 95.0) * (0.012 if melee.impact_kind == "ROCK" else (0.007 if melee.impact_kind == "WOOD" else 0.0))
			var left_only: bool = melee.solid != null and melee.solid.is_arm_active(0) and not melee.solid.is_arm_active(1)
			if left_only:
				l_pos_add += Vector3(shake, 0.015, 0.075) * strike_recoil
				l_rot_add += Vector3(-9.0, shake * 300.0, 0.0) * strike_recoil
			else:
				r_pos_add += Vector3(shake, 0.015, 0.075) * strike_recoil
				r_rot_add += Vector3(-9.0, shake * 300.0, 0.0) * strike_recoil
		if block_recoil > 0.0:
			l_pos_add += Vector3(-0.01, -0.035, 0.10) * block_recoil
			l_rot_add += Vector3(-12.0, 0.0, 0.0) * block_recoil
			r_pos_add += Vector3(0.0, -0.02, 0.05) * block_recoil

	_right_pivot.position = base_r_pos + r_pos_add
	_right_pivot.rotation_degrees = base_r_rot + r_rot_add
	_left_pivot.position = base_l_pos + l_pos_add
	_left_pivot.rotation_degrees = base_l_rot + l_rot_add
	if _built_weapon_id not in ["UNARMED", "HUNTING_BOW", "RAWHIDE_SLING"]:
		var solid: RefCounted = melee.solid if melee != null else null
		var side: int = solid.primary_side() if solid != null else 1
		var left_haft: bool = side == 0 and WeaponGeometry.heavy_haft(_built_weapon_id)
		if WeaponGeometry.spec_for(_built_weapon_id).get("frame") == "FLINT_DIRK" and is_instance_valid(_offhand_mount):
			_offhand_mount.transform = _knife_rest
			if solid != null and solid.is_arm_active(0):
				var axis: Vector3 = (solid.fp_tip_local[0] - solid.fp_grip_local[0]).normalized()
				if axis.is_normalized():
					_offhand_mount.basis = _left_pivot.basis.inverse() * Basis(Quaternion(Vector3.UP, axis)) * _knife_rest.basis.y.length()
					_offhand_mount.position = _HAND_GRIP - _offhand_mount.basis.y * 0.08
		var pivot := _left_pivot if left_haft else _right_pivot
		if _spear_mount.get_parent() != pivot:
			_spear_mount.reparent(pivot, false)
		if solid != null and (solid.is_arm_active(1) or left_haft):
			var s_axis: Vector3 = (solid.fp_tip_local[side] - solid.fp_grip_local[side]).normalized()
			if not s_axis.is_normalized():
				s_axis = Vector3.FORWARD
			var spec := WeaponGeometry.spec_for(_built_weapon_id)
			var size := float(spec.get("model_scale", 1.0)) * (0.74 if spec.get("frame") == "STONE_SPEAR" else 0.78)
			_spear_mount.basis = pivot.basis.inverse() * Basis(Quaternion(Vector3.UP, s_axis)) * size
			_spear_mount.position = _HAND_GRIP - _spear_mount.basis * Vector3.UP * 0.08
			_spear_mount.position -= _spear_mount.basis.y.normalized() * float(solid.grip_slide) * 0.78
		elif melee != null and melee.held != null:
			var axis: Vector3 = melee.held.direction(melee.held.aim)
			_spear_mount.basis = _right_pivot.basis.inverse() * Basis(Quaternion(Vector3.UP, axis)) * 0.54
			_spear_mount.position = _HAND_GRIP - _spear_mount.basis * Vector3.UP * 0.08
		else:
			_spear_mount.transform = _weapon_rest

	if airborne:
		_spear_mount.visible = false
		_tool_mount.visible = false
		_right_pivot.position = _STRAP_POS + sway_off
		_right_pivot.rotation_degrees = _STRAP_ROT + sway_rot
		_left_pivot.position = _STRAP_POS * Vector3(-1.0, 1.0, 1.0) + sway_off
		_left_pivot.rotation_degrees = _STRAP_ROT * Vector3(1.0, -1.0, -1.0) + sway_rot
	_sync_upper_arms()
	_last_pose_airborne = airborne
	_last_pose_mounted = mounted
	_last_pose_jav_held = javelin_held
	_idle_settled = reduced_motion and not melee_pose and _action_timer <= 0.0 and speed_ratio <= 0.02 and not sway_active


# Grip targets are in world space, shared with the physical third-person arms.
func pose_grabs(body, drive) -> void:
	if not drive.holding(0) and not drive.holding(1):
		return
	_idle_settled = false
	for side in 2:
		if drive.holding(side):
			var pivot := _left_pivot if side == 0 else _right_pivot
			var hand: Transform3D = body.hand_l_world_transform() if side == 0 else body.hand_r_world_transform()
			pivot.position = to_local(hand.origin) - pivot.basis * _HAND_GRIP
	_sync_upper_arms()


func pose_held_shot(shot: RefCounted) -> void:
	_idle_settled = false
	_spear_mount.visible = false
	_javelin_mount.visible = not shot.sling
	_right_pivot.position = Vector3(0.13, -0.17, -0.43) + shot.hand * 0.55
	_right_pivot.rotation_degrees = Vector3(26.0, 6.0, 8.0)
	if shot.sling:
		shot.pose_prop(_right_pivot.to_global(_HAND_GRIP), global_basis * shot.radial(), 0.45)
	else:
		var forward := Vector3(0, 0.10, -1).normalized()
		_javelin_mount.basis = _right_pivot.basis.inverse() * Basis(Quaternion(Vector3.UP, forward)) * 0.52
		_javelin_mount.position = _HAND_GRIP - _javelin_mount.basis.y * 0.08
	_sync_upper_arms()


func pose_hunting_bow(pull: float, recoil: float) -> void:
	if _bow_arrow == null:
		return
	_bow_arrow.visible = pull >= 0.0 and recoil < 0.0
	if pull < 0.0:
		_spear_mount.position = Vector3(0.0, 0.008, -0.02)
		_spear_mount.basis = BowPose.bow_basis(Vector3.FORWARD, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.54)
		BowPose.set_string(_spear_mount, BowPose.REST_NOCK)
		return
	var limbs := BowPose.bow_basis(Vector3.FORWARD, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.54)
	var rest := Vector3(-0.075, -0.11, -0.63)
	var grip := rest - limbs * BowPose.ARROW_REST
	var nock := rest + Vector3.BACK * lerpf(0.10, 0.35, smoothstep(0.0, 1.0, pull))
	var hand_grip := Vector3(0.0, 0.008, -0.02)
	_left_pivot.position = grip - _left_pivot.basis * hand_grip
	_right_pivot.position = nock - _right_pivot.basis * hand_grip + Vector3.RIGHT * maxf(0.0, recoil) * 0.11
	var shaft := BowPose.arrow_basis(Vector3.FORWARD, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.54)
	_spear_mount.transform = _left_pivot.transform.affine_inverse() * Transform3D(limbs, grip)
	_bow_arrow.transform = _right_pivot.transform.affine_inverse() * Transform3D(shaft, nock - shaft * BowPose.ARROW_NOCK)
	var string_nock := limbs.inverse() * (nock - grip)
	if recoil >= 0.0:
		string_nock = string_nock.lerp(BowPose.REST_NOCK, smoothstep(0.0, 0.62, recoil))
	BowPose.set_string(_spear_mount, string_nock)
	_sync_upper_arms()


static func _ease_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)


static func _ease_in_out(t: float) -> float:
	var c := clampf(t, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _build_forearm(arm_root: Node3D, skin_mat: Material, cuff_mat: Material, strap_mat: Material, side_sign: float, armored: bool, bare: bool) -> void:
	var forearm := CylinderMesh.new()
	forearm.top_radius = 0.032
	forearm.bottom_radius = 0.042
	forearm.height = FOREARM_LENGTH
	var arm_mesh := MeshFactory.add_mesh(arm_root, forearm, Vector3(0.015 * side_sign, -0.03, 0.13), skin_mat, Vector3(-76.0, 10.0 * side_sign, 0.0), "Forearm")
	arm_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The elbow is the forearm's back end. The upper arm runs from it to a shoulder behind the camera, so the arm stays
	# joined however far a punch or swing carries the hand.
	arm_root.set_meta("elbow_local", arm_mesh.transform * Vector3(0.0, -FOREARM_LENGTH * 0.5, 0.0))
	var elbow := SphereMesh.new()
	elbow.radius = ELBOW_RADIUS
	elbow.height = ELBOW_RADIUS * 2.0
	var elbow_mesh := MeshFactory.add_mesh(arm_root, elbow, arm_root.get_meta("elbow_local"), skin_mat, Vector3.ZERO, "Elbow")
	elbow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if bare:
		_build_fist(arm_root, skin_mat, side_sign, "Fist")
		if not armored:
			return

	var cuff := CylinderMesh.new()
	cuff.top_radius = 0.042 if armored else 0.038
	cuff.bottom_radius = 0.048 if armored else 0.044
	cuff.height = 0.095 if armored else 0.075
	var cuff_mesh := MeshFactory.add_mesh(arm_root, cuff, Vector3(0.01 * side_sign, -0.015, 0.04), cuff_mat, Vector3(-76.0, 10.0 * side_sign, 0.0), "WristCuff")
	cuff_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if bare:
		return
	# The gripping hand is the same clenched fist, closed around the shaft at the grip point.
	_build_fist(arm_root, skin_mat, side_sign, "HandGrip")


## A clenched low-poly fist: palm block, four curled fingers with a knuckle ridge, the thumb folded across the front
## and a tapered wrist. One merged mesh per side, built once and shared, in the Chieftain's skin material.
func _build_fist(arm_root: Node3D, skin_mat: Material, side_sign: float, node_name: String) -> MeshInstance3D:
	var fist := MeshFactory.add_mesh(arm_root, fist_mesh(side_sign), _FIST_POS, skin_mat, _FIST_ROT, node_name)
	fist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return fist


static func fist_mesh(side_sign: float) -> ArrayMesh:
	var key := 1 if side_sign >= 0.0 else -1
	if _fist_meshes.has(key):
		return _fist_meshes[key] as ArrayMesh
	var s := float(key)
	var tool := SurfaceTool.new()
	var box := func(size: Vector3, at: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
		var part := BoxMesh.new()
		part.size = size
		tool.append_from(part, 0, Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)), at))
	# Back of the hand and palm.
	box.call(Vector3(0.070, 0.046, 0.060), Vector3(0.0, 0.0, 0.006))
	# Four fingers curled under, index nearest the thumb; the pinky sits shorter and lower.
	var finger_x: Array[float] = [-0.0265, -0.0088, 0.0088, 0.0265]
	var finger_reach: Array[float] = [0.004, 0.006, 0.004, 0.0]
	for i in 4:
		var small := 0.86 if i == 3 else 1.0
		var drop := 1.0 if i == 3 else 0.0
		box.call(Vector3(0.0165, 0.040 * small, 0.026), Vector3(finger_x[i] * s, -0.006 - 0.003 * drop, -0.034 - finger_reach[i]), Vector3(8.0, 0.0, 0.0))
		# The knuckle ridge: a diamond-set block along the top front edge of each finger.
		box.call(Vector3(0.0155, 0.015, 0.015) * small, Vector3(finger_x[i] * s, 0.019 - 0.002 * drop, -0.027 - finger_reach[i] * 0.5), Vector3(45.0, 0.0, 0.0))
	# The thumb: a pad at the palm's inner side and a folded tip lying across the front of the first two fingers.
	box.call(Vector3(0.022, 0.030, 0.034), Vector3(-0.036 * s, -0.006, 0.002), Vector3(0.0, 0.0, 14.0 * s))
	box.call(Vector3(0.040, 0.017, 0.019), Vector3(-0.013 * s, -0.024, -0.043), Vector3(0.0, 14.0 * s, 0.0))
	# A tapered wrist, narrow at the hand, meeting the forearm.
	var wrist := CylinderMesh.new()
	wrist.top_radius = 0.028
	wrist.bottom_radius = 0.033
	wrist.height = 0.05
	wrist.radial_segments = 6
	wrist.rings = 1
	tool.append_from(wrist, 0, Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.0, 0.0)), Vector3(0.0, -0.004, 0.052)))
	var mesh := tool.commit()
	_fist_meshes[key] = mesh
	return mesh


## Upper arms hang from shoulders behind the camera and end at each forearm's elbow, so a punch, chop or wide swing
## always shows an arm running back out of view, never a forearm floating on its own.
func _build_upper_arm(mat: Material, node_name: String) -> MeshInstance3D:
	var upper := CylinderMesh.new()
	upper.top_radius = 0.041
	upper.bottom_radius = 0.056
	upper.height = 1.0
	var arm := MeshFactory.add_mesh(self, upper, Vector3.ZERO, mat, Vector3.ZERO, node_name)
	arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return arm


## Stretches each upper arm from its shoulder to the current elbow. Call after the pivots take their pose.
func _sync_upper_arms() -> void:
	_fit_upper_arm(_right_upper, _right_pivot, _SHOULDER_RIGHT)
	_fit_upper_arm(_left_upper, _left_pivot, _SHOULDER_LEFT)


func _fit_upper_arm(arm: MeshInstance3D, pivot: Node3D, shoulder: Vector3) -> void:
	if arm == null or pivot == null or not pivot.has_meta("elbow_local"):
		return
	var elbow: Vector3 = pivot.transform * (pivot.get_meta("elbow_local") as Vector3)
	var along := elbow - shoulder
	var length := along.length()
	if length < 0.01:
		return
	var up := along / length
	var side := up.cross(Vector3.FORWARD)
	if side.length_squared() < 0.0001:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	arm.transform = Transform3D(Basis(side, up * length, side.cross(up)), (elbow + shoulder) * 0.5)


## The elbow in viewmodel space, for checks and captures.
func elbow_position(right: bool = true) -> Vector3:
	var pivot := _right_pivot if right else _left_pivot
	if pivot == null or not pivot.has_meta("elbow_local"):
		return Vector3.INF
	return pivot.transform * (pivot.get_meta("elbow_local") as Vector3)


func _load_gear_or_fallback(glb_path: String, trim_col: Color, tier: int, is_spear_like: bool) -> Node3D:
	var holder := Node3D.new()
	var packed := _get_cached_scene(glb_path)
	if packed != null:
		var model := packed.instantiate()
		if model is Node3D:
			_apply_psx_viewmodel_materials(model, trim_col, tier)
			holder.add_child(model)
			return holder
		if model != null:
			model.free()
	# Procedural fallback if an asset is missing
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.020
	shaft.bottom_radius = 0.024
	shaft.height = 1.15 if is_spear_like else 0.55
	var sm := MeshFactory.add_mesh(holder, shaft, Vector3.ZERO, MeshFactory.make_mat(Color(0.45, 0.28, 0.15), 0.92, Color.BLACK, 0.0, 1.0, "wood"))
	sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var head: Mesh
	if is_spear_like:
		var pm := PrismMesh.new()
		pm.size = Vector3(0.11, 0.26, 0.04)
		head = pm
	else:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.24, 0.14, 0.14)
		head = bm
	var stone_col := _tier_stone_color(Color(0.54, 0.54, 0.58), tier)
	var hm := MeshFactory.add_mesh(holder, head, Vector3(0.0, 0.65 if is_spear_like else 0.30, 0.0), MeshFactory.make_mat(stone_col, 0.88, Color.BLACK, 0.0, 1.0, "stone"))
	hm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return holder


func _apply_psx_viewmodel_materials(model: Node, trim_col: Color, tier: int) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null or mi.name == "torch_bone_handle_flame":
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in range(mi.mesh.get_surface_count()):
			var src := mi.get_surface_override_material(surface) as StandardMaterial3D
			if src == null:
				src = mi.mesh.surface_get_material(surface) as StandardMaterial3D
			if src == null:
				continue
			var mat_name := str(src.resource_name)
			var lower := mat_name.to_lower()
			var tex_kind := _resolve_tex_kind(lower)
			var col: Color = trim_col if (mat_name == "FactionTrim" or mat_name == "Mat_Trim" or "trim" in lower) else src.albedo_color
			if tex_kind == "stone":
				col = _tier_stone_color(col, tier)
			mi.set_surface_override_material(surface, MeshFactory.make_mat(col, src.roughness, Color.BLACK, 0.0, 1.0, tex_kind))


static func _tier_stone_color(base: Color, tier: int) -> Color:
	if tier >= 3:
		return base.lerp(Color(0.11, 0.09, 0.14), 0.65)
	if tier == 2:
		return base.lightened(0.24)
	return base


static func _resolve_tex_kind(lower: String) -> String:
	if "bone" in lower or "ivory" in lower or "horn" in lower:
		return "bone"
	if "wood" in lower or "oak" in lower or "reed" in lower:
		return "wood"
	if "flint" in lower or "stone" in lower or "edge" in lower or "obsidian" in lower:
		return "stone"
	return "hide"


func _clear_children() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_bow_arrow = null
	_right_pivot = null
	_left_pivot = null
	_right_upper = null
	_left_upper = null
	_spear_mount = null
	_tool_mount = null
	_javelin_mount = null
	_offhand_mount = null
	_torch_light = null
	_torch_flame = null
