extends CharacterBody3D

signal battle_casualty(attacker_faction: int)

const Armour = preload("res://scripts/entities/physical_armour.gd")
const Data = preload("res://scripts/core/game_data.gd")
const Serialization = preload("res://scripts/entities/human_unit_serialization.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const MountedSteering = preload("res://scripts/entities/mounted_steering.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const ScoutAutopilot = preload("res://scripts/entities/scout_autopilot.gd")
const Visuals = preload("res://scripts/entities/human_unit_visuals.gd")
const UnitStats = preload("res://scripts/entities/unit_stats.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const BossMechanics = preload("res://scripts/core/boss_mechanics.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const OverhaulRoute = preload("res://scripts/core/overhaul_route_follower.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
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
		if bonded_mount_id > 0 and value != original_faction_id and not (is_wounded and value == -3):
			GroundRiding.release(self)
		if is_shaman and value != 0 and not (value == -3 and is_wounded and original_faction_id == 0):
			is_shaman = false
		var old_fid: int = faction_id
		faction_id = value
		if _index_registered:
			GameState.spatial_index.on_unit_faction_changed(self, old_fid, value)
var original_faction_id: int = 0
var gender: int = GameData.Gender.MALE
var lineage: int = GameData.Lineage.CRAG_BORN
var is_shaman := false
var _festival_attending := false
var role: int = GameData.Role.FORAGER:
	set(value):
		if value != role:
			if bonded_mount_id > 0:
				GroundRiding.release(self)
			_clear_crop_job()
			_clear_fishing_job()
			_clear_gather_job()
			_work_activity = UnitAIRoutines.WorkActivity.IDLE
		if value != GameData.Role.WARRIOR:
			commander_slot = 1
		role = value
		if value != GameData.Role.SHAMAN:
			is_shaman = false
var warrior_class: int = GameData.WarriorClass.SPEARMAN:
	set(value):
		if value != warrior_class and bonded_mount_id > 0:
			GroundRiding.release(self)
		warrior_class = value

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
var equipped_offhand_id: String = ""
var equipped_head_id := "NONE"
var equipped_legs_id := "NONE"
var equipped_feet_id := "NONE"
var gear_upgrade_tier := 0
var zone_armor: Dictionary = {}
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

var commander_slot := 1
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
const UnitAIRoutines = preload("res://scripts/entities/unit_ai_routines.gd")
const ImpactAudio = preload("res://scripts/entities/impact_audio.gd")
const UnitCombatAI = preload("res://scripts/entities/unit_combat_ai.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const WeatherSystem = preload("res://scripts/core/weather_system.gd")
const TacticalCombat = preload("res://scripts/entities/tactical_combat.gd")
const NPCBrain = preload("res://scripts/entities/npc_brain.gd")
const HousingSystem = preload("res://scripts/core/housing_system.gd")
const GenerationsSystem = preload("res://scripts/core/generations_system.gd")
const ChieftainProfile = preload("res://scripts/core/chieftain_profile.gd")
const ProceduralHitReaction = preload("res://scripts/entities/procedural_hit_reaction.gd")

var is_dead: bool = false
var is_arena_combatant: bool = false
var is_arena_opponent: bool = false
var arena_recovery_remaining: float = 0.0
var combat_wounds: Dictionary = {}
var _embedded_projectiles: ProjectileImpact
var _wound_care_remaining := 0.0
var _wound_recovery_mult := 1.0
var is_arena_champion: bool = false
var named_companion_key := ""
var personal_party_order: int = 0
var personal_party_returning := false
var party_combat_mode := "PACIFIST"
var party_tactical_order := "FOLLOW"
var party_order_target: Node3D
var party_order_point := Vector3.INF
var party_threat_cd := 0.0
var assigned_outpost_id: String = ""
var _porter_cargo: Dictionary = {}
var _porter_returning: bool = false
var _outpost_work_timer: float = 0.0
var travel_group_id: int = -1
var travel_target: Vector3 = Vector3.ZERO

# O17 roaming feral & captive state
var band_id: String = ""
## Job 9: a band takeover in sight. The member talks until the first time, then walks to its new band, pinned until the second.
var _band_talk_until: int = 0
var _band_moving_until: int = 0
var _band_engaged := false
## Job 35 decision AI: chase-stall tracking, a target given up as unreachable, and the raid rout.
var _chase_target: Node = null
var _chase_anchor := Vector3.INF
var _chase_stall := 0.0
var _unreachable_target: Node = null
var _unreachable_left := 0.0
# K1c transient physical NPC & dueling AI state (not saved in v5).
var knocked_down := false
var physical_corpse := false
var _physical_body: Node3D = null
var _physical_tier := "C"
var _tier_a_idle_sec := 0.0
var _procedural_hit: RefCounted = null
var _duel_last_angle := ""
var _duel_guard_zone := ""
var _duel_feint_cd := 0.0
var _duel_feint_remaining := 0.0
var _duel_feint_target: Node3D = null
var _duel_feint_next_angle := ""
var _routing := false
## True once this hostile band member has warned the current intruder off. Cleared when they leave the warning ring.
var _band_warned := false
var _wild_task := ""
var _wild_goal := Vector3.INF
var _wild_greeted := false
var _wild_greeting_remaining := 0.0
var feral_state: String = ""
var captive_shack_pos: Vector3 = Vector3.ZERO
var captive_resistance: float = 0.0
var food_offer_cd: float = 0.0
var food_offer_count: int = 0
var captive_missed_rations: int = 0

# O14 Living Tribe state: dynamic needs, traits, housing bed slot, relaxation, and personal history
var hunger: float = 85.0
var energy: float = 90.0
var social: float = 75.0
var personality_traits: Array[String] = []
var home_hut_pos: Vector3 = Vector3.ZERO
var bed_slot_index: int = -1
var relax_activity: String = ""

# O14F Generations, Unique Profiles & Household state
var age_years: int = 22
var life_stage: int = GenerationsSystem.LifeStage.ADULT
var unit_level: int = 1
var unit_xp: float = 0.0
var partner_id: int = -1
var parent_ids: Array[int] = []
var children_ids: Array[int] = []
var household_id: int = 0
var curated_outfit_id := ""
## Create Your Chieftain: the leader's chosen adult body and voice group. Empty keeps the body the unit ID
## picks and the shared voice pool.
var body_variant := ""
var voice_id := ""
## C2 (Job 13): the unit's own skin tone and face preset (UnitLook). Empty keeps the lineage's own skin and a bare
## face. The look belongs to the unit, so a successor keeps theirs.
var skin_tone := ""
var face_preset := ""
var village_emote := ""
var village_emote_seconds := 0.0
var carried_child: CharacterBody3D
var carried_by: CharacterBody3D
var outfit_kit: String = ""
var appearance_seed: int = 1
var cave_kin_id: String = ""


func award_unit_xp(amount: float, reason: String = "") -> int:
	return GenerationsSystem.award_unit_xp(GameState, self, amount, reason)


func can_become_shaman() -> bool:
	return GenerationsSystem.can_become_shaman(self)
var _relax_timer: float = 0.0
var _social_tick_cd: float = 0.0
var personal_history: Array[String] = []
var is_crouching: bool = false:
	set(value):
		if not value and is_crouching and is_inside_tree() and not _can_expand_crouch_capsule():
			value = true
		is_crouching = value
		if not is_instance_valid(_foot_shape) or _mounted:
			return
		_foot_shape.height = 1.05 if value else 1.65
		if is_instance_valid(_collider):
			_collider.position = Vector3(0.0, 0.55, 0.0) if value else FOOT_CAPSULE_CENTER


func _can_expand_crouch_capsule() -> bool:
	if _mounted or get_world_3d() == null:
		return false
	var standing := CapsuleShape3D.new()
	standing.radius = 0.27
	standing.height = 1.65
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing
	query.transform = global_transform
	# Leave a small floor margin in the standing query. The crouched body can
	# settle into its support by the collision skin before asking to expand.
	query.transform.origin += FOOT_CAPSULE_CENTER + Vector3.UP * 0.035
	query.collision_mask = 1
	query.exclude = [get_rid()]
	query.margin = 0.001
	return get_world_3d().direct_space_state.intersect_shape(query, 4).is_empty()


func add_history(entry: String) -> void:
	if entry.is_empty():
		return
	var stamped := "Day %d: %s" % [int(GameState.day_count), entry]
	personal_history.append(stamped)
	if personal_history.size() > 8:
		personal_history.remove_at(0)


func is_out_of_commission() -> bool:
	return arena_recovery_remaining > 0.0

var _visual_root: Node3D = null
var _skinned_trial: SkinnedTribesmanTrial = null
var _leader_nameplate: Label3D
var _mounted := false
## In the saddle of a flyer that is off the ground.
var airborne := false:
	set(value):
		if airborne == value:
			return
		airborne = value
		_set_hand_mounts_visible(_unarmed_punch_vis_timer <= 0.0)
var bonded_mount_id := 0
var riding_drill := 0.0
## An ordered scout: target, phase, seconds of the lap left and home. Empty without one.
var scout_task: Dictionary = {}
var _scout_spot := Vector3.INF
var _scout_cd := 0.0
var _bonded_mount: CharacterBody3D
var _mount_steering: MountedSteering
var _ride_anim_dt := 0.0
var is_on_large_mount := false
var _hold_heading := Vector3.ZERO
var _collider: CollisionShape3D
## Distance to the spot this frame's steering heads for; tree and rock avoidance ignores footprints beyond it.
var solid_goal_distance := INF
var _solid_target_from := Vector3.INF
var _solid_target := Vector3.ZERO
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

var battle_marker_until := 0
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
var _stun_remaining := 0.0
var _stun_immunity_remaining := 0.0
var _pinned_remaining := 0.0
var _npc_melee_swing: RefCounted
var _npc_guard_remaining := 0.0
var _npc_parry_ready := false
var _npc_stamina := UnitCombatAI.NPC_STAMINA_MAX
var _npc_roll_cd := 0.0
var _npc_roll_remaining := 0.0
var _npc_mobility_dir := Vector3.ZERO
var _npc_jump_cd := 0.0
var _npc_jumps := 0
var _npc_air_target: Node3D
var _npc_air_time := 0.0
var _npc_air_attack_age := -1.0
var _npc_air_hit := false
var _npc_rest_delay := 0.0
var _footwork_timer := 0.0
var _footwork_strafe_sign := 1.0
var _tactical_think_cd := 0.0
var _tactical_slot_goal := Vector3.INF
var _tactical_move_vel := Vector3.ZERO
var bow_aim_point := Vector3.INF
var bow_draw_ratio := -1.0
var bow_recoil_time := -1.0
var _ranged_aim_remaining := 0.0
var _ranged_aim_target: Node = null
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
## Job 34: whether the day routine last saw cargo in the arms (a new load plays PickUpBundle), and the cargo being
## set down or picked up while a CarryLoad handling emote plays.
var _load_in_arms := false
var _handled_load: String = ""
var _dusk_eaten_today: int = -1
var _night_morale_today: int = -1
var _warhorn_fatigue_timer: float = 0.0
var _patrol_angle: float = 0.0
var _following_on_foot := false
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
	named_companion_key = str(p_params.get("named_companion_key",""))
	faction_id = int(p_params.get("faction_id", 0))
	original_faction_id = int(p_params.get("original_faction_id", maxi(0, faction_id)))
	gender = int(p_params.get("gender", GameData.Gender.MALE))
	lineage = int(p_params.get("lineage", GameData.Lineage.CRAG_BORN))
	role = int(p_params.get("role", GameData.Role.FORAGER))
	warrior_class = int(p_params.get("warrior_class", GameData.WarriorClass.SPEARMAN))
	is_leader = bool(p_params.get("is_leader", false))
	is_player_controlled = bool(p_params.get("is_player_controlled", false))
	cave_kin_id = str(p_params.get("cave_kin_id", ""))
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
	if not p_params.has("equipped_offhand_id") and raw_w_id == "UNARMED":
		equipped_offhand_id = "NONE"
	for field: String in GameData.EXTRA_EQUIPMENT_SLOTS:
		var item_id: String = str(p_params.get(field, "" if field == "equipped_offhand_id" else "NONE"))
		if GameData.EQUIPMENT_SLOTS[field]["defs"].has(item_id):
			set(field, item_id)
	gear_upgrade_tier = clampi(int(p_params.get("gear_upgrade_tier", 0)), 0, 3)
	var raw_a_id: String = str(p_params.get("equipped_armor_id", ""))
	equipped_armor_id = raw_a_id if GameData.ARMOR_DEFS.has(raw_a_id) else ""
	has_equipped_weapon = bool(p_params.get("has_equipped_weapon", is_leader or is_caveman or equipped_weapon_id != ""))
	if equipped_weapon_id != "":
		has_equipped_weapon = equipped_weapon_id != "UNARMED"
	weapon_tier = int(p_params.get("weapon_tier", 1))
	has_armor = bool(p_params.get("has_armor", is_leader or (equipped_armor_id != "" and equipped_armor_id != "NONE")))
	if equipped_armor_id == "NONE":
		has_armor = false
	elif equipped_armor_id != "":
		has_armor = true
	if role == GameData.Role.WARRIOR and not is_leader and faction_id in [0, -3]:
		commander_slot = int(p_params.get("commander_slot", 1))
	squad_order = int(p_params.get("squad_order", GameData.SquadOrder.FOLLOW))
	hold_position = p_params.get("hold_position", Vector3.ZERO)
	if p_params.has("fire_at_will"):
		fire_at_will = bool(p_params["fire_at_will"])
	elif faction_id == 0 and GameState.combat_command_system != null:
		fire_at_will = bool(squad_commands().global_fire_at_will)
	else:
		fire_at_will = true
	is_raiding = bool(p_params.get("is_raiding", false))
	raid_target_pos = p_params.get("raid_target_pos", Vector3.ZERO)
	_recruit_perks_mult = maxf(1.0, float(p_params.get("recruit_perks_mult", 1.0)))
	band_id = str(p_params.get("band_id", ""))
	var raw_feral: String = str(p_params.get("feral_state", ""))
	if raw_feral.is_empty() and faction_id == -1:
		raw_feral = "roaming"
	feral_state = raw_feral if raw_feral in FeralRecruitment.VALID_STATES else ""
	captive_shack_pos = p_params.get("captive_shack_pos", Vector3.ZERO)
	captive_resistance = clampf(float(p_params.get("captive_resistance", 0.0)), 0.0, FeralRecruitment.CAPTIVE_RESISTANCE_MAX)
	food_offer_cd = maxf(0.0, float(p_params.get("food_offer_cd", 0.0)))
	food_offer_count = maxi(0, int(p_params.get("food_offer_count", 0)))
	captive_missed_rations = clampi(int(p_params.get("captive_missed_rations", 0)), 0, FeralRecruitment.CAPTIVE_MAX_MISSED_RATIONS)

	if p_params.has("personality_traits") and typeof(p_params["personality_traits"]) == TYPE_ARRAY:
		personality_traits.clear()
		for tr in p_params["personality_traits"]:
			personality_traits.append(str(tr))
	elif personality_traits.is_empty():
		personality_traits = NPCBrain.generate_traits(GameState.campaign_seed, unit_id)
	hunger = clampf(float(p_params.get("hunger", 85.0)), 0.0, 100.0)
	energy = clampf(float(p_params.get("energy", 90.0)), 0.0, 100.0)
	social = clampf(float(p_params.get("social", 75.0)), 0.0, 100.0)
	home_hut_pos = p_params.get("home_hut_pos", Vector3.ZERO)
	bed_slot_index = int(p_params.get("bed_slot_index", -1))
	relax_activity = ""
	GenerationsSystem.initialize_profile(self, p_params, GameState.valley_layout)
	is_shaman = p_params.get("is_shaman") == true
	var chosen_body: String = str(p_params.get("body_variant", ""))
	body_variant = chosen_body if not is_child and ChieftainProfile.fits(gender, chosen_body) else ""
	var chosen_voice: String = str(p_params.get("voice_id", ""))
	voice_id = chosen_voice if ChieftainProfile.is_voice(chosen_voice) else ""
	var chosen_skin: Variant = p_params.get("skin_tone", "")
	skin_tone = str(chosen_skin) if ChieftainProfile.UnitLook.is_skin_tone(chosen_skin) else ""
	var chosen_face: Variant = p_params.get("face_preset", "")
	face_preset = str(chosen_face) if ChieftainProfile.UnitLook.is_face_preset(chosen_face) else ""
	_festival_attending = false
	_relax_timer = 0.0
	_social_tick_cd = 0.0

	if p_params.has("unit_name") and str(p_params["unit_name"]) != "":
		unit_name = str(p_params["unit_name"])
	else:
		unit_name = _pick_random_name()

	if p_params.has("pos"):
		var saved_pos: Vector3 = p_params["pos"]
		global_position = saved_pos if p_params.get("_preserve_cave_position") == true else GameState.ground_for_overhaul(saved_pos)

	_patrol_angle = randf_range(0.0, TAU)
	_ai_think_cd = randf_range(0.0, 0.4)

	_foot_shape = CapsuleShape3D.new()
	_foot_shape.radius = 0.27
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


func release_family_carry() -> void:
	var child := carried_child
	carried_child = null
	if village_emote == "CARRY_CHILD":
		village_emote = ""
		village_emote_seconds = 0.0
	if is_instance_valid(child) and child.carried_by == self:
		child.carried_by = null
		if child.is_inside_tree() and not child.is_queued_for_deletion():
			var grounded := GameState.ground_for_overhaul(child.global_position)
			child.global_position = grounded
			child.velocity = Vector3.ZERO
			GameState.spatial_index.update_unit(child)
	if is_instance_valid(carried_by):
		var adult := carried_by
		carried_by = null
		adult.release_family_carry()
		if is_inside_tree() and not is_queued_for_deletion():
			global_position = GameState.ground_for_overhaul(global_position)
			velocity = Vector3.ZERO
			GameState.spatial_index.update_unit(self)


func _exit_tree() -> void:
	if GameState != null and GameState.physical_tiers != null:
		GameState.physical_tiers.demote_unit(self, true)
	release_family_carry()
	if is_instance_valid(_bonded_mount):
		GroundRiding.release(self)
	if _overhaul_route != null:
		_overhaul_route.cancel()
	if GameState != null and GameState.activity_registry != null:
		GameState.activity_registry.release_unit(unit_id)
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
	return faction_id == 0 and not has_meta("personal_party_duty") and GameState.warhorn_active and role != GameData.Role.WARRIOR and not is_leader and not is_caveman and not is_child


func _get_effective_warrior_class() -> int:
	if _is_warhorn_militia():
		return -1
	return warrior_class


## A child starts loading its adult rig this far through growing up, so coming of age
## does not read the body and kit files on the frame it happens.
const ADULT_RIG_PREFETCH_PROGRESS := 0.96
var _adult_rig_requested := false


func _request_adult_rig() -> void:
	Visuals._request_adult_rig(self)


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


## The authored opening film still owns protected guide animation.
func update_action(action: String, speed: float, delta: float, jitter: bool) -> void:
	if is_instance_valid(_skinned_trial):
		_skinned_trial.update_action(action,speed,delta,jitter)


func _rebuild_visual() -> void:
	Visuals._rebuild_visual(self)


func is_first_person_hidden() -> bool:
	return _first_person_hidden


func get_eye_height() -> float:
	var eff_lin: int = GameData.resolve_effective_lineage(lineage, is_caveman)
	var h_scale: float = float(GameData.LINEAGE_DATA.get(eff_lin, GameData.LINEAGE_DATA[GameData.Lineage.CRAG_BORN]).get("height_scale", 1.0))
	var crouch_dip := -0.42 if (is_crouching and not _mounted) else 0.0
	return 1.58 * h_scale + _rider_lift + crouch_dip


func get_voice_position() -> Vector3:
	return Visuals.get_voice_position(self)


func get_voice_pitch() -> float:
	var pitch := ChieftainProfile.base_pitch(gender, GameData.resolve_effective_lineage(lineage, is_caveman), is_child)
	var spread := float(posmod(hash(unit_id), 1001)) / 1000.0
	return pitch * lerpf(0.96, 1.04, spread)


func play_voice(cue: String) -> bool:
	var now := Time.get_ticks_msec()
	var interaction := cue == "voice_interact"
	var next_voice := _next_interaction_voice_ms if interaction else _next_hit_voice_ms
	# A chosen voice speaks its own take group; everyone else shares the pool.
	var spoken := ChieftainProfile.voice_cue(voice_id) if interaction else cue
	if is_dead or now < next_voice or not SoundManager.play_unit_voice(spoken, self):
		return false
	if interaction:
		_next_interaction_voice_ms = now + 1500
	else:
		_next_hit_voice_ms = now + 600
	return true


func set_first_person_view(active: bool) -> void:
	Visuals.set_first_person_view(self, active)


func _rebuild_fp_mesh_cache() -> void:
	Visuals._rebuild_fp_mesh_cache(self)


func _apply_first_person_shadow_mode() -> void:
	Visuals._apply_first_person_shadow_mode(self)


func set_mounted(mount_shape: CapsuleShape3D, leg_spread: float = 0.0, species: String = "") -> void:
	_mounted = mount_shape != null
	is_on_large_mount = _mounted and Farming.is_large_mount(species)
	if is_on_large_mount:
		agent_navigation()
	if _mount_steering != null:
		_mount_steering.clear_passing(self)
	_mount_steering = MountedSteering.new(self) if _mounted else null
	if _overhaul_route != null:
		_overhaul_route.reach = MountedSteering.WAYPOINT_REACH if _mounted else OverhaulRoute.REACH_M
	_riding_leg_spread = leg_spread
	_rider_seat = Vector3.ZERO
	_collider.set_deferred("shape", mount_shape if _mounted else _foot_shape)
	_collider.set_deferred("position", Vector3.UP * mount_shape.height * 0.5 if _mounted else FOOT_CAPSULE_CENTER)
	_sync_rider_visual()
	_set_hand_mounts_visible(_unarmed_punch_vis_timer <= 0.0)
	_update_hp_bar()


func dismount_bonded_mount() -> void:
	if is_instance_valid(_bonded_mount):
		GroundRiding.dismount(self, _bonded_mount)
		_bonded_mount._drill_handler = null


func can_stand_at(point: Vector3, mount: RID) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _foot_shape
	query.transform.origin = point + FOOT_CAPSULE_CENTER
	query.collision_mask = collision_mask
	query.exclude = [get_rid(), mount]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _sync_rider_visual() -> void:
	Visuals._sync_rider_visual(self)


func update_rider_seat(seat: Vector3) -> void:
	Visuals.update_rider_seat(self, seat)


func _sync_leader_nameplate() -> void:
	Visuals._sync_leader_nameplate(self)


func _refresh_negotiation_prompt() -> void:
	Visuals._refresh_negotiation_prompt(self)


func _is_psx_jitter_enabled() -> bool:
	return GameState.psx_jitter_enabled


func _hit_flash_ratio() -> float:
	return clampf(_hit_flash_timer / 0.16, 0.0, 1.0)


func _set_trial_visible(use_trial: bool) -> void:
	Visuals._set_trial_visible(self, use_trial)


func get_equipped_weapon_id() -> String:
	if empty_bundle():
		return "UNARMED"
	return selected_weapon_id()


func empty_bundle() -> bool:
	return is_player_controlled and GameState.ammo.spears == 0 and is_instance_valid(GameState.player_controller) \
			and GameState.player_controller.leader_unit == self and selected_weapon_id() in GameData.JAVELIN_THROW_WEAPONS


func selected_weapon_id() -> String:
	if equipped_weapon_id != "" and GameData.WEAPON_DEFS.has(equipped_weapon_id):
		return equipped_weapon_id
	if has_equipped_weapon or is_leader or is_caveman:
		return GameData.resolve_default_weapon_id(role, warrior_class, is_leader, is_caveman)
	return ""


func get_equipped_armor_id() -> String:
	if equipped_armor_id != "" and GameData.ARMOR_DEFS.has(equipped_armor_id):
		return equipped_armor_id
	return GameData.resolve_default_armor_id(has_armor, weapon_tier, is_leader)


func get_equipped_offhand_id() -> String:
	return GameData.resolve_offhand_id(selected_weapon_id(), equipped_offhand_id)


func get_equipment_id(field: String) -> String:
	match field:
		"equipped_weapon_id":
			return selected_weapon_id()
		"equipped_offhand_id":
			return get_equipped_offhand_id()
		"equipped_armor_id":
			return get_equipped_armor_id()
	return str(get(field))


func extra_equipment() -> Dictionary:
	return {"equipped_offhand_id": get_equipped_offhand_id(), "equipped_head_id": equipped_head_id,
		"equipped_legs_id": equipped_legs_id, "equipped_feet_id": equipped_feet_id}


func equip_loadout(weapon_id: String = "__KEEP__", armor_id: String = "__KEEP__", extra: Dictionary = {}) -> void:
	if is_player_controlled and is_instance_valid(GameState.player_controller) and (
			(weapon_id != "__KEEP__" and weapon_id != equipped_weapon_id)
			or extra.get("equipped_offhand_id", equipped_offhand_id) != equipped_offhand_id):
		GameState.player_controller._cancel_javelin_throw()
	if weapon_id != "__KEEP__":
		equipped_weapon_id = weapon_id if (weapon_id == "" or GameData.WEAPON_DEFS.has(weapon_id)) else ""
		has_equipped_weapon = equipped_weapon_id != "" and equipped_weapon_id != "UNARMED"
	if armor_id != "__KEEP__":
		equipped_armor_id = armor_id if (armor_id == "" or GameData.ARMOR_DEFS.has(armor_id)) else ""
		has_armor = equipped_armor_id != "" and equipped_armor_id != "NONE"
	for field: String in GameData.EXTRA_EQUIPMENT_SLOTS:
		if extra.has(field) and GameData.EQUIPMENT_SLOTS[field]["defs"].has(extra[field]):
			set(field, extra[field])
	recalculate_stats(false)


func _refresh_gear_visual() -> void:
	Visuals._refresh_gear_visual(self)


func pose_player_javelin(active: bool, held: bool) -> void:
	if _skinned_trial is CragBornTrial and _skinned_trial.pose_player_javelin(MeshFactory, active, held) and _first_person_hidden:
		Visuals._rebuild_fp_mesh_cache(self)
		Visuals._apply_first_person_shadow_mode(self)


func play_attack_animation(anim_name: String = "", duration: float = 0.40) -> void:
	Visuals.play_attack_animation(self, anim_name, duration)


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

	Visuals.create_hp_bar(self, _hp_bg_mesh, _hp_fill_mesh, _hp_bg_mat)


func _ensure_selection_ring() -> void:
	Visuals._ensure_selection_ring(self)


func recalculate_stats(reset_hp: bool = false, preserve_hp: bool = false) -> void:
	var effective_faction := original_faction_id if faction_id < 0 else faction_id
	var faction_dict: Dictionary = GameState.factions.get(effective_faction, {})
	var patron: int = Data.patron_of(faction_dict)
	var stats := UnitStats.derive({
		"lineage": lineage,
		"archetype": archetype,
		"is_caveman": is_caveman,
		"role": role,
		"warrior_class": warrior_class,
		"is_leader": is_leader,
		"is_child": is_child,
		"is_militia": _is_warhorn_militia(),
		"campaign_enemy": faction_id != 0 and not GameState.is_custom_battle() and not is_player_controlled,
		"base_hp_stat": base_hp_stat,
		"base_melee_stat": base_melee_stat,
		"base_ranged_stat": base_ranged_stat,
		"melee_rank": melee_rank,
		"ranged_rank": ranged_rank,
		"weapon_tier": weapon_tier,
		"has_equipped_weapon": has_equipped_weapon,
		"has_armor": has_armor,
		"equipped_weapon_id": "UNARMED" if empty_bundle() else equipped_weapon_id,
		"equipped_armor_id": equipped_armor_id,
		"extra_equipment": extra_equipment(),
		"is_arena_champion": is_arena_champion,
		"combat_wounds": combat_wounds,
		"unit_level": unit_level,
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
	zone_armor = stats["zone_armor"]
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
	Visuals._update_hp_bar(self)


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
	return Visuals.wound_marker_texture(self)


func _refresh_wound_indicator() -> void:
	Visuals._refresh_wound_indicator(self)


func _restore_wound_marks() -> void:
	Visuals._restore_wound_marks(self)


func _paint_surface_wound(damage_type: int, zone: int, hit: Dictionary, direction: Vector3, ratio: float) -> Vector3:
	return Visuals._paint_surface_wound(self, damage_type, zone, hit, direction, ratio)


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
	if not is_physics_processing():
		_stun_remaining = maxf(0.0, _stun_remaining - delta)
		_stagger_remaining = maxf(0.0, _stagger_remaining - delta)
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
	if GameState != null and GameState.physical_tiers != null:
		GameState.physical_tiers.demote_unit(self)
	dismount_bonded_mount()
	if faction_id >= 0:
		original_faction_id = faction_id
	if GameState.is_custom_battle() and not is_wounded:
		battle_casualty.emit(attacker_faction)
	downed_by_faction = attacker_faction
	is_revolting = false
	is_wounded = true
	relax_activity = ""
	if GameState.activity_registry != null:
		GameState.activity_registry.release_unit(unit_id)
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
	_stun_remaining = 0.0
	_stun_immunity_remaining = 0.0
	_ranged_aim_remaining = 0.0
	_ranged_aim_target = null
	_pinned_remaining = 0.0
	clear_combat_target()
	_rebuild_visual()
	_update_hp_bar()
	CombatVFX.spawn_damage_popup(self, "INCAPACITATED!", Color(1.0, 0.72, 0.22), 1.2)
	if original_faction_id == 0:
		if GameState.is_custom_battle():
			GameState.push_log("%s is down." % unit_name, "warning")
		else:
			GameState.push_log("%s is wounded. Send a Shaman or press [E] to give aid within 60s." % unit_name, "warning")


func can_receive_finisher(attacker_faction: int) -> bool:
	return is_wounded and original_faction_id != GameData.NOMADIC_FACTION_ID and not is_dead and not is_healing_in_shack \
		and GameState.is_hostile(attacker_faction, original_faction_id) \
		and not GameState.has_truce(attacker_faction, original_faction_id)


func projectile_aim_point() -> Vector3:
	return global_position + Vector3.UP * (0.38 if is_wounded else 1.0 + _rider_lift)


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
			if not mesh.is_visible_in_tree() or ProjectileImpact.is_embedded(mesh, shield):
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
	return Visuals._projectile_shield(self)


func embed_projectile(hit: Dictionary, kind: String, tier: int, basis: Basis) -> void:
	Visuals.embed_projectile(self, hit, kind, tier, basis)


func _projectile_fallback_anchor(zone: GameData.HitZone, point: Vector3) -> Node3D:
	return Visuals._projectile_fallback_anchor(self, zone, point)


func _clear_embedded_projectiles() -> void:
	Visuals._clear_embedded_projectiles(self)


func _upright_hit_zone(world_contact: Vector3) -> GameData.HitZone:
	var contact := to_local(world_contact) - Vector3.UP * _rider_lift
	var eye_height := get_eye_height() - _rider_lift
	if contact.y >= eye_height * 0.91:
		return GameData.HitZone.HEAD
	if contact.y < eye_height * 0.53:
		return GameData.HitZone.LEGS
	if absf(contact.x) > eye_height * 0.22:
		return GameData.HitZone.ARMS
	return GameData.HitZone.TORSO


func is_dodge_evading() -> bool:
	if is_player_controlled:
		var player: Node = GameState.player_controller
		return is_instance_valid(player) and player.leader_unit == self and player.is_dodge_evading()
	return _npc_roll_remaining > UnitCombatAI.Mobility.ROLL_DURATION - UnitCombatAI.Mobility.EVADE_SECONDS


func take_damage(amount: float, attacker: Node, attacker_faction: int, weapon: Dictionary = {},
		impact_direction: Vector3 = Vector3.ZERO, hit_zone: GameData.HitZone = GameData.HitZone.TORSO,
		hit: Dictionary = {}) -> void:
	if has_meta("opening_boss") and get_meta("opening_boss").phase in ["RISING", "DOWNED"]:
		return
	if is_dead or not ArenaRules.allows_attack(attacker, self) or (is_child and not cave_kin_id.is_empty()):
		return
	if is_wounded:
		if weapon.has("damage_type") and can_receive_finisher(attacker_faction):
			_die(attacker, attacker_faction, _body_hit_direction(attacker, impact_direction), true, hit_zone)
		return
	if GameState.has_truce(faction_id, attacker_faction) or (is_instance_valid(attacker) and is_dodge_evading()):
		return
	if amount > 0.0:
		release_family_carry()
	var total_armor := armor + _buff_armor_bonus
	var mitigated := UnitStats.mitigated_damage(amount, total_armor)
	var damage_type := int(weapon.get("damage_type", -1))
	if damage_type >= 0:
		var intrinsic_armor := maxf(0.0, total_armor - _armor_item_bonus)
		if hit.has("shield"):
			var shield := TacticalCombat.shield_def(self)
			intrinsic_armor += clampf(total_armor - intrinsic_armor, 0.0, float(shield.get("armor_bonus", 0.0)))
		mitigated = UnitStats.zoned_damage(amount, intrinsic_armor, zone_armor, damage_type, hit_zone)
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
		ArenaRules.retire_if_supported(GameState, self)
		GameState.spatial_index.update_unit(self)
		_update_hp_bar()
		GameState.arena_state_changed.emit()
		return
	hp -= mitigated
	preload("res://scripts/core/army_upkeep_review.gd").accepted_contact(GameState,self,attacker,attacker_faction,amount,mitigated,damage_type,hit_zone,hit)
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
	var transfer := 1.0
	if hit.has("part_index") and not hit.has("shield") and Armour.active(self):
		transfer = Armour.TRANSFER[Armour.tier(Armour.piece(self, hit.bone_name))]
	if hp > 0.0:
		if direction != Vector3.ZERO:
			var force_multiplier := 1.45 if atk_is_boss or atk_is_brute else 1.0
			knocked_back = _apply_hit_push(direction, weapon, attacker_faction, force_multiplier, from_creature, transfer)
		_apply_typed_hit_reaction(damage_type, transfer * mitigated / maxf(max_hp, 1.0), knocked_back)
		if not weapon.is_empty() and not hit.has("shield") and not ArenaRules.is_in_bout(self):
			var stun_heavy: bool = knocked_back or damage_type == GameData.DamageType.BLUNT or atk_is_boss or atk_is_brute
			TacticalCombat.try_apply_hit_stun(self, weapon, hit_zone, stun_heavy, false)
		# K1c Tier A physical hit response / Tier B procedural spring reaction.
		if (not is_player_controlled or is_instance_valid(_physical_body)) and not hit.has("shield"):
			var hit_bone_name := str(hit.get("bone_name", ""))
			if hit_bone_name.is_empty() and _skinned_trial != null and _skinned_trial._skeleton != null and hit.has("bone"):
				var b_idx := int(hit["bone"])
				if b_idx >= 0 and b_idx < _skinned_trial._skeleton.get_bone_count():
					hit_bone_name = _skinned_trial._skeleton.get_bone_name(b_idx)
			var phys_mom := float(weapon.get("physical_momentum", 0.0))
			if phys_mom <= 0.0:
				phys_mom = clampf(mitigated * 0.62 + (6.0 if knocked_back else 0.0), 4.0, 24.0)
			var phys_band := int(weapon.get("strength_band", 3 if knocked_back else (2 if mitigated >= max_hp * 0.12 else 1)))
			var phys_kb := float(weapon.get("physical_knockback_speed", _knockback_vel.length()))
			if _physical_body != null and is_instance_valid(_physical_body) and _physical_body.built:
				if _ranged_aim_remaining > 0.0:
					_ranged_aim_remaining = 0.0
					_ranged_aim_target = null
					_attack_cd = maxf(_attack_cd, TacticalCombat.RANGED_AIM_TELEGRAPH_SEC)
				var h_pt: Vector3 = hit.get("point", global_position + Vector3.UP * 1.1)
				if is_player_controlled:
					# One shove, applied at the joint. The capsule follows the resulting motion.
					_knockback_vel = Vector3.ZERO
				_physical_body.apply_physical_hit(hit_bone_name, hit_zone, h_pt, direction, phys_mom * transfer,
					phys_kb * transfer if weapon.has("physical_knockback_speed") else phys_kb, phys_band, weapon.get("projectile_impulse") == true)
			elif _physical_tier == "B":
				if _procedural_hit == null:
					_procedural_hit = ProceduralHitReaction.new()
				var react_str := clampf(mitigated / maxf(max_hp * 0.24, 1.0) + (0.28 if knocked_back else 0.0), 0.30, 1.0)
				_procedural_hit.trigger(hit_bone_name, hit_zone, direction, react_str)

	var has_shield := TacticalCombat.has_shield(self)
	var heavy_pose := damage_type < 0 or damage_type == GameData.DamageType.BLUNT
	var is_heavy: bool = knocked_back or (heavy_pose and mitigated >= max_hp * 0.16) or atk_is_boss or atk_is_brute
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		var blocked_dmg := amount - mitigated
		var is_shielded_block: bool = (has_shield or has_armor) and (blocked_dmg >= 2.0 or (has_shield and not is_heavy))
		var bank := ImpactAudio.family(weapon, UnitCombatAI.is_unarmed_weapon(weapon, attacker))
		if not is_shielded_block and not bank.is_empty():
			var impact_cue := ImpactAudio.cue(bank, weapon, is_heavy, mitigated, max_hp)
			var impact_pos: Vector3 = hit.get("point", global_position)
			sm.play_sfx_3d(impact_cue, impact_pos, 0.05, 0.0)
		else:
			var hit_cue := "shield_block" if is_shielded_block else "melee_hit"
			sm.play_sfx_3d(hit_cue, global_position, 0.08, -1.0)
	if (faction_id == 0 and attacker_faction != 0 and (attacker == null or attacker.get("is_child") != true)) or (attacker_faction == 0 and faction_id != 0 and not is_child):
		GameState.notify_combat_audio(14.0)
	if faction_id == 0 and mitigated > 0.0 and attacker_faction != 0 and (attacker == null or attacker.get("is_child") != true):
		if is_leader:
			GameState.notify_map_alert("chieftain_damaged", global_position, "Chieftain under attack")
		else:
			var rally_commands: Node = squad_commands()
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
	elif attacker_faction == 0 and faction_id == -1 and feral_state in ["roaming", "wary"]:
		FeralRecruitment.provoke_feral(GameState, self, attacker)

	if hp <= 0.0:
		if is_arena_opponent and has_meta("sparring_double"):
			# The final double stays in the ring for the non-lethal fall.
			hp = 0.0
			return
		# The cavern owns both stages and the single victory.
		if has_meta("opening_boss"):
			hp = 1.0
			var cavern: Node = GameState.opening_cavern()
			if cavern != null:
				cavern.on_boss_downed(self)
			return
		if faction_id == GameData.NOMADIC_FACTION_ID:
			original_faction_id = faction_id
			is_raiding = false
			enter_wounded_state(attacker_faction)
			return
		var overkill := -hp >= max_hp * 0.50
		if faction_id == -1 and feral_state in ["roaming", "wary", "hostile"] and attacker_faction == 0 and -hp < max_hp * 1.50:
			FeralRecruitment.subdue_feral(GameState, self, attacker_faction)
			return
		if not overkill and is_revolting and original_faction_id == 0:
			enter_wounded_state()
		elif not overkill and not is_leader and faction_id >= 0 and not ArenaRules.is_in_bout(self) \
				and (attacker_faction >= -2 or attacker_faction == GameData.NOMADIC_FACTION_ID) and (attacker != null or (damage_type >= 0 and attacker_faction >= 0)):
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
	var pin_mult := 0.65 if _pinned_remaining > 0.0 else 1.0
	return pin_mult * WeatherSystem.terrain_hazard_speed_mult(GameState, self, global_position)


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
	return knocked_down or _stagger_remaining > 0.0 or _stun_remaining > 0.0 or (combat_wounds.has("daze_seconds") and not ArenaRules.is_in_bout(self))


func is_stunned() -> bool:
	return _stun_remaining > 0.0


func _interrupt_attack_for_stagger() -> void:
	_npc_melee_swing = null
	_npc_guard_remaining = 0.0
	_npc_parry_ready = false
	_duel_guard_zone = ""
	_duel_feint_remaining = 0.0
	_duel_feint_target = null
	_duel_feint_next_angle = ""
	if _physical_body != null and is_instance_valid(_physical_body):
		_physical_body.set_guard_bias("")
		_physical_body.set_swing_bias("", 0.0, 0.0)
	_npc_roll_remaining = 0.0
	_npc_air_target = null
	_npc_air_attack_age = -1.0
	velocity.x = 0.0
	velocity.z = 0.0
	_swing_timer = 0.0
	_animator.cancel_attack()
	if is_player_controlled and is_instance_valid(GameState.player_controller):
		GameState.player_controller.interrupt_leader_attack()


func _knockback_resistance() -> float:
	var effective_lineage := GameData.resolve_effective_lineage(lineage, is_caveman)
	return GameData.LINEAGE_DATA[effective_lineage]["knockback_resist"]


func _apply_hit_push(direction: Vector3, weapon: Dictionary, attacker_faction: int, force_multiplier: float, from_creature: bool, transfer: float = 1.0) -> bool:
	if airborne:
		return false
	force_multiplier *= transfer
	var resist := _knockback_resistance()
	if from_creature:
		_knockback_vel = direction * HIT_PUSH * (1.0 - resist * 0.7) * force_multiplier
		return false

	var physical_band := int(weapon.get("strength_band", 0))
	if physical_band > 0:
		var phys_kb := float(weapon.get("physical_knockback_speed", HIT_PUSH * 0.5))
		var phys_stagger := float(weapon.get("physical_stagger", 0.0))
		var heavy_push := physical_band >= 3
		if phys_stagger > 0.0:
			_stagger_remaining = maxf(_stagger_remaining, phys_stagger * transfer)
			if heavy_push:
				_interrupt_attack_for_stagger()
		_knockback_vel = direction * phys_kb * (1.0 - resist) * force_multiplier
		return heavy_push

	var faction: Dictionary = GameState.factions.get(attacker_faction, {})
	var valk_spear: bool = weapon.get("id", "") in ["GREAT_SPEAR", "STONE_SPEAR", "BARBED_JAVELIN"] \
		and Data.patron_of(faction) == GameData.PatronGod.VALK_TOR
	var chance: float = float(weapon.get("knockback_chance", 0.0)) + (0.10 if valk_spear else 0.0)
	var knocked_back := GameState.roll_knockback(chance * (1.0 - resist))
	var force := HIT_PUSH * 0.25 * float(weapon.get("push_scale", 1.0))
	if knocked_back:
		force = float(weapon["knockback_force"]) * (1.25 if valk_spear else 1.0)
		_stagger_remaining = KNOCKBACK_STAGGER_SECONDS * transfer
		_interrupt_attack_for_stagger()
	_knockback_vel = direction * force * (1.0 - resist) * force_multiplier
	return knocked_back


func _die(killer: Node, killer_faction: int, hit_dir_body: Vector3 = Vector3.BACK,
		violent_death: bool = false, hit_zone: GameData.HitZone = GameData.HitZone.TORSO) -> void:
	if is_dead:
		return
	# Named companions remain protected from permanent death pending the owner decision.
	if named_companion_key in ["kou_ugh","barrius_of_ugh"]:
		if not is_wounded:
			enter_wounded_state(killer_faction)
		wounded_timer = maxf(wounded_timer,60.0)
		return
	if has_meta("camp_lane") and GameState.shrines.camp.worker_hit(self):
		return
	physical_corpse = is_instance_valid(_physical_body) and _physical_body.built
	if physical_corpse:
		_physical_body.go_limp(true)
		if violent_death:
			var chest: RigidBody3D = _physical_body.parts[_physical_body._i_chest]
			chest.apply_central_impulse(global_basis * hit_dir_body * 35.0)
	BossMechanics.stop(self)
	release_family_carry()
	_npc_melee_swing = null
	_ragdoll_requested = not physical_corpse and violent_death and _skinned_trial != null \
		and HumanRagdoll.is_near_detail_source(self, GameState.nearest_player(global_position))
	if airborne:
		Flight.drop_body(self)
	if bonded_mount_id > 0:
		GroundRiding.release(self)
	if GameState.is_custom_battle() and not is_wounded:
		battle_casualty.emit(killer_faction)
	is_dead = true
	if personal_party_order > 0:
		preload("res://scripts/core/personal_party_review.gd").clear(self)
	WildBands.detach(GameState, self, "died")
	if GameState.activity_registry != null:
		GameState.activity_registry.release_unit(unit_id)
	if GameState.social_system != null and not is_arena_opponent and not has_meta("shrine_opponent"):
		GameState.social_system.on_unit_died(GameState, self)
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
		GameState.chieftain_inventory.receive(GameState, killer, "food", 5.0)
		GameState.chieftain_inventory.receive(GameState, killer, "bone", 2.0)
		GameState.push_log("Captured Nomadic Caveman %s! Enlighten them in Tribe Menu → Colony." % unit_name, "success")

	# Tribal Succession if Player Leader falls (synchronous so there is no leaderless save window)
	if faction_id == 0 and is_leader and not GameState.is_custom_battle():
		GameState.shrines.leader_fell.call_deferred(GameState, get_instance_id())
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
	Visuals.hide_death_indicators(self)
	velocity = Vector3.ZERO
	_knockback_vel = Vector3.ZERO
	_stagger_remaining = 0.0
	_stun_remaining = 0.0
	_stun_immunity_remaining = 0.0
	_ranged_aim_remaining = 0.0
	_ranged_aim_target = null
	_pinned_remaining = 0.0
	_death_timer = 8.0
	Visuals.start_death_visuals(self, hit_dir_body, hit_zone)
	GameState.call_deferred("check_victory_conditions")


func _set_hit_flash(duration: float) -> void:
	Visuals._set_hit_flash(self, duration)


func _update_hit_flash(delta: float) -> void:
	Visuals._update_hit_flash(self, delta)


func _process_dead_corpse(delta: float) -> void:
	Visuals.animate_dead_corpse(self, delta)
	if has_meta("arena_finished"):
		return
	_death_timer -= delta
	Visuals.shrink_corpse(self)
	if _death_timer <= 0.0:
		queue_free()


func _start_death_clip() -> void:
	Visuals._start_death_clip(self)


func _update_wounded_animation(delta: float) -> void:
	Visuals._update_wounded_animation(self, delta)


func _update_procedural_animation(delta: float) -> void:
	if airborne:
		_knockback_vel = Vector3.ZERO
	if _knockback_vel.length_squared() > 0.04:
		move_and_collide(_knockback_vel * delta)
		_clamp_to_world_bounds()
		_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, minf(1.0, 11.0 * delta))
	else:
		_knockback_vel = Vector3.ZERO

	Visuals.update_procedural_animation(self, delta)


func convert_to_faction(new_faction_id: int, enlighten_bonus: bool = false) -> void:
	WildBands.detach(GameState, self, "recruited" if new_faction_id == 0 else "rival")
	commander_slot = 1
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
	feral_state = ""
	captive_shack_pos = Vector3.ZERO
	captive_resistance = 0.0
	food_offer_cd = 0.0
	food_offer_count = 0
	captive_missed_rations = 0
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
	if new_faction_id == 0:
		# Joiners wear the tribal uniform over their lineage body (C0, Job 10). Cave-Kin keep the body
		# that carries their lineage look.
		if cave_kin_id.is_empty():
			curated_outfit_id = ""
		remove_meta("use_regional_outfit")
		equipped_weapon_id = "UNARMED"
		equipped_armor_id = "NONE"
		for field: String in GameData.EXTRA_EQUIPMENT_SLOTS:
			set(field, "NONE")
		gear_upgrade_tier = 0
		has_equipped_weapon = false
		has_armor = false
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
	commander_slot = 1
	if player_controlled and _mounted and is_instance_valid(_bonded_mount):
		GroundRiding.hand_to_chieftain(self)
	elif bonded_mount_id > 0:
		GroundRiding.release(self)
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
	has_equipped_weapon = equipped_weapon_id != "UNARMED"
	has_armor = equipped_armor_id != "NONE"
	if GameState.factions.has(faction_id):
		GameState.factions[faction_id]["leader_name"] = unit_name
		weapon_tier = maxi(weapon_tier, int(GameState.factions[faction_id].get("tech_tier", 1)))
	_ensure_selection_ring()
	_rebuild_visual()
	recalculate_stats(false)
	hp = max_hp
	_update_hp_bar()


func squad_commands() -> Node:
	var commands := GameState.combat_command_system
	if commander_slot == 2 and is_instance_valid(commands):
		return commands.for_slot(2)
	return commands


func set_role_and_class(new_role: int, new_warrior_class: int = -1) -> void:
	var outfit_new_warrior := faction_id == 0 and role != GameData.Role.WARRIOR and equipped_weapon_id == "UNARMED" \
		and PerkSystem.has_battle_veterans(GameState.factions.get(0, {}))
	role = new_role
	if new_warrior_class >= 0:
		warrior_class = new_warrior_class
	_target_node = null
	_carry_amount = 0.0
	_work_timer = 0.0
	_active_craft_item = ""
	relax_activity = ""
	if GameState.activity_registry != null:
		GameState.activity_registry.release_unit(unit_id)
	if faction_id == 0 and GameState.game_active and not is_leader:
		GameState.tutorial_assigned_role = true
	if role == GameData.Role.WARRIOR:
		assigned_outpost_id = ""
		if faction_id == 0 and GameState.combat_command_system != null:
			fire_at_will = bool(squad_commands().global_fire_at_will)
		try_equip_from_stockpile(outfit_new_warrior)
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


func try_equip_from_stockpile(outfit_new_warrior: bool = false) -> void:
	if faction_id == 0 and gear_upgrade_tier > 0:
		return
	if is_child or is_dead or is_wounded or is_arena_combatant or is_arena_opponent or is_out_of_commission() or not GameState.factions.has(faction_id):
		return
	var fdata: Dictionary = GameState.factions[faction_id]
	var stock: Dictionary = fdata["stockpile"]
	var tier: int = int(fdata.get("tech_tier", 1))
	var equipped_any := false

	var target_wid := ""
	var keep_weapon := faction_id == 0 and equipped_weapon_id != "" and not outfit_new_warrior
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

	if faction_id != 0 or equipped_armor_id == "" or outfit_new_warrior:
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


func npc_mobility_active() -> bool:
	return _npc_roll_remaining > 0.0 or _npc_jumps > 0 or _npc_air_attack_age >= 0.0


func tick_mobility_cooldowns(delta: float) -> void:
	_npc_roll_cd = maxf(0.0, _npc_roll_cd - delta)
	_npc_jump_cd = maxf(0.0, _npc_jump_cd - delta)
	_unreachable_left = maxf(0.0, _unreachable_left - delta)


func _physics_process(delta: float) -> void:
	if has_meta("gallery_spectator"):
		return
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return
	if is_dead:
		if has_meta("capital_guard_duty"):get_meta("capital_guard_duty").release()
		if has_meta("capital_ground_duty"):get_meta("capital_ground_duty").release(self)
		if _rigid_wound_visuals != null and _rigid_wound_visuals.count > 0:
			_rigid_wound_visuals.expire(GameState.wound_visual_time)
		_process_dead_corpse(delta)
		return
	if has_meta("arena_down"):
		_update_hit_flash(delta)
		if not knocked_down:
			Visuals.animate_dead_corpse(self, delta)
		return
	if has_meta("arena_finished") and not is_player_controlled:
		_update_hit_flash(delta)
		if _skinned_trial != null:
			var cheering: bool = float(GameState.arena_bout.get("finish_time", 0.0)) < 2.6
			_skinned_trial.update_action("RELAX_CHEER" if cheering else "IDLE", 0.0, delta, _is_psx_jitter_enabled())
		return
	if knocked_down:
		_update_hit_flash(delta)
		_stagger_remaining = maxf(0.0, _stagger_remaining - delta)
		_stun_remaining = maxf(0.0, _stun_remaining - delta)
		_attack_cd = maxf(0.0, _attack_cd - delta)
		velocity = Vector3.ZERO
		_knockback_vel = Vector3.ZERO
		return
	if not cave_kin_id.is_empty() and is_instance_valid(GameState.world_node):
		var cave: Variant = GameState.world_node.get("cave_expedition")
		if is_instance_valid(cave) and cave.is_cave_position(global_position):
			if cave.is_active():
				cave.process_cave_kin(self, delta)
			return
	# Ash Horn lives under the Waking Hollow's interior, which runs his frames (OpeningCavernBoss).
	if has_meta("opening_boss"):
		var cavern: Node = GameState.opening_cavern()
		if cavern != null and cavern.is_active():
			cavern.process_cave_boss(self, delta)
		return
	# The Waking Hollow's bound captive, and the follower he becomes while he stands in the cave.
	if has_meta("opening_captive") or has_meta("opening_follower"):
		var hollow: Node = GameState.opening_cavern()
		if hollow != null and hollow.is_cave_position(global_position):
			if hollow.is_active():
				if has_meta("opening_captive"):
					hollow.process_cave_captive(self, delta)
				else:
					hollow.process_cave_follower(self, delta)
			return
		if has_meta("opening_captive"):
			return
	if bonded_mount_id > 0:
		GroundRiding.maintain(self)
	village_emote_seconds = maxf(0.0, village_emote_seconds - delta)
	if village_emote_seconds <= 0.0:
		if carried_child != null:
			release_family_carry()
		village_emote = ""
	if is_instance_valid(carried_by):
		if is_child and not is_out_of_commission() and not is_staggered():
			Visuals.present_carried_child(self, delta)
			return
		release_family_carry()
	var sim_dt := delta
	var move_dt := delta
	var nav_fast := GameState.get_overhaul_navigation()
	if not is_player_controlled and not is_arena_combatant and not is_arena_opponent \
			and not npc_mobility_active() and not airborne and _knockback_vel == Vector3.ZERO and not is_out_of_commission() \
			and not _force_full_tick and delta <= 0.025 and is_physics_processing():
		var cmds_check: Node = squad_commands()
		if not (is_instance_valid(cmds_check) and bool(cmds_check.is_reforming(self))):
			var swing_ok := (_npc_melee_swing == null or not bool(_npc_melee_swing.in_contact_window()))
			if swing_ok:
				var frame := Engine.get_physics_frames()
				if _mounted:
					if is_instance_valid(_bonded_mount) and not _bonded_mount.is_dead \
							and nav_fast != null and not is_staggered() and _npc_melee_swing == null and _npc_guard_remaining <= 0.0:
						if ((frame + unit_id) & 1) != 0:
							_mount_steering.begin(self)
							_mount_steering.finish(self, _bonded_mount.animal_type, delta)
							_bonded_mount.rotation.y = rotation.y
							return
						sim_dt = delta * 2.0
						move_dt = sim_dt
				elif _npc_melee_swing == null and velocity.x == 0.0 and velocity.z == 0.0 and not is_wounded and _attack_cd > 0.10:
					if ((frame + unit_id) % 3) != 0:
						return
					sim_dt = delta * 3.0
					move_dt = sim_dt
				else:
					if ((frame + unit_id) & 1) != 0:
						return
					sim_dt = delta * 2.0
					move_dt = sim_dt
	_force_full_tick = false
	if _rigid_wound_visuals != null and _rigid_wound_visuals.count > 0:
		_rigid_wound_visuals.expire(GameState.wound_visual_time)
	if is_leader and faction_id != 0:
		_refresh_negotiation_prompt()
	_process_combat_wounds(sim_dt)
	if not is_wounded and not is_arena_opponent and not has_meta("shrine_opponent") and faction_id >= 0 and faction_id != 5:
		var fatigue_scale := 1.0 - GameState.festival_buff("winter", 0.25, 0.40) if faction_id == 0 else 1.0
		NPCBrain.tick_needs(self, sim_dt, _is_working_this_frame, not relax_activity.is_empty() and relax_activity != "RELAX_SLEEP", relax_activity == "RELAX_SLEEP", fatigue_scale)

	_nav_repath_cd = maxf(0.0, _nav_repath_cd - sim_dt)
	if _overhaul_route != null:
		_overhaul_route.advance(sim_dt)
	_scan_enemy_cd -= sim_dt
	_scan_wild_cd -= sim_dt
	_scan_bld_cd -= sim_dt
	_attack_cd = maxf(0.0, _attack_cd - sim_dt)
	tick_mobility_cooldowns(sim_dt)
	_npc_guard_remaining = maxf(0.0, _npc_guard_remaining - sim_dt)
	if _npc_guard_remaining == 0.0:
		_npc_parry_ready = false
		_duel_guard_zone = ""
	if _physical_body != null and is_instance_valid(_physical_body):
		_physical_body.set_guard_bias(_duel_guard_zone if _npc_guard_remaining > 0.0 else "")
	_duel_feint_cd = maxf(0.0, _duel_feint_cd - sim_dt)
	if _duel_feint_remaining > 0.0:
		if is_dead or is_wounded or is_staggered() or not is_instance_valid(_duel_feint_target) \
				or _duel_feint_target.get("is_dead") == true or _duel_feint_target.get("is_wounded") == true:
			_duel_feint_remaining = 0.0
			_duel_feint_target = null
			_duel_feint_next_angle = ""
		else:
			_duel_feint_remaining = maxf(0.0, _duel_feint_remaining - sim_dt)
			_face_point(_duel_feint_target.global_position)
			if _duel_feint_remaining == 0.0:
				var f_target := _duel_feint_target
				var f_angle := _duel_feint_next_angle
				_duel_feint_target = null
				_duel_feint_next_angle = ""
				_attack_cd = 0.0
				UnitCombatAI.execute_attack_on(self, f_target, f_angle)
	if _npc_stamina < UnitCombatAI.NPC_STAMINA_MAX and _npc_melee_swing == null and _npc_guard_remaining == 0.0:
		var recovery := maxf(0.0, sim_dt - _npc_rest_delay)
		_npc_rest_delay = maxf(0.0, _npc_rest_delay - sim_dt)
		_npc_stamina = minf(UnitCombatAI.NPC_STAMINA_MAX, _npc_stamina + recovery * UnitCombatAI.NPC_STAMINA_REGEN)
	_pinned_remaining = maxf(0.0, _pinned_remaining - sim_dt)
	_tactical_think_cd = maxf(0.0, _tactical_think_cd - sim_dt)
	if _stun_remaining > 0.0:
		_stun_remaining = maxf(0.0, _stun_remaining - sim_dt)
	if _stun_immunity_remaining > 0.0:
		_stun_immunity_remaining = maxf(0.0, _stun_immunity_remaining - sim_dt)
	if is_staggered():
		_stagger_remaining = maxf(0.0, _stagger_remaining - sim_dt)
	if _ranged_aim_remaining > 0.0:
		if is_dead or is_wounded or is_staggered() or not is_instance_valid(_ranged_aim_target) \
				or _ranged_aim_target.get("is_dead") == true or _ranged_aim_target.get("is_wounded") == true:
			_ranged_aim_remaining = 0.0
			_ranged_aim_target = null
		else:
			_ranged_aim_remaining = maxf(0.0, _ranged_aim_remaining - sim_dt)
			_face_point((_ranged_aim_target as Node3D).global_position)
			if _ranged_aim_remaining == 0.0:
				var aim_t: Node = _ranged_aim_target
				_ranged_aim_target = null
				UnitCombatAI.execute_attack_on(self, aim_t)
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
	_following_on_foot = false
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
			release_family_carry()
			life_stage = GenerationsSystem.LifeStage.ADULT
			age_years = maxi(age_years, GenerationsSystem.ADULT_AGE)
			is_child = false
			_rebuild_visual()
			GameState.apply_recruit_perks(faction_id, self)
			GameState.award_xp(faction_id, 4.0, "Coming of age")
			if faction_id == 0:
				GameState.push_log("%s has grown into adulthood!" % unit_name, "info")

	if food_offer_cd > 0.0:
		food_offer_cd = maxf(0.0, food_offer_cd - sim_dt)

	if is_wounded:
		if airborne:
			_fly_bonded_mount(delta)
			if is_dead:
				return
			_update_procedural_animation(sim_dt)
		else:
			_update_wounded_animation(sim_dt)
		if original_faction_id == GameData.NOMADIC_FACTION_ID:
			return
		if is_healing_in_shack:
			heal(12.0 * sim_dt)
			if feral_state == "captive":
				if hp >= max_hp:
					is_wounded = false
					is_healing_in_shack = false
					being_rescued = false
					combat_wounds.clear()
					hp = max_hp
					_rebuild_visual()
					_update_hp_bar()
					GameState.push_log("Captive %s is healed at the Healing Shack! Feed them ([E] or daily rations) until resistance reaches 0%%." % unit_name, "info")
					GameState.resources_changed.emit(0)
			elif hp >= max_hp:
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
					if named_companion_key in ["kou_ugh","barrius_of_ugh"]:
						wounded_timer = 60.0
						return
					if feral_state == "subdued":
						feral_state = ""
						_die(null, downed_by_faction)
						return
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
		if GameState.warhorn_active and not has_meta("personal_party_duty") and GameState.current_phase == GameData.SchedulePhase.DAY_WORK:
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

	if airborne:
		_fly_bonded_mount(delta)
		if not is_dead:
			_update_procedural_animation(sim_dt)
		return

	if has_meta("capital_guard_duty") and get_meta("capital_guard_duty").elevated(self,sim_dt):
		return
	if UnitCombatAI.advance_mobility(self, delta):
		return

	if is_arena_champion and is_arena_opponent:
		var opponent := _find_nearest_enemy_unit(Layout.SCAN_RANGE_COMBAT) as Node3D
		var can_special := _npc_melee_swing == null and not is_staggered() and _npc_guard_remaining <= 0.0
		if BossMechanics.tick(self, opponent, sim_dt, can_special):
			_knockback_vel = Vector3.ZERO
			_update_procedural_animation(sim_dt)
			GameState.spatial_index.update_unit(self)
			return
	_ai_think_cd -= sim_dt
	var had_swing := _npc_melee_swing != null
	if _mounted and is_instance_valid(_bonded_mount):
		MountedCombat.advance_npc_gallop(self, sim_dt)
		_mount_steering.begin(self)
	if is_staggered() or _npc_melee_swing != null or _npc_guard_remaining > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
	elif personal_party_order > 0 and preload("res://scripts/core/personal_party_review.gd").think(GameState,self,sim_dt):
		pass
	elif has_meta("capital_guard_duty") and get_meta("capital_guard_duty").think(self,sim_dt):
		pass
	elif has_meta("capital_ground_duty") and get_meta("capital_ground_duty").think(self,sim_dt):
		pass
	elif arena_recovery_remaining > 0.0:
		if global_position.distance_to(recovery_goal) > 3.2:
			_steer_toward(recovery_goal, move_speed * 0.85)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	elif has_meta("shrine_opponent"):
		UnitCombatAI.process_shrine_raider(self)
	elif feral_state == "captive" and faction_id == -3:
		UnitCombatAI.process_captive_feral(self, sim_dt)
	elif faction_id == GameData.NOMADIC_FACTION_ID and _routing:
		UnitCombatAI.TacticalCombat.rout_step(self)
	elif faction_id == GameData.NOMADIC_FACTION_ID:
		var target := _find_nearest_enemy_unit(Layout.SCAN_RANGE_COMBAT)
		if is_instance_valid(target):
			UnitCombatAI.fight(self, target)
		elif global_position.distance_to(raid_target_pos) > 5.0:
			_steer_toward(raid_target_pos, move_speed)
		else:
			var building := _find_nearest_enemy_building(25.0)
			if is_instance_valid(building):
				_engage_building(building)
	elif faction_id == -1:
		_process_wild_wanderer(sim_dt)
	elif faction_id == -2 or is_revolting:
		_process_rebel_ai(sim_dt)
	elif faction_id == 0 and GameState.is_festival_day() and not is_arena_combatant and travel_group_id < 0:
		UnitAIRoutines.run_festival_routine(self, sim_dt)
	elif is_caveman:
		_process_feral_caveman(sim_dt)
	elif role == GameData.Role.WARRIOR and not is_leader and not is_arena_combatant and not is_arena_opponent \
			and _scan_enemy != null and is_instance_valid(_scan_enemy):
		var strike_r: float = (_cached_approach_reach if _cached_approach_reach > 0.0 else attack_range) + 0.08 \
			+ MountedCombat.target_reach(_scan_enemy)
		var out_of_strike: bool = global_position.distance_squared_to((_scan_enemy as Node3D).global_position) > strike_r * strike_r \
			or (_mounted and _mount_steering != null and _mount_steering.charge_goal != Vector3.INF and not _mount_steering.faces(self, (_scan_enemy as Node3D).global_position))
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

	if carried_child != null and (_work_activity != UnitAIRoutines.WorkActivity.IDLE or _mounted \
			or is_staggered() or not relax_activity.begins_with("RELAX_")):
		release_family_carry()
	if _work_activity != UnitAIRoutines.WorkActivity.GATHER and typeof(_target_node) != TYPE_NIL:
		_target_node = null

	if _mounted and is_instance_valid(_bonded_mount):
		if is_staggered():
			_mount_steering.stop()
		_mount_steering.finish(self, _bonded_mount.animal_type, delta)

	var nav := GameState.get_overhaul_navigation()
	var cmds: Node = squad_commands()
	if UnitCombatAI.advance_mobility(self, delta):
		return
	var use_open_npc: bool = (nav != null and not is_player_controlled and not is_arena_combatant
		and not is_arena_opponent and not _mounted and _knockback_vel == Vector3.ZERO
		and not (is_instance_valid(cmds) and bool(cmds.is_reforming(self))))
	var use_open_rider: bool = (nav != null and _mounted and is_instance_valid(_bonded_mount) and not is_arena_combatant
		and not is_arena_opponent and _knockback_vel == Vector3.ZERO)
	var moved_open := false
	var ride_from := global_position
	if use_open_rider:
		if _overhaul_motion == null:
			_overhaul_motion = OverhaulMotion.new()
			floor_max_angle = deg_to_rad(40.0)
			floor_snap_length = 0.48
		moved_open = _overhaul_motion.move_open_ground_rider(self, nav, move_dt, GameState.spatial_index,
			_bonded_mount.get_mount_shape().radius, is_on_large_mount, _mount_steering.passing)
		if not moved_open:
			_force_full_tick = true
	elif use_open_npc:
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
			move_on_ground(delta, move_dt / delta if delta > 0.0001 else 1.0)
			_clamp_to_world_bounds()
		_last_move_idle = is_on_floor() and velocity.x == 0.0 and velocity.z == 0.0
	if global_position != _last_indexed_pos:
		_last_indexed_pos = global_position
		GameState.spatial_index.update_unit(self)
	if use_open_rider and _mount_steering.held_up(Vector2(global_position.x - ride_from.x, global_position.z - ride_from.z).length(), move_dt):
		_squeeze_past_bystanders()
	if not _kiting_this_frame and (velocity.x * velocity.x + velocity.z * velocity.z) > 0.0625:
		var desired_yaw := atan2(-velocity.x, -velocity.z)
		if absf(angle_difference(rotation.y, desired_yaw)) > 0.02:
			if _following_on_foot:
				turn_while_following(desired_yaw, sim_dt)
			else:
				rotation.y = desired_yaw
	if _is_working_this_frame:
		play_work_sound()
	# A rider without a swing animates on alternate ticks, as foot fighters do.
	_ride_anim_dt += sim_dt
	if not _mounted or had_swing or _npc_melee_swing != null or ((Engine.get_physics_frames() + unit_id) & 1) == 0:
		_update_procedural_animation(_ride_anim_dt)
		_ride_anim_dt = 0.0
	if _mounted and is_instance_valid(_bonded_mount):
		_bonded_mount.sync_ridden_transform(self, velocity, sim_dt)
		MountedCombat.advance_impacts(self, _bonded_mount)
	if _npc_melee_swing != null:
		UnitCombatAI.advance_melee(self, sim_dt if had_swing else delta)


## A flying rider follows the scout order, or returns to the Roost without one.
func _fly_bonded_mount(delta: float) -> void:
	if not is_instance_valid(_bonded_mount) or _bonded_mount.is_dead:
		Flight.drop_body(self)
		return
	var animal := _bonded_mount
	if not GroundRiding.available(self):
		scout_task = {}
	if scout_task.is_empty():
		animal.flight.fly_home(animal, self, delta)
	else:
		ScoutAutopilot.fly(self, animal, delta)
	if _mounted and is_instance_valid(animal) and not animal.is_dead:
		animal.sync_ridden_transform(self, velocity, delta)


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
	if absf(point.x) <= extent and absf(point.z) <= extent:
		return
	# Cave knockback uses the chamber's physics and the expedition's recovery bounds.
	if is_player_controlled and is_leader:
		var cave: Node = GameState.interior_at(global_position)
		if cave != null and cave.is_active():
			return
	global_position = Vector3(clampf(point.x, -extent, extent), point.y, clampf(point.z, -extent, extent))


func _process_wild_wanderer(delta: float) -> void:
	if feral_state == "roaming" and travel_target != Vector3.ZERO:
		if global_position.distance_squared_to(travel_target) > 3.0 ** 2:
			_steer_toward(travel_target, move_speed * 0.65)
			return
		travel_target = Vector3.ZERO
	UnitCombatAI.process_wild_wanderer(self, delta)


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
	if bonded_mount_id > 0 and ScoutAutopilot.think(self, delta):
		return
	var is_warrior_mode := (role == GameData.Role.WARRIOR) or is_leader or _is_warhorn_militia() or is_arena_combatant
	var player_warrior := is_warrior_mode and faction_id == 0 and not is_leader and not GameState.spectating_battle()
	# These orders either search from camp or ignore enemies entirely (unless fighting in the Arena).
	if travel_group_id < 0 and not is_arena_combatant and player_warrior \
			and (squad_order == GameData.SquadOrder.GUARD_BASE or squad_order == GameData.SquadOrder.RETREAT):
		_process_player_warrior(delta, null)
		return

	if travel_group_id >= 0 and not is_leader and not is_arena_combatant:
		var retreating_raid := false
		var escort_duty:=false
		if GameState.travelling_groups != null:
			var tg_dict: Dictionary = GameState.travelling_groups.groups.get(travel_group_id, {})
			if "--earthroot-raid-loot-review" in OS.get_cmdline_user_args() and tg_dict.has("review_loot_op"):
				var loot:Script=load("res://scripts/core/raid_loot_review.gd")
				if loot.approach_steer(GameState,self,tg_dict):return
				escort_duty=loot.escort_fights(GameState,self,tg_dict)
			retreating_raid = not tg_dict.is_empty() and (tg_dict.get("kind") == "raid" and tg_dict.get("leg") == "back" \
				or GameState.travelling_groups.needs_parley(GameState, tg_dict))
		if retreating_raid and not escort_duty:
			_steer_toward(travel_target, move_speed, true)
			return
		var road_enemy: Node = UnitCombatAI._committed_charge_target(self, null) if (_mounted and is_warrior_mode) else null
		if road_enemy == null:
			road_enemy = _find_nearest_enemy_unit(Layout.SCAN_RANGE_COMBAT if is_warrior_mode else 9.0)
		if not is_instance_valid(road_enemy):
			road_enemy = null
		if is_raiding:
			_process_ai_warrior(delta, road_enemy)
		elif is_warrior_mode and road_enemy != null:
			UnitCombatAI.fight(self, road_enemy)
		elif GroundRiding.saddle_for_march(self):
			return
		elif not is_warrior_mode and UnitAIRoutines.respond_to_civilian_threat(self, road_enemy):
			_work_activity = UnitAIRoutines.WorkActivity.THREAT
		else:
			_steer_toward(travel_target, move_speed, true)
		return

	# Enemy detection
	var scan_radius := Layout.SCAN_RANGE_COMBAT if is_warrior_mode else 9.0
	var enemy: Node = UnitCombatAI._committed_charge_target(self, null) if (_mounted and is_warrior_mode and (not player_warrior or squad_order == GameData.SquadOrder.CHARGE)) else null
	if enemy == null:
		enemy = _find_nearest_enemy_unit(scan_radius)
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

	if "--earthroot-hunt-review" in OS.get_cmdline_user_args() and has_meta("hunt_review_member") and GameState.has_meta("earthroot_hunt_review"):
		if GameState.get_meta("earthroot_hunt_review").try_retreat(self):return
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
		var rally_commands: Node = squad_commands()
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


func hunting_bow_origin(aim: Vector3, draw: float) -> Vector3:
	if _skinned_trial is CragBornTrial and get_equipped_weapon_id() == "HUNTING_BOW":
		var origin: Vector3 = _skinned_trial.pose_hunting_bow(aim, draw, -1.0, _mounted)
		if origin != Vector3.INF:
			return origin
	return global_position + Vector3(0.0, 1.4 + _rider_lift, 0.0)


func show_bow_release(aim: Vector3, draw: float) -> void:
	bow_aim_point = aim
	bow_draw_ratio = draw
	bow_recoil_time = 0.0
	if _skinned_trial is CragBornTrial:
		_skinned_trial.release_hunting_bow()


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


func engage_festival_raider(enemy: Node3D) -> void:
	UnitCombatAI.fight(self, enemy)


func recover_combat_stamina(amount: float) -> void:
	if is_player_controlled and is_instance_valid(GameState.player_controller):
		GameState.player_controller.recover_festival_stamina(amount)
	else:
		_npc_stamina = minf(UnitCombatAI.NPC_STAMINA_MAX, _npc_stamina + amount)


func play_festival_pose(pose: String, elapsed: float) -> void:
	Visuals.play_festival_pose(self, pose, elapsed)


func award_combat_training() -> void:
	if is_dead or is_leader or is_child or role != GameData.Role.WARRIOR or not GameState.factions.has(faction_id):
		return
	var veteran_bonus := 1.5 if PerkSystem.has_battle_veterans(GameState.factions[faction_id]) else 1.0
	if faction_id == 0:
		veteran_bonus *= 1.0 + GameState.festival_buff("bones", 0.20, 0.35)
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
	_overhaul_motion.move(self, nav, delta, not is_player_controlled, velocity_scale, is_on_large_mount)


## The route layer for this unit on foot or on its current mount.
func agent_navigation() -> RefCounted:
	var overhaul := GameState.get_overhaul_navigation()
	return overhaul.agent(is_on_large_mount) if overhaul != null else null


func ground_refusal() -> String:
	return _overhaul_motion.refusal() if _mounted and _overhaul_motion != null else ""


func _nav_waypoint(target_pos: Vector3, rally: bool = false) -> Vector3:
	var overhaul := agent_navigation()
	if overhaul != null:
		if _overhaul_route == null:
			_overhaul_route = OverhaulRoute.new()
			if _mounted:
				_overhaul_route.reach = MountedSteering.WAYPOINT_REACH
		return _overhaul_route.waypoint(overhaul, global_position, target_pos, rally)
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


## Navigation does not know where people stand, so a held-up rider lets the unmounted people it is not at war with,
## in contact and ahead of it, step through its mount. They are solid again once it is clear of them.
func _squeeze_past_bystanders() -> void:
	var reach: float = _bonded_mount.get_mount_shape().radius + MountedSteering.SQUEEZE_REACH + MountedSteering.FOOT_RADIUS
	for other: Node3D in GameState.spatial_index.query_units_in_radius(global_position, reach):
		if other == self or _mount_steering.passing.has(other) or other._mounted or other.is_dead:
			continue
		if GameState.is_hostile(faction_id, int(other.faction_id)) or not _mount_steering.ahead(other.global_position - global_position):
			continue
		_mount_steering.pass_one(self, other)


func _steer_toward(target_pos: Vector3, spd: float, follow_route: bool = false, rally: bool = false) -> void:
	spd *= hit_movement_multiplier()
	if _mounted and is_instance_valid(_bonded_mount):
		if _mount_steering.galloping:
			spd *= Farming.GALLOP_MULT
		spd = minf(spd * float(_bonded_mount.mount_profile["speed_mult"]),
			MountedSteering.braking_speed(Vector2(target_pos.x - global_position.x, target_pos.z - global_position.z).length()))
	var using_overhaul := GameState.get_overhaul_navigation() != null
	if using_overhaul and not is_player_controlled:
		# A spot inside a tree or rock moves to its edge, so the walker can arrive instead of circling it.
		if target_pos != _solid_target_from:
			_solid_target_from = target_pos
			_solid_target = SolidProps.clearance(target_pos, OverhaulMotion.solid_radius(self))
		target_pos = _solid_target
	var goal := target_pos
	var raw := target_pos - global_position
	raw.y = 0.0
	var gate_clear: bool = true if using_overhaul else GameState.valley_nav.has_gate_clearance(global_position, target_pos)
	if using_overhaul or follow_route or raw.length_squared() > NAV_DIRECT_RANGE * NAV_DIRECT_RANGE or not gate_clear:
		goal = _nav_waypoint(target_pos, rally)
	var diff := goal - global_position
	diff.y = 0.0
	var stop_distance := 0.08 if using_overhaul else (0.2 if gate_clear else 0.09)
	if diff.length() > stop_distance:
		var dir := diff.normalized()
		velocity.x = dir.x * spd
		velocity.z = dir.z * spd
		solid_goal_distance = diff.length()
		if using_overhaul and _mounted and not is_player_controlled and is_instance_valid(_bonded_mount):
			# A mount turns onto the heading that clears a tree or rock, as the ground mover will steer it, so it
			# faces where it goes instead of crabbing past the trunk.
			var clear := SolidProps.steer(global_position, velocity, _bonded_mount.get_mount_shape().radius, diff.length())
			velocity.x = clear.x
			velocity.z = clear.z
	else:
		velocity.x = 0.0
		velocity.z = 0.0


func turn_while_following(yaw: float, delta: float) -> void:
	# Shortest arc, including across the +/-PI seam. Staggered NPC ticks
	# pass their accumulated time so a turn takes the same time at half rate.
	rotation.y = rotate_toward(rotation.y, yaw, 7.0 * delta)


func _follow_point(center: Vector3, spacing: float) -> void:
	_following_on_foot = not _mounted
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
	Visuals._set_hand_mounts_visible(self, vis)


func _engage_unarmed_self_defense(target: Node) -> void:
	UnitCombatAI.engage_unarmed_self_defense(self, target)


## Re-acquisition of scan targets is staggered (0.18-0.28 s jitter per unit); cached targets are revalidated every call.
func _scan_jitter() -> float:
	return randf_range(0.18, 0.28)


static func _cache_alive(n: Node) -> bool:
	return n != null and is_instance_valid(n) and not n.is_queued_for_deletion() and n.get("is_dead") != true


func clear_combat_target() -> void:
	battle_marker_until = 0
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
				and GameState.is_hostile(faction_id, _scan_enemy.faction_id) and Flight.may_target(self, _scan_enemy)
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
	Serialization.restore_snapshot(self, snapshot)


func serialize() -> Dictionary:
	return Serialization.serialize(self)
