extends CharacterBody3D

const Look = preload("res://scripts/ui/fallow_theme.gd")
const UnitStats = preload("res://scripts/entities/unit_stats.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const OverhaulRoute = preload("res://scripts/core/overhaul_route_follower.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const FOOT_CAPSULE_CENTER := Vector3(0.0, 0.85, 0.0)
const HIT_PUSH := 6.5
const KNOCKBACK_STAGGER_SECONDS := 0.4

const CampaignSave = preload("res://scripts/core/campaign_save.gd")

var unit_id: int = 0
var archetype := ""
var unit_name: String = "Tribesman"
var faction_id: int = 0:
	set(value):
		if value == faction_id:
			return
		_clear_crop_job()
		_clear_fishing_job()
		_clear_gather_job()
		var old_fid: int = faction_id
		faction_id = value
		if _index_registered:
			GameState.spatial_index.on_unit_faction_changed(self, old_fid, value)
var original_faction_id: int = 0
var gender: int = GameData.Gender.MALE
var lineage: int = GameData.Lineage.CRAG_BORN
var role: int = GameData.Role.FORAGER:
	set(value):
		if value != role:
			_clear_crop_job()
			_clear_fishing_job()
			_clear_gather_job()
			_work_activity = UnitAIRoutines.WorkActivity.IDLE
		role = value
var warrior_class: int = GameData.WarriorClass.SPEARMAN

var is_leader: bool = false:
	set(value):
		if value == is_leader:
			return
		is_leader = value
		if _index_registered:
			GameState.spatial_index.on_unit_leader_changed(self)
var is_player_controlled: bool = false
var is_caveman: bool = false
var is_child: bool = false
var growth_progress: float = 0.0
var hungry_days := 0

var base_hp_stat: float = 100.0
var base_melee_stat: float = 12.0
var base_ranged_stat: float = 11.0
var close_quarters_damage: float = 12.0
var ranged_attack_damage: float = 11.0
var unarmed_attack_damage: float = 4.5
var melee_rank: int = 0
var ranged_rank: int = 0
var training_xp: float = 0.0

var morale: float = 78.0
var is_revolting: bool = false
var is_wounded: bool = false
# -3 denotes the revolt rescue path, including v5 saves written before combat downing.
var downed_by_faction := -3
var is_healing_in_shack: bool = false
var wounded_timer: float = 0.0
var being_rescued: bool = false

var has_equipped_weapon: bool = false
var weapon_tier: int = 1
var has_armor: bool = false
var equipped_weapon_id: String = ""
var equipped_armor_id: String = ""
var is_ranged_weapon: bool = false
var projectile_type: String = ""

var hp: float = 100.0
var max_hp: float = 100.0
var move_speed: float = 6.0
var attack_damage: float = 12.0
var attack_range: float = 2.0
var attack_cooldown_max: float = 1.0
var armor: float = 0.0
var _armor_item_bonus := 0.0

var squad_order: int = GameData.SquadOrder.FOLLOW
var hold_position: Vector3 = Vector3.ZERO
var fire_at_will: bool = true
var raid_target_pos: Vector3 = Vector3.ZERO
var is_raiding: bool = false

const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const TribesmanAnimator = preload("res://scripts/entities/tribesman_animator.gd")
const SkinnedTribesmanTrial = preload("res://scripts/entities/skinned_tribesman_trial.gd")
const WoundRules = preload("res://scripts/core/wound_rules.gd")
const CombatMarks = preload("res://scripts/ui/combat_marks.gd")
const WoundVisuals = preload("res://scripts/entities/wound_visuals.gd")
const ProjectileImpact = preload("res://scripts/entities/projectile_impact.gd")
const HumanRagdoll = preload("res://scripts/entities/human_ragdoll.gd")
const CragBornTrial = preload("res://scripts/entities/crag_born_trial.gd")
const HumanMeshBuilder = preload("res://scripts/core/human_mesh_builder.gd")
const UnitAIRoutines = preload("res://scripts/entities/unit_ai_routines.gd")
const UnitCombatAI = preload("res://scripts/entities/unit_combat_ai.gd")

var is_dead: bool = false
var is_arena_combatant: bool = false
var is_arena_opponent: bool = false
var arena_recovery_remaining: float = 0.0
var combat_wounds: Dictionary = {}
var _embedded_projectiles: ProjectileImpact
var _wound_care_remaining := 0.0
var _wound_recovery_mult := 1.0
var is_arena_champion: bool = false
var assigned_outpost_id: String = ""
var _porter_cargo: Dictionary = {}
var _porter_returning: bool = false
var _outpost_work_timer: float = 0.0
var travel_group_id: int = -1
var travel_target: Vector3 = Vector3.ZERO


func is_out_of_commission() -> bool:
	return arena_recovery_remaining > 0.0

var _visual_root: Node3D = null
var _skinned_trial: SkinnedTribesmanTrial = null
var _leader_nameplate: Label3D
var _mounted := false
var _collider: CollisionShape3D
var _foot_shape: CapsuleShape3D
var _rider_seat := Vector3.ZERO
var _rider_hip_height := 0.0
var _riding_leg_spread := 0.0
var _rider_lift := 0.0
var _body_pivot: Node3D = null
var _animator: TribesmanAnimator = TribesmanAnimator.new()
var _active_class_key: String = ""
var _hp_bg: MeshInstance3D = null
var _hp_fill: MeshInstance3D = null
static var _hp_bg_mesh: BoxMesh = null
static var _hp_fill_mesh: BoxMesh = null
static var _hp_bg_mat: StandardMaterial3D = null
var _selection_ring: MeshInstance3D = null
var _state_label: Label3D = null

var _attack_cd: float = 0.0
var _ai_think_cd: float = 0.0
var _index_registered: bool = false
var _melee_approach: RefCounted
var _scan_enemy_cd: float = 0.0
var _scan_enemy_radius: float = -1.0
var _scan_enemy: Node = null
var _scan_wild_cd: float = 0.0
var _scan_wild_radius: float = -1.0
var _scan_wild: Node = null
var _scan_bld_cd: float = 0.0
var _scan_bld_radius: float = -1.0
var _scan_bld: Node = null
var _nav_path: PackedVector3Array = PackedVector3Array()
var _nav_idx: int = 0
var _nav_target: Vector3 = Vector3(INF, 0.0, INF)
var _nav_repath_cd: float = 0.0
var _nav_revision: int = -1
var _nav_progress_pos := Vector3.INF
var _overhaul_route: OverhaulRoute
var _overhaul_motion: OverhaulMotion
var _force_full_tick := false
var _last_indexed_pos := Vector3.INF
var _cached_class_def: Dictionary = {}
var _cached_weapon_def: Dictionary = {}
var _cached_melee_action: String = "TOOL_SWING"
var _cached_approach_reach: float = 0.0
var _last_label_text: String = ""
var _last_move_idle: bool = false
var _work_timer: float = 0.0
var _work_sfx_cd: float = 0.0
var _swing_timer: float = 0.0
var _swing_duration: float = 0.34
var _active_attack_anim: String = ""
var _skinned_hit_priority: bool = false
var _death_anim_state: String = "DEATH_BACK"
var _is_working_this_frame: bool = false
var _hit_flash_timer: float = 0.0
var _wound_indicator: Sprite3D
var _rigid_wound_visuals: WoundVisuals
var _wound_indicator_mask := 0
var _death_timer: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _stagger_remaining := 0.0
var _pinned_remaining := 0.0
var _npc_melee_swing: RefCounted
var _npc_guard_remaining := 0.0
var _npc_parry_ready := false
var _npc_stamina := UnitCombatAI.NPC_STAMINA_MAX
var _npc_rest_delay := 0.0
var _ragdoll_requested := false
var _ragdoll_direction := Vector3.ZERO
var _ragdoll_bone := "Chest"
var _ragdoll: PhysicalBoneSimulator3D
var _next_interaction_voice_ms := 0
var _next_hit_voice_ms := 0
var _last_anim_pos: Vector3 = Vector3.ZERO
var _buff_timer: float = 0.0
var _buff_speed_mult: float = 1.0
var _buff_armor_bonus: float = 0.0

var _target_node: Node = null:
	set(value):
		if is_instance_valid(_target_node):
			if _target_node == value:
				return
			if _target_node.has_meta(UnitAIRoutines.GATHER_CLAIMS):
				var claims: int = _target_node.get_meta(UnitAIRoutines.GATHER_CLAIMS)
				if claims <= 1:
					_target_node.remove_meta(UnitAIRoutines.GATHER_CLAIMS)
				else:
					_target_node.set_meta(UnitAIRoutines.GATHER_CLAIMS, claims - 1)
		if typeof(_target_node) != TYPE_NIL or is_instance_valid(value):
			_work_timer = 0.0
			_gather_progress_remaining = 0.0
		_target_node = value
		if is_instance_valid(value) and value.has_meta("node_type"):
			value.set_meta(UnitAIRoutines.GATHER_CLAIMS, int(value.get_meta(UnitAIRoutines.GATHER_CLAIMS, 0)) + 1)
var _gather_blocked_until: Dictionary = {}
var _gather_time := 0.0
var _gather_search_remaining := 0.0
var _gather_progress_remaining := 0.0
var _gather_progress_origin := Vector3.ZERO
var _work_activity: int = UnitAIRoutines.WorkActivity.IDLE
var _crop_field: Node
var _crop_blocked_field: Node
var _crop_retry_remaining := 0.0
var _crop_wait: int = Farming.CropWait.NONE
var _fishing_weir: Node
var _fishing_retry_remaining := 0.0
var _carry_type: String = ""
var _carry_amount: float = 0.0
var _dusk_eaten_today: int = -1
var _night_morale_today: int = -1
var _warhorn_fatigue_timer: float = 0.0
var _patrol_angle: float = 0.0
var _leader_blessing_cd: float = 0.0
var _retreating_to_heal: bool = false
var _kiting_this_frame: bool = false
var _self_defense_target: Node = null
var _self_defense_timer: float = 0.0
var _unarmed_punch_vis_timer: float = 0.0
var _rescue_shaman: Node = null
var _rescue_lease_timer: float = 0.0
var _field_aid_applied: bool = false
var _active_craft_item: String = ""
var _campfire_heal_cd: float = 0.0
var _recruit_perks_mult: float = 1.0
var _first_person_hidden: bool = false
var _cached_fp_meshes: Array[MeshInstance3D] = []
var _cached_fp_shadow_modes: Array[int] = []
var _cached_fp_small_meshes: Array[MeshInstance3D] = []
var _cached_fp_small_layers: Array[int] = []
var _fp_anim_idle_time: float = 0.0


func setup(p_params: Dictionary) -> void:
	unit_id = int(p_params["unit_id"]) if p_params.has("unit_id") else GameState.allocate_unit_id()
	faction_id = int(p_params.get("faction_id", 0))
	original_faction_id = int(p_params.get("original_faction_id", maxi(0, faction_id)))
	gender = int(p_params.get("gender", GameData.Gender.MALE))
	lineage = int(p_params.get("lineage", GameData.Lineage.CRAG_BORN))
	role = int(p_params.get("role", GameData.Role.FORAGER))
	warrior_class = int(p_params.get("warrior_class", GameData.WarriorClass.SPEARMAN))
	is_leader = bool(p_params.get("is_leader", false))
	is_player_controlled = bool(p_params.get("is_player_controlled", false))
	is_caveman = bool(p_params.get("is_caveman", false))
	archetype = str(p_params.get("archetype", ""))
	is_child = bool(p_params.get("is_child", false))
	growth_progress = float(p_params.get("growth_progress", 0.0))
	hungry_days = int(p_params.get("hungry_days", 0))
	base_hp_stat = float(p_params.get("base_hp_stat", randf_range(88.0, 114.0)))
	base_melee_stat = float(p_params.get("base_melee_stat", randf_range(9.5, 14.5)))
	base_ranged_stat = float(p_params.get("base_ranged_stat", randf_range(8.5, 13.5)))
	melee_rank = int(p_params.get("melee_rank", 0))
	ranged_rank = int(p_params.get("ranged_rank", 0))
	training_xp = float(p_params.get("training_xp", 0.0))
	morale = float(p_params.get("morale", randf_range(72.0, 86.0)))
	is_revolting = bool(p_params.get("is_revolting", false))
	is_wounded = bool(p_params.get("is_wounded", false))
	downed_by_faction = int(p_params.get("downed_by_faction", -3))
	_pinned_remaining = 0.0
	is_healing_in_shack = bool(p_params.get("is_healing_in_shack", false))
	being_rescued = bool(p_params.get("being_rescued", is_healing_in_shack))
	wounded_timer = float(p_params.get("wounded_timer", 0.0))
	var saved_wounds: Dictionary = p_params.get("combat_wounds", {})
	combat_wounds = saved_wounds.duplicate()
	_wound_care_remaining = 0.0
	_wound_recovery_mult = 1.0
	arena_recovery_remaining = maxf(0.0, float(p_params.get("arena_recovery_remaining", 0.0)))
	is_arena_champion = bool(p_params.get("is_arena_champion", false))
	is_arena_combatant = bool(p_params.get("is_arena_combatant", false))
	is_arena_opponent = false
	var raw_w_id: String = str(p_params.get("equipped_weapon_id", ""))
	equipped_weapon_id = raw_w_id if GameData.WEAPON_DEFS.has(raw_w_id) else ""
	var raw_a_id: String = str(p_params.get("equipped_armor_id", ""))
	equipped_armor_id = raw_a_id if GameData.ARMOR_DEFS.has(raw_a_id) else ""
	has_equipped_weapon = bool(p_params.get("has_equipped_weapon", is_leader or is_caveman or equipped_weapon_id != ""))
	if equipped_weapon_id != "":
		has_equipped_weapon = true
	weapon_tier = int(p_params.get("weapon_tier", 1))
	has_armor = bool(p_params.get("has_armor", is_leader or (equipped_armor_id != "" and equipped_armor_id != "NONE")))
	if equipped_armor_id == "NONE":
		has_armor = false
	elif equipped_armor_id != "":
		has_armor = true
	squad_order = int(p_params.get("squad_order", GameData.SquadOrder.FOLLOW))
	hold_position = p_params.get("hold_position", Vector3.ZERO)
	if p_params.has("fire_at_will"):
		fire_at_will = bool(p_params["fire_at_will"])
	elif faction_id == 0 and GameState.combat_command_system != null:
		fire_at_will = bool(GameState.combat_command_system.global_fire_at_will)
	else:
		fire_at_will = true
	is_raiding = bool(p_params.get("is_raiding", false))
	raid_target_pos = p_params.get("raid_target_pos", Vector3.ZERO)
	_recruit_perks_mult = maxf(1.0, float(p_params.get("recruit_perks_mult", 1.0)))

	if p_params.has("unit_name") and str(p_params["unit_name"]) != "":
		unit_name = str(p_params["unit_name"])
	else:
		unit_name = _pick_random_name()

	if p_params.has("pos"):
		global_position = GameState.ground_for_overhaul(p_params["pos"])

	_patrol_angle = randf_range(0.0, TAU)
	_ai_think_cd = randf_range(0.0, 0.4)

	_foot_shape = CapsuleShape3D.new()
	_foot_shape.radius = 0.36
	_foot_shape.height = 1.65
	_collider = CollisionShape3D.new()
	_collider.shape = _foot_shape
	_collider.position = FOOT_CAPSULE_CENTER
	add_child(_collider)

	_rebuild_visual()
	_create_hp_bar()
	recalculate_stats(true)
	_register_in_index()


func _register_in_index() -> void:
	if _index_registered or not is_inside_tree():
		return
	_index_registered = true
	GameState.spatial_index.register_unit(self)


func _unregister_from_index() -> void:
	if not _index_registered:
		return
	_index_registered = false
	GameState.spatial_index.unregister_unit(self)


func _exit_tree() -> void:
	if _overhaul_route != null:
		_overhaul_route.cancel()
	_clear_crop_job()
	_clear_fishing_job()
	_clear_gather_job()
	_unregister_from_index()


func _clear_crop_job() -> void:
	if is_instance_valid(_crop_field):
		_crop_field.release_crop_reservation(self)
	_crop_field = null
	_crop_blocked_field = null
	_crop_retry_remaining = 0.0
	_crop_wait = Farming.CropWait.NONE


func _clear_fishing_job() -> void:
	if is_instance_valid(_fishing_weir):
		_fishing_weir.release_fishing_reservation(self)
	_fishing_weir = null
	_fishing_retry_remaining = 0.0


func _clear_gather_job() -> void:
	_target_node = null
	_gather_blocked_until.clear()
	_gather_search_remaining = 0.0
	_gather_time = 0.0


func _pick_random_name() -> String:
	if is_caveman:
		return GameData.CAVEMAN_NAMES[randi() % GameData.CAVEMAN_NAMES.size()]
	if gender == GameData.Gender.MALE:
		return GameData.FIRST_NAMES_MALE[randi() % GameData.FIRST_NAMES_MALE.size()]
	return GameData.FIRST_NAMES_FEMALE[randi() % GameData.FIRST_NAMES_FEMALE.size()]


func _is_warhorn_militia() -> bool:
	return faction_id == 0 and GameState.warhorn_active and role != GameData.Role.WARRIOR and not is_leader and not is_caveman and not is_child


func _get_effective_warrior_class() -> int:
	if _is_warhorn_militia():
		return -1
	return warrior_class


## A child starts loading its adult rig this far through growing up, so coming of age
## does not read the body and kit files on the frame it happens.
const ADULT_RIG_PREFETCH_PROGRESS := 0.96
var _adult_rig_requested := false


func _request_adult_rig() -> void:
	var eff_lin := GameData.resolve_effective_lineage(lineage, is_caveman)
	var class_key := _get_class_key()
	if not CragBornTrial.supports_lineage(eff_lin) or not CragBornTrial.supports_kit(class_key, false):
		return
	var variant := CragBornTrial.select_body_variant(gender, false, unit_id)
	CragBornTrial.request_scenes(CragBornTrial.rig_scene_paths(eff_lin, variant, class_key,
		get_equipped_weapon_id(), get_equipped_armor_id()))


func _get_class_key() -> String:
	if is_caveman and archetype == GameData.FLINTMASK_SCOUT:
		return archetype
	return GameData.resolve_class_key(role, warrior_class, is_leader, is_caveman)


func _get_class_def() -> Dictionary:
	if not _cached_class_def.is_empty():
		return _cached_class_def
	return GameData.CLASS_DEFINITIONS.get(_get_class_key(), GameData.CLASS_DEFINITIONS["FORAGER"])


func _refresh_combat_caches() -> void:
	var ckey := _get_class_key()
	_cached_class_def = GameData.CLASS_DEFINITIONS.get(ckey, GameData.CLASS_DEFINITIONS["FORAGER"])
	if _is_warhorn_militia():
		_cached_weapon_def = {}
	else:
		var wid := get_equipped_weapon_id()
		_cached_weapon_def = GameData.resolve_weapon_def(wid, role, _get_effective_warrior_class(), is_leader, is_caveman)
	_cached_melee_action = str(_cached_weapon_def.get("attack_anim", _cached_class_def.get("attack_anim", "TOOL_SWING")))
	if _skinned_trial != null:
		var profile: Vector2 = UnitCombatAI.NpcMeleeSwing.STRIKES.get(_cached_melee_action, UnitCombatAI.NpcMeleeSwing.STRIKES["TOOL_SWING"])
		_cached_approach_reach = profile.x * _skinned_trial.scale.z
	else:
		_cached_approach_reach = 0.0


func _rebuild_visual() -> void:
	_clear_embedded_projectiles()
	_cached_fp_meshes.clear()
	_cached_fp_shadow_modes.clear()
	_cached_fp_small_meshes.clear()
	_cached_fp_small_layers.clear()
	_fp_anim_idle_time = 0.0
	if _skinned_trial != null:
		remove_child(_skinned_trial)
		_skinned_trial.queue_free()
		_skinned_trial = null
	if _visual_root != null:
		_rigid_wound_visuals = null
		remove_child(_visual_root)
		_visual_root.queue_free()
		_visual_root = null
	_body_pivot = null
	var col: Color = Color(0.75, 0.72, 0.65)
	if is_revolting or faction_id == -2:
		col = Color(0.95, 0.25, 0.14)
	elif is_wounded or faction_id == -3:
		col = Color(0.65, 0.45, 0.28)
	elif faction_id >= 0 and GameData.FACTION_COLORS.has(faction_id):
		col = GameData.FACTION_COLORS[faction_id]

	var eff_role := role
	var eff_class := warrior_class
	_active_class_key = _get_class_key()
	var eff_lin := GameData.resolve_effective_lineage(lineage, is_caveman)
	var hunch := float(GameData.LINEAGE_DATA.get(eff_lin, GameData.LINEAGE_DATA[GameData.Lineage.CRAG_BORN]).get("spine_hunch", 0.0))

	if is_player_controlled and is_leader and faction_id == 0 and not is_dead \
			and SkinnedTribesmanTrial.LAUNCH_FLAG in OS.get_cmdline_user_args():
		var trial := SkinnedTribesmanTrial.new()
		var proc := MeshFactory.build_human_mesh(lineage, gender, col, is_leader, is_caveman, eff_role, eff_class, is_child)
		var spear_src := proc.find_child("GREAT_SPEAR", true, false) as Node3D
		var spear: Node3D = spear_src.duplicate() as Node3D if spear_src != null else null
		proc.free()
		var lineage_height := float(GameData.LINEAGE_DATA[eff_lin]["height_scale"])
		if spear != null and trial.setup(MeshFactory, col, spear):
			trial.name = "SkinnedTribesmanTrial"
			trial.set_rig_scale(Vector3.ONE * lineage_height)
			add_child(trial)
			_skinned_trial = trial
			_skinned_trial.update_action("WOUNDED" if is_wounded else "IDLE", 0.0, 0.0, _is_psx_jitter_enabled(), _hit_flash_ratio())
			_set_trial_visible(true)
		else:
			trial.free()
		if spear != null:
			spear.free()
	elif not is_dead and CragBornTrial.supports_lineage(eff_lin):
		var trial_kit := _active_class_key
		if CragBornTrial.supports_kit(trial_kit, is_child):
			var pilot := CragBornTrial.new()
			var variant := CragBornTrial.select_body_variant(gender, is_child, unit_id)
			if pilot.setup_kit(MeshFactory, col, variant, trial_kit, eff_lin):
				pilot.name = "SkinnedLineageLeader" if is_leader else ("CragBornTrial" if eff_lin == GameData.Lineage.CRAG_BORN else "SkinnedLineageRig")
				add_child(pilot)
				_skinned_trial = pilot
				var kit_weapon := "" if _is_warhorn_militia() else get_equipped_weapon_id()
				pilot.equip_gear(MeshFactory, kit_weapon, get_equipped_armor_id(), weapon_tier)
				pilot.update_action("WOUNDED" if is_wounded else "IDLE", 0.0, 0.0, _is_psx_jitter_enabled(), _hit_flash_ratio())
				_set_trial_visible(true)
			else:
				pilot.free()

	if _skinned_trial == null:
		_visual_root = MeshFactory.build_human_mesh(lineage, gender, col, is_leader, is_caveman, eff_role, eff_class, is_child)
		add_child(_visual_root)
		_body_pivot = _visual_root.get_node_or_null("BodyPivot")
		_animator.bind(_visual_root, hunch)
		if is_wounded:
			_animator.update(0.5, {"is_wounded": true})
		else:
			var cdef := _get_class_def()
			_animator.update(0.5, {"idle_stance": str(cdef.get("idle_stance", "RELAXED"))})
		_refresh_gear_visual()
	else:
		_animator.bind(null, hunch)
	_restore_wound_marks()
	_sync_rider_visual()
	if _mounted or _unarmed_punch_vis_timer > 0.0:
		_set_hand_mounts_visible(false)
	if _first_person_hidden:
		_rebuild_fp_mesh_cache()
		_apply_first_person_shadow_mode()
	_refresh_combat_caches()


func is_first_person_hidden() -> bool:
	return _first_person_hidden


func get_eye_height() -> float:
	var eff_lin: int = GameData.resolve_effective_lineage(lineage, is_caveman)
	var h_scale: float = float(GameData.LINEAGE_DATA.get(eff_lin, GameData.LINEAGE_DATA[GameData.Lineage.CRAG_BORN]).get("height_scale", 1.0))
	return 1.58 * h_scale + _rider_lift


func get_voice_position() -> Vector3:
	if _skinned_trial != null:
		var skeleton := _skinned_trial._skeleton
		var head := skeleton.find_bone("Head")
		if head >= 0:
			return skeleton.to_global(skeleton.get_bone_global_pose(head) * Vector3(0.0, 0.12, 0.04))
	if is_instance_valid(_animator._head):
		return _animator._head.to_global(Vector3(0.0, 0.13, 0.12))
	return global_position + Vector3.UP * get_eye_height()


func get_voice_pitch() -> float:
	var pitch := 1.4 if is_child else (1.15 if gender == GameData.Gender.FEMALE else 0.9)
	match GameData.resolve_effective_lineage(lineage, is_caveman):
		GameData.Lineage.GOLIATH:
			pitch *= 0.90
		GameData.Lineage.SWIFT_KIN:
			pitch *= 1.08
	var spread := float(posmod(hash(unit_id), 1001)) / 1000.0
	return pitch * lerpf(0.96, 1.04, spread)


func play_voice(cue: String) -> void:
	var now := Time.get_ticks_msec()
	var interaction := cue == "voice_interact"
	var next_voice := _next_interaction_voice_ms if interaction else _next_hit_voice_ms
	if is_dead or now < next_voice or not SoundManager.play_unit_voice(cue, self):
		return
	if interaction:
		_next_interaction_voice_ms = now + 1500
	else:
		_next_hit_voice_ms = now + 600


func set_first_person_view(active: bool) -> void:
	if _first_person_hidden == active:
		return
	_first_person_hidden = active
	_fp_anim_idle_time = 0.0
	if active:
		_rebuild_fp_mesh_cache()
	_apply_first_person_shadow_mode()
	_sync_leader_nameplate()
	_update_hp_bar()


func _rebuild_fp_mesh_cache() -> void:
	# Restore any surviving meshes to their true 3rd-person state before re-scanning.
	for i in range(_cached_fp_meshes.size()):
		var prev_mi := _cached_fp_meshes[i]
		if is_instance_valid(prev_mi) and i < _cached_fp_shadow_modes.size():
			prev_mi.cast_shadow = _cached_fp_shadow_modes[i]
	for i in range(_cached_fp_small_meshes.size()):
		var prev_small := _cached_fp_small_meshes[i]
		if is_instance_valid(prev_small) and i < _cached_fp_small_layers.size():
			prev_small.layers = _cached_fp_small_layers[i]
	_cached_fp_meshes.clear()
	_cached_fp_shadow_modes.clear()
	_cached_fp_small_meshes.clear()
	_cached_fp_small_layers.clear()
	for root_node in [_visual_root, _skinned_trial]:
		if root_node == null or not is_instance_valid(root_node):
			continue
		for node in root_node.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi == null:
				continue
			_cached_fp_meshes.append(mi)
			_cached_fp_shadow_modes.append(mi.cast_shadow)
			var is_small_acc := mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var cur: Node = mi
			while not is_small_acc and cur != null and cur != root_node:
				var cname := String(cur.name)
				if cname in ["Crown", "Cape", "Back", "WeaponMount", "OffhandMount", "Weapon", "Offhand", "TrialWeaponHand"]:
					is_small_acc = true
				cur = cur.get_parent()
			if not is_small_acc and mi.mesh != null and mi.get_aabb().size.length() < 0.34:
				is_small_acc = true
			if is_small_acc:
				_cached_fp_small_meshes.append(mi)
				_cached_fp_small_layers.append(mi.layers)


func _apply_first_person_shadow_mode() -> void:
	for i in range(_cached_fp_meshes.size()):
		var mi := _cached_fp_meshes[i]
		if is_instance_valid(mi):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _first_person_hidden else _cached_fp_shadow_modes[i]
	for i in range(_cached_fp_small_meshes.size()):
		var mi := _cached_fp_small_meshes[i]
		if is_instance_valid(mi):
			# Shadow casting OFF still draws the mesh. Clear its render layers as well.
			mi.layers = 0 if _first_person_hidden else _cached_fp_small_layers[i]
			if _first_person_hidden:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_mounted(mount_shape: CapsuleShape3D, leg_spread: float = 0.0) -> void:
	_mounted = mount_shape != null
	_riding_leg_spread = leg_spread
	_rider_seat = Vector3.ZERO
	_collider.set_deferred("shape", mount_shape if _mounted else _foot_shape)
	_collider.set_deferred("position", Vector3.UP * mount_shape.height * 0.5 if _mounted else FOOT_CAPSULE_CENTER)
	_sync_rider_visual()
	_set_hand_mounts_visible(not _mounted)
	_update_hp_bar()


func can_stand_at(point: Vector3, mount: RID) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _foot_shape
	query.transform.origin = point + FOOT_CAPSULE_CENTER
	query.collision_mask = collision_mask
	query.exclude = [get_rid(), mount]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _sync_rider_visual() -> void:
	_rider_hip_height = 0.0
	if _mounted and _body_pivot != null:
		var hips := _body_pivot.get_node_or_null("HipsPivot") as Node3D
		if hips != null:
			_rider_hip_height = hips.position.y * _body_pivot.scale.y
	if _mounted and _skinned_trial != null:
		_rider_hip_height = _skinned_trial.riding_hip_height()
	update_rider_seat(_rider_seat)
	_sync_leader_nameplate()


func update_rider_seat(seat: Vector3) -> void:
	_rider_seat = seat
	var lift := seat.y - _rider_hip_height
	var lift_change := lift - _rider_lift
	_rider_lift = lift
	var rider_position := Vector3(seat.x, lift, seat.z)
	if _visual_root != null:
		_visual_root.position = rider_position
	if _skinned_trial != null:
		_skinned_trial.position = rider_position
	if _leader_nameplate != null:
		_leader_nameplate.position.y += lift_change
	if _hp_bg != null and _hp_fill != null:
		_hp_bg.position.y += lift_change
		_hp_fill.position.y += lift_change


func _sync_leader_nameplate() -> void:
	var identity: Array = GameData.LEADER_IDENTITIES.get(faction_id, [])
	if _first_person_hidden or not is_leader or is_dead or is_wounded or identity.is_empty():
		if _leader_nameplate != null:
			_leader_nameplate.hide()
		return
	if _leader_nameplate == null:
		_leader_nameplate = Label3D.new()
		_leader_nameplate.name = "LeaderNameplate"
		_leader_nameplate.font = Look.body_font()
		_leader_nameplate.font_size = 24
		_leader_nameplate.pixel_size = 0.014
		_leader_nameplate.outline_size = 6
		_leader_nameplate.outline_modulate = Look.INK
		_leader_nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_leader_nameplate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_leader_nameplate.visibility_range_end = 44.0
		add_child(_leader_nameplate)
	var lin: int = GameData.resolve_effective_lineage(lineage, is_caveman)
	var height := float(GameData.LINEAGE_DATA[lin]["height_scale"])
	_leader_nameplate.position.y = 2.35 * height + 0.6 + _rider_lift
	var tint: Color = GameData.FACTION_COLORS.get(faction_id, Look.GOLD)
	_leader_nameplate.modulate = tint.lightened(0.5)
	_leader_nameplate.text = "%s %s\n%s" % [identity[0], unit_name, identity[1]]
	_leader_nameplate.show()


func _refresh_negotiation_prompt() -> void:
	if not is_leader or _leader_nameplate == null or faction_id == 0:
		return
	var player: Node = GameState.get_faction_leader(0)
	var facing_player := false
	if player != null and global_position.distance_to((player as Node3D).global_position) < Layout.SCAN_RANGE_NEGOTIATE:
		facing_player = GameState.nearby_rival_leader((player as Node3D).global_position) == self
	var identity: Array = GameData.LEADER_IDENTITIES[faction_id]
	var suffix: String = "[E] Negotiate" if facing_player else identity[1]
	var caption := "%s %s\n%s" % [identity[0], unit_name, suffix]
	if _leader_nameplate.text != caption:
		_leader_nameplate.text = caption


func _is_psx_jitter_enabled() -> bool:
	return GameState.psx_jitter_enabled


func _hit_flash_ratio() -> float:
	return clampf(_hit_flash_timer / 0.16, 0.0, 1.0)


func _set_trial_visible(use_trial: bool) -> void:
	if _skinned_trial != null:
		_skinned_trial.visible = use_trial
		if _visual_root != null:
			_visual_root.visible = not use_trial


func get_equipped_weapon_id() -> String:
	if equipped_weapon_id != "" and GameData.WEAPON_DEFS.has(equipped_weapon_id):
		return equipped_weapon_id
	if has_equipped_weapon or is_leader or is_caveman:
		return GameData.resolve_default_weapon_id(role, warrior_class, is_leader, is_caveman)
	return ""


func get_equipped_armor_id() -> String:
	if equipped_armor_id != "" and GameData.ARMOR_DEFS.has(equipped_armor_id):
		return equipped_armor_id
	return GameData.resolve_default_armor_id(has_armor, weapon_tier, is_leader)


func equip_loadout(weapon_id: String = "__KEEP__", armor_id: String = "__KEEP__") -> void:
	if weapon_id != "__KEEP__":
		equipped_weapon_id = weapon_id if (weapon_id == "" or GameData.WEAPON_DEFS.has(weapon_id)) else ""
		has_equipped_weapon = equipped_weapon_id != ""
	if armor_id != "__KEEP__":
		equipped_armor_id = armor_id if (armor_id == "" or GameData.ARMOR_DEFS.has(armor_id)) else ""
		has_armor = equipped_armor_id != "" and equipped_armor_id != "NONE"
	recalculate_stats(false)


func _refresh_gear_visual() -> void:
	if _visual_root == null and _skinned_trial == null:
		return
	var desired_key := _get_class_key()
	if desired_key != _active_class_key:
		_rebuild_visual()
		return
	var w_str := "SPEAR"
	var use_tool := false
	if not is_child and not _is_warhorn_militia() and (role == GameData.Role.WARRIOR or is_leader or is_caveman or equipped_weapon_id != ""):
		match _get_effective_warrior_class():
			GameData.WarriorClass.SPEARMAN:
				w_str = "SPEAR"
			GameData.WarriorClass.KNIFE_RAIDER:
				w_str = "KNIFE"
			GameData.WarriorClass.ARCHER:
				w_str = "BOW"
			GameData.WarriorClass.BRUTE:
				w_str = "CLUB"
			GameData.WarriorClass.JAVELINEER:
				w_str = "JAVELIN"
	else:
		use_tool = true

	var eff_weapon_id := "" if use_tool else get_equipped_weapon_id()
	var eff_armor_id := get_equipped_armor_id()
	if _visual_root != null:
		HumanMeshBuilder.update_human_gear(MeshFactory, _visual_root, w_str, weapon_tier, has_armor, use_tool, desired_key, eff_weapon_id, eff_armor_id)
	if _skinned_trial is CragBornTrial:
		_skinned_trial.equip_gear(MeshFactory, eff_weapon_id, eff_armor_id, weapon_tier)
	if _mounted or _unarmed_punch_vis_timer > 0.0:
		_set_hand_mounts_visible(false)
	if _first_person_hidden:
		_rebuild_fp_mesh_cache()
		_apply_first_person_shadow_mode()
	_refresh_combat_caches()


func play_attack_animation(anim_name: String = "", duration: float = 0.40) -> void:
	var eff_anim := anim_name
	if eff_anim.is_empty() and _is_warhorn_militia():
		eff_anim = "TOOL_SWING"
	if eff_anim == "":
		var eff_wid := get_equipped_weapon_id()
		if not _is_working_this_frame and eff_wid != "" and GameData.WEAPON_DEFS.has(eff_wid):
			eff_anim = str(GameData.WEAPON_DEFS[eff_wid].get("attack_anim", _get_class_def().get("attack_anim", "TOOL_SWING")))
		else:
			eff_anim = str(_get_class_def().get("attack_anim", "TOOL_SWING"))
	_active_attack_anim = eff_anim
	_skinned_hit_priority = false
	_swing_duration = duration
	_swing_timer = duration
	_animator.trigger_attack(eff_anim, duration)
	if _skinned_trial != null:
		_set_trial_visible(true)
		if eff_anim == "TOOL_SWING" or eff_anim.begins_with("WORK_"):
			_skinned_trial.restart_clip(&"Work")
		else:
			_skinned_trial.restart_clip(&"Attack")


func _create_hp_bar() -> void:
	if _hp_bg_mesh == null:
		var bm := BoxMesh.new()
		bm.size = Vector3(1.1, 0.10, 0.05)
		_hp_bg_mesh = bm
		var fm := BoxMesh.new()
		fm.size = Vector3(1.05, 0.07, 0.07)
		_hp_fill_mesh = fm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.08, 0.08, 0.08, 0.85)
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		bmat.billboard_keep_scale = true
		_hp_bg_mat = bmat

	var bg := MeshInstance3D.new()
	bg.mesh = _hp_bg_mesh
	bg.material_override = _hp_bg_mat
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.position = Vector3(0.0, 2.35, 0.0)
	add_child(bg)
	_hp_bg = bg

	var fill := MeshInstance3D.new()
	fill.mesh = _hp_fill_mesh
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.25, 0.88, 0.35) if faction_id == 0 else Color(0.92, 0.25, 0.25)
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fmat.billboard_keep_scale = true
	fill.material_override = fmat
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fill.position = Vector3(0.0, 2.35, 0.0)
	add_child(fill)
	_hp_fill = fill

	# Leader indicator ring on ground
	if is_leader:
		_ensure_selection_ring()

	var lbl := Label3D.new()
	lbl.font = Look.body_font()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 22
	lbl.pixel_size = 0.013
	lbl.outline_size = 5
	lbl.outline_modulate = Look.INK
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.position = Vector3(0.0, 2.70, 0.0)
	lbl.visible = false
	add_child(lbl)
	_state_label = lbl


func _ensure_selection_ring() -> void:
	var fc: Color = GameData.FACTION_COLORS.get(faction_id, Color.GOLD)
	if _selection_ring == null or not is_instance_valid(_selection_ring):
		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.65
		rm.outer_radius = 0.78
		ring.mesh = rm
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = fc
		rmat.emission_enabled = true
		rmat.emission = fc
		rmat.emission_energy_multiplier = 1.2
		ring.material_override = rmat
		ring.position = Vector3(0.0, 0.06, 0.0)
		add_child(ring)
		_selection_ring = ring
	else:
		_selection_ring.visible = true
		var rmat := _selection_ring.material_override as StandardMaterial3D
		if rmat != null:
			rmat.albedo_color = fc
			rmat.emission = fc


func recalculate_stats(reset_hp: bool = false, preserve_hp: bool = false) -> void:
	var effective_faction := original_faction_id if faction_id < 0 else faction_id
	var faction_dict: Dictionary = GameState.factions.get(effective_faction, {})
	var patron: int = faction_dict.get("patron_god", GameData.PatronGod.NONE)
	var stats := UnitStats.derive({
		"lineage": lineage,
		"archetype": archetype,
		"is_caveman": is_caveman,
		"role": role,
		"warrior_class": warrior_class,
		"is_leader": is_leader,
		"is_child": is_child,
		"is_militia": _is_warhorn_militia(),
		"base_hp_stat": base_hp_stat,
		"base_melee_stat": base_melee_stat,
		"base_ranged_stat": base_ranged_stat,
		"melee_rank": melee_rank,
		"ranged_rank": ranged_rank,
		"weapon_tier": weapon_tier,
		"has_equipped_weapon": has_equipped_weapon,
		"has_armor": has_armor,
		"equipped_weapon_id": equipped_weapon_id,
		"equipped_armor_id": equipped_armor_id,
		"is_arena_champion": is_arena_champion,
		"combat_wounds": combat_wounds,
	}, patron, faction_dict)
	var previous_ratio := hp / maxf(max_hp, 1.0)
	max_hp = stats["max_hp"]
	move_speed = stats["move_speed"]
	close_quarters_damage = stats["close_quarters_damage"]
	ranged_attack_damage = stats["ranged_attack_damage"]
	unarmed_attack_damage = stats["unarmed_attack_damage"]
	attack_damage = stats["attack_damage"]
	attack_range = stats["attack_range"]
	attack_cooldown_max = stats["attack_cooldown_max"]
	armor = stats["armor"]
	_armor_item_bonus = stats["armor_item_bonus"]
	is_ranged_weapon = bool(stats.get("is_ranged", false))
	projectile_type = str(stats.get("projectile_type", ""))
	if reset_hp:
		hp = max_hp
	elif not preserve_hp:
		hp = clampf(previous_ratio * max_hp, 1.0, max_hp)
	_refresh_gear_visual()
	_refresh_combat_caches()
	_update_hp_bar()


func _update_hp_bar() -> void:
	if _hp_bg == null or _hp_fill == null:
		return
	if _first_person_hidden:
		_hp_bg.visible = false
		_hp_fill.visible = false
		if _state_label != null:
			_state_label.visible = false
		_refresh_wound_indicator()
		return
	var visual_height := _skinned_trial.scale.y if _skinned_trial is CragBornTrial else 1.0
	_hp_bg.position.y = 2.35 * visual_height + _rider_lift
	_hp_fill.position.y = _hp_bg.position.y
	_refresh_wound_indicator()
	var ratio := clampf(hp / maxf(max_hp, 1.0), 0.02, 1.0)
	_hp_fill.scale.x = ratio
	var show := is_leader or hp < max_hp * 0.99 or faction_id == 5 or is_revolting or is_wounded or arena_recovery_remaining > 0.0 or is_arena_combatant or is_arena_opponent
	_hp_bg.visible = show
	_hp_fill.visible = show
	var fmat := _hp_fill.material_override as StandardMaterial3D
	if fmat != null:
		if is_wounded:
			fmat.albedo_color = Color(0.95, 0.65, 0.18)
		elif is_revolting or faction_id == -2:
			fmat.albedo_color = Color(1.0, 0.30, 0.12)
		elif faction_id == 0:
			fmat.albedo_color = Color(0.25, 0.88, 0.35)
		elif faction_id == -1:
			fmat.albedo_color = Color(0.95, 0.85, 0.25)
		else:
			fmat.albedo_color = Color(0.92, 0.28, 0.25)

	if _state_label != null:
		if is_dead:
			_state_label.visible = false
		elif is_wounded:
			_state_label.visible = true
			_state_label.position = Vector3(0.0, 1.35, 0.0)
			_state_label.modulate = Color(1.0, 0.72, 0.22)
		elif arena_recovery_remaining > 0.0:
			_state_label.visible = true
			_state_label.position = Vector3(0.0, 2.55 * visual_height + _rider_lift, 0.0)
			_state_label.text = "Recovering (%ds)" % ceili(arena_recovery_remaining)
			_state_label.modulate = Color(0.95, 0.72, 0.28)
		elif is_revolting or faction_id == -2:
			_state_label.visible = true
			_state_label.position.y = 2.70 * visual_height
			_state_label.text = "Revolting"
			_state_label.modulate = Look.DANGER
		elif faction_id == -1:
			_state_label.visible = true
			_state_label.position.y = 2.45 * visual_height
			_state_label.text = "Wanderer  ·  E Recruit"
			_state_label.modulate = Look.GOLD
		else:
			_state_label.visible = false


func heal(amount: float) -> void:
	if is_dead:
		return
	hp = minf(max_hp, hp + amount)
	if amount > 0.0:
		_clear_embedded_projectiles()
	_update_hp_bar()


func treat_bleeding() -> void:
	if combat_wounds.erase("bleeding"):
		if _skinned_trial != null and _skinned_trial.wound_visuals != null:
			_skinned_trial.wound_visuals.clear()
		if _rigid_wound_visuals != null:
			_rigid_wound_visuals.clear()
		_refresh_wound_indicator()
	_clear_embedded_projectiles()


func wound_status() -> String:
	return WoundRules.status(combat_wounds)


func wound_marker_texture() -> Texture2D:
	return CombatMarks.wounds(CombatMarks.wound_mask(combat_wounds))


func _refresh_wound_indicator() -> void:
	if _first_person_hidden or is_dead or combat_wounds.is_empty():
		if _wound_indicator != null:
			_wound_indicator.hide()
		return
	if _wound_indicator == null:
		_wound_indicator = Sprite3D.new()
		_wound_indicator.name = "WoundIndicator"
		_wound_indicator.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_wound_indicator.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_wound_indicator.pixel_size = 0.024
		_wound_indicator.visibility_range_end = 70.0
		_wound_indicator.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_wound_indicator)
	var mask := CombatMarks.wound_mask(combat_wounds)
	if mask != _wound_indicator_mask:
		_wound_indicator_mask = mask
		_wound_indicator.texture = CombatMarks.wounds(mask)
	_wound_indicator.position.y = _hp_bg.position.y - 0.27 if _hp_bg != null else 2.08
	_wound_indicator.show()


func _restore_wound_marks() -> void:
	# Recreate a mark from saved injury state. The exact hit location is scene-only.
	for key in CombatMarks.WOUND_KEYS:
		if not combat_wounds.has(key):
			continue
		var zone := GameData.HitZone.TORSO
		var damage_type := GameData.DamageType.BLUNT
		match key:
			"bleeding": damage_type = GameData.DamageType.SLASH
			"arm_days": zone = GameData.HitZone.ARMS
			"leg_days": zone = GameData.HitZone.LEGS
			"daze_seconds": zone = GameData.HitZone.HEAD
		_paint_surface_wound(damage_type, zone, {}, global_basis.z.normalized(), 0.15)


func _paint_surface_wound(damage_type: int, zone: int, hit: Dictionary, direction: Vector3, ratio: float) -> Vector3:
	if _skinned_trial != null:
		return _skinned_trial.paint_wound(damage_type, zone, hit, direction, ratio, GameState.wound_visual_time)
	var point := global_position + Vector3.UP * get_eye_height() * 0.76
	if _visual_root == null:
		return hit.get("point", point)
	var names := ["Head", "Chest", "UpperArmR", "ThighR"]
	var surface := _visual_root.find_child(names[zone], true, false) as MeshInstance3D
	if surface != null:
		var bounds := surface.get_aabb()
		var approach := surface.global_basis.inverse() * direction
		var local_point := bounds.get_center() - approach.normalized() * bounds.size * 0.42
		point = surface.to_global(local_point)
	point = hit.get("point", point)
	if _rigid_wound_visuals == null:
		_rigid_wound_visuals = WoundVisuals.new()
		_rigid_wound_visuals.bind(_visual_root, null)
	_rigid_wound_visuals.add_hit(point, direction, -1, damage_type, ratio, GameState.wound_visual_time)
	return point


func wound_attack_cooldown_multiplier() -> float:
	return WoundRules.ARM_COOLDOWN_MULT if combat_wounds.has("arm_days") else 1.0


func _process_combat_wounds(delta: float) -> void:
	if combat_wounds.is_empty() or ArenaRules.is_in_bout(self) or (is_wounded and not is_healing_in_shack):
		return
	_wound_care_remaining -= delta
	if _wound_care_remaining <= 0.0:
		_wound_care_remaining = 0.5
		_refresh_wound_care()
	var arm_injured := combat_wounds.has("arm_days")
	var leg_injured := combat_wounds.has("leg_days")
	var prev_keys := combat_wounds.size()
	var previous_hp := hp
	hp = WoundRules.advance(combat_wounds, hp, delta, GameState.day_length_seconds, _wound_recovery_mult)
	if arm_injured != combat_wounds.has("arm_days") or leg_injured != combat_wounds.has("leg_days"):
		recalculate_stats(false, true)
	elif floori(hp) != floori(previous_hp):
		_update_hp_bar()
	elif combat_wounds.size() != prev_keys:
		_refresh_wound_indicator()


func _refresh_wound_care() -> void:
	_wound_recovery_mult = 1.0
	if is_healing_in_shack:
		treat_bleeding()
		_wound_recovery_mult = WoundRules.SHACK_RECOVERY_MULT
		return
	for building in GameState.spatial_index.query_buildings_in_radius(global_position, WoundRules.CAMPFIRE_RADIUS):
		if building.faction_id != faction_id or not building.is_constructed:
			continue
		match building.building_type:
			"SHAMAN_SHACK":
				if global_position.distance_squared_to(building.global_position) <= WoundRules.SHACK_RADIUS ** 2:
					treat_bleeding()
					_wound_recovery_mult = WoundRules.SHACK_RECOVERY_MULT
			"CAMPFIRE":
				if global_position.distance_squared_to(building.global_position) <= WoundRules.CAMPFIRE_RADIUS ** 2:
					treat_bleeding()
	if combat_wounds.has("bleeding"):
		for healer in GameState.spatial_index.query_units_in_radius(global_position, WoundRules.SHAMAN_RADIUS):
			if healer.faction_id == faction_id and healer.role == GameData.Role.SHAMAN and not healer.is_out_of_commission() \
					and not healer.is_staggered() and not ArenaRules.is_in_bout(healer) \
					and global_position.distance_squared_to(healer.global_position) <= WoundRules.SHAMAN_RADIUS ** 2:
				treat_bleeding()
				break


func apply_temporary_buff(duration: float, speed_mult: float, armor_bonus: float) -> void:
	_buff_timer = maxf(_buff_timer, duration)
	_buff_speed_mult = maxf(_buff_speed_mult, speed_mult)
	_buff_armor_bonus = maxf(_buff_armor_bonus, armor_bonus)


func apply_daily_ration(fed: bool) -> void:
	if fed:
		hungry_days = 0
		return
	hungry_days = mini(hungry_days + 1, 2)
	modify_morale(-12.0)
	if hungry_days >= 2 and hp > 1.0:
		hp = maxf(1.0, hp - 8.0)
		_update_hp_bar()


func modify_morale(delta_m: float) -> void:
	if is_leader or is_child or is_caveman or is_wounded:
		return
	morale = clampf(morale + delta_m, 0.0, 100.0)


func start_revolt() -> void:
	if is_leader or is_child or is_revolting or is_wounded or is_arena_combatant or is_out_of_commission():
		return
	is_revolting = true
	original_faction_id = faction_id if faction_id >= 0 else 0
	faction_id = -2
	is_raiding = false
	_rebuild_visual()
	_update_hp_bar()
	GameState.push_log("REVOLT! %s rebelled due to low morale! Subdue them non-lethally." % unit_name, "danger")


func enter_wounded_state(attacker_faction: int = -3) -> void:
	if faction_id >= 0:
		original_faction_id = faction_id
	downed_by_faction = attacker_faction
	is_revolting = false
	is_wounded = true
	is_healing_in_shack = false
	being_rescued = false
	_rescue_shaman = null
	_rescue_lease_timer = 0.0
	_field_aid_applied = false
	faction_id = -3
	hp = 5.0
	wounded_timer = 60.0
	velocity = Vector3.ZERO
	_knockback_vel = Vector3.ZERO
	_stagger_remaining = 0.0
	_pinned_remaining = 0.0
	clear_combat_target()
	_rebuild_visual()
	_update_hp_bar()
	CombatVFX.spawn_damage_popup(self, "INCAPACITATED!", Color(1.0, 0.72, 0.22), 1.2)
	if original_faction_id == 0:
		GameState.push_log("%s is wounded. Send a Shaman or press [E] to give aid within 60s." % unit_name, "warning")


func can_receive_finisher(attacker_faction: int) -> bool:
	return is_wounded and not is_dead and not is_healing_in_shack \
		and GameState.is_hostile(attacker_faction, original_faction_id) \
		and not GameState.has_truce(attacker_faction, original_faction_id)


func projectile_aim_point() -> Vector3:
	return global_position + Vector3.UP * (0.38 if is_wounded else 1.0)


func claim_rescue(shaman: Node, lease_seconds: float = 1.5) -> void:
	if not is_wounded or is_healing_in_shack:
		return
	_rescue_shaman = shaman
	_rescue_lease_timer = maxf(_rescue_lease_timer, lease_seconds)
	being_rescued = true


func clear_rescue_claim() -> void:
	_rescue_shaman = null
	_rescue_lease_timer = 0.0
	if not is_healing_in_shack:
		being_rescued = false


func apply_field_aid() -> bool:
	if not is_wounded or is_healing_in_shack or _field_aid_applied:
		return false
	_field_aid_applied = true
	wounded_timer = minf(wounded_timer + 20.0, 90.0)
	_update_hp_bar()
	return true


func send_to_shaman_shack(shack_pos: Vector3, chieftain_rescue: bool = false) -> void:
	if not is_wounded:
		return
	if chieftain_rescue:
		play_voice("voice_interact")
	is_healing_in_shack = true
	being_rescued = true
	_rescue_shaman = null
	_rescue_lease_timer = 0.0
	global_position = shack_pos + Vector3(randf_range(-1.2, 1.2), 0.0, randf_range(-1.2, 1.2))
	_update_hp_bar()


func projectile_hit_zone(world_contact: Vector3, probe_end: Vector3 = Vector3.INF) -> GameData.HitZone:
	if _skinned_trial != null and probe_end.is_finite() and not probe_end.is_equal_approx(world_contact):
		var contact := _skinned_trial.resolve_body_contact(world_contact, probe_end)
		if not contact.is_empty():
			return contact["zone"]
	return _upright_hit_zone(world_contact)


func projectile_surface(from: Vector3, broad_contact: Vector3, to: Vector3) -> Dictionary:
	var hit := {"zone": _upright_hit_zone(broad_contact), "point": broad_contact}
	if _skinned_trial != null and not broad_contact.is_equal_approx(to):
		var bone_hit := _skinned_trial.resolve_body_contact(broad_contact, to)
		if not bone_hit.is_empty():
			hit = bone_hit

	var shield := _projectile_shield()
	if shield != null:
		var best_distance := from.distance_squared_to(hit["point"]) if hit.has("bone") else INF
		for mesh in shield.find_children("*", "MeshInstance3D", true, false):
			if not mesh.is_visible_in_tree():
				continue
			var contact: Variant = ProjectileImpact.mesh_contact(mesh, from, to)
			if contact is Vector3:
				var distance := from.distance_squared_to(contact)
				if distance < best_distance:
					best_distance = distance
					hit["point"] = contact
					hit["shield"] = shield
	return hit


func _projectile_shield() -> Node3D:
	var weapon: Dictionary = GameData.WEAPON_DEFS.get(get_equipped_weapon_id(), {})
	var offhand: String = weapon.get("proc_offhand", "")
	if offhand not in ["BUCKLER_SHIELD", "TARGET_SHIELD"]:
		return null
	if _skinned_trial is CragBornTrial and _skinned_trial.visible:
		return _skinned_trial._skeleton.get_node_or_null("Offhand") as Node3D
	return _visual_root.find_child(offhand, true, false) as Node3D if _visual_root != null else null


func embed_projectile(hit: Dictionary, kind: String, tier: int, basis: Basis) -> void:
	var attachment: Node3D = hit.get("shield")
	if attachment == null and hit.has("bone"):
		attachment = ProjectileImpact.bone_anchor(_skinned_trial._skeleton, int(hit["bone"]))
	var point: Vector3 = hit["point"]
	if attachment == null:
		attachment = _projectile_fallback_anchor(hit["zone"], point)
		if attachment != null:
			point = attachment.global_position.lerp(point, 0.28)
	if _embedded_projectiles == null:
		_embedded_projectiles = ProjectileImpact.new()
	_embedded_projectiles.stick(attachment if attachment != null else self, kind, tier, Transform3D(basis, point))


func _projectile_fallback_anchor(zone: GameData.HitZone, point: Vector3) -> Node3D:
	var side := "L" if to_local(point).x > 0.0 else "R"
	var bone_name := "Chest"
	var pivot_name := "ChestPivot"
	match zone:
		GameData.HitZone.HEAD:
			bone_name = "Head"
			pivot_name = "HeadPivot"
		GameData.HitZone.ARMS:
			bone_name = "UpperArm." + side
			pivot_name = "Shoulder" + side
		GameData.HitZone.LEGS:
			bone_name = "LowerLeg." + side
			pivot_name = "Knee" + side
	if _skinned_trial != null and _skinned_trial.visible:
		var skeleton := _skinned_trial._skeleton
		var bone := skeleton.find_bone(bone_name)
		if bone >= 0:
			return ProjectileImpact.bone_anchor(skeleton, bone)
	return _visual_root.find_child(pivot_name, true, false) as Node3D if _visual_root != null else null


func _clear_embedded_projectiles() -> void:
	if _embedded_projectiles != null:
		_embedded_projectiles.clear()


func _upright_hit_zone(world_contact: Vector3) -> GameData.HitZone:
	var contact := to_local(world_contact)
	var eye_height := get_eye_height() - _rider_lift
	if contact.y >= eye_height * 0.91:
		return GameData.HitZone.HEAD
	if contact.y < eye_height * 0.53:
		return GameData.HitZone.LEGS
	if absf(contact.x) > eye_height * 0.22:
		return GameData.HitZone.ARMS
	return GameData.HitZone.TORSO


func take_damage(amount: float, attacker: Node, attacker_faction: int, weapon: Dictionary = {},
		impact_direction: Vector3 = Vector3.ZERO, hit_zone: GameData.HitZone = GameData.HitZone.TORSO,
		hit: Dictionary = {}) -> void:
	if is_dead or not ArenaRules.allows_attack(attacker, self):
		return
	if is_wounded:
		if weapon.has("damage_type") and can_receive_finisher(attacker_faction):
			_die(attacker, attacker_faction, _body_hit_direction(attacker, impact_direction), true, hit_zone)
		return
	if GameState.has_truce(faction_id, attacker_faction):
		return
	var total_armor := armor + _buff_armor_bonus
	var mitigated := UnitStats.mitigated_damage(amount, total_armor)
	var damage_type := int(weapon.get("damage_type", -1))
	if damage_type >= 0:
		var armor_def: Dictionary = GameData.ARMOR_DEFS[get_equipped_armor_id()]
		mitigated = UnitStats.zoned_damage(amount, total_armor - _armor_item_bonus, armor_def, damage_type, hit_zone)
	if is_arena_combatant and hp - mitigated <= 0.0:
		hp = maxf(1.0, max_hp * 0.20)
		is_arena_combatant = false
		arena_recovery_remaining = ArenaRules.RECOVERY_DURATION if is_leader else 55.0
		_clear_embedded_projectiles()
		is_raiding = false
		clear_combat_target()
		_knockback_vel = Vector3.ZERO
		_stagger_remaining = 0.0
		_pinned_remaining = 0.0
		velocity = Vector3.ZERO
		play_voice("voice_hit")
		var sm_ko: Node = GameState.get_node_or_null("/root/SoundManager")
		if sm_ko != null:
			sm_ko.play_ui_sfx("ui_click", 0.05)
		CombatVFX.spawn_damage_popup(self, "Knocked Out!", Color(1.0, 0.72, 0.22), 1.15)
		if GameState.arena_bout.has("arena_pos"):
			global_position = (GameState.arena_bout["arena_pos"] as Vector3) + Vector3(0.0, 0.0, 6.2)
		GameState.spatial_index.update_unit(self)
		_update_hp_bar()
		GameState.arena_state_changed.emit()
		return
	hp -= mitigated
	if hp > 0.0 and damage_type >= 0 and not ArenaRules.is_in_bout(self):
		_record_combat_wound(damage_type, hit_zone, mitigated)
	_update_hp_bar()

	# Directional damage flinch, knockback & hit feedback
	_set_hit_flash(0.16)
	var atk_is_boss: bool = (attacker != null and attacker.get("is_boss") == true)
	var atk_is_brute: bool = (attacker != null and attacker.get("warrior_class") != null and int(attacker.get("warrior_class")) == GameData.WarriorClass.BRUTE and (attacker.get("role") == GameData.Role.WARRIOR or attacker.get("is_caveman") == true))
	var from_creature := attacker != null and attacker.has_method("projectile_hit_center")
	var direction := _world_hit_direction(attacker, impact_direction, not weapon.is_empty())
	var hit_dir_body := (global_basis.inverse() * direction).normalized() if direction != Vector3.ZERO else Vector3.BACK
	var knocked_back := false
	if hp > 0.0:
		if direction != Vector3.ZERO:
			var force_multiplier := 1.45 if atk_is_boss or atk_is_brute else 1.0
			knocked_back = _apply_hit_push(direction, weapon, attacker_faction, force_multiplier, from_creature)
		_apply_typed_hit_reaction(damage_type, mitigated / maxf(max_hp, 1.0), knocked_back)

	var ckey := _get_class_key()
	var has_shield := ckey in ["SPEARMAN", "JAVELINEER", "LEADER", "TRAINEE"]
	if equipped_weapon_id != "":
		var equipped: Dictionary = GameData.WEAPON_DEFS[equipped_weapon_id]
		has_shield = equipped["proc_offhand"] in ["BUCKLER_SHIELD", "TARGET_SHIELD"]
	var heavy_pose := damage_type < 0 or damage_type == GameData.DamageType.BLUNT
	var is_heavy: bool = knocked_back or (heavy_pose and mitigated >= max_hp * 0.16) or atk_is_boss or atk_is_brute
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		var blocked_dmg := amount - mitigated
		var is_shielded_block: bool = (has_shield or has_armor) and (blocked_dmg >= 2.0 or (has_shield and not is_heavy))
		var hit_cue := "shield_block" if is_shielded_block else "melee_hit"
		sm.play_sfx_3d(hit_cue, global_position, 0.08, -1.0)
	if (faction_id == 0 and attacker_faction != 0 and (attacker == null or attacker.get("is_child") != true)) or (attacker_faction == 0 and faction_id != 0 and not is_child):
		GameState.notify_combat_audio(14.0)
	if faction_id == 0 and mitigated > 0.0 and attacker_faction != 0 and (attacker == null or attacker.get("is_child") != true):
		if is_leader:
			GameState.notify_map_alert("chieftain_damaged", global_position, "Chieftain under attack")
		else:
			var rally_commands: Node = GameState.combat_command_system
			if is_instance_valid(rally_commands) and (rally_commands.is_reforming(self) or (squad_order == GameData.SquadOrder.HOLD and rally_commands.get_rally_position() != null)):
				GameState.notify_map_alert("rally_engaged", global_position, "Rallying squad engaged")
	_animator.trigger_damage(hit_dir_body, is_heavy, has_shield)
	_skinned_hit_priority = _npc_melee_swing == null
	if _skinned_trial != null and _skinned_hit_priority:
		_skinned_trial.restart_clip(&"Hit")

	if attacker != null and is_instance_valid(attacker) and attacker is CharacterBody3D and attacker.get("is_dead") != true and attacker.get("is_wounded") != true:
		_self_defense_target = attacker
		_self_defense_timer = 6.0

	var dmg_col := Color(1.0, 0.25, 0.22) if faction_id == 0 else Color(1.0, 0.88, 0.28)
	CombatVFX.spawn_damage_popup(self, "-%d" % roundi(mitigated), dmg_col, 1.0, 2.15, CombatMarks.hit(damage_type, hit_zone))
	if damage_type >= 0 and not hit.has("shield"):
		var point := _paint_surface_wound(damage_type, hit_zone, hit, direction, mitigated / maxf(max_hp, 1.0))
		if damage_type != GameData.DamageType.BLUNT:
			CombatVFX.spawn_blood_spurt(self, point, direction)

	# Provoke diplomacy if player hits neutral tribe or vice versa
	if attacker_faction == 0 and ((faction_id >= 1 and faction_id <= 4) or faction_id == 6):
		GameState.set_diplomatic_state(0, faction_id, GameData.DiplomaticState.AT_WAR)
	elif ((attacker_faction >= 1 and attacker_faction <= 4) or attacker_faction == 6) and faction_id == 0:
		GameState.set_diplomatic_state(0, attacker_faction, GameData.DiplomaticState.AT_WAR)

	if hp <= 0.0:
		var overkill := -hp >= max_hp * 0.50
		if not overkill and is_revolting and original_faction_id == 0:
			enter_wounded_state()
		elif not overkill and not is_leader and faction_id >= 0 and not ArenaRules.is_in_bout(self) \
				and attacker_faction >= -2 and (attacker != null or (damage_type >= 0 and attacker_faction >= 0)):
			enter_wounded_state(attacker_faction)
		else:
			_die(attacker, attacker_faction, hit_dir_body, overkill and not ArenaRules.is_in_bout(self), hit_zone)
			return
	play_voice("voice_hit")


func _world_hit_direction(attacker: Node, impact: Vector3, use_facing: bool) -> Vector3:
	if impact == Vector3.ZERO and attacker is Node3D:
		impact = global_position - (attacker as Node3D).global_position
		if use_facing and Vector2(impact.x, impact.z).length_squared() <= 0.001:
			impact = -(attacker as Node3D).global_basis.z
	impact.y = 0.0
	return impact.normalized() if impact.length_squared() > 0.001 else Vector3.ZERO


func _body_hit_direction(attacker: Node, impact: Vector3) -> Vector3:
	var direction := _world_hit_direction(attacker, impact, true)
	return (global_basis.inverse() * direction).normalized() if direction != Vector3.ZERO else Vector3.BACK


func _apply_typed_hit_reaction(damage_type: int, damage_ratio: float, knocked_back: bool) -> void:
	match damage_type:
		GameData.DamageType.BLUNT:
			var stagger_ratio := damage_ratio * (1.0 - _knockback_resistance())
			if stagger_ratio >= 0.25 and not knocked_back:
				var duration := lerpf(0.30, 0.60, clampf((stagger_ratio - 0.25) / 0.25, 0.0, 1.0))
				_stagger_remaining = maxf(_stagger_remaining, duration)
				_interrupt_attack_for_stagger()
		GameData.DamageType.STAB:
			if damage_ratio >= 0.08:
				var duration := lerpf(0.20, 0.45, clampf((damage_ratio - 0.08) / 0.24, 0.0, 1.0))
				_pinned_remaining = maxf(_pinned_remaining, duration)


func hit_movement_multiplier() -> float:
	return 0.65 if _pinned_remaining > 0.0 else 1.0


func _record_combat_wound(damage_type: int, zone: GameData.HitZone, damage: float) -> void:
	var arm_injured := combat_wounds.has("arm_days")
	var leg_injured := combat_wounds.has("leg_days")
	var previous_daze := float(combat_wounds.get("daze_seconds", 0.0))
	WoundRules.add_hit(combat_wounds, damage_type, zone, damage / maxf(max_hp, 1.0))
	if arm_injured != combat_wounds.has("arm_days") or leg_injured != combat_wounds.has("leg_days"):
		recalculate_stats(false, true)
	if float(combat_wounds.get("daze_seconds", 0.0)) > previous_daze:
		_interrupt_attack_for_stagger()
	_wound_care_remaining = 0.0


func is_staggered() -> bool:
	return _stagger_remaining > 0.0 or (combat_wounds.has("daze_seconds") and not ArenaRules.is_in_bout(self))


func _interrupt_attack_for_stagger() -> void:
	_npc_melee_swing = null
	_npc_guard_remaining = 0.0
	_npc_parry_ready = false
	velocity.x = 0.0
	velocity.z = 0.0
	_swing_timer = 0.0
	_animator.cancel_attack()
	if is_player_controlled and is_instance_valid(GameState.player_controller):
		GameState.player_controller.interrupt_leader_attack()


func _knockback_resistance() -> float:
	var effective_lineage := GameData.resolve_effective_lineage(lineage, is_caveman)
	return GameData.LINEAGE_DATA[effective_lineage]["knockback_resist"]


func _apply_hit_push(direction: Vector3, weapon: Dictionary, attacker_faction: int, force_multiplier: float, from_creature: bool) -> bool:
	var resist := _knockback_resistance()
	if from_creature:
		_knockback_vel = direction * HIT_PUSH * (1.0 - resist * 0.7) * force_multiplier
		return false

	var faction: Dictionary = GameState.factions.get(attacker_faction, {})
	var valk_spear: bool = weapon.get("id", "") in ["GREAT_SPEAR", "STONE_SPEAR", "BARBED_JAVELIN"] \
		and faction.get("patron_god") == GameData.PatronGod.VALK_TOR
	var chance: float = float(weapon.get("knockback_chance", 0.0)) + (0.10 if valk_spear else 0.0)
	var knocked_back := GameState.roll_knockback(chance * (1.0 - resist))
	var force := HIT_PUSH * 0.25
	if knocked_back:
		force = float(weapon["knockback_force"]) * (1.25 if valk_spear else 1.0)
		_stagger_remaining = KNOCKBACK_STAGGER_SECONDS
		_interrupt_attack_for_stagger()
	_knockback_vel = direction * force * (1.0 - resist) * force_multiplier
	return knocked_back


func _die(killer: Node, killer_faction: int, hit_dir_body: Vector3 = Vector3.BACK,
		violent_death: bool = false, hit_zone: GameData.HitZone = GameData.HitZone.TORSO) -> void:
	if is_dead:
		return
	_npc_melee_swing = null
	_ragdoll_requested = violent_death and _skinned_trial != null \
		and HumanRagdoll.is_near_detail_source(self, GameState.get_faction_leader(0))
	is_dead = true
	_refresh_wound_indicator()
	_clear_embedded_projectiles()
	if _overhaul_route != null:
		_overhaul_route.cancel()
	hp = 0.0
	_clear_gather_job()
	_unregister_from_index()
	if is_wounded:
		faction_id = original_faction_id
		is_wounded = false
		is_healing_in_shack = false
		clear_rescue_claim()

	var gives_loot := not is_arena_opponent and not has_meta("shrine_opponent")
	if gives_loot and GameState.has_tenet(killer_faction, "BLOOD_SACRIFICE"):
		GameState.add_resource(killer_faction, "faith", 8.0)
		if killer != null and is_instance_valid(killer) and killer.has_method("heal"):
			killer.heal(10.0)
	if gives_loot and killer_faction in [0, 1, 2, 3, 4, 6] and killer_faction != faction_id:
		GameState.award_xp(killer_faction, 75.0 if is_leader else 18.0, "Combat victory")

	# Capturing defeated Nomadic Cavemen for Enlightenment
	if is_caveman and gives_loot and killer_faction == 0 and GameState.factions.has(0):
		GameState.factions[0]["captured_cavemen"] += 1
		GameState.add_resource(0, "food", 5.0)
		GameState.add_resource(0, "bone", 2.0)
		GameState.push_log("Captured Nomadic Caveman %s! Enlighten them in [C] Colony." % unit_name, "success")

	# Tribal Succession if Player Leader falls (synchronous so there is no leaderless save window)
	if faction_id == 0 and is_leader:
		GameState.shrines.leader_fell.call_deferred(GameState, self)
		is_player_controlled = false
		var fc = GameState.faction_controllers.get(0)
		if fc != null and fc.has_method("handle_player_leader_death"):
			fc.handle_player_leader_death(self)
	elif ((faction_id >= 1 and faction_id <= 4) or faction_id == 6) and is_leader:
		GameState.trigger_conquest_if_eligible(faction_id, killer_faction)
	elif faction_id == 0:
		GameState.push_log("%s (%s) has fallen." % [unit_name, GameData.ROLE_NAMES.get(role, "Tribesman")], "warning")

	collision_layer = 0
	collision_mask = 0
	if _hp_bg != null:
		_hp_bg.visible = false
	if _hp_fill != null:
		_hp_fill.visible = false
	if _selection_ring != null:
		_selection_ring.visible = false
	if _state_label != null:
		_state_label.visible = false
	if _leader_nameplate != null:
		_leader_nameplate.hide()
	velocity = Vector3.ZERO
	_knockback_vel = Vector3.ZERO
	_stagger_remaining = 0.0
	_pinned_remaining = 0.0
	_death_timer = 8.0
	if _ragdoll_requested:
		_ragdoll_direction = (global_basis * hit_dir_body).normalized()
		match hit_zone:
			GameData.HitZone.HEAD:
				_ragdoll_bone = "Head"
			GameData.HitZone.ARMS:
				_ragdoll_bone = "UpperArm.R" if hit_dir_body.x < 0.0 else "UpperArm.L"
			GameData.HitZone.LEGS:
				_ragdoll_bone = "UpperLeg.R" if hit_dir_body.x < 0.0 else "UpperLeg.L"
	var dv := -1
	if is_caveman or (role == GameData.Role.WARRIOR and warrior_class == GameData.WarriorClass.BRUTE):
		dv = TribesmanAnimator.DeathVariant.KNEE_CRUMPLE
	elif absf(hit_dir_body.x) > 0.50:
		dv = TribesmanAnimator.DeathVariant.SIDE_COLLAPSE
	elif hit_dir_body.z < -0.25:
		dv = TribesmanAnimator.DeathVariant.KNEE_CRUMPLE
	else:
		dv = TribesmanAnimator.DeathVariant.BACKWARD_STAGGER
	_animator.trigger_death(dv, hit_dir_body)
	if dv == TribesmanAnimator.DeathVariant.KNEE_CRUMPLE:
		_death_anim_state = "DEATH_KNEE_CRUMPLE"
	elif dv == TribesmanAnimator.DeathVariant.SIDE_COLLAPSE:
		_death_anim_state = "DEATH_SIDE_COLLAPSE"
	else:
		_death_anim_state = "DEATH_BACK"
	if _skinned_trial != null:
		_set_trial_visible(true)
		if not _ragdoll_requested:
			_start_death_clip()
	CombatVFX.spawn_damage_popup(self, "SLAIN!", Color(1.0, 0.20, 0.16), 1.35)
	CombatVFX.spawn_blood_pool(self, 0.72)
	GameState.call_deferred("check_victory_conditions")


func _set_hit_flash(duration: float) -> void:
	_hit_flash_timer = maxf(_hit_flash_timer, duration)
	if _skinned_trial != null:
		_set_trial_visible(true)
		_skinned_trial.set_hit_flash(_hit_flash_ratio())
	elif _visual_root != null:
		CombatVFX.apply_overlay_recursive(_visual_root, CombatVFX.get_hit_flash_material())


func _update_hit_flash(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _skinned_trial != null:
			_skinned_trial.set_hit_flash(_hit_flash_ratio())
		elif _hit_flash_timer <= 0.0 and _visual_root != null:
			CombatVFX.apply_overlay_recursive(_visual_root, null)


func _process_dead_corpse(delta: float) -> void:
	_update_hit_flash(delta)
	if _ragdoll_requested and HumanRagdoll.request_build_slot():
		_ragdoll_requested = false
		_ragdoll = HumanRagdoll.start(_skinned_trial._skeleton, _ragdoll_direction, _ragdoll_bone)
		if _ragdoll == null:
			_start_death_clip()
	if _skinned_trial == null:
		_animator.update(delta, {"is_dead": true})
	elif _ragdoll == null and not _ragdoll_requested:
		_skinned_trial.update_action(_death_anim_state, 0.0, delta, _is_psx_jitter_enabled(), _hit_flash_ratio())
	_death_timer -= delta
	if _death_timer <= 1.0 and _ragdoll == null:
		var s := clampf(_death_timer, 0.05, 1.0)
		if _visual_root != null:
			_visual_root.scale = Vector3(1.0, s, 1.0)
		if _skinned_trial != null:
			_skinned_trial.squash_corpse(s)
	if _death_timer <= 0.0:
		queue_free()


func _start_death_clip() -> void:
	_skinned_trial.restart_clip(&"Death")
	_skinned_trial.update_action(_death_anim_state, 0.0, 0.0, _is_psx_jitter_enabled(), _hit_flash_ratio())


func _update_wounded_animation(delta: float) -> void:
	if _skinned_trial == null:
		_animator.update(delta, {"is_wounded": true})
	else:
		_skinned_trial.update_action("WOUNDED", 0.0, delta, _is_psx_jitter_enabled(), _hit_flash_ratio(), unit_id, true)
	if _state_label != null:
		_state_label.visible = true
		_state_label.position = Vector3(0.0, 1.35, 0.0)
		var wl_text: String = ""
		var wl_col := Color(1.0, 0.72, 0.22)
		if is_healing_in_shack:
			wl_text = "Healing at the Shack"
			wl_col = Color(0.45, 0.95, 0.60)
		elif being_rescued:
			wl_text = "Rescue in progress"
			wl_col = Color(0.55, 0.85, 1.0)
		else:
			var aid := "  ·  E Aid" if original_faction_id == 0 else ""
			wl_text = "Wounded%s  ·  %ds" % [aid, ceili(maxf(wounded_timer, 0.0))]
		if wl_text != _last_label_text:
			_last_label_text = wl_text
			_state_label.text = wl_text
			_state_label.modulate = wl_col


func _update_procedural_animation(delta: float) -> void:
	if _knockback_vel.length_squared() > 0.04:
		move_and_collide(_knockback_vel * delta)
		_clamp_to_world_bounds()
		_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, minf(1.0, 11.0 * delta))
	else:
		_knockback_vel = Vector3.ZERO

	var horiz_speed := 0.0
	if velocity.x != 0.0 or velocity.z != 0.0:
		horiz_speed = Vector2(velocity.x, velocity.z).length()
	if _last_anim_pos != Vector3.ZERO and _last_anim_pos != global_position and delta > 0.0001:
		var dp := Vector2(global_position.x - _last_anim_pos.x, global_position.z - _last_anim_pos.z).length() / delta
		horiz_speed = maxf(horiz_speed, dp * 0.85)
	_last_anim_pos = global_position

	if _swing_timer > 0.0:
		if not _animator.is_attacking():
			play_attack_animation("", _swing_duration)
		_swing_timer = maxf(0.0, _swing_timer - delta)

	if _first_person_hidden:
		if _animator.is_attacking() or _animator.is_taking_damage() or _is_working_this_frame or horiz_speed > 0.15 or _mounted:
			_fp_anim_idle_time = 0.0
		elif _fp_anim_idle_time >= 0.24:
			return
		else:
			# Leave time for the standing pose to blend in before freezing its shadow.
			_fp_anim_idle_time += delta

	var cdef := _get_class_def()
	if _skinned_trial == null:
		_animator.update(delta, {
			"horiz_speed": horiz_speed,
			"mounted": _mounted,
			"riding_leg_spread": _riding_leg_spread,
			"is_working": _is_working_this_frame,
			"idle_stance": str(cdef.get("idle_stance", "RELAXED")),
			"work_anim": str(cdef.get("work_anim", "WORK_BUILD")),
		})
		return

	_animator.advance_action_timers(delta)
	var anim_state := "IDLE"
	if _animator.is_taking_damage() and (_skinned_hit_priority or not _animator.is_attacking()):
		anim_state = "DAMAGE_HEAVY"
	elif _animator.is_attacking():
		if _active_attack_anim != "":
			anim_state = _active_attack_anim
		else:
			var eff_wid := get_equipped_weapon_id()
			if eff_wid != "" and GameData.WEAPON_DEFS.has(eff_wid):
				anim_state = str(GameData.WEAPON_DEFS[eff_wid].get("attack_anim", cdef.get("attack_anim", "TOOL_SWING")))
			else:
				anim_state = str(cdef.get("attack_anim", "TOOL_SWING"))
	elif _npc_guard_remaining > 0.0:
		anim_state = "NPC_GUARD"
	elif _is_working_this_frame:
		anim_state = str(cdef.get("work_anim", "WORK_BUILD"))
	elif horiz_speed > 0.25 and not _mounted:
		anim_state = "KITE" if _kiting_this_frame else "WALK"
	var pose_cadence_id := unit_id if not is_player_controlled and not _mounted else -1
	var animation_delta := delta * float(_npc_melee_swing.clip_speed) if _npc_melee_swing != null else delta
	var allow_half_rate := not is_player_controlled and not _mounted and not is_arena_combatant and not is_arena_opponent \
		and (_npc_melee_swing == null or not bool(_npc_melee_swing.in_contact_window()))
	_skinned_trial.update_action(anim_state, horiz_speed, animation_delta, not _first_person_hidden and _is_psx_jitter_enabled(),
		_hit_flash_ratio(), pose_cadence_id, allow_half_rate)
	if _mounted:
		_skinned_trial.apply_riding_pose(_riding_leg_spread)


func convert_to_faction(new_faction_id: int, enlighten_bonus: bool = false) -> void:
	faction_id = new_faction_id
	original_faction_id = new_faction_id
	is_leader = false
	is_player_controlled = false
	is_caveman = false
	archetype = ""
	is_revolting = false
	is_wounded = false
	is_healing_in_shack = false
	being_rescued = false
	_rescue_shaman = null
	_rescue_lease_timer = 0.0
	_field_aid_applied = false
	is_raiding = false
	_retreating_to_heal = false
	assigned_outpost_id = ""
	_porter_cargo.clear()
	_porter_returning = false
	_outpost_work_timer = 0.0
	travel_group_id = -1
	travel_target = Vector3.ZERO
	if _selection_ring != null and is_instance_valid(_selection_ring):
		_selection_ring.visible = false
	morale = maxf(morale, 72.0)
	role = GameData.Role.FORAGER
	squad_order = GameData.SquadOrder.FOLLOW
	if enlighten_bonus and GameState.has_tenet(new_faction_id, "KINSHIP"):
		weapon_tier = maxi(weapon_tier, 2)
	_rebuild_visual()
	GameState.apply_recruit_perks(new_faction_id, self)


func promote_to_player_leader() -> void:
	_promote_to_leader(true)


func promote_to_rival_leader() -> void:
	warrior_class = GameData.WarriorClass.SPEARMAN
	_promote_to_leader(false)


func _promote_to_leader(player_controlled: bool) -> void:
	is_leader = true
	is_player_controlled = player_controlled
	is_child = false
	is_raiding = false
	_retreating_to_heal = false
	assigned_outpost_id = ""
	_porter_cargo.clear()
	_porter_returning = false
	_outpost_work_timer = 0.0
	travel_group_id = -1
	travel_target = Vector3.ZERO
	role = GameData.Role.WARRIOR
	has_equipped_weapon = true
	has_armor = equipped_armor_id != "NONE"
	if GameState.factions.has(faction_id):
		GameState.factions[faction_id]["leader_name"] = unit_name
		weapon_tier = maxi(weapon_tier, int(GameState.factions[faction_id].get("tech_tier", 1)))
	_ensure_selection_ring()
	_rebuild_visual()
	recalculate_stats(false)
	hp = max_hp
	_update_hp_bar()


func set_role_and_class(new_role: int, new_warrior_class: int = -1) -> void:
	role = new_role
	if new_warrior_class >= 0:
		warrior_class = new_warrior_class
	_target_node = null
	_carry_amount = 0.0
	_work_timer = 0.0
	_active_craft_item = ""
	if faction_id == 0 and GameState.game_active and not is_leader:
		GameState.tutorial_assigned_role = true
	if role == GameData.Role.WARRIOR:
		assigned_outpost_id = ""
		if faction_id == 0 and GameState.combat_command_system != null:
			fire_at_will = bool(GameState.combat_command_system.global_fire_at_will)
		try_equip_from_stockpile()
	elif role == GameData.Role.TRAINEE:
		assigned_outpost_id = ""
	recalculate_stats(false)


static func _armor_rank(armor_id: String) -> int:
	match armor_id:
		"OBSIDIAN_PLATE":
			return 4
		"PELT_MANTLE":
			return 3
		"BONE_GUARD":
			return 2
		"HIDE_TUNIC":
			return 1
	return 0


func try_equip_from_stockpile() -> void:
	if is_child or is_dead or is_wounded or is_arena_combatant or is_arena_opponent or is_out_of_commission() or not GameState.factions.has(faction_id):
		return
	var fdata: Dictionary = GameState.factions[faction_id]
	var stock: Dictionary = fdata["stockpile"]
	var tier: int = int(fdata.get("tech_tier", 1))
	var equipped_any := false

	var target_wid := ""
	var keep_weapon := faction_id == 0 and equipped_weapon_id != ""
	if not keep_weapon and (is_leader or warrior_class == GameData.WarriorClass.BRUTE) and tier >= 3 \
			and int(stock.get("obsidian_cleavers", 0)) > 0 and equipped_weapon_id != "OBSIDIAN_CLEAVER":
		target_wid = "OBSIDIAN_CLEAVER"
	elif not has_equipped_weapon or weapon_tier < tier:
		target_wid = equipped_weapon_id if keep_weapon else GameData.resolve_default_weapon_id(GameData.Role.WARRIOR, warrior_class, is_leader, false)
	if target_wid != "":
		var weapon: Dictionary = GameData.WEAPON_DEFS[target_wid]
		var key: String = weapon["stock_key"]
		if tier >= int(weapon["min_tier"]) and int(stock.get(key, 0)) > 0:
			stock[key] = int(stock[key]) - 1
			var old_weapon: Dictionary = GameData.WEAPON_DEFS.get(equipped_weapon_id, {})
			var old_key: String = old_weapon.get("stock_key", "")
			# Replacing a weapon with a newly crafted one of the same type pays for the tier upgrade.
			if old_key != "" and old_key != key:
				stock[old_key] = int(stock.get(old_key, 0)) + 1
			equipped_weapon_id = target_wid
			has_equipped_weapon = true
			weapon_tier = tier
			equipped_any = true

	if faction_id != 0 or equipped_armor_id == "":
		var cur_rank: int = _armor_rank(get_equipped_armor_id())
		var upgrade_aid := ""
		if tier >= 3 and cur_rank < 4 and int(stock.get("obsidian_plate", 0)) > 0:
			upgrade_aid = "OBSIDIAN_PLATE"
		elif tier >= 2 and cur_rank < 3 and int(stock.get("pelt_mantle", 0)) > 0:
			upgrade_aid = "PELT_MANTLE"
		elif cur_rank < 2 and int(stock.get("armor", 0)) > 0:
			upgrade_aid = "BONE_GUARD"
		elif cur_rank < 1 and int(stock.get("hide_tunic", 0)) > 0:
			upgrade_aid = "HIDE_TUNIC"
		if upgrade_aid != "":
			var upgrade_key: String = GameData.ARMOR_DEFS[upgrade_aid]["stock_key"]
			stock[upgrade_key] = int(stock[upgrade_key]) - 1
			var old_armor: Dictionary = GameData.ARMOR_DEFS.get(equipped_armor_id, {})
			var old_akey: String = old_armor.get("stock_key", "")
			if old_akey != "":
				stock[old_akey] = int(stock.get(old_akey, 0)) + 1
			equipped_armor_id = upgrade_aid
			has_armor = true
			equipped_any = true

	if equipped_any:
		recalculate_stats(false)
		if faction_id == 0:
			GameState.resources_changed.emit(0)


func _physics_process(delta: float) -> void:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return
	if is_dead:
		if _rigid_wound_visuals != null and _rigid_wound_visuals.count > 0:
			_rigid_wound_visuals.expire(GameState.wound_visual_time)
		_process_dead_corpse(delta)
		return
	var sim_dt := delta
	if not is_player_controlled and not is_arena_combatant and not is_arena_opponent \
			and not _mounted and _knockback_vel == Vector3.ZERO and not is_out_of_commission() \
			and not _force_full_tick and delta <= 0.025 and is_physics_processing():
		var cmds_check: Node = GameState.combat_command_system
		if not (is_instance_valid(cmds_check) and bool(cmds_check.is_reforming(self))):
			var swing_ok := (_npc_melee_swing == null or not bool(_npc_melee_swing.in_contact_window()))
			if swing_ok:
				var frame := Engine.get_physics_frames()
				if _npc_melee_swing == null and velocity.x == 0.0 and velocity.z == 0.0 and not is_wounded and _attack_cd > 0.10:
					if ((frame + unit_id) % 3) != 0:
						return
					sim_dt = delta * 3.0
				else:
					if ((frame + unit_id) & 1) != 0:
						return
					sim_dt = delta * 2.0
	_force_full_tick = false
	if _rigid_wound_visuals != null and _rigid_wound_visuals.count > 0:
		_rigid_wound_visuals.expire(GameState.wound_visual_time)
	if is_leader and faction_id != 0:
		_refresh_negotiation_prompt()
	_process_combat_wounds(sim_dt)

	_nav_repath_cd = maxf(0.0, _nav_repath_cd - sim_dt)
	if _overhaul_route != null:
		_overhaul_route.advance(sim_dt)
	_scan_enemy_cd -= sim_dt
	_scan_wild_cd -= sim_dt
	_scan_bld_cd -= sim_dt
	_attack_cd = maxf(0.0, _attack_cd - sim_dt)
	_npc_guard_remaining = maxf(0.0, _npc_guard_remaining - sim_dt)
	if _npc_guard_remaining == 0.0:
		_npc_parry_ready = false
	if _npc_stamina < UnitCombatAI.NPC_STAMINA_MAX and _npc_melee_swing == null and _npc_guard_remaining == 0.0:
		var recovery := maxf(0.0, sim_dt - _npc_rest_delay)
		_npc_rest_delay = maxf(0.0, _npc_rest_delay - sim_dt)
		_npc_stamina = minf(UnitCombatAI.NPC_STAMINA_MAX, _npc_stamina + recovery * UnitCombatAI.NPC_STAMINA_REGEN)
	_pinned_remaining = maxf(0.0, _pinned_remaining - sim_dt)
	if is_staggered():
		_stagger_remaining = maxf(0.0, _stagger_remaining - sim_dt)
	_work_sfx_cd = maxf(0.0, _work_sfx_cd - sim_dt)
	_leader_blessing_cd = maxf(0.0, _leader_blessing_cd - sim_dt)
	_campfire_heal_cd = maxf(0.0, _campfire_heal_cd - sim_dt)
	_self_defense_timer = maxf(0.0, _self_defense_timer - sim_dt)
	if _self_defense_timer <= 0.0 or (typeof(_self_defense_target) != TYPE_NIL and not is_instance_valid(_self_defense_target)):
		_self_defense_target = null
	if typeof(_target_node) != TYPE_NIL and not is_instance_valid(_target_node):
		_target_node = null
	if typeof(_scan_enemy) != TYPE_NIL and not is_instance_valid(_scan_enemy):
		_scan_enemy = null
		_scan_enemy_cd = 0.0
	if typeof(_scan_wild) != TYPE_NIL and not is_instance_valid(_scan_wild):
		_scan_wild = null
		_scan_wild_cd = 0.0
	if typeof(_scan_bld) != TYPE_NIL and not is_instance_valid(_scan_bld):
		_scan_bld = null
		_scan_bld_cd = 0.0
	if _unarmed_punch_vis_timer > 0.0:
		_unarmed_punch_vis_timer = maxf(0.0, _unarmed_punch_vis_timer - sim_dt)
		if _unarmed_punch_vis_timer <= 0.0:
			_set_hand_mounts_visible(true)
	var prev_kiting := _kiting_this_frame
	_kiting_this_frame = false
	_is_working_this_frame = false
	_work_activity = UnitAIRoutines.WorkActivity.IDLE
	if _crop_retry_remaining > 0.0:
		_crop_retry_remaining = maxf(0.0, _crop_retry_remaining - sim_dt)
		if _crop_retry_remaining == 0.0:
			_crop_blocked_field = null
	if _buff_timer > 0.0:
		_buff_timer -= sim_dt
		if _buff_timer <= 0.0:
			_buff_speed_mult = 1.0
			_buff_armor_bonus = 0.0

	_update_hit_flash(sim_dt)

	if is_child:
		growth_progress += sim_dt / GameData.CHILD_GROWTH_SECONDS
		if growth_progress >= ADULT_RIG_PREFETCH_PROGRESS and not _adult_rig_requested:
			_adult_rig_requested = true
			_request_adult_rig()
		if growth_progress >= 1.0:
			is_child = false
			_rebuild_visual()
			GameState.apply_recruit_perks(faction_id, self)
			GameState.award_xp(faction_id, 4.0, "Coming of age")
			if faction_id == 0:
				GameState.push_log("%s has grown into adulthood!" % unit_name, "info")

	if is_wounded:
		_update_wounded_animation(sim_dt)
		if is_healing_in_shack:
			heal(12.0 * sim_dt)
			if hp >= max_hp:
				is_wounded = false
				is_healing_in_shack = false
				being_rescued = false
				_rescue_shaman = null
				_rescue_lease_timer = 0.0
				_field_aid_applied = false
				faction_id = original_faction_id
				downed_by_faction = -3
				morale = 65.0
				_rebuild_visual()
				recalculate_stats(false)
				hp = max_hp
				_update_hp_bar()
				if faction_id == 0:
					GameState.push_log("%s fully healed and rejoined your tribe." % unit_name, "success")
		else:
			var prev_wounded_hp := hp
			hp = minf(max_hp * 0.50, hp + 0.6 * sim_dt)
			if floori(hp) != floori(prev_wounded_hp):
				_update_hp_bar()
			if being_rescued:
				var rescuer_valid := false
				if _rescue_shaman != null and is_instance_valid(_rescue_shaman):
					var r_dead: bool = (_rescue_shaman.get("is_dead") == true)
					var r_wounded: bool = (_rescue_shaman.get("is_wounded") == true)
					var r_revolting: bool = (_rescue_shaman.get("is_revolting") == true)
					var r_role: int = int(_rescue_shaman.get("role"))
					var r_fid: int = int(_rescue_shaman.get("faction_id"))
					if not r_dead and not r_wounded and not r_revolting and r_role == GameData.Role.SHAMAN and r_fid == original_faction_id:
						rescuer_valid = true
				if rescuer_valid and _rescue_lease_timer > 0.0:
					_rescue_lease_timer = maxf(0.0, _rescue_lease_timer - sim_dt)
					if _rescue_lease_timer <= 0.0:
						clear_rescue_claim()
				else:
					clear_rescue_claim()
			if not being_rescued:
				wounded_timer -= sim_dt
				if wounded_timer <= 0.0:
					if downed_by_faction != -3:
						_die(null, downed_by_faction)
						return
					is_wounded = false
					being_rescued = false
					_rescue_shaman = null
					_rescue_lease_timer = 0.0
					hp = max_hp * 0.75
					GameState.found_rebel_faction(self)
					GameState.check_victory_conditions()
		return

	if faction_id == 0 and not is_leader and not is_child and not is_arena_combatant and not is_out_of_commission():
		if GameState.warhorn_active and GameState.current_phase == GameData.SchedulePhase.DAY_WORK:
			_warhorn_fatigue_timer += sim_dt
			if _warhorn_fatigue_timer >= 15.0:
				_warhorn_fatigue_timer = 0.0
				modify_morale(-3.0)
		if morale < 15.0 and not is_revolting and GameState.can_trigger_revolt():
			start_revolt()
			return

	var recovery_goal := global_position
	if arena_recovery_remaining > 0.0:
		recovery_goal = _process_arena_convalescence(sim_dt)

	if is_player_controlled:
		if typeof(_target_node) != TYPE_NIL:
			_clear_gather_job()
		# PlayerController drives velocity and attacks directly
		_update_procedural_animation(sim_dt)
		return

	_ai_think_cd -= sim_dt
	var had_swing := _npc_melee_swing != null
	if is_staggered() or _npc_melee_swing != null or _npc_guard_remaining > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
	elif arena_recovery_remaining > 0.0:
		if global_position.distance_to(recovery_goal) > 3.2:
			_steer_toward(recovery_goal, move_speed * 0.85)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	elif has_meta("shrine_opponent"):
		UnitCombatAI.process_shrine_raider(self)
	elif faction_id == -1:
		_process_wild_wanderer(sim_dt)
	elif faction_id == -2 or is_revolting:
		_process_rebel_ai(sim_dt)
	elif is_caveman:
		_process_feral_caveman(sim_dt)
	elif role == GameData.Role.WARRIOR and not is_leader and not is_arena_combatant and not is_arena_opponent \
			and _scan_enemy != null and is_instance_valid(_scan_enemy):
		var strike_r: float = (_cached_approach_reach if _cached_approach_reach > 0.0 else attack_range) + 0.08
		var out_of_strike: bool = global_position.distance_squared_to((_scan_enemy as Node3D).global_position) > strike_r * strike_r
		var frame := Engine.get_physics_frames()
		var skip_ai := false
		if _attack_cd > 0.15:
			skip_ai = ((frame + unit_id) % 6) != 0
		elif out_of_strike or _attack_cd > 0.0:
			skip_ai = ((frame + unit_id) & 3) != 0
		if skip_ai:
			_kiting_this_frame = prev_kiting
		else:
			_process_tribal_ai(sim_dt)
	else:
		_process_tribal_ai(sim_dt)

	if _work_activity != UnitAIRoutines.WorkActivity.GATHER and typeof(_target_node) != TYPE_NIL:
		_target_node = null

	var nav := GameState.get_overhaul_navigation()
	var cmds: Node = GameState.combat_command_system
	var use_open_npc: bool = (nav != null and not is_player_controlled and not is_arena_combatant
		and not is_arena_opponent and not _mounted and _knockback_vel == Vector3.ZERO
		and not (is_instance_valid(cmds) and bool(cmds.is_reforming(self))))
	var moved_open := false
	if use_open_npc:
		if _overhaul_motion == null:
			_overhaul_motion = OverhaulMotion.new()
			floor_max_angle = deg_to_rad(40.0)
			floor_snap_length = 0.48
		moved_open = _overhaul_motion.move_open_ground_npc(self, nav, sim_dt, GameState.spatial_index)
		if not moved_open:
			_force_full_tick = true
	if moved_open:
		_clamp_to_world_bounds()
		_last_move_idle = velocity.x == 0.0 and velocity.z == 0.0
	else:
		if not is_on_floor():
			velocity.y -= 24.0 * delta
		else:
			velocity.y = 0.0
		var moving_horiz := velocity.x != 0.0 or velocity.z != 0.0
		if nav != null or not (is_on_floor() and not moving_horiz and _knockback_vel == Vector3.ZERO and _last_move_idle):
			move_on_ground(delta, sim_dt / delta if delta > 0.0001 else 1.0)
			_clamp_to_world_bounds()
		_last_move_idle = is_on_floor() and velocity.x == 0.0 and velocity.z == 0.0
	if global_position != _last_indexed_pos:
		_last_indexed_pos = global_position
		GameState.spatial_index.update_unit(self)
	if not _kiting_this_frame and (velocity.x * velocity.x + velocity.z * velocity.z) > 0.0625:
		var desired_yaw := atan2(-velocity.x, -velocity.z)
		if absf(angle_difference(rotation.y, desired_yaw)) > 0.02:
			rotation.y = desired_yaw
	if _is_working_this_frame:
		play_work_sound()
	_update_procedural_animation(sim_dt)
	if _npc_melee_swing != null:
		UnitCombatAI.advance_melee(self, sim_dt if had_swing else delta)


func play_work_sound() -> void:
	if _work_sfx_cd > 0.0 or is_dead or is_wounded or is_player_controlled:
		return
	if _work_activity == UnitAIRoutines.WorkActivity.FISH:
		return
	var cue := ""
	match role:
		GameData.Role.BUILDER_CRAFTER:
			cue = "build_hammer"
		GameData.Role.LUMBERJACK, GameData.Role.FORAGER, GameData.Role.FARMER:
			cue = "wood_chop"
		GameData.Role.STONEKNAPPER:
			cue = "stone_mine"
		_:
			return
	_work_sfx_cd = randf_range(0.75, 1.15)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and global_position.distance_squared_to(cam.global_position) > 38.0 * 38.0:
		return
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_sfx_3d(cue, global_position, 0.10, -8.0)


func _clamp_to_world_bounds() -> void:
	var extent: float = GameState.valley_layout.unit_half_extent
	var point := global_position
	if absf(point.x) > extent or absf(point.z) > extent:
		global_position = Vector3(clampf(point.x, -extent, extent), point.y, clampf(point.z, -extent, extent))


func _process_wild_wanderer(_delta: float) -> void:
	UnitCombatAI.process_wild_wanderer(self, _delta)


func _process_feral_caveman(_delta: float) -> void:
	UnitCombatAI.process_feral_caveman(self, _delta)


func _process_rebel_ai(delta: float) -> void:
	UnitCombatAI.process_rebel_ai(self, delta)


func _process_arena_convalescence(delta: float) -> Vector3:
	var near_healer := false
	var best_shack_pos := Vector3.ZERO
	var has_shack := false
	var best_shack_d := INF
	var best_camp_pos := Vector3.ZERO
	var has_camp := false
	var best_camp_d := INF

	for b in GameState.get_faction_buildings(faction_id, "SHAMAN_SHACK", true):
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		var bp: Vector3 = (b as Node3D).global_position
		var d_sq := global_position.distance_squared_to(bp)
		if d_sq <= 6.5 * 6.5:
			near_healer = true
		if d_sq < best_shack_d:
			best_shack_d = d_sq
			best_shack_pos = bp
			has_shack = true

	for b in GameState.get_faction_buildings(faction_id, "CAMPFIRE", true):
		if not is_instance_valid(b) or b.get("is_destroyed") == true:
			continue
		var bp: Vector3 = (b as Node3D).global_position
		var d_sq := global_position.distance_squared_to(bp)
		if d_sq <= 6.5 * 6.5:
			near_healer = true
		if d_sq < best_camp_d:
			best_camp_d = d_sq
			best_camp_pos = bp
			has_camp = true

	var heal_mult := 1.75 if near_healer else 1.0
	arena_recovery_remaining = maxf(0.0, arena_recovery_remaining - delta * heal_mult)
	hp = minf(max_hp, hp + (max_hp * 0.015) * delta * heal_mult)
	_update_hp_bar()
	if arena_recovery_remaining <= 0.0:
		GameState.arena_state_changed.emit()

	if has_shack:
		return best_shack_pos
	if has_camp:
		return best_camp_pos
	if GameState.factions.has(faction_id) and bool(GameState.factions[faction_id].get("is_founded", false)):
		return _get_home_camp_pos()
	return global_position


func _process_tribal_ai(delta: float) -> void:
	var is_warrior_mode := (role == GameData.Role.WARRIOR) or is_leader or _is_warhorn_militia() or is_arena_combatant
	var player_warrior := is_warrior_mode and faction_id == 0 and not is_leader
	# These orders either search from camp or ignore enemies entirely (unless fighting in the Arena).
	if travel_group_id < 0 and not is_arena_combatant and player_warrior \
			and (squad_order == GameData.SquadOrder.GUARD_BASE or squad_order == GameData.SquadOrder.RETREAT):
		_process_player_warrior(delta, null)
		return

	if travel_group_id >= 0 and not is_leader and not is_arena_combatant:
		var retreating_raid := false
		if GameState.travelling_groups != null:
			var tg_dict: Dictionary = GameState.travelling_groups.groups.get(travel_group_id, {})
			retreating_raid = not tg_dict.is_empty() and str(tg_dict.get("kind", "")) == "raid" and str(tg_dict.get("leg", "")) == "back"
		if retreating_raid:
			_steer_toward(travel_target, move_speed, true)
			return
		var road_enemy := _find_nearest_enemy_unit(Layout.SCAN_RANGE_COMBAT if is_warrior_mode else 9.0)
		if not is_instance_valid(road_enemy):
			road_enemy = null
		if is_raiding:
			_process_ai_warrior(delta, road_enemy)
		elif is_warrior_mode and road_enemy != null:
			UnitCombatAI.engage_target(self, road_enemy)
		elif not is_warrior_mode and UnitAIRoutines.respond_to_civilian_threat(self, road_enemy):
			_work_activity = UnitAIRoutines.WorkActivity.THREAT
		else:
			_steer_toward(travel_target, move_speed, true)
		return

	# Enemy detection
	var scan_radius := Layout.SCAN_RANGE_COMBAT if is_warrior_mode else 9.0
	var enemy := _find_nearest_enemy_unit(scan_radius)
	if not is_instance_valid(enemy):
		enemy = null
	if enemy == null and is_warrior_mode:
		enemy = _find_nearest_hostile_wildlife(scan_radius)
		if not is_instance_valid(enemy):
			enemy = null

	if is_warrior_mode:
		if player_warrior:
			_process_player_warrior(delta, enemy)
		else:
			_process_ai_warrior(delta, enemy)
		return

	if UnitAIRoutines.respond_to_civilian_threat(self, enemy):
		if role == GameData.Role.FARMER:
			_clear_crop_job()
		elif is_instance_valid(_fishing_weir):
			_clear_fishing_job()
		_work_activity = UnitAIRoutines.WorkActivity.THREAT
		return

	# Daily schedule phases for civilians
	match GameState.current_phase:
		GameData.SchedulePhase.DUSK_HEARTH:
			_dusk_routine(delta)
		GameData.SchedulePhase.NIGHT_SLEEP:
			_night_routine(delta)
		_:
			_day_work_routine(delta)


func _process_player_warrior(delta: float, enemy: Node) -> void:
	if enemy != null and is_instance_valid(enemy):
		var rally_commands: Node = GameState.combat_command_system
		if is_instance_valid(rally_commands) and (
			(rally_commands.is_reforming(self) and global_position.distance_to((enemy as Node3D).global_position) <= 12.0)
			or (squad_order == GameData.SquadOrder.HOLD and rally_commands.get_rally_position() != null and UnitCombatAI.can_shoot_or_reach(self, enemy))
		):
			GameState.notify_map_alert("rally_engaged", global_position, "Rallying squad engaged")
	UnitCombatAI.process_player_warrior(self, delta, enemy)


func _process_ai_warrior(delta: float, enemy: Node) -> void:
	UnitCombatAI.process_ai_warrior(self, delta, enemy)


func _cast_rival_leader_blessing() -> void:
	UnitCombatAI.cast_rival_leader_blessing(self)


func _can_shoot_or_reach(enemy: Node) -> bool:
	return UnitCombatAI.can_shoot_or_reach(self, enemy)


func _face_point(p: Vector3) -> void:
	var target_p := Vector3(p.x, global_position.y, p.z)
	if global_position.distance_squared_to(target_p) > 0.01:
		look_at(target_p, Vector3.UP)


func _engage_target(target: Node) -> void:
	UnitCombatAI.engage_target(self, target)


func _engage_building(b: Node) -> void:
	UnitCombatAI.engage_building(self, b)


func _execute_attack_on(target: Node) -> void:
	UnitCombatAI.execute_attack_on(self, target)


func _fire_arrow_at(aim_pos: Vector3, dmg: float) -> void:
	UnitCombatAI.fire_arrow_at(self, aim_pos, dmg)


func _fire_javelin_at(aim_pos: Vector3, dmg: float) -> void:
	UnitCombatAI.fire_javelin_at(self, aim_pos, dmg)


func _dusk_routine(delta: float) -> void:
	UnitAIRoutines.run_dusk_routine(self, delta)


func _night_routine(delta: float) -> void:
	UnitAIRoutines.run_night_routine(self, delta)


func _day_work_routine(delta: float) -> void:
	UnitAIRoutines.run_day_work_routine(self, delta)


func _train_at_barracks(delta: float) -> void:
	UnitAIRoutines.run_train_at_barracks(self, delta)


func _gain_training_xp(xp_gain: float) -> void:
	UnitAIRoutines.gain_training_xp(self, xp_gain)


func award_combat_training() -> void:
	if is_dead or is_leader or is_child or role != GameData.Role.WARRIOR or not GameState.factions.has(faction_id):
		return
	var veteran_bonus := 1.5 if PerkSystem.has_battle_veterans(GameState.factions[faction_id]) else 1.0
	_gain_training_xp(5.0 * PerkSystem.BARRACKS_XP_PER_SECOND * attack_cooldown_max * veteran_bonus)


func _find_wounded_ally() -> Node:
	return UnitAIRoutines.find_wounded_ally(self)


## Beyond this range units head straight for the target (building centres are solid nav cells).
const NAV_DIRECT_RANGE := 6.0
const NAV_WAYPOINT_REACH := 2.2


func move_on_ground(delta: float, velocity_scale: float = 1.0) -> void:
	var nav := GameState.get_overhaul_navigation()
	if nav == null:
		if velocity_scale != 1.0:
			velocity.x *= velocity_scale
			velocity.z *= velocity_scale
			move_and_slide()
			velocity.x /= velocity_scale
			velocity.z /= velocity_scale
		else:
			move_and_slide()
		return
	if _overhaul_motion == null:
		_overhaul_motion = OverhaulMotion.new()
		floor_max_angle = deg_to_rad(40.0)
		floor_snap_length = 0.48
	_overhaul_motion.move(self, nav, delta, not is_player_controlled, velocity_scale)


func _nav_waypoint(target_pos: Vector3) -> Vector3:
	var overhaul := GameState.get_overhaul_navigation()
	if overhaul != null:
		if _overhaul_route == null:
			_overhaul_route = OverhaulRoute.new()
		return _overhaul_route.waypoint(overhaul, global_position, target_pos)
	var nav = GameState.valley_nav
	if not nav.is_ready():
		return target_pos
	var flat_target := Vector3(target_pos.x, 0.0, target_pos.z)
	var needs_path: bool = _nav_target.distance_squared_to(flat_target) > 16.0 or _nav_revision != nav.revision
	if _nav_repath_cd <= 0.0:
		# Reuse a valid route while the unit moves. Stalled units retry after the normal delay.
		var stalled := global_position.distance_squared_to(_nav_progress_pos) < 0.25
		needs_path = needs_path or _nav_path.is_empty() or stalled
		_nav_progress_pos = global_position
		_nav_repath_cd = randf_range(0.45, 0.65)
	if needs_path:
		_nav_path = nav.find_path(global_position, target_pos)
		_nav_idx = 0
		_nav_target = flat_target
		_nav_revision = nav.revision
	while _nav_idx < _nav_path.size() - 1:
		var wp: Vector3 = _nav_path[_nav_idx]
		var dx: float = wp.x - global_position.x
		var dz: float = wp.z - global_position.z
		var can_skip: bool = nav.has_gate_clearance(global_position, _nav_path[_nav_idx + 1])
		var reach := NAV_WAYPOINT_REACH if can_skip else 0.11
		if dx * dx + dz * dz > reach * reach:
			break
		_nav_idx += 1
	if _nav_idx < _nav_path.size() - 1:
		return _nav_path[_nav_idx]
	return target_pos


func _steer_toward(target_pos: Vector3, spd: float, follow_route: bool = false) -> void:
	spd *= hit_movement_multiplier()
	var goal := target_pos
	var raw := target_pos - global_position
	raw.y = 0.0
	var using_overhaul := GameState.get_overhaul_navigation() != null
	var gate_clear: bool = true if using_overhaul else GameState.valley_nav.has_gate_clearance(global_position, target_pos)
	if using_overhaul or follow_route or raw.length_squared() > NAV_DIRECT_RANGE * NAV_DIRECT_RANGE or not gate_clear:
		goal = _nav_waypoint(target_pos)
	var diff := goal - global_position
	diff.y = 0.0
	var stop_distance := 0.08 if using_overhaul else (0.2 if gate_clear else 0.09)
	if diff.length() > stop_distance:
		var dir := diff.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
	else:
		velocity.x = 0.0
		velocity.z = 0.0


func _follow_point(center: Vector3, spacing: float) -> void:
	var offset := Vector3(cos(_patrol_angle), 0.0, sin(_patrol_angle)) * spacing
	var goal := center + offset
	if global_position.distance_to(goal) > 1.8:
		_steer_toward(goal, move_speed * _buff_speed_mult)
	else:
		velocity.x = 0.0
		velocity.z = 0.0


func _patrol_around(center: Vector3, radius: float, delta: float) -> void:
	_patrol_angle += delta * 0.35
	var goal := center + Vector3(cos(_patrol_angle) * radius, 0.0, sin(_patrol_angle) * radius)
	if global_position.distance_to(goal) > 1.5:
		_steer_toward(goal, move_speed * 0.65)
	else:
		velocity.x = 0.0
		velocity.z = 0.0


func _get_home_camp_pos() -> Vector3:
	if GameState.factions.has(faction_id):
		return GameState.factions[faction_id].get("camp_position", Vector3.ZERO)
	return Vector3.ZERO


func _get_nearest_dropoff_pos() -> Vector3:
	return UnitAIRoutines.get_nearest_dropoff_pos(self)


func _find_nearest_blueprint() -> Node:
	return UnitAIRoutines.find_nearest_blueprint(self)


func _find_nearest_resource_node(types: Array, around: Vector3, max_dist: float) -> Node:
	return UnitAIRoutines.find_nearest_resource_node(types, around, max_dist)


func _find_nearest_prey(max_dist: float) -> Node:
	return UnitAIRoutines.find_nearest_prey(self, max_dist)


func _set_hand_mounts_visible(vis: bool) -> void:
	if _visual_root != null:
		HumanMeshBuilder.set_hand_mounts_visible(_visual_root, vis)
	if _skinned_trial != null:
		_skinned_trial.set_hand_mounts_visible(vis)


func _engage_unarmed_self_defense(target: Node) -> void:
	UnitCombatAI.engage_unarmed_self_defense(self, target)


## Re-acquisition of scan targets is staggered (0.18-0.28 s jitter per unit); cached targets are revalidated every call.
func _scan_jitter() -> float:
	return randf_range(0.18, 0.28)


static func _cache_alive(n: Node) -> bool:
	return n != null and is_instance_valid(n) and not n.is_queued_for_deletion() and n.get("is_dead") != true


func clear_combat_target() -> void:
	_melee_approach = null
	_npc_melee_swing = null
	_npc_guard_remaining = 0.0
	_npc_parry_ready = false
	_target_node = null
	_self_defense_target = null
	_self_defense_timer = 0.0
	_scan_enemy = null
	_scan_wild = null
	_scan_bld = null
	_scan_enemy_cd = 0.0
	_scan_wild_cd = 0.0
	_scan_bld_cd = 0.0


func _find_nearest_hostile_wildlife(radius: float) -> Node:
	return _find_cached_wildlife_near_point(global_position, radius)


func _find_cached_wildlife_near_point(point: Vector3, radius: float) -> Node:
	if typeof(_scan_wild) != TYPE_NIL and not is_instance_valid(_scan_wild):
		_scan_wild = null
		_scan_wild_cd = 0.0
	if not is_arena_combatant and not is_arena_opponent and _scan_wild_cd > 0.0 and is_equal_approx(_scan_wild_radius, radius):
		if typeof(_scan_wild) == TYPE_NIL:
			return null
		if _cache_alive(_scan_wild) and UnitAIRoutines.is_wildlife_hostile_to_faction(_scan_wild, faction_id, self):
			return _scan_wild
	_scan_wild_cd = _scan_jitter()
	_scan_wild_radius = radius
	_scan_wild = UnitAIRoutines.find_hostile_wildlife_near_point(self, point, radius)
	return _scan_wild


func _find_nearest_enemy_unit(radius: float) -> Node:
	return _find_cached_enemy_near_point(global_position, radius)


func _find_cached_enemy_near_point(point: Vector3, radius: float) -> Node:
	if typeof(_scan_enemy) != TYPE_NIL and not is_instance_valid(_scan_enemy):
		_scan_enemy = null
		_scan_enemy_cd = 0.0
	if not is_arena_combatant and not is_arena_opponent and _scan_enemy_cd > 0.0 and is_equal_approx(_scan_enemy_radius, radius):
		if typeof(_scan_enemy) == TYPE_NIL:
			return null
		if (_cache_alive(_scan_enemy) and not _scan_enemy.is_wounded
				and GameState.is_hostile(faction_id, _scan_enemy.faction_id)
				and (not GameState.is_arena_bout_active() or ArenaRules.allows_attack(self, _scan_enemy))):
			return _scan_enemy
	_scan_enemy_radius = radius
	_scan_enemy = _find_enemy_near_point(point, radius)
	if _scan_enemy != null and global_position.distance_squared_to((_scan_enemy as Node3D).global_position) <= 9.0:
		_scan_enemy_cd = randf_range(0.80, 1.20)
	else:
		_scan_enemy_cd = _scan_jitter()
	return _scan_enemy


func _find_enemy_near_point(point: Vector3, radius: float) -> Node:
	return UnitAIRoutines.find_enemy_near_point(self, point, radius)


func _find_nearest_enemy_building(radius: float) -> Node:
	if is_arena_combatant or is_arena_opponent:
		return null
	if typeof(_scan_bld) != TYPE_NIL and not is_instance_valid(_scan_bld):
		_scan_bld = null
		_scan_bld_cd = 0.0
	if _scan_bld_cd > 0.0 and is_equal_approx(_scan_bld_radius, radius):
		if typeof(_scan_bld) == TYPE_NIL:
			return null
		if (is_instance_valid(_scan_bld) and not _scan_bld.is_queued_for_deletion()
				and not _scan_bld.is_destroyed and GameState.is_hostile(faction_id, _scan_bld.faction_id)):
			return _scan_bld
	_scan_bld_cd = _scan_jitter()
	_scan_bld_radius = radius
	_scan_bld = UnitAIRoutines.find_nearest_enemy_building(self, radius)
	return _scan_bld


func restore_snapshot(snapshot: Dictionary) -> void:
	_clear_crop_job()
	_clear_fishing_job()
	_clear_gather_job()
	_work_activity = UnitAIRoutines.WorkActivity.IDLE
	setup(snapshot)
	_dusk_eaten_today = int(snapshot.get("dusk_eaten_today", -1))
	_night_morale_today = int(snapshot.get("night_morale_today", -1))
	_leader_blessing_cd = maxf(0.0, float(snapshot.get("leader_blessing_cd", 0.0)))
	_buff_timer = maxf(0.0, float(snapshot.get("buff_timer", 0.0)))
	if _buff_timer > 0.0:
		_buff_speed_mult = maxf(0.1, float(snapshot.get("buff_speed_mult", 1.0)))
		_buff_armor_bonus = float(snapshot.get("buff_armor_bonus", 0.0))
	else:
		_buff_speed_mult = 1.0
		_buff_armor_bonus = 0.0
	_carry_type = str(snapshot.get("carry_type", ""))
	_carry_amount = maxf(0.0, float(snapshot.get("carry_amount", 0.0)))
	if _carry_type.is_empty():
		_carry_amount = 0.0
	_field_aid_applied = bool(snapshot.get("field_aid_applied", false))
	assigned_outpost_id = str(snapshot.get("assigned_outpost_id", ""))
	_porter_returning = bool(snapshot.get("porter_returning", false))
	_porter_cargo.clear()
	var saved_cargo: Variant = snapshot.get("porter_cargo", {})
	if typeof(saved_cargo) == TYPE_DICTIONARY:
		for rk in (saved_cargo as Dictionary):
			var amt := maxf(0.0, float((saved_cargo as Dictionary)[rk]))
			if amt > 0.0:
				_porter_cargo[str(rk)] = amt
	if _porter_cargo.is_empty():
		_porter_returning = false
	travel_group_id = int(snapshot.get("travel_group_id", -1))
	travel_target = snapshot.get("travel_target", Vector3.ZERO)
	hp = clampf(float(snapshot["hp"]), 0.0, max_hp)
	_update_hp_bar()


func serialize() -> Dictionary:
	return {
		"unit_id": unit_id,
		"unit_name": unit_name,
		"faction_id": faction_id,
		"gender": gender,
		"lineage": lineage,
		"role": role,
		"warrior_class": warrior_class,
		"is_leader": is_leader,
		"is_player_controlled": is_player_controlled,
		"is_caveman": is_caveman,
		"archetype": archetype,
		"is_child": is_child,
		"growth_progress": growth_progress,
		"hungry_days": hungry_days,
		"original_faction_id": original_faction_id,
		"base_hp_stat": base_hp_stat,
		"base_melee_stat": base_melee_stat,
		"base_ranged_stat": base_ranged_stat,
		"melee_rank": melee_rank,
		"ranged_rank": ranged_rank,
		"training_xp": training_xp,
		"morale": morale,
		"is_revolting": is_revolting,
		"is_wounded": is_wounded,
		"downed_by_faction": downed_by_faction,
		"is_healing_in_shack": is_healing_in_shack,
		"being_rescued": being_rescued,
		"wounded_timer": wounded_timer,
		"arena_recovery_remaining": arena_recovery_remaining,
		"combat_wounds": combat_wounds.duplicate(),
		"is_arena_champion": is_arena_champion,
		"is_arena_combatant": is_arena_combatant,
		"field_aid_applied": _field_aid_applied,
		"has_equipped_weapon": has_equipped_weapon,
		"weapon_tier": weapon_tier,
		"has_armor": has_armor,
		"equipped_weapon_id": equipped_weapon_id,
		"equipped_armor_id": equipped_armor_id,
		"hp": hp,
		"squad_order": squad_order,
		"hold_position": CampaignSave.pack_position(hold_position),
		"fire_at_will": fire_at_will,
		"is_raiding": is_raiding,
		"raid_target_pos": CampaignSave.pack_position(raid_target_pos),
		"dusk_eaten_today": _dusk_eaten_today,
		"night_morale_today": _night_morale_today,
		"leader_blessing_cd": _leader_blessing_cd,
		"buff_timer": _buff_timer,
		"buff_speed_mult": _buff_speed_mult,
		"buff_armor_bonus": _buff_armor_bonus,
		"carry_type": _carry_type,
		"carry_amount": _carry_amount,
		"assigned_outpost_id": assigned_outpost_id,
		"porter_cargo": _porter_cargo.duplicate(true),
		"porter_returning": _porter_returning,
		"travel_group_id": travel_group_id,
		"travel_target": CampaignSave.pack_position(travel_target),
		"recruit_perks_mult": _recruit_perks_mult,
		"pos": CampaignSave.pack_position(global_position),
	}
