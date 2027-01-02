extends CharacterBody3D

const ContactPilot = preload("res://scripts/entities/wildlife_contact.gd")
var _contact: ContactPilot

const Data = preload("res://scripts/core/game_data.gd")
const BossMechanics = preload("res://scripts/core/boss_mechanics.gd")

const Husbandry = preload("res://scripts/entities/wildlife_husbandry.gd")
const GroundRiding = preload("res://scripts/entities/ground_riding.gd")
const MountedCombat = preload("res://scripts/entities/mounted_combat.gd")
const Flight = preload("res://scripts/entities/flight_controller.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const UnitStats = preload("res://scripts/entities/unit_stats.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const OverhaulRoute = preload("res://scripts/core/overhaul_route_follower.gd")
const OverhaulMotion = preload("res://scripts/core/overhaul_ground_motion.gd")
const SolidProps = preload("res://scripts/systems/solid_props.gd")
const Placement = preload("res://scripts/core/world_placement.gd")
const HitZones = preload("res://scripts/entities/wildlife_hit_zones.gd")
const WoundVisuals = preload("res://scripts/entities/wound_visuals.gd")
const CombatMarks = preload("res://scripts/ui/combat_marks.gd")
const ProjectileImpact = preload("res://scripts/entities/projectile_impact.gd")
const HumanRagdoll = preload("res://scripts/entities/human_ragdoll.gd")
const WildlifeEcology = preload("res://scripts/entities/wildlife_ecology.gd")
const RegionalWildlife = preload("res://scripts/core/regional_wildlife_catalog.gd")
const Glassfin = preload("res://scripts/entities/glassfin_strikes.gd")

var animal_type: String = "DEER"
var animal_name: String = "Deer"
var regional_species: String = ""
var cave_actor_id := ""
var cave_visual_path := ""
var cave_skeleton: Skeleton3D
var _base_level := 1
var unit_level: int:
	get:
		return mini(10, _base_level + (2 if is_rare_alpha else 0))
var hp: float = 55.0
var max_hp: float = 55.0
var move_speed: float = 7.0
var damage: float = 8.0
var armor: float = 0.0
var projectile_hit_radius: float = 1.05
var projectile_head_radius := 0.0
var is_aggro: bool = false
var is_rare_alpha: bool = false
var is_raiding := false
var raid_target_pos := Vector3.ZERO
var _raid_target: Node3D
var _raid_bite_reach := 0.0
var flees_when_hit: bool = true
var is_boss: bool = false
var regional_apex := false
var _home_range := 14.0
var _home_region := ""
var is_dead: bool = false
var is_arena_opponent: bool = false
var home_pos: Vector3 = Vector3.ZERO
var livestock_id := 0
var deer_saddle_fitted := false
var boar_saddle_fitted := false
var owner_faction := -1:
	set(value):
		owner_faction = value
		if value != 0:
			deer_saddle_fitted=false
			boar_saddle_fitted=false
		if value >= 0 and livestock_id == 0:
			livestock_id = GameState.allocate_livestock_id()
var bonded_rider_id := 0
var _bonded_rider: CharacterBody3D
var _drill_handler: CharacterBody3D
var missed_rations := 0
var mount_stamina := 1.0
var flight_state := "grounded"
var flight_stamina := 1.0
var flight: Flight
var _flight_wings: Array[Node] = []
var _folded_wings: Array[Node] = []
var _flight_neck: Node3D
var _nests_in_wild := false
var ring_scale: float = 1.0
var pen_position: Variant = null
var maturity_remaining := 0.0
var training_feeds := 0
var rider_unit_id := 0
var mount_profile: Dictionary

const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const ROARING_SPECIES := ["SABERTOOTH", "CAVE_BEAR", "MAMMOTH", "WOLF", "REEDJAW", "EMBERCREST_RAPTOR", "SANDJAW_TYRANNOSAURUS",
	"GLASSFIN"]
const REGIONAL_VISUAL_LOAD_DIST_SQ := 210.0 * 210.0
const REGIONAL_VISUAL_UNLOAD_DIST_SQ := 300.0 * 300.0

var _visual_root: Node3D = null
var _spawn_region_cached: String = ""
var _wound_visuals: WoundVisuals
var _hit_zones := HitZones.new()
var _embedded_projectiles: ProjectileImpact
var _animal_pivot: Node3D = null
var _bite_player: AnimationPlayer = null
var _attack_clip: StringName = &"Bite"
## Regional rigs pick their first clip outside this list as the attack. Rigs with none keep the data clip.
const REGIONAL_NON_ATTACK_CLIPS := [
	"Idle", "Walk", "Run", "Slither", "Swim", "RESET", "Death", "Hit", "Threat", "Graze", "Browse", "Forage", "Display",
	"Drink", "Sniff", "Bask", "Guard", "Laugh", "Scavenge", "Rear", "Root", "Snort", "Wallow", "Howl", "PackCall",
	"Trumpet", "Call", "Fan", "Bellow", "Paw", "Brace", "Shovel", "Watch", "Hiss", "Submerge", "Probe", "Wade", "Stalk",
	"Circle", "Flee", "Glide", "Flap", "Bank", "TakeOff", "Takeoff", "Land", "Dive", "AirHit", "AirDeath", "WingBeat",
	"Rush", "Soar", "Hover", "Hop", "Sing", "Filter", "Skim",
]
var _hp_bg: MeshInstance3D = null
var _anim_walk: float = 0.0
var _attack_anim_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var _death_timer: float = 0.0
var _death_fall_blend: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _last_anim_pos: Vector3 = Vector3.ZERO
var _ridden_anim_dt := 0.0
var _hp_fill: MeshInstance3D = null
var _roam_target: Vector3 = Vector3.ZERO
var _roam_wait: float = 1.5
var _target_unit: Node = null
var _attack_cd: float = 0.0
var _attack_cooldown: float = 1.25
var _attack_reach: float = 1.9
var _attack_windup: float = 0.0
var _attack_facing_dot := -1.0
var _bite_remaining: float = 0.0
var _bite_target: Node3D = null
## Job 33: the Glassfin's live strike, its clock in clip seconds, and the targets it has already struck.
var glassfin_strike: StringName = &""
var glassfin_strike_time := 0.0
var glassfin_struck: Dictionary = {}
## A territorial animal keeps its targets and roaming within this distance of home. Zero leaves the rule off.
var _territory_radius := 0.0
var _projectile_hit_height: float = 0.9
var _projectile_head_offset := Vector3.ZERO
var _body_resistance: Dictionary
var _flee_timer: float = 0.0
var _flee_dir: Vector3 = Vector3.ZERO
var ecology_state: String = "GRAZE"
var alert_level: float = 0.0
var _spook_scan_cd: float = 0.0
var _index_registered: bool = false
var _prey_scan_cd: float = 0.0
var _has_roared_aggro: bool = false
var _last_move_idle: bool = false
var _collider: CollisionShape3D
## Distance to the spot this frame's movement heads for; tree and rock avoidance ignores footprints beyond it.
var solid_goal_distance := INF
var _interaction_label: Label3D
var _seat_skeleton: Skeleton3D
var _seat_bone := -1
var _seat_offset := Vector3.ZERO
var _tame_cooldown := 0.0
var _pen_route := PackedVector3Array()
var _pen_route_idx := 0
var _pen_route_cd := 0.0
var _pen_lookup_cd := 0.0
var _pen: Node
var _overhaul_route: OverhaulRoute
var _overhaul_motion: OverhaulMotion
var _distant_step_dt := 0.0
var _last_indexed_pos := Vector3.INF


func _exit_tree() -> void:
	if is_instance_valid(_bonded_rider):
		GroundRiding.release(_bonded_rider)
	if _overhaul_route != null:
		_overhaul_route.cancel()
	if _visual_root != null and is_instance_valid(_visual_root):
		for node in _visual_root.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			for s in range(mi.get_surface_override_material_count()):
				if mi.get_surface_override_material(s) != null:
					mi.set_surface_override_material(s, null)
	_unregister_from_index()


## The interior manager that drives this cave actor: the Waking Hollow for its own foes, else Hollow Jaw.
func _cave_host() -> Variant:
	if not is_instance_valid(GameState.world_node):
		return null
	return GameState.world_node.get("opening_cavern" if cave_actor_id.begins_with("waking_") else "cave_expedition")


func _unregister_from_index() -> void:
	if not _index_registered:
		return
	_index_registered = false
	GameState.spatial_index.unregister_wildlife(self)


func setup(p_type: String, p_pos: Vector3, p_regional_species: String = "") -> void:
	animal_type = p_type
	regional_species = p_regional_species if RegionalWildlife.has_species(p_regional_species) else ""
	var cave: Variant = _cave_host()
	var preserve_cave_position: bool = not cave_actor_id.is_empty() and is_instance_valid(cave) \
			and bool(cave.is_valid_saved_actor_position(p_pos))
	if not preserve_cave_position:
		p_pos = GameState.ground_for_overhaul(p_pos)
	global_position = p_pos
	home_pos = p_pos
	_roam_target = p_pos

	var data: Dictionary = GameData.WILDLIFE_DATA.get(animal_type, GameData.WILDLIFE_DATA["DEER"])
	var reg_entry: Dictionary = RegionalWildlife.get_entry(regional_species)
	animal_name = str(reg_entry["name"]) if not reg_entry.is_empty() else str(data["name"])
	max_hp = float(data["hp"])
	hp = max_hp
	move_speed = float(data["speed"])
	damage = float(data["damage"])
	armor = float(data.get("armor", 0.0))
	_body_resistance = data.get("body_damage_resistance", {})
	if not reg_entry.is_empty():
		var rtier: String = str(reg_entry.get("tier", ""))
		is_aggro = (rtier == "TERRITORIAL_PREDATOR")
		flees_when_hit = (rtier == "SKITTISH_PREY" or rtier == "AMBIENT_FAUNA")
	else:
		is_aggro = bool(data["aggro"])
		flees_when_hit = bool(data["flee"])
	is_boss = bool(data["is_boss"]) if reg_entry.is_empty() else false
	regional_apex = (data.get("regional_apex") == true) if reg_entry.is_empty() else false
	_nests_in_wild = Farming.FLIGHT.has(animal_type) and reg_entry.is_empty()
	_sync_home_range()
	_attack_cooldown = float(data.get("attack_cooldown", 1.6 if is_boss else 1.25))
	_attack_reach = float(data.get("attack_reach", 3.1 if is_boss else 1.9))
	_attack_windup = float(data.get("attack_windup", 0.0))
	_attack_facing_dot = cos(deg_to_rad(float(data.get("attack_half_angle", 180.0))))
	_attack_clip = StringName(data.get("attack_clip", "Bite"))
	_territory_radius = float(data.get("territory_radius", 0.0))
	if _territory_radius > 0.0:
		_home_range = minf(_home_range, _territory_radius * 0.5)
	_projectile_hit_height = float(data.get("projectile_hit_height", 0.9))
	projectile_hit_radius = float(data.get("projectile_hit_radius", 1.8 if is_boss else 1.05))
	_projectile_head_offset = data.get("projectile_head_offset", Vector3.ZERO)
	projectile_head_radius = float(data.get("projectile_head_radius", 0.0))
	_prey_scan_cd = 0.0
	if is_inside_tree() and not _index_registered:
		_index_registered = true
		GameState.spatial_index.register_wildlife(self)

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = float(data.get("capsule_radius", 1.15 if is_boss else 0.55))
	cap.height = float(data.get("capsule_height", 2.4 if is_boss else 1.4))
	col.shape = cap
	col.position = Vector3(0.0, cap.height * 0.5, 0.0)
	if animal_type == Glassfin.TYPE:
		# A 6.5 m animal: the audit's trunk box replaces the upright capsule.
		col.shape = Glassfin.body_shape()
		col.position = Glassfin.BODY_CENTRE
	elif cave_actor_id == "giant_bat":
		# The ground wolf capsule extends above the bat's body into the cave ceiling.
		# Authored wing and body hit zones still control projectile contacts.
		var flight_body := SphereShape3D.new()
		flight_body.radius = 0.32
		col.shape = flight_body
		col.position = Vector3.ZERO
	elif cave_actor_id == "salamander":
		cap.radius = 0.27
		cap.height = 0.58
		col.position = Vector3.UP * 0.29
	add_child(col)
	_collider = col

	var spawn_region := ""
	if GameState.valley_layout != null and GameState.valley_layout.source != null:
		spawn_region = str(GameState.valley_layout.source.region_at(Vector2(p_pos.x, p_pos.z)))
	_spawn_region_cached = spawn_region
	var load_now := regional_species.is_empty()
	if not load_now:
		var focus_pos: Vector3 = GameState.valley_layout.camp_position(0) if GameState.valley_layout != null else Vector3.ZERO
		var leader: Node3D = GameState.nearest_player(p_pos)
		if is_instance_valid(leader):
			focus_pos = leader.global_position
		load_now = p_pos.distance_squared_to(focus_pos) <= REGIONAL_VISUAL_LOAD_DIST_SQ
	if load_now:
		_mount_visual()
	_create_hp_bar(float(data.get("health_bar_height", 3.6 if is_boss else 2.0)))
	mount_profile = Farming.MOUNTS.get(animal_type, {}) if regional_species.is_empty() else {}
	if regional_species.is_empty() and Farming.TAME_CHANCES.has(animal_type):
		_create_interaction_label()
	if not mount_profile.is_empty():
		_setup_rider_seat()
	if _nests_in_wild:
		flight = Flight.new()
		_flight_wings = _animal_pivot.find_children("FlightWing_*", "Node3D", false, false)
		_folded_wings = _animal_pivot.find_children("FoldedWing_*", "Node3D", false, false)
		_flight_neck = _animal_pivot.get_node_or_null("FlightNeck") as Node3D
		var nest := MeshFactory.build_flyer_nest(animal_type)
		add_child(nest)


func _mount_visual() -> void:
	if _visual_root != null and is_instance_valid(_visual_root):
		return
	if not cave_visual_path.is_empty() and ResourceLoader.exists(cave_visual_path, "PackedScene"):
		var packed := load(cave_visual_path) as PackedScene
		var model := packed.instantiate() as Node3D if packed != null else null
		if model != null:
			_visual_root = Node3D.new()
			_visual_root.name = "AnimalPivot"
			_visual_root.add_child(model)
			add_child(_visual_root)
			_animal_pivot = _visual_root
			_hit_zones.bind(model)
			for marker: MeshInstance3D in model.find_children("CaveProbe_*", "MeshInstance3D", true, false):
				marker.hide()
			cave_skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
			_bite_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if _bite_player == null:
				_bite_player = model.find_child("BiteAnimation", true, false) as AnimationPlayer
			if _bite_player != null:
				_bite_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				for clip: StringName in [&"Idle", &"GroundedWalk", &"GroundedRun", &"FlightLoop", &"Crawl"]:
					if _bite_player.has_animation(clip):
						_bite_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			return
	_visual_root = MeshFactory.build_wildlife_mesh(animal_type, _spawn_region_cached, regional_species)
	add_child(_visual_root)
	_animal_pivot = _visual_root.get_node_or_null("AnimalPivot")
	if animal_type == Glassfin.TYPE:
		Glassfin.add_hurt_markers(_visual_root)
	_hit_zones.bind(_visual_root)
	if ContactPilot.enabled(self):
		_contact = ContactPilot.new()
	_bite_player = _visual_root.find_child("BiteAnimation", true, false) as AnimationPlayer
	if _bite_player != null:
		_bite_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if not regional_species.is_empty():
			for loop_clip in [&"Idle", &"Walk", &"Run", &"Slither", &"Swim"]:
				if _bite_player.has_animation(loop_clip):
					var anim_res: Animation = _bite_player.get_animation(loop_clip)
					if anim_res != null:
						anim_res.loop_mode = Animation.LOOP_LINEAR
			# The list is alphabetical, so skip reactions and gestures: they would otherwise win over the strike.
			for sig_clip in _bite_player.get_animation_list():
				if sig_clip not in REGIONAL_NON_ATTACK_CLIPS:
					_attack_clip = StringName(sig_clip)
					break


func _unmount_visual() -> void:
	_contact = null
	cave_skeleton = null
	_hit_zones.unbind()
	if _visual_root == null or not is_instance_valid(_visual_root):
		return
	for node in _visual_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for s in range(mi.get_surface_override_material_count()):
			if mi.get_surface_override_material(s) != null:
				mi.set_surface_override_material(s, null)
	remove_child(_visual_root)
	_visual_root.queue_free()
	_visual_root = null
	_animal_pivot = null
	_bite_player = null
	_wound_visuals = null


func _create_hp_bar(h_offset: float) -> void:
	var w := 2.4 if is_boss else 1.2
	var bg := MeshInstance3D.new()
	var bg_m := BoxMesh.new()
	bg_m.size = Vector3(w, 0.14, 0.06)
	bg.mesh = bg_m
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.1, 0.1, 0.1, 0.85)
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.billboard_keep_scale = true
	bg.material_override = bg_mat
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.position = Vector3(0.0, h_offset, 0.0)
	add_child(bg)
	_hp_bg = bg

	var fill := MeshInstance3D.new()
	var fill_m := BoxMesh.new()
	fill_m.size = Vector3(w - 0.06, 0.10, 0.08)
	fill.mesh = fill_m
	var fill_mat := StandardMaterial3D.new()
	fill_mat.albedo_color = Color(0.95, 0.52, 0.15) if is_boss else Color(0.88, 0.28, 0.25)
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_mat.billboard_keep_scale = true
	fill.material_override = fill_mat
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fill.position = Vector3(0.0, h_offset, 0.0)
	add_child(fill)
	_hp_fill = fill
	refresh_health_bar()


func refresh_health_bar() -> void:
	if _hp_bg == null or _hp_fill == null:
		return
	var ratio := clampf(hp / maxf(max_hp, 1.0), 0.02, 1.0)
	_hp_fill.scale.x = ratio
	var pc := GameState.player_controller
	var rider_in_first_person: bool = rider_unit_id > 0 and is_instance_valid(pc) and pc.is_first_person == true
	var show := not is_dead and not rider_in_first_person and (is_boss or hp < max_hp * 0.99)
	_hp_bg.visible = show
	_hp_fill.visible = show


func apply_enemy_level(value: int) -> void:
	_base_level = clampi(value, 1, 10)
	apply_ring_scale(ring_scale)


func apply_ring_scale(p_scale: float) -> void:
	if is_arena_opponent:
		return
	var data: Dictionary = GameData.WILDLIFE_DATA.get(animal_type, GameData.WILDLIFE_DATA["DEER"])
	ring_scale = clampf(p_scale, 0.5, 3.0)
	# The authored ring already pays for the first one or two level steps.
	var included := 2 if ring_scale >= 1.35 else (1 if ring_scale >= 1.15 else 0)
	var factor := ring_scale * (1.0 + 0.025 * maxi(0, _base_level - 1 - included))
	max_hp = float(data["hp"]) * factor
	damage = float(data["damage"]) * factor
	hp = max_hp


func restore_snapshot(snapshot: Dictionary) -> void:
	var cave: Variant = null
	if snapshot.has("cave_actor_id"):
		cave_actor_id = str(snapshot["cave_actor_id"])
		cave = GameState.world_node.get("cave_expedition") if is_instance_valid(GameState.world_node) else null
		cave_visual_path = str(cave.visual_path_for_actor(cave_actor_id)) if is_instance_valid(cave) else ""
		if is_instance_valid(_visual_root):
			_unmount_visual()
			_mount_visual()
	_base_level = int(snapshot.get("unit_level", 1))
	apply_ring_scale(float(snapshot.get("ring_scale", 1.0)))
	if not cave_actor_id.is_empty() and is_instance_valid(cave):
		var profile: Dictionary = cave.actor_profile_for_id(cave_actor_id)
		if not profile.is_empty():
			animal_name = str(profile["name"])
			max_hp = float(profile["health"])
			is_aggro = bool(profile["aggro"])
			flees_when_hit = cave_actor_id == "salamander"
	if snapshot.get("is_rare_alpha") == true:
		GameState.weather_system.promote_rare_alpha(self)
	if snapshot.get("is_raiding") == true:
		begin_animal_raid(snapshot["raid_target_pos"])
	home_pos = snapshot["home_pos"]
	_roam_target = home_pos
	_sync_home_range()
	hp = clampf(float(snapshot["hp"]), 0.0, max_hp)
	BossMechanics.restore_phase(self)
	rotation.y = float(snapshot["rot_y"])
	livestock_id = int(snapshot.get("livestock_id", 0))
	owner_faction = int(snapshot.get("owner_faction", -1))
	deer_saddle_fitted = snapshot.get("deer_saddle_fitted") is bool and snapshot.get("deer_saddle_fitted")==true and owner_faction==0 and animal_type=="DEER" and regional_species.is_empty()
	boar_saddle_fitted = snapshot.get("boar_saddle_fitted") is bool and snapshot.get("boar_saddle_fitted")==true and owner_faction==0 and animal_type=="BOAR" and regional_species.is_empty()
	bonded_rider_id = int(snapshot.get("bonded_rider_id", 0))
	missed_rations = int(snapshot.get("missed_rations", 0))
	mount_stamina = float(snapshot.get("mount_stamina", 1.0))
	flight_state = String(snapshot.get("flight_state", "grounded"))
	flight_stamina = float(snapshot.get("flight_stamina", 1.0))
	pen_position = snapshot.get("pen_position")
	maturity_remaining = float(snapshot.get("maturity_remaining", 0.0))
	training_feeds = int(snapshot.get("training_feeds", 0))
	_tame_cooldown = float(snapshot.get("tame_cooldown", 0.0))
	if owner_faction >= 0:
		is_aggro = false
		flees_when_hit = false
		_sync_livestock_size()
		Husbandry.leave_nest(self)
	set_rider(int(snapshot.get("rider_unit_id", 0)))
	Husbandry.refresh_saddle(self)


func _sync_home_range() -> void:
	if not regional_apex:
		return
	for region: String in Placement.APEXES:
		var profile: Array = Placement.APEXES[region]
		if profile[0] == animal_type:
			_home_region = region
			_home_range = profile[2]
			break


func _in_home_range(at: Vector3) -> bool:
	if _territory_radius > 0.0 and not has_meta("shrine_opponent") and not is_arena_opponent:
		return Vector2(at.x - home_pos.x, at.z - home_pos.z).length_squared() <= _territory_radius ** 2
	if not regional_apex or has_meta("shrine_opponent") or is_arena_opponent:
		return true
	var dxz := Vector2(at.x - home_pos.x, at.z - home_pos.z)
	return dxz.length_squared() <= _home_range ** 2 and GameState.valley_layout.source.region_at(Vector2(at.x, at.z)) == _home_region


func serialize() -> Dictionary:
	var snapshot := {
		"unit_level": _base_level,
		"animal_type": animal_type,
		"hp": hp,
		"pos": CampaignSave.pack_position(global_position),
		"home_pos": CampaignSave.pack_position(home_pos),
		"rot_y": rotation.y,
	}
	if is_rare_alpha:
		snapshot["is_rare_alpha"] = true
	if is_raiding:
		snapshot["is_raiding"] = true
		snapshot["raid_target_pos"] = CampaignSave.pack_position(raid_target_pos)
	if not is_equal_approx(ring_scale, 1.0):
		snapshot["ring_scale"] = ring_scale
	if not regional_species.is_empty():
		snapshot["regional_species"] = regional_species
	if not cave_actor_id.is_empty():
		snapshot["cave_actor_id"] = cave_actor_id
	if owner_faction >= 0:
		snapshot.merge({"owner_faction": owner_faction, "maturity_remaining": maturity_remaining,
			"training_feeds": training_feeds, "rider_unit_id": rider_unit_id,
			"livestock_id": livestock_id, "bonded_rider_id": bonded_rider_id,
			"missed_rations": missed_rations, "mount_stamina": mount_stamina})
		if deer_saddle_fitted and animal_type=="DEER" and regional_species.is_empty() and owner_faction==0:
			snapshot["deer_saddle_fitted"]=true
		if boar_saddle_fitted and animal_type=="BOAR" and regional_species.is_empty() and owner_faction==0:
			snapshot["boar_saddle_fitted"]=true
		if _nests_in_wild:
			snapshot["flight_state"] = flight_state
			snapshot["flight_stamina"] = flight_stamina
		if pen_position is Vector3:
			snapshot["pen_position"] = CampaignSave.pack_position(pen_position)
	elif _tame_cooldown > 0.0:
		snapshot["tame_cooldown"] = _tame_cooldown
	return snapshot


func refresh_saddle()->void:
	Husbandry.refresh_saddle(self)


func can_interact(faction_id: int) -> bool:
	return Husbandry.can_interact(self, faction_id)


func can_mount(faction_id: int) -> bool:
	return Husbandry.can_mount(self, faction_id)


func is_trained_mount(faction_id: int) -> bool:
	return Husbandry.is_trained_mount(self, faction_id)


func is_protected_from(faction_id: int) -> bool:
	return Husbandry.is_protected_from(self, faction_id)


## Review-only query of the same native nearest-available-home authority.
func review_nearest_husbandry_pen(faction_id:int)->Node:
	return Husbandry._nearest_available_pen(self,faction_id)


func attempt_tame(leader: Node3D) -> bool:
	return not is_raiding and Husbandry.attempt_tame(self, leader)


func domesticate(faction: int, destination: Vector3, young_for: float = 0.0) -> void:
	Husbandry.domesticate(self, faction, destination, young_for)


func feed_livestock() -> void:
	Husbandry.feed_livestock(self)


func harvest_livestock() -> void:
	Husbandry.harvest_livestock(self)


func set_rider(unit_id: int) -> void:
	if _contact != null:
		_contact.reset()
	rider_unit_id = unit_id
	_collider.set_deferred("disabled", unit_id > 0)
	velocity = Vector3.ZERO
	_pen_route_cd = 0.0
	if unit_id > 0 and _interaction_label != null:
		_interaction_label.hide()
	refresh_health_bar()


func get_mount_shape() -> CapsuleShape3D:
	return Husbandry.get_mount_shape(self)


func _setup_rider_seat() -> void:
	Husbandry._setup_rider_seat(self)


func sync_ridden_transform(leader: Node3D, move_velocity: Vector3, delta: float) -> void:
	global_position = leader.global_position
	rotation.y = leader.rotation.y
	velocity = move_velocity
	_knockback_vel = Vector3.ZERO
	GameState.spatial_index.update_wildlife(self)
	# A ground mount under an NPC rider poses on alternate ticks, as foot fighters do.
	_ridden_anim_dt += delta
	if flight == null and delta > 0.0 and delta <= 0.025 and leader.is_player_controlled != true and ((Engine.get_physics_frames() + livestock_id) & 1) != 0:
		_tick_ridden_contact(delta)
		return
	_update_wildlife_animation(_ridden_anim_dt)
	_ridden_anim_dt = 0.0
	if flight != null and not flight.airborne():
		Flight.rest(self, leader, delta)
	Husbandry.refresh_saddle(self)
	var seat_position := _animal_pivot.to_global(_seat_offset)
	if _seat_bone >= 0:
		seat_position = _seat_skeleton.to_global(_seat_skeleton.get_bone_global_pose(_seat_bone) * _seat_offset)
	leader.update_rider_seat(leader.to_local(seat_position))
	_tick_ridden_contact(delta)


func _tick_ridden_contact(delta: float) -> void:
	var overhaul := GameState.get_overhaul_navigation()
	if overhaul != null and delta > 0.0 and not Flight.is_airborne(self):
		if _overhaul_motion == null:
			_overhaul_motion = OverhaulMotion.new()
		_overhaul_motion.ridden_contact(self, overhaul, delta)


func _sync_livestock_size() -> void:
	Husbandry._sync_livestock_size(self)


func _nearest_available_pen(faction: int) -> Node:
	return Husbandry._nearest_available_pen(self, faction)


func _create_interaction_label() -> void:
	Husbandry._create_interaction_label(self)


func _refresh_interaction_label() -> void:
	Husbandry._refresh_interaction_label(self)


func _visible_zones() -> HitZones:
	return _contact.zones if _contact != null and _contact.active else _hit_zones


func projectile_hit_center() -> Vector3:
	return _visible_zones().center(HitZones.Zone.BODY, global_position + Vector3.UP * _projectile_hit_height)


func projectile_head_center() -> Vector3:
	var fallback := to_global(_projectile_head_offset) if projectile_head_radius > 0.0 else _hit_zones.posed_head(projectile_hit_center())
	return _visible_zones().center(HitZones.Zone.HEAD, fallback)


func projectile_contact(from: Vector3, to: Vector3) -> Dictionary:
	if _contact != null and _contact.active:
		return _contact.first_contact(from, to)
	if _hit_zones.has_markers():
		return _hit_zones.first_contact(from, to)

	var body: Variant = ProjectileImpact.sphere_contact(from, to, projectile_hit_center(), projectile_hit_radius)
	var head_radius := projectile_head_radius if projectile_head_radius > 0.0 else projectile_hit_radius * 0.34
	var head_pos := projectile_head_center()
	var head: Variant = ProjectileImpact.sphere_contact(from, to, head_pos, head_radius)
	if head is Vector3 and (body == null or from.distance_squared_to(head) <= from.distance_squared_to(body)):
		return {"zone": HitZones.Zone.HEAD, "point": head, "entry": head}
	if body == null:
		return {}
	# Earlier models use the broad volume for acceptance. Probe its full depth for an anatomical head hit.
	if projectile_head_radius <= 0.0:
		var probe_end: Vector3 = body + (to - from).normalized() * (2.0 * projectile_hit_radius)
		head = ProjectileImpact.sphere_contact(body, probe_end, head_pos, head_radius)
		if head is Vector3:
			return {"zone": HitZones.Zone.HEAD, "point": head, "entry": body}
	var zone := HitZones.Zone.LEGS if to_local(body).y < _projectile_hit_height * 0.53 else HitZones.Zone.BODY
	return {"zone": zone, "point": body, "entry": body}


func embed_projectile(hit: Dictionary, kind: String, tier: int, basis: Basis) -> void:
	if _animal_pivot == null:
		return
	if _contact != null and not _contact.active and hit.has("impact_frame"):
		hit = _contact.reaction_hit(hit)
		basis = hit.rotation * basis
	var anchor := _hit_zones.attachment_for(hit, _animal_pivot)
	var point: Vector3 = hit["point"]
	if not hit.has("marker") and hit["zone"] != HitZones.Zone.HEAD:
		point = anchor.global_position.lerp(point, 0.55)
	if _embedded_projectiles == null:
		_embedded_projectiles = ProjectileImpact.new()
	_embedded_projectiles.stick(anchor, kind, tier, Transform3D(basis, point))


func take_damage(amount: float, attacker: Node, attacker_faction: int, weapon: Dictionary = {},
		zone: HitZones.Zone = HitZones.Zone.BODY, contact: Dictionary = {}) -> void:
	if is_dead or not ArenaRules.allows_attack(attacker, self) or is_protected_from(attacker_faction):
		return
	if weapon.has("damage_type"):
		match zone:
			HitZones.Zone.HEAD:
				amount *= Farming.FRILL_HEAD_MULT if animal_type == "TRICERATOPS" else 1.25
			HitZones.Zone.LEGS:
				amount *= 0.80
			HitZones.Zone.BODY:
				amount *= 1.0 - float(_body_resistance.get(int(weapon["damage_type"]), 0.0))
	var ambush_mult := WildlifeEcology.ambush_damage_multiplier(self, attacker)
	if ambush_mult > 1.0:
		amount *= ambush_mult
		CombatVFX.spawn_damage_popup(self, "AMBUSH!", Color(0.98, 0.85, 0.34), 1.15, 2.3)
	var applied := UnitStats.mitigated_damage(amount, armor) if armor > 0.0 else amount
	hp -= applied
	if has_meta("review_hunt_source_token") and "--earthroot-hunt-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_hunt_review"):
		GameState.get_meta("earthroot_hunt_review").note_native_hit(self,attacker,attacker_faction,applied)
	refresh_health_bar()
	if _contact != null:
		_contact.reset()
	_hit_flash_timer = 0.14
	# Committed cave strikes keep their authored contact poses. A hit can still interrupt a windup.
	if not cave_actor_id.is_empty() and _bite_player != null and _bite_player.has_animation(&"Hit") \
			and _bite_player.current_animation != &"Swipe" and get_meta("cave_attack_committed", false) != true:
		set_meta("cave_hit_anim_remaining", _bite_player.get_animation(&"Hit").length)
	if _visual_root != null:
		CombatVFX.apply_overlay_recursive(_visual_root, CombatVFX.get_hit_flash_material())
	if attacker != null and attacker is Node3D and not (_nests_in_wild and owner_faction < 0):
		var kb := global_position - (attacker as Node3D).global_position
		kb.y = 0.0
		if kb.length_squared() > 0.001:
			var kb_str := 2.4 if is_boss else 5.5
			if weapon.has("physical_knockback_speed"):
				kb_str = minf(float(weapon.physical_knockback_speed), 3.5 if is_boss else 8.0)
			if GameState.factions.has(attacker_faction) and Data.patron_of(GameState.factions[attacker_faction]) == GameData.PatronGod.VALK_TOR:
				var atk_is_spear := false
				if attacker.get("is_leader") == true:
					atk_is_spear = true
				elif attacker.has_method("_get_effective_warrior_class"):
					var eff_cls: int = int(attacker._get_effective_warrior_class())
					var atk_role: int = int(attacker.get("role"))
					if (atk_role == GameData.Role.WARRIOR or attacker._is_warhorn_militia()) and (eff_cls == GameData.WarriorClass.SPEARMAN or eff_cls == GameData.WarriorClass.JAVELINEER):
						atk_is_spear = true
				if atk_is_spear:
					kb_str *= 1.25
			_knockback_vel = kb.normalized() * kb_str
	var damage_type := int(weapon.get("damage_type", -1))
	var mark_zone: int = [GameData.HitZone.HEAD, GameData.HitZone.TORSO, GameData.HitZone.LEGS][zone]
	CombatVFX.spawn_damage_popup(self, "-%d" % roundi(applied), Color(1.0, 0.88, 0.28),
		1.25 if is_boss else 1.0, 2.9 if is_boss else 1.85, CombatMarks.hit(damage_type, mark_zone))
	if damage_type >= 0:
		if _contact != null:
			contact = _contact.reaction_hit(contact)
		_paint_combat_hit(attacker, damage_type, zone, contact, applied)

	if not is_arena_opponent and flees_when_hit and attacker != null and is_instance_valid(attacker) and attacker is Node3D:
		_flee_timer = 5.0
		var away: Vector3 = global_position - (attacker as Node3D).global_position
		away.y = 0.0
		_flee_dir = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
	elif owner_faction < 0 and not _nests_in_wild and attacker != null and is_instance_valid(attacker) \
			and attacker is CharacterBody3D and attacker.get("unit_id") != null:
		_set_aggro_target(attacker)

	if hp <= 0.0 and is_arena_opponent and has_meta("sparring_double"):
		hp = 0.0
		return
	if hp <= 0.0 and Flight.is_airborne(self):
		hp = 1.0
		refresh_health_bar()
		flight.start_dying(attacker, attacker_faction)
	if hp <= 0.0:
		_die(attacker, attacker_faction)


func _paint_combat_hit(attacker: Node, damage_type: int, zone: HitZones.Zone, contact: Dictionary, applied: float) -> void:
	if _visual_root == null:
		return
	var direction := Vector3.FORWARD
	if is_instance_valid(attacker) and attacker is Node3D:
		direction = (global_position - attacker.global_position).normalized()
	var center := projectile_head_center() if zone == HitZones.Zone.HEAD else projectile_hit_center()
	var point: Vector3 = contact.get("point", center - direction * minf(projectile_hit_radius * 0.55, 0.48))
	if _wound_visuals == null:
		var response := WoundVisuals.Surface.FUR
		match animal_type:
			"EMBERCREST_RAPTOR", "SANDJAW_TYRANNOSAURUS":
				response = WoundVisuals.Surface.SCALE
			"BOAR", "SLATEBACK_BOAR":
				response = WoundVisuals.Surface.HIDE
		_wound_visuals = WoundVisuals.new()
		_wound_visuals.bind(_visual_root, _hit_zones._skeleton, response)
	var bone := _hit_zones.hit_bone(contact.merged({"point": point, "zone": zone}, true))
	_wound_visuals.add_hit(point, direction, bone, damage_type, applied / maxf(max_hp, 1.0), GameState.wound_visual_time)
	if damage_type != GameData.DamageType.BLUNT:
		CombatVFX.spawn_blood_spurt(self, point, direction)


func _die(killer: Node, killer_faction: int) -> void:
	if _contact != null:
		_contact.reset()
	BossMechanics.stop(self)
	MountedCombat.throw_rider(self, killer, killer_faction)
	is_dead = true
	set_meta("cave_hit_anim_remaining", 0.0)
	if _embedded_projectiles != null:
		_embedded_projectiles.clear()
	if _overhaul_route != null:
		_overhaul_route.cancel()
	if not cave_actor_id.is_empty() and is_instance_valid(GameState.world_node):
		var cave: Variant = _cave_host()
		if is_instance_valid(cave) and cave.has_method("on_wildlife_defeated"):
			cave.on_wildlife_defeated(cave_actor_id)
	if _interaction_label != null:
		_interaction_label.hide()
	var data: Dictionary = GameData.WILDLIFE_DATA.get(animal_type, {})
	var yields: Dictionary = data.get("yield", {"food": 12, "hide": 4, "bone": 2})
	var raid_gains := {}

	# Arena, shrine and Waking Hollow tutorial foes leave no harvest or hunt XP.
	if not is_arena_opponent and not has_meta("shrine_opponent") and not has_meta("opening_foe") and GameState.factions.has(killer_faction):
		var mult := 1.0
		if GameState.has_building(killer_faction, "FORAGER_LODGE", true):
			mult += 0.25
		if Data.patron_of(GameState.factions[killer_faction]) == GameData.PatronGod.FEN_ROR:
			mult += 0.25
		if GameState.has_tenet(killer_faction, "WILD_HARMONY"):
			mult += 0.25
		if is_rare_alpha:
			mult *= 1.35
		var hunt_deferred:=false
		if "--earthroot-hunt-review" in OS.get_cmdline_user_args():
			var review:Variant=GameState.get_meta("earthroot_hunt_review") if GameState.has_meta("earthroot_hunt_review") else null
			if review!=null:
				var payload:Dictionary={"food":float(yields.get("food",0))*mult,"hide":float(yields.get("hide",0))*mult,"bone":float(yields.get("bone",0))*mult}
				hunt_deferred=review.claim_native_death(self,killer,killer_faction,payload)
		for res_k: String in yields:
			var amount := float(yields[res_k]) * mult
			if hunt_deferred and res_k in ["food","hide","bone"]:continue
			if killer_faction == 0:
				GameState.chieftain_inventory.receive(GameState, killer, res_k, amount)
			else:
				GameState.add_resource(killer_faction, res_k, amount)
			if killer_faction == 0 and is_raiding:
				raid_gains[res_k] = amount

		if hunt_deferred:
			GameState.get_meta("earthroot_hunt_review").note_deferred(self,killer_faction)
		if GameState.has_tenet(killer_faction, "BLOOD_SACRIFICE"):
			GameState.add_resource(killer_faction, "faith", 8.0)
			if killer != null and is_instance_valid(killer) and killer.has_method("heal"):
				killer.heal(10.0)

		if killer_faction == 0:
			var msg := "Slain %s! Gained +%d Food, +%d Hide, +%d Bone." % [animal_name, int(yields.get("food", 0) * mult), int(yields.get("hide", 0) * mult), int(yields.get("bone", 0) * mult)]
			GameState.push_log("Hunting party must return the carcass before supplies are credited." if hunt_deferred else msg, "success" if is_boss else "info")
		if owner_faction < 0 and killer_faction != owner_faction:
			var hunt_xp := 10.0 if is_aggro else 2.0
			GameState.award_xp(killer_faction, 75.0 if is_boss else hunt_xp, "Defeated an apex creature" if is_boss else "Hunted wildlife")

	if is_raiding:
		GameState.animal_raids.on_kill(GameState, raid_gains)
	_unregister_from_index()
	collision_layer = 0
	collision_mask = 0
	if _hp_bg != null:
		_hp_bg.visible = false
	var hp_fill_node: Variant = get("_hp_fill")
	if hp_fill_node != null and hp_fill_node is Node3D:
		(hp_fill_node as Node3D).visible = false
	velocity = Vector3.ZERO
	_knockback_vel = Vector3.ZERO
	if _bite_player != null:
		_bite_player.stop()
	_death_timer = 6.0
	_death_fall_blend = 0.0
	CombatVFX.spawn_damage_popup(self, "SLAIN!", Color(1.0, 0.25, 0.18), 1.45 if is_boss else 1.25, 2.9 if is_boss else 1.85)
	CombatVFX.spawn_blood_pool(self, 1.35 if is_boss else 0.78)


func _process_dead_wildlife(delta: float) -> void:
	var authored_death := (not cave_actor_id.is_empty() or animal_type == Glassfin.TYPE) and _bite_player != null \
			and _bite_player.has_animation(&"Death")
	# The cave actors hold their pose after 0.9 s. The Glassfin plays its whole clip from the 6 s timer.
	if authored_death and _death_timer >= (5.10 if not cave_actor_id.is_empty() else 6.0 - _bite_player.get_animation(&"Death").length):
		# A finished Death clip stays assigned, so it holds its last pose instead of starting over.
		if _bite_player.assigned_animation != &"Death":
			_bite_player.play(&"Death")
		_bite_player.advance(delta)
	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0 and _visual_root != null:
			CombatVFX.apply_overlay_recursive(_visual_root, null)
	_death_fall_blend = minf(1.0, _death_fall_blend + delta * 3.2)
	var fall_t := 1.0 - pow(1.0 - _death_fall_blend, 2.0)
	if _animal_pivot != null and not authored_death:
		_animal_pivot.rotation_degrees.z = lerpf(0.0, 88.0, fall_t)
		_animal_pivot.rotation_degrees.x = 0.0
		_animal_pivot.rotation_degrees.y = 180.0
		_animal_pivot.position.y = lerpf(0.0, 0.72 if is_boss else 0.34, fall_t)
		_animal_pivot.position.z = 0.0
	_death_timer -= delta
	if _death_timer <= 0.85 and _visual_root != null:
		var s := clampf(_death_timer / 0.85, 0.05, 1.0)
		_visual_root.scale = Vector3(1.0, s, 1.0)
	if _death_timer <= 0.0:
		queue_free()


func _update_wildlife_animation(delta: float) -> void:
	if owner_faction >= 0 and rider_unit_id == 0 and not mount_profile.is_empty():
		Husbandry.refresh_saddle(self)
	if _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0 and _visual_root != null:
			CombatVFX.apply_overlay_recursive(_visual_root, null)
	if flight != null:
		flight.pose(self, delta)
		if flight.airborne():
			_knockback_vel = Vector3.ZERO
			return
	if _knockback_vel.length_squared() > 0.04:
		move_and_collide(_knockback_vel * delta)
		_clamp_to_world_bounds()
		_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, minf(1.0, 10.0 * delta))
	else:
		_knockback_vel = Vector3.ZERO

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if _last_anim_pos != Vector3.ZERO and delta > 0.0001:
		var dp := Vector2(global_position.x - _last_anim_pos.x, global_position.z - _last_anim_pos.z).length() / delta
		horiz_speed = maxf(horiz_speed, dp * 0.85)
	_last_anim_pos = global_position

	if _animal_pivot == null:
		return
	if _bite_player != null:
		if _bite_player.is_playing() and _bite_player.current_animation in [_attack_clip, &"HeadCharge"]:
			_bite_player.advance(delta)
			return
		var move_clip := &"Walk" if _bite_player.has_animation(&"Walk") else (&"Slither" if _bite_player.has_animation(&"Slither") else (&"Swim" if _bite_player.has_animation(&"Swim") else &""))
		if move_clip != &"" and _bite_player.has_animation(&"Idle"):
			var clip := &"Idle" if horiz_speed <= 0.3 else move_clip
			# Perched flyers have no ground speed: they stay on Idle, and 0/0 never reaches the speed scale.
			if clip != &"Idle" and horiz_speed >= move_speed * 0.72 and _bite_player.has_animation(&"Run"):
				clip = &"Run"
			if _bite_player.current_animation != clip:
				var blend := 0.09 if _bite_player.is_playing() and delta > 0.0 else 0.0
				_bite_player.play(clip, blend)
			_bite_player.speed_scale = 1.0 if clip == &"Idle" or move_speed <= 0.0 else clampf(horiz_speed / (move_speed * 0.75), 0.5, 1.5)
			_bite_player.advance(delta)
			if clip == &"Idle" and owner_faction < 0 and _target_unit == null and _flee_timer <= 0.0 and ecology_state in ["GRAZE", "REST", "ALERT"]:
				WildlifeEcology.apply_ecology_pose(self, _animal_pivot, GameState.wound_visual_time + float(get_instance_id() % 97) * 0.13, delta)
			else:
				_animal_pivot.rotation_degrees.x = lerpf(_animal_pivot.rotation_degrees.x, 0.0, minf(1.0, 8.0 * delta))
				_animal_pivot.position.y = lerpf(_animal_pivot.position.y, 0.0, minf(1.0, 8.0 * delta))
			return

	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)
		var t := 1.0 - clampf(_attack_anim_timer / 0.36, 0.0, 1.0)
		var lunge := sin(t * PI)
		_animal_pivot.rotation_degrees.x = -22.0 * sin(t * PI * 2.0)
		_animal_pivot.position.z = 0.48 * lunge
		_animal_pivot.position.y = 0.16 * maxf(0.0, -sin(t * PI * 2.0))
	elif horiz_speed > 0.30:
		var rate := 1.65 if is_boss else 2.25
		_anim_walk += delta * clampf(horiz_speed, 1.5, 9.0) * rate
		_animal_pivot.position.y = absf(sin(_anim_walk)) * (0.12 if is_boss else 0.08)
		_animal_pivot.position.z = lerpf(_animal_pivot.position.z, 0.0, 10.0 * delta)
		_animal_pivot.rotation_degrees.x = cos(_anim_walk) * 3.5
		_animal_pivot.rotation_degrees.z = sin(_anim_walk) * (3.2 if is_boss else 2.2)
	else:
		if owner_faction < 0 and _target_unit == null and _flee_timer <= 0.0 and ecology_state in ["GRAZE", "REST", "ALERT"]:
			WildlifeEcology.apply_ecology_pose(self, _animal_pivot, GameState.wound_visual_time + float(get_instance_id() % 97) * 0.13, delta)
			_animal_pivot.position.z = lerpf(_animal_pivot.position.z, 0.0, 8.0 * delta)
			_animal_pivot.rotation_degrees.z = lerpf(_animal_pivot.rotation_degrees.z, 0.0, 8.0 * delta)
		else:
			_animal_pivot.position.y = lerpf(_animal_pivot.position.y, 0.0, 8.0 * delta)
			_animal_pivot.position.z = lerpf(_animal_pivot.position.z, 0.0, 8.0 * delta)
			_animal_pivot.rotation_degrees.x = lerpf(_animal_pivot.rotation_degrees.x, 0.0, 8.0 * delta)
			_animal_pivot.rotation_degrees.z = lerpf(_animal_pivot.rotation_degrees.z, 0.0, 8.0 * delta)


func _process_cave_hit_animation(delta: float) -> void:
	if is_dead:
		return
	var remaining := maxf(0.0, float(get_meta("cave_hit_anim_remaining", 0.0)) - delta)
	set_meta("cave_hit_anim_remaining", remaining)
	if remaining > 0.0 and _bite_player != null and _bite_player.has_animation(&"Hit"):
		if _bite_player.current_animation != &"Hit":
			_bite_player.play(&"Hit")
		_bite_player.advance(delta)
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0 and _visual_root != null:
			CombatVFX.apply_overlay_recursive(_visual_root, null)


func _physics_process(delta: float) -> void:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return
	if not cave_actor_id.is_empty():
		var cave: Variant = _cave_host()
		if is_instance_valid(cave) and cave.is_active():
			_process_cave_hit_animation(delta)
			cave.process_cave_animal(self, delta)
		return
	if _wound_visuals != null and _wound_visuals.count > 0:
		_wound_visuals.expire(GameState.wound_visual_time)
	if has_meta("arena_finished"):
		if is_dead or has_meta("arena_down"):
			_death_timer = 5.0
			_process_dead_wildlife(delta)
		return
	if is_dead:
		_process_dead_wildlife(delta)
		return
	if rider_unit_id > 0:
		if Flight.is_airborne(self):
			Husbandry._find_home(self, delta)
		return

	var focus_d2 := HumanRagdoll.focus_distance_squared(self, GameState.nearest_player(global_position))
	if _contact != null and (focus_d2 > ContactPilot.RANGE_SQ or is_rare_alpha or regional_apex or is_arena_opponent):
		_contact.reset()
	if not regional_species.is_empty():
		if _visual_root == null and focus_d2 <= REGIONAL_VISUAL_LOAD_DIST_SQ:
			_mount_visual()
		elif _visual_root != null and focus_d2 >= REGIONAL_VISUAL_UNLOAD_DIST_SQ:
			_unmount_visual()
	var overhaul_nav := GameState.get_overhaul_navigation()
	var on_hazard_cell: bool = overhaul_nav != null and (overhaul_nav.terrain_flags(overhaul_nav.world_to_cell(global_position)) & OverhaulMotion.TERRAIN_HAZARDS) != 0
	var distant_idle: bool = (owner_faction < 0 and not is_raiding and not is_arena_opponent and _target_unit == null
		and _flee_timer <= 0.0 and _bite_remaining <= 0.0 and _knockback_vel == Vector3.ZERO
		and not on_hazard_cell and focus_d2 > 45.0 * 45.0)
	if distant_idle:
		if (Engine.get_physics_frames() + get_instance_id()) % 6 != 0:
			_distant_step_dt += delta
			return
		delta += _distant_step_dt
		_distant_step_dt = 0.0
	elif _distant_step_dt > 0.0:
		delta += _distant_step_dt
		_distant_step_dt = 0.0

	if _overhaul_route != null:
		_overhaul_route.advance(delta)
	Husbandry.advance_maturity(self, delta)
	if owner_faction >= 0 and mount_stamina < 1.0:
		MountedCombat.rest(self, delta)
	if owner_faction >= 0 and hp < max_hp:
		Husbandry.heal_at_home(self, delta)
	if flight != null and owner_faction >= 0:
		flight.riderless_tick(self, delta)
		if flight.airborne():
			Husbandry._find_home(self, delta)
			_update_wildlife_animation(delta)
			return
		if not is_dead:
			Flight.rest(self, null, delta)
	if is_dead:
		return
	if focus_d2 <= 60.0 * 60.0:
		_refresh_interaction_label()
		_update_wildlife_animation(delta)
	elif _hit_flash_timer > 0.0:
		_hit_flash_timer -= delta
		if _hit_flash_timer <= 0.0 and _visual_root != null:
			CombatVFX.apply_overlay_recursive(_visual_root, null)
	if glassfin_strike != &"":
		Glassfin.tick(self, delta)
	if _bite_remaining > 0.0:
		_bite_remaining = maxf(0.0, _bite_remaining - delta)
		if _bite_remaining <= 0.0:
			_land_bite()

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_prey_scan_cd -= delta

	var desired_vel := Vector3.ZERO

	if is_arena_opponent:
		is_aggro = true
		flees_when_hit = false

	if owner_faction >= 0:
		desired_vel = _livestock_velocity(delta)
	elif is_raiding:
		desired_vel = _animal_raid_velocity()
	elif _nests_in_wild or _bite_remaining > 0.0:
		desired_vel = Vector3.ZERO
	elif _flee_timer > 0.0:
		_flee_timer -= delta
		desired_vel = _flee_dir * move_speed * 1.25
	else:
		if typeof(_target_unit) != TYPE_NIL and (not is_instance_valid(_target_unit) or not ArenaRules.allows_attack(self, _target_unit) \
				or _target_unit.is_dead or _target_unit.is_wounded or Flight.out_of_reach(_target_unit) \
				or not _in_home_range(_target_unit.global_position) \
				or global_position.distance_to(_target_unit.global_position) > 28.0):
			_set_aggro_target(null)

		if _target_unit == null and is_aggro and _prey_scan_cd <= 0.0:
			_prey_scan_cd = randf_range(0.18, 0.28)
			var scan_r := 18.0 if is_arena_opponent else (16.0 if is_boss else 14.0)
			_set_aggro_target(_scan_for_prey(scan_r))

		if (regional_apex or is_rare_alpha or is_arena_opponent and is_boss) \
				and BossMechanics.tick(self, _target_unit as Node3D, delta, _attack_cd <= 0.0):
			_knockback_vel = Vector3.ZERO
			GameState.spatial_index.update_wildlife(self)
			return
		if _target_unit != null:
			var diff: Vector3 = _target_unit.global_position - global_position
			diff.y = 0.0
			var dist := diff.length()
			var reach := Glassfin.reach_for(self, _target_unit) if animal_type == Glassfin.TYPE else _attack_reach
			if dist > reach:
				desired_vel = diff.normalized() * move_speed
			elif _attack_cd <= 0.0:
				_perform_attack(_target_unit)
				_attack_cd = _attack_cooldown
		elif has_meta("shrine_opponent"):
			var leader: Node3D = GameState.nearest_player(global_position)
			if is_instance_valid(leader):
				var to_leader := leader.global_position - global_position
				to_leader.y = 0.0
				desired_vel = to_leader.normalized() * (move_speed * 0.72)
		elif is_arena_opponent:
			var to_center := home_pos - global_position
			to_center.y = 0.0
			if to_center.length() > 1.5:
				desired_vel = to_center.normalized() * (move_speed * 0.65)
		else:
			# O16: Skittish flight prey monitors approaching humans (crouch/cover reduces detection!)
			if owner_faction < 0 and WildlifeEcology.is_skittish_prey(animal_type):
				_spook_scan_cd -= delta
				if _spook_scan_cd <= 0.0:
					_spook_scan_cd = 0.18
					var spook_dir: Vector3 = WildlifeEcology.evaluate_skittish_spook(GameState, self, 0.18)
					if spook_dir != Vector3.ZERO:
						_flee_timer = 5.5
						_flee_dir = spook_dir
						desired_vel = _flee_dir * move_speed * 1.25
			if _flee_timer <= 0.0:
				# Roam gently around seasonally shifted home pasture
				var to_roam := _roam_target - global_position
				to_roam.y = 0.0
				if to_roam.length() > 1.2:
					ecology_state = "ROAM"
					desired_vel = to_roam.normalized() * (move_speed * 0.42)
					solid_goal_distance = to_roam.length()
				else:
					if ecology_state == "ROAM" or ecology_state == "FLEE":
						ecology_state = WildlifeEcology.choose_idle_behavior(self, GameState.day_count)
					_roam_wait -= delta
					if _roam_wait <= 0.0:
						_roam_wait = randf_range(2.5, 6.0)
						var mig_offset: Vector3 = WildlifeEcology.seasonal_migration_offset(animal_type, home_pos, GameState.day_count)
						var pasture_center := home_pos + mig_offset
						_roam_target = pasture_center + Vector3(randf_range(-_home_range, _home_range), 0.0, randf_range(-_home_range, _home_range))
						var nav := GameState.get_overhaul_navigation()
						if not _in_home_range(_roam_target) or (regional_apex and nav != null and not nav.can_traverse(global_position, _roam_target)):
							_roam_target = home_pos
						_roam_target.x = clampf(_roam_target.x, -GameState.valley_layout.wildlife_roam_half_extent, GameState.valley_layout.wildlife_roam_half_extent)
						_roam_target.z = clampf(_roam_target.z, -GameState.valley_layout.wildlife_roam_half_extent, GameState.valley_layout.wildlife_roam_half_extent)
						_roam_target = SolidProps.clearance(_roam_target, OverhaulMotion.solid_radius(self))

	velocity.x = desired_vel.x
	velocity.z = desired_vel.z
	if distant_idle:
		var overhaul := GameState.get_overhaul_navigation()
		if overhaul != null:
			if desired_vel.x != 0.0 or desired_vel.z != 0.0:
				var solid_r := OverhaulMotion.solid_radius(self)
				desired_vel = SolidProps.steer(global_position, desired_vel, solid_r, solid_goal_distance)
				solid_goal_distance = INF
				velocity.x = desired_vel.x
				velocity.z = desired_vel.z
				var next_pos := SolidProps.clearance(global_position + Vector3(desired_vel.x, 0.0, desired_vel.z) * delta, solid_r)
				if (overhaul.contact_flags(next_pos) & OverhaulMotion.TERRAIN_HAZARDS) == 0 and overhaul.has_pen_clearance(global_position,next_pos):
					global_position = overhaul.ground(next_pos)
					_clamp_to_world_bounds()
				else:
					_roam_target = global_position
			if _overhaul_motion == null:
				_overhaul_motion = OverhaulMotion.new()
			_overhaul_motion.tick_static_lava(self, overhaul, delta)
		if Vector2(velocity.x, velocity.z).length() > 0.25:
			look_at(global_position + Vector3(velocity.x, 0.0, velocity.z), Vector3.UP)
		if global_position != _last_indexed_pos:
			_last_indexed_pos = global_position
			GameState.spatial_index.update_wildlife(self)
		return

	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = 0.0

	var idle_now: bool = velocity.x == 0.0 and velocity.z == 0.0 and is_on_floor()
	var overhaul := GameState.get_overhaul_navigation()
	if overhaul != null:
		if _overhaul_motion == null:
			_overhaul_motion = OverhaulMotion.new()
			floor_max_angle = deg_to_rad(40.0)
			floor_snap_length = 0.48
		_overhaul_motion.move(self, overhaul, delta, true)
		_clamp_to_world_bounds()
	elif not (idle_now and _last_move_idle and _knockback_vel == Vector3.ZERO):
		move_and_slide()
		_clamp_to_world_bounds()
	_last_move_idle = idle_now
	if global_position != _last_indexed_pos:
		_last_indexed_pos = global_position
		GameState.spatial_index.update_wildlife(self)
	if Vector2(velocity.x, velocity.z).length() > 0.25:
		var look_t := global_position + Vector3(velocity.x, 0.0, velocity.z)
		look_at(look_t, Vector3.UP)
	if _contact != null and focus_d2 <= ContactPilot.RANGE_SQ:
		_contact.update(self, overhaul, delta)


func _clamp_to_world_bounds() -> void:
	global_position.x = clampf(global_position.x, -GameState.valley_layout.unit_half_extent, GameState.valley_layout.unit_half_extent)
	global_position.z = clampf(global_position.z, -GameState.valley_layout.unit_half_extent, GameState.valley_layout.unit_half_extent)


func _livestock_velocity(delta: float) -> Vector3:
	return Husbandry._livestock_velocity(self, delta)


func begin_animal_raid(target: Vector3) -> void:
	is_raiding = true
	is_aggro = true
	flees_when_hit = false
	_flee_timer = 0.0
	raid_target_pos = target


func _raid_target_valid(target: Node3D) -> bool:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		return false
	if target is StaticBody3D:
		return target.faction_id == 0 and not target.is_destroyed and not target.is_persistent_ruin
	if target.has_method("get_mount_shape"):
		return target.owner_faction == 0 and not target.is_dead and not Flight.is_airborne(target)
	return target.faction_id == 0 and not target.is_dead and not target.is_wounded \
		and not Flight.out_of_reach(target) and ArenaRules.allows_attack(self, target)


func _scan_raid_target() -> Node3D:
	var nearest: Node3D
	var best := 18.0 * 18.0
	for target: Node3D in GameState.spatial_index.query_units_in_radius(global_position, 18.0) \
			+ GameState.spatial_index.query_wildlife_in_radius(global_position, 18.0):
		var distance := global_position.distance_squared_to(target.global_position)
		if distance < best and _raid_target_valid(target):
			best = distance
			nearest = target
	if nearest != null:
		return nearest
	best = 32.0 * 32.0
	for building: Node3D in GameState.spatial_index.query_buildings_in_radius(global_position, 32.0):
		var distance := global_position.distance_squared_to(building.global_position)
		if distance < best and _raid_target_valid(building):
			best = distance
			nearest = building
	return nearest


func _animal_raid_velocity() -> Vector3:
	if _bite_remaining > 0.0:
		return Vector3.ZERO
	if _prey_scan_cd <= 0.0:
		_prey_scan_cd = 0.24
		_raid_target = _scan_raid_target()
	var destination := raid_target_pos
	if _raid_target_valid(_raid_target):
		var offset := _raid_target.global_position - global_position
		offset.y = 0.0
		var reach := _attack_reach
		if _raid_target is StaticBody3D:
			reach += float(_raid_target.physics_reach)
		if offset.length() <= reach:
			if _attack_cd <= 0.0:
				_raid_bite_reach = reach
				_perform_attack(_raid_target)
				_attack_cd = _attack_cooldown
			return Vector3.ZERO
		destination = global_position + offset.normalized() * maxf(0.0, offset.length() - reach + 0.3)
	var nav := GameState.get_overhaul_navigation()
	if nav != null:
		if _overhaul_route == null:
			_overhaul_route = OverhaulRoute.new()
		destination = _overhaul_route.waypoint(nav, global_position, destination)
	var direction := destination - global_position
	direction.y = 0.0
	return direction.normalized() * move_speed if direction.length_squared() > 0.12 else Vector3.ZERO


func _deal_raid_bite(target: Node3D) -> void:
	if not _raid_target_valid(target):
		return
	if target is StaticBody3D:
		target.take_damage(damage, -1)
		GameState.notify_combat_audio(8.0)
	elif target.has_method("get_mount_shape"):
		target.take_damage(damage, self, -1)
	else:
		MountedCombat.struck(self, target).take_damage(damage, self, -1)


func _scan_for_prey(radius: float) -> Node:
	var best: Node = null
	var best_d := radius
	var candidates: Array = []
	if GameState.spatial_index.is_populated():
		candidates = GameState.spatial_index.query_units_in_radius(global_position, radius)
	elif GameState.units_container != null:
		candidates = GameState.units_container.get_children()
	for u in candidates:
		if not is_instance_valid(u) or u.get("is_dead") or u.get("is_wounded") or not ArenaRules.allows_attack(self, u) \
				or Flight.out_of_reach(u):
			continue
		if not is_arena_opponent:
			var u_fid: int = int(u.get("faction_id"))
			if u_fid == -3:
				continue
			if GameState.has_tenet(u_fid, "WILD_HARMONY") and u.get("role") != GameData.Role.WARRIOR and not u.get("is_leader"):
				continue
		if not _in_home_range(u.global_position):
			continue
		var d := global_position.distance_to(u.global_position)
		var eff_radius := radius if is_arena_opponent else WildlifeEcology.detection_radius_for(GameState, self, u as Node3D, radius)
		if d <= eff_radius and d < best_d:
			best_d = d
			best = u
	return best


func _perform_attack(target: Node) -> void:
	if not ArenaRules.allows_attack(self, target):
		return
	if animal_type == Glassfin.TYPE and not is_raiding:
		Glassfin.begin(self, target as Node3D)
		return
	if _contact != null:
		_contact.reset()
	var has_attack_clip := _bite_player != null and _bite_player.has_animation(_attack_clip)
	if has_attack_clip or _attack_facing_dot > -1.0:
		var aim: Vector3 = target.global_position
		aim.y = global_position.y
		if global_position.distance_squared_to(aim) > 0.001:
			look_at(aim, Vector3.UP)
	if has_attack_clip:
		_animal_pivot.position = Vector3.ZERO
		_animal_pivot.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		_bite_player.speed_scale = 1.0
		_bite_player.play(_attack_clip)
		_bite_player.advance(0.0)
	else:
		_attack_anim_timer = 0.36
	if _attack_windup > 0.0:
		_bite_target = target as Node3D
		_bite_remaining = _attack_windup
		return
	if is_raiding:
		_deal_raid_bite(target)
		return
	if is_boss and BossMechanics.profile(self).is_empty():
		_play_roar_sfx()
		# Megafauna AoE stomp/swipe
		var stomp_targets: Array = []
		if GameState.spatial_index.is_populated():
			stomp_targets = GameState.spatial_index.query_units_in_radius(global_position, 4.0)
		elif GameState.units_container != null:
			stomp_targets = GameState.units_container.get_children()
		if true:
			for u in stomp_targets:
				if is_instance_valid(u) and not u.get("is_dead") and not u.get("is_wounded") and ArenaRules.allows_attack(self, u):
					if global_position.distance_to(u.global_position) <= 4.0 and not Flight.out_of_reach(u):
						MountedCombat.struck(self, u).take_damage(damage, self, -1)
	else:
		MountedCombat.struck(self, target).take_damage(damage, self, -1)


func play_horn_charge() -> void:
	if _bite_player != null and _bite_player.has_animation(&"HeadCharge"):
		_bite_player.speed_scale = 1.0
		_bite_player.play(&"HeadCharge")
	else:
		_attack_anim_timer = 0.36
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_sfx_3d("animal_roar", global_position, 0.08, 0.0)


func _land_bite() -> void:
	var target := _bite_target
	_bite_target = null
	if is_raiding:
		if _raid_target_valid(target):
			var offset := target.global_position - global_position
			offset.y = 0.0
			if offset.length() <= _raid_bite_reach + 0.2:
				_deal_raid_bite(target)
		return
	if not is_instance_valid(target) or target.get("is_dead") == true or target.get("is_wounded") == true or not ArenaRules.allows_attack(self, target):
		return
	var delta := target.global_position - global_position
	delta.y = 0.0
	if delta.length_squared() > _attack_reach * _attack_reach:
		return
	if _attack_facing_dot > -1.0 and (-global_basis.z).dot(delta.normalized()) < _attack_facing_dot:
		return
	MountedCombat.struck(self, target).take_damage(damage, self, -1)


func _play_roar_sfx() -> void:
	if not regional_apex and animal_type not in ROARING_SPECIES:
		return
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_sfx_3d("animal_roar", global_position, 0.08, 0.0)


func _set_aggro_target(new_target: Node) -> void:
	if new_target == null:
		_target_unit = null
		_has_roared_aggro = false
		return
	var was_null := (_target_unit == null)
	_target_unit = new_target
	if was_null and not _has_roared_aggro:
		_has_roared_aggro = true
		_play_roar_sfx()
	if _target_unit.get("faction_id") == 0:
		GameState.notify_combat_audio(14.0)
