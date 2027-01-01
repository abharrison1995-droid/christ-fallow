extends RefCounted
## Rig, gear, wound, indicator, and corpse presentation for HumanUnit.

const Generations = preload("res://scripts/core/generations_system.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const TribesmanAnimator = preload("res://scripts/entities/tribesman_animator.gd")
const SkinnedTribesmanTrial = preload("res://scripts/entities/skinned_tribesman_trial.gd")
const CombatMarks = preload("res://scripts/ui/combat_marks.gd")
const WoundVisuals = preload("res://scripts/entities/wound_visuals.gd")
const ProjectileImpact = preload("res://scripts/entities/projectile_impact.gd")
const HumanRagdoll = preload("res://scripts/entities/human_ragdoll.gd")
const CragBornTrial = preload("res://scripts/entities/crag_born_trial.gd")
const ChieftainCombat = preload("res://scripts/entities/chieftain_combat.gd")
const HumanMeshBuilder = preload("res://scripts/core/human_mesh_builder.gd")
const TacticalCombat = preload("res://scripts/entities/tactical_combat.gd")
const UnitAIRoutines = preload("res://scripts/entities/unit_ai_routines.gd")
const CarryLoad = preload("res://scripts/entities/carry_load.gd")
const NpcDuelAI = preload("res://scripts/entities/npc_duel_ai.gd")


## The tribal attire a unit wears (C0, Job 10). GameState owns the rule.
static func tribal_attire_for(unit: CharacterBody3D) -> String:
	return GameState.tribal_attire_for(unit)


static func _request_adult_rig(unit: CharacterBody3D) -> void:
	var eff_lin := GameData.resolve_effective_lineage(unit.lineage, unit.is_caveman)
	var class_key: String = unit._get_class_key()
	if not CragBornTrial.supports_lineage(eff_lin) or not CragBornTrial.supports_kit(class_key, false):
		return
	var variant := CragBornTrial.select_body_variant(unit.gender, false, unit.unit_id, unit.body_variant)
	var attire := tribal_attire_for(unit)
	var paths := CragBornTrial.rig_scene_paths(eff_lin, variant, class_key,
		unit.get_equipped_weapon_id(), unit.get_equipped_armor_id(), attire)
	var curated := CragBornTrial.curated_body_path(unit.curated_outfit_id, unit.gender, false)
	if not curated.is_empty() and attire.is_empty():
		paths.append(curated)
	CragBornTrial.request_scenes(paths)


static func _rebuild_visual(unit: CharacterBody3D) -> void:
	if GameState != null and GameState.physical_tiers != null:
		GameState.physical_tiers.demote_unit(unit)
	unit.release_family_carry()
	_clear_embedded_projectiles(unit)
	unit._cached_fp_meshes.clear()
	unit._cached_fp_shadow_modes.clear()
	unit._cached_fp_small_meshes.clear()
	unit._cached_fp_small_layers.clear()
	unit._fp_anim_idle_time = 0.0
	if unit._skinned_trial != null:
		unit.remove_child(unit._skinned_trial)
		unit._skinned_trial.queue_free()
		unit._skinned_trial = null
	if unit._visual_root != null:
		unit._rigid_wound_visuals = null
		unit.remove_child(unit._visual_root)
		unit._visual_root.queue_free()
		unit._visual_root = null
	unit._body_pivot = null
	var col := GameData.NEUTRAL_UNIT_COLOR
	if unit.is_revolting or unit.faction_id == -2:
		col = Color(0.95, 0.25, 0.14)
	elif unit.is_wounded or unit.faction_id == -3:
		col = Color(0.65, 0.45, 0.28)
	else:
		col = GameState.faction_color(unit.faction_id)

	if unit.named_companion_key == "kou_ugh":
		col = Color("66784a")

	# The authored rigs put Hand.R on -X while the chieftain faces -Z.
	# Reflect the visual and its poses together, leaving movement and collision in world axes.
	var hand_axis := Vector3(-1.0, 1.0, 1.0) if unit.is_leader and unit.faction_id == 0 else Vector3.ONE
	var eff_role: int = unit.role
	var eff_class: int = unit.warrior_class
	unit._active_class_key = unit._get_class_key()
	var eff_lin := GameData.resolve_effective_lineage(unit.lineage, unit.is_caveman)
	var hunch := float(GameData.LINEAGE_DATA.get(eff_lin, GameData.LINEAGE_DATA[GameData.Lineage.CRAG_BORN]).get("spine_hunch", 0.0))

	if unit.is_player_controlled and unit.is_leader and unit.faction_id == 0 and not unit.is_dead \
			and SkinnedTribesmanTrial.LAUNCH_FLAG in OS.get_cmdline_user_args():
		var trial := SkinnedTribesmanTrial.new()
		var proc := MeshFactory.build_human_mesh(unit.lineage, unit.gender, col, unit.is_leader, unit.is_caveman, eff_role, eff_class, unit.is_child)
		var spear_src := proc.find_child("GREAT_SPEAR", true, false) as Node3D
		var spear: Node3D = spear_src.duplicate() as Node3D if spear_src != null else null
		proc.free()
		var lineage_height := float(GameData.LINEAGE_DATA[eff_lin]["height_scale"])
		if spear != null and trial.setup(MeshFactory, col, spear):
			trial.name = "SkinnedTribesmanTrial"
			trial.set_rig_scale(hand_axis * lineage_height)
			unit.add_child(trial)
			unit._skinned_trial = trial
			unit._skinned_trial.update_action("WOUNDED" if unit.is_wounded else "IDLE", 0.0, 0.0, unit._is_psx_jitter_enabled(), unit._hit_flash_ratio())
			_set_trial_visible(unit, true)
		else:
			trial.free()
		if spear != null:
			spear.free()
	elif not unit.is_dead and CragBornTrial.supports_lineage(eff_lin):
		var trial_kit: String = "FORAGER" if unit.is_child and not unit.cave_kin_id.is_empty() else unit._active_class_key
		if CragBornTrial.supports_kit(trial_kit, unit.is_child):
			var pilot := CragBornTrial.new()
			var variant := CragBornTrial.select_body_variant(unit.gender, unit.is_child, unit.unit_id, unit.body_variant)
			var attire := tribal_attire_for(unit)
			# Members wear the tribal uniform over their lineage body, so a curated whole-body outfit gives way.
			var regional_override := "" if not attire.is_empty() else CragBornTrial.curated_body_path(unit.curated_outfit_id, unit.gender, unit.is_child)
			var wants_regional: bool = (not unit.is_leader and not unit.is_caveman and (unit.faction_id in [GameData.NOMADIC_FACTION_ID, -1, 1, 2, 3, 4] or unit.faction_id >= 7 or unit.get_meta("use_regional_outfit", false) == true))
			if wants_regional and regional_override.is_empty():
				var chosen_kit: String = str(unit.outfit_kit)
				if unit.faction_id > 0 and unit.get_meta("use_regional_outfit", false) != true:
					var f_kits: Array = load("res://scripts/core/generations_system.gd").LINEAGE_KITS.get(eff_lin, [])
					if not f_kits.is_empty():
						chosen_kit = str(f_kits[posmod(unit.faction_id, f_kits.size())])
				if not chosen_kit.is_empty():
					regional_override = CragBornTrial.regional_body_path(chosen_kit, unit.gender, unit.is_child)
			if pilot.setup_kit(MeshFactory, col, variant, trial_kit, eff_lin, regional_override, unit.is_shaman, attire,
					unit.skin_tone, unit.face_preset,
					CragBornTrial.pilot_body(eff_lin, variant, unit.is_leader, unit.unit_id) if unit.faction_id == 0 and unit.named_companion_key != "kou_ugh" else ""):
				pilot.name = "SkinnedLineageLeader" if unit.is_leader else ("CragBornTrial" if eff_lin == GameData.Lineage.CRAG_BORN else "SkinnedLineageRig")
				pilot.set_rig_scale(pilot._base_scale * hand_axis)
				unit.add_child(pilot)
				unit._skinned_trial = pilot
				var kit_weapon: String = unit.get_equipped_weapon_id()
				if kit_weapon.is_empty() or unit._is_warhorn_militia() or unit.is_shaman:
					kit_weapon = "__KEEP__"
				pilot.equip_gear(MeshFactory, kit_weapon, unit.get_equipped_armor_id(), unit.weapon_tier, unit.extra_equipment())
				_sync_village_adornments(unit, pilot)
				_sync_profession_gear(unit, pilot, kit_weapon)
				pilot.update_action("WOUNDED" if unit.is_wounded else "IDLE", 0.0, 0.0, unit._is_psx_jitter_enabled(), unit._hit_flash_ratio())
				_set_trial_visible(unit, true)
			else:
				pilot.free()

	if unit._skinned_trial == null:
		unit._visual_root = MeshFactory.build_human_mesh(unit.lineage, unit.gender, col, unit.is_leader, unit.is_caveman, eff_role, eff_class, unit.is_child)
		unit._visual_root.scale = hand_axis
		unit.add_child(unit._visual_root)
		unit._body_pivot = unit._visual_root.get_node_or_null("BodyPivot")
		unit._animator.bind(unit._visual_root, hunch)
		if unit.is_wounded:
			unit._animator.update(0.5, {"is_wounded": true})
		else:
			var cdef: Dictionary = unit._get_class_def()
			unit._animator.update(0.5, {"idle_stance": str(cdef.get("idle_stance", "RELAXED"))})
		_refresh_gear_visual(unit)
	else:
		unit._animator.bind(null, hunch)
	_restore_wound_marks(unit)
	_sync_rider_visual(unit)
	if unit.airborne or unit._unarmed_punch_vis_timer > 0.0:
		_set_hand_mounts_visible(unit, false)
	if unit._first_person_hidden:
		_rebuild_fp_mesh_cache(unit)
		_apply_first_person_shadow_mode(unit)
	unit._refresh_combat_caches()


static func get_voice_position(unit: CharacterBody3D) -> Vector3:
	if unit._skinned_trial != null:
		var skeleton: Skeleton3D = unit._skinned_trial._skeleton
		var head := skeleton.find_bone("Head")
		if head >= 0:
			return skeleton.to_global(skeleton.get_bone_global_pose(head) * Vector3(0.0, 0.12, 0.04))
	if is_instance_valid(unit._animator._head):
		return unit._animator._head.to_global(Vector3(0.0, 0.13, 0.12))
	return unit.global_position + Vector3.UP * unit.get_eye_height()


static func set_first_person_view(unit: CharacterBody3D, active: bool) -> void:
	if unit._first_person_hidden == active:
		return
	unit._first_person_hidden = active
	unit._fp_anim_idle_time = 0.0
	if active:
		_rebuild_fp_mesh_cache(unit)
	_apply_first_person_shadow_mode(unit)
	_sync_leader_nameplate(unit)
	_update_hp_bar(unit)


static func _rebuild_fp_mesh_cache(unit: CharacterBody3D) -> void:
	# Restore any surviving meshes to their true 3rd-person state before re-scanning.
	for i in range(unit._cached_fp_meshes.size()):
		var prev_mi: Variant = unit._cached_fp_meshes[i]
		if is_instance_valid(prev_mi) and i < unit._cached_fp_shadow_modes.size():
			prev_mi.cast_shadow = unit._cached_fp_shadow_modes[i]
	for i in range(unit._cached_fp_small_meshes.size()):
		var prev_small: Variant = unit._cached_fp_small_meshes[i]
		if is_instance_valid(prev_small) and i < unit._cached_fp_small_layers.size():
			prev_small.layers = unit._cached_fp_small_layers[i]
	unit._cached_fp_meshes.clear()
	unit._cached_fp_shadow_modes.clear()
	unit._cached_fp_small_meshes.clear()
	unit._cached_fp_small_layers.clear()
	for root_node in [unit._visual_root, unit._skinned_trial]:
		if root_node == null or not is_instance_valid(root_node):
			continue
		for node in root_node.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi == null:
				continue
			unit._cached_fp_meshes.append(mi)
			unit._cached_fp_shadow_modes.append(mi.cast_shadow)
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
				unit._cached_fp_small_meshes.append(mi)
				unit._cached_fp_small_layers.append(mi.layers)


static func _apply_first_person_shadow_mode(unit: CharacterBody3D) -> void:
	for i in range(unit._cached_fp_meshes.size()):
		var mi: Variant = unit._cached_fp_meshes[i]
		if is_instance_valid(mi):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if unit._first_person_hidden else unit._cached_fp_shadow_modes[i]
	for i in range(unit._cached_fp_small_meshes.size()):
		var mi: Variant = unit._cached_fp_small_meshes[i]
		if is_instance_valid(mi):
			# Shadow casting OFF still draws the mesh. Clear its render layers as well.
			mi.layers = 0 if unit._first_person_hidden else unit._cached_fp_small_layers[i]
			if unit._first_person_hidden:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _sync_rider_visual(unit: CharacterBody3D) -> void:
	unit._rider_hip_height = 0.0
	if unit._mounted and unit._body_pivot != null:
		var hips := unit._body_pivot.get_node_or_null("HipsPivot") as Node3D
		if hips != null:
			unit._rider_hip_height = hips.position.y * unit._body_pivot.scale.y
	if unit._mounted and unit._skinned_trial != null:
		unit._rider_hip_height = unit._skinned_trial.riding_hip_height()
	update_rider_seat(unit, unit._rider_seat)
	_sync_leader_nameplate(unit)


static func update_rider_seat(unit: CharacterBody3D, seat: Vector3) -> void:
	unit._rider_seat = seat
	var lift: float = seat.y - unit._rider_hip_height
	var lift_change: float = lift - unit._rider_lift
	unit._rider_lift = lift
	var rider_position := Vector3(seat.x, lift, seat.z)
	if unit._visual_root != null:
		unit._visual_root.position = rider_position
	if unit._skinned_trial != null:
		unit._skinned_trial.position = rider_position
	if unit._leader_nameplate != null:
		unit._leader_nameplate.position.y += lift_change
	if unit._hp_bg != null and unit._hp_fill != null:
		unit._hp_bg.position.y += lift_change
		unit._hp_fill.position.y += lift_change


static func _sync_leader_nameplate(unit: CharacterBody3D) -> void:
	var identity: Array = GameData.LEADER_IDENTITIES.get(unit.faction_id, [])
	if identity.is_empty() and GameState.factions.has(unit.faction_id) and unit.faction_id >= 7:
		var fdata: Dictionary = GameState.factions[unit.faction_id]
		identity = [str(fdata.get("leader_title", "Founder")), str(fdata.get("name", "Emergent Tribe"))]
	if unit._first_person_hidden or not unit.is_leader or unit.is_dead or unit.is_wounded or identity.is_empty():
		if unit._leader_nameplate != null:
			unit._leader_nameplate.hide()
		return
	if unit._leader_nameplate == null:
		unit._leader_nameplate = Label3D.new()
		unit._leader_nameplate.name = "LeaderNameplate"
		unit._leader_nameplate.font = Look.body_font()
		unit._leader_nameplate.font_size = 24
		unit._leader_nameplate.pixel_size = 0.014
		unit._leader_nameplate.outline_size = 6
		unit._leader_nameplate.outline_modulate = Look.INK
		unit._leader_nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		unit._leader_nameplate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		unit._leader_nameplate.visibility_range_end = 44.0
		unit._leader_nameplate.layers = 0
		unit.add_child(unit._leader_nameplate)
	var lin: int = GameData.resolve_effective_lineage(unit.lineage, unit.is_caveman)
	var height := float(GameData.LINEAGE_DATA[lin]["height_scale"])
	# The player's own Chieftain is always on screen: a small plate of fixed screen size keeps the view ahead
	# clear, even with the camera close behind in a cave.
	unit._leader_nameplate.fixed_size = unit.faction_id == 0
	unit._leader_nameplate.pixel_size = 0.0016 if unit.faction_id == 0 else 0.014
	unit._leader_nameplate.position.y = 2.35 * height + (0.45 if unit.faction_id == 0 else 0.6) + unit._rider_lift
	var tint: Color = GameState.faction_color(unit.faction_id)
	unit._leader_nameplate.modulate = tint.lightened(0.5)
	unit._leader_nameplate.text = "%s %s\n%s" % [identity[0], unit.unit_name, identity[1]]
	unit._leader_nameplate.show()


static func _refresh_negotiation_prompt(unit: CharacterBody3D) -> void:
	if not unit.is_leader or unit._leader_nameplate == null or unit.faction_id == 0:
		return
	var player: Node = GameState.get_faction_leader(0)
	var facing_player := false
	if player != null and unit.global_position.distance_to((player as Node3D).global_position) < Layout.SCAN_RANGE_NEGOTIATE:
		facing_player = GameState.nearby_rival_leader((player as Node3D).global_position) == unit
	var identity: Array = GameData.LEADER_IDENTITIES.get(unit.faction_id, [])
	if identity.is_empty() and GameState.factions.has(unit.faction_id):
		var fdata: Dictionary = GameState.factions[unit.faction_id]
		identity = [str(fdata.get("leader_title", "Founder")), str(fdata.get("name", "Emergent Tribe"))]
	if identity.is_empty():
		return
	var suffix: String = "[%s] Negotiate" % Preferences.keybind_text("interact") if facing_player else identity[1]
	var caption := "%s %s\n%s" % [identity[0], unit.unit_name, suffix]
	if unit._leader_nameplate.text != caption:
		unit._leader_nameplate.text = caption


static func _set_trial_visible(unit: CharacterBody3D, use_trial: bool) -> void:
	if unit._skinned_trial != null:
		unit._skinned_trial.visible = use_trial
		if unit._visual_root != null:
			unit._visual_root.visible = not use_trial


static func _refresh_gear_visual(unit: CharacterBody3D) -> void:
	if unit._visual_root == null and unit._skinned_trial == null:
		return
	var desired_key: String = unit._get_class_key()
	if desired_key != unit._active_class_key:
		_rebuild_visual(unit)
		return
	var w_str := "SPEAR"
	var use_tool := false
	if not unit.is_child and not unit._is_warhorn_militia() and (unit.role == GameData.Role.WARRIOR or unit.is_leader or unit.is_caveman or unit.equipped_weapon_id != ""):
		match unit._get_effective_warrior_class():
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

	var eff_weapon_id: String = "" if use_tool or unit.is_shaman else unit.get_equipped_weapon_id()
	var eff_armor_id: String = unit.get_equipped_armor_id()
	if unit._visual_root != null:
		HumanMeshBuilder.update_human_gear(MeshFactory, unit._visual_root, w_str, unit.weapon_tier, unit.has_armor, use_tool, desired_key, eff_weapon_id, eff_armor_id, unit.extra_equipment())
	if unit._skinned_trial is CragBornTrial:
		var kit_weapon := "__KEEP__" if use_tool or unit.is_shaman or eff_weapon_id.is_empty() else eff_weapon_id
		unit._skinned_trial.equip_gear(MeshFactory, kit_weapon, eff_armor_id, unit.weapon_tier, unit.extra_equipment())
		_sync_village_adornments(unit, unit._skinned_trial)
		_sync_profession_gear(unit, unit._skinned_trial, kit_weapon)
	if unit.airborne or unit._unarmed_punch_vis_timer > 0.0:
		_set_hand_mounts_visible(unit, false)
	if unit._first_person_hidden:
		_rebuild_fp_mesh_cache(unit)
		_apply_first_person_shadow_mode(unit)
	unit._refresh_combat_caches()


static func play_attack_animation(unit: CharacterBody3D, anim_name: String = "", duration: float = 0.40) -> void:
	var eff_anim := anim_name
	if eff_anim.is_empty() and unit._is_warhorn_militia():
		eff_anim = "TOOL_SWING"
	if eff_anim == "":
		var eff_wid: String = unit.get_equipped_weapon_id()
		if not unit._is_working_this_frame and eff_wid != "" and GameData.WEAPON_DEFS.has(eff_wid):
			eff_anim = str(GameData.WEAPON_DEFS[eff_wid].get("attack_anim", unit._get_class_def().get("attack_anim", "TOOL_SWING")))
		else:
			eff_anim = str(unit._get_class_def().get("attack_anim", "TOOL_SWING"))
	unit._active_attack_anim = eff_anim
	unit._skinned_hit_priority = false
	unit._swing_duration = duration
	unit._swing_timer = duration
	unit._animator.trigger_attack(eff_anim, duration)
	if unit._skinned_trial != null:
		_set_trial_visible(unit, true)
		if eff_anim in ["WORK_CHOP", "WORK_MINE", "WORK_FORAGE", "PICK_UP_BUNDLE", ChieftainCombat.JAVELIN_CAST, "AIR_ATTACK", "HEAVY_CLEAVE_1H", "HEAVY_CLEAVE_2H"]:
			unit._skinned_trial.restart_clip(unit._skinned_trial._resolve_clip(eff_anim))
		elif eff_anim == "TOOL_SWING" or eff_anim.begins_with("WORK_"):
			unit._skinned_trial.restart_clip(&"Work")
		else:
			unit._skinned_trial.restart_clip(&"Attack")


static func _ensure_selection_ring(unit: CharacterBody3D) -> void:
	var fc: Color = GameState.faction_color(unit.faction_id)
	if unit._selection_ring == null or not is_instance_valid(unit._selection_ring):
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
		unit.add_child(ring)
		unit._selection_ring = ring
	else:
		unit._selection_ring.visible = true
		var rmat := unit._selection_ring.material_override as StandardMaterial3D
		if rmat != null:
			rmat.albedo_color = fc
			rmat.emission = fc


static func _update_hp_bar(unit: CharacterBody3D) -> void:
	if unit._hp_bg == null or unit._hp_fill == null:
		return
	if unit._first_person_hidden or unit.has_meta("arena_finished"):
		unit._hp_bg.visible = false
		unit._hp_fill.visible = false
		if unit._state_label != null:
			unit._state_label.visible = false
		_refresh_wound_indicator(unit)
		return
	var visual_height: float = unit._skinned_trial.scale.y if unit._skinned_trial is CragBornTrial else 1.0
	unit._hp_bg.position.y = 2.35 * visual_height + unit._rider_lift
	unit._hp_fill.position.y = unit._hp_bg.position.y
	_refresh_wound_indicator(unit)
	var ratio := clampf(unit.hp / maxf(unit.max_hp, 1.0), 0.02, 1.0)
	unit._hp_fill.scale.x = ratio
	var show: bool = unit.is_leader or unit.hp < unit.max_hp * 0.99 or unit.faction_id == 5 or unit.is_revolting or unit.is_wounded or unit.arena_recovery_remaining > 0.0 or unit.is_arena_combatant or unit.is_arena_opponent
	unit._hp_bg.visible = show
	unit._hp_fill.visible = show
	var fmat := unit._hp_fill.material_override as StandardMaterial3D
	if fmat != null:
		if unit.is_wounded:
			fmat.albedo_color = Color(0.95, 0.65, 0.18)
		elif unit.is_revolting or unit.faction_id == -2:
			fmat.albedo_color = Color(1.0, 0.30, 0.12)
		elif unit.faction_id == 0:
			fmat.albedo_color = Color(0.25, 0.88, 0.35)
		elif unit.faction_id == -1:
			fmat.albedo_color = Color(0.95, 0.85, 0.25)
		else:
			fmat.albedo_color = Color(0.92, 0.28, 0.25)

	if unit._state_label != null:
		if unit.is_dead:
			unit._state_label.visible = false
		elif unit.is_wounded:
			unit._state_label.visible = true
			unit._state_label.position = Vector3(0.0, 1.35, 0.0)
			unit._state_label.modulate = Color(1.0, 0.72, 0.22)
		elif unit.arena_recovery_remaining > 0.0:
			unit._state_label.visible = true
			unit._state_label.position = Vector3(0.0, 2.55 * visual_height + unit._rider_lift, 0.0)
			unit._state_label.text = "Recovering (%ds)" % ceili(unit.arena_recovery_remaining)
			unit._state_label.modulate = Color(0.95, 0.72, 0.28)
		elif unit.is_revolting or unit.faction_id == -2:
			unit._state_label.visible = true
			unit._state_label.position.y = 2.70 * visual_height
			unit._state_label.text = "Revolting"
			unit._state_label.modulate = Look.DANGER
		elif unit.faction_id == -1:
			unit._state_label.visible = true
			unit._state_label.position.y = 2.45 * visual_height
			unit._state_label.text = "Wanderer  ·  [%s] Offer Food" % Preferences.keybind_text("interact")
			unit._state_label.modulate = Look.GOLD
		else:
			unit._state_label.visible = false


static func wound_marker_texture(unit: CharacterBody3D) -> Texture2D:
	return CombatMarks.wounds(CombatMarks.wound_mask(unit.combat_wounds))


static func _refresh_wound_indicator(unit: CharacterBody3D) -> void:
	if unit._first_person_hidden or unit.is_dead or unit.combat_wounds.is_empty():
		if unit._wound_indicator != null:
			unit._wound_indicator.hide()
		return
	if unit._wound_indicator == null:
		unit._wound_indicator = Sprite3D.new()
		unit._wound_indicator.name = "WoundIndicator"
		unit._wound_indicator.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		unit._wound_indicator.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		unit._wound_indicator.pixel_size = 0.024
		unit._wound_indicator.visibility_range_end = 70.0
		unit._wound_indicator.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		unit.add_child(unit._wound_indicator)
	var mask := CombatMarks.wound_mask(unit.combat_wounds)
	if mask != unit._wound_indicator_mask:
		unit._wound_indicator_mask = mask
		unit._wound_indicator.texture = CombatMarks.wounds(mask)
	unit._wound_indicator.position.y = unit._hp_bg.position.y - 0.27 if unit._hp_bg != null else 2.08
	unit._wound_indicator.show()


static func _restore_wound_marks(unit: CharacterBody3D) -> void:
	# Recreate a mark from saved injury state. The exact hit location is scene-only.
	for key in CombatMarks.WOUND_KEYS:
		if not unit.combat_wounds.has(key):
			continue
		var zone := GameData.HitZone.TORSO
		var damage_type := GameData.DamageType.BLUNT
		match key:
			"bleeding": damage_type = GameData.DamageType.SLASH
			"arm_days": zone = GameData.HitZone.ARMS
			"leg_days": zone = GameData.HitZone.LEGS
			"daze_seconds": zone = GameData.HitZone.HEAD
		_paint_surface_wound(unit, damage_type, zone, {}, unit.global_basis.z.normalized(), 0.15)


static func _paint_surface_wound(unit: CharacterBody3D, damage_type: int, zone: int, hit: Dictionary, direction: Vector3, ratio: float) -> Vector3:
	if unit._skinned_trial != null:
		return unit._skinned_trial.paint_wound(damage_type, zone, hit, direction, ratio, GameState.wound_visual_time)
	var point: Vector3 = unit.global_position + Vector3.UP * unit.get_eye_height() * 0.76
	if unit._visual_root == null:
		return hit.get("point", point)
	var names := ["Head", "Chest", "UpperArmR", "ThighR"]
	var surface := unit._visual_root.find_child(names[zone], true, false) as MeshInstance3D
	if surface != null:
		var bounds := surface.get_aabb()
		var approach := surface.global_basis.inverse() * direction
		var local_point := bounds.get_center() - approach.normalized() * bounds.size * 0.42
		point = surface.to_global(local_point)
	point = hit.get("point", point)
	if unit._rigid_wound_visuals == null:
		unit._rigid_wound_visuals = WoundVisuals.new()
		unit._rigid_wound_visuals.bind(unit._visual_root, null)
	unit._rigid_wound_visuals.add_hit(point, direction, -1, damage_type, ratio, GameState.wound_visual_time)
	return point


static func _projectile_shield(unit: CharacterBody3D) -> Node3D:
	var def: Dictionary = GameData.OFFHAND_DEFS.get(unit.get_equipped_offhand_id(), {})
	if def.get("kind") != "SHIELD":
		return null
	var offhand: String = def["proc"]
	if unit._skinned_trial is CragBornTrial and unit._skinned_trial.visible:
		return unit._skinned_trial._skeleton.get_node_or_null("Offhand") as Node3D
	return unit._visual_root.find_child(offhand, true, false) as Node3D if unit._visual_root != null else null


static func embed_projectile(unit: CharacterBody3D, hit: Dictionary, kind: String, tier: int, basis: Basis) -> void:
	var attachment: Node3D = hit.get("shield")
	if hit.has("part_index") and is_instance_valid(unit._physical_body) and unit._physical_body.built:
		attachment = unit._physical_body.parts[hit.part_index]
	if attachment == null and hit.has("bone"):
		attachment = ProjectileImpact.bone_anchor(unit._skinned_trial._skeleton, int(hit["bone"]))
	var point: Vector3 = hit["point"]
	if attachment == null:
		attachment = _projectile_fallback_anchor(unit, hit["zone"], point)
		if attachment != null:
			point = attachment.global_position.lerp(point, 0.28)
	if unit._embedded_projectiles == null:
		unit._embedded_projectiles = ProjectileImpact.new()
	unit._embedded_projectiles.stick(attachment if attachment != null else unit, kind, tier, Transform3D(basis, point))


static func _projectile_fallback_anchor(unit: CharacterBody3D, zone: GameData.HitZone, point: Vector3) -> Node3D:
	var rig: Node3D = unit._skinned_trial if unit._skinned_trial != null else unit._visual_root
	var local_point: Vector3 = rig.to_local(point) if is_instance_valid(rig) else unit.to_local(point)
	var side := "L" if local_point.x > 0.0 else "R"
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
	if unit._skinned_trial != null and unit._skinned_trial.visible:
		var skeleton: Skeleton3D = unit._skinned_trial._skeleton
		var bone: int = skeleton.find_bone(bone_name)
		if bone >= 0:
			return ProjectileImpact.bone_anchor(skeleton, bone)
	return unit._visual_root.find_child(pivot_name, true, false) as Node3D if unit._visual_root != null else null


static func _clear_embedded_projectiles(unit: CharacterBody3D) -> void:
	if unit._embedded_projectiles != null:
		unit._embedded_projectiles.clear()


static func _set_hit_flash(unit: CharacterBody3D, duration: float) -> void:
	unit._hit_flash_timer = maxf(unit._hit_flash_timer, duration)
	if unit._skinned_trial != null:
		_set_trial_visible(unit, true)
		unit._skinned_trial.set_hit_flash(unit._hit_flash_ratio())
	elif unit._visual_root != null:
		CombatVFX.apply_overlay_recursive(unit._visual_root, CombatVFX.get_hit_flash_material())


static func _update_hit_flash(unit: CharacterBody3D, delta: float) -> void:
	if unit._hit_flash_timer > 0.0:
		unit._hit_flash_timer = maxf(0.0, unit._hit_flash_timer - delta)
		if unit._skinned_trial != null:
			unit._skinned_trial.set_hit_flash(unit._hit_flash_ratio())
		elif unit._hit_flash_timer <= 0.0 and unit._visual_root != null:
			CombatVFX.apply_overlay_recursive(unit._visual_root, null)


static func _start_death_clip(unit: CharacterBody3D) -> void:
	var clip: StringName = unit._skinned_trial._resolve_clip(unit._death_anim_state)
	unit._skinned_trial.restart_clip(clip)
	unit._skinned_trial.update_action(unit._death_anim_state, 0.0, 0.0, unit._is_psx_jitter_enabled(), unit._hit_flash_ratio())


static func _update_wounded_animation(unit: CharacterBody3D, delta: float) -> void:
	if unit._skinned_trial == null:
		unit._animator.update(delta, {"is_wounded": true})
	else:
		var pose := "WOUNDED" if unit.being_rescued or unit.is_healing_in_shack else "DOWNED_CRAWL"
		unit._skinned_trial.update_action(pose, 0.0, delta, unit._is_psx_jitter_enabled(), unit._hit_flash_ratio(), unit.unit_id, true)
	if unit._state_label != null:
		unit._state_label.visible = true
		unit._state_label.position = Vector3(0.0, 1.35, 0.0)
		var wl_text: String = ""
		var wl_col := Color(1.0, 0.72, 0.22)
		if unit.is_healing_in_shack:
			wl_text = "Healing at the Shack"
			wl_col = Color(0.45, 0.95, 0.60)
		elif unit.being_rescued:
			wl_text = "Rescue in progress"
			wl_col = Color(0.55, 0.85, 1.0)
		else:
			var aid := "  ·  [%s] Aid" % Preferences.keybind_text("interact") if unit.original_faction_id == 0 else ""
			wl_text = "Wounded%s  ·  %ds" % [aid, ceili(maxf(unit.wounded_timer, 0.0))]
		if wl_text != unit._last_label_text:
			unit._last_label_text = wl_text
			unit._state_label.text = wl_text
			unit._state_label.modulate = wl_col


static func _set_hand_mounts_visible(unit: CharacterBody3D, vis: bool) -> void:
	vis = vis and not unit.airborne
	if unit._visual_root != null:
		var has_hand_gear: bool = unit.get_equipped_weapon_id() != "UNARMED" or unit.is_shaman or unit._is_warhorn_militia()
		HumanMeshBuilder.set_hand_mounts_visible(unit._visual_root, vis and has_hand_gear)
	if unit._skinned_trial != null:
		unit._skinned_trial.set_hand_mounts_visible(vis)


static func create_hp_bar(unit: CharacterBody3D, hp_bg_mesh: BoxMesh, hp_fill_mesh: BoxMesh, hp_bg_mat: StandardMaterial3D) -> void:
	var bg := MeshInstance3D.new()
	bg.mesh = hp_bg_mesh
	bg.material_override = hp_bg_mat
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bg.position = Vector3(0.0, 2.35, 0.0)
	unit.add_child(bg)
	unit._hp_bg = bg

	var fill := MeshInstance3D.new()
	fill.mesh = hp_fill_mesh
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.25, 0.88, 0.35) if unit.faction_id == 0 else Color(0.92, 0.25, 0.25)
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fmat.billboard_keep_scale = true
	fill.material_override = fmat
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fill.position = Vector3(0.0, 2.35, 0.0)
	unit.add_child(fill)
	unit._hp_fill = fill

	# Leader indicator ring on ground
	if unit.is_leader:
		_ensure_selection_ring(unit)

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
	lbl.layers = 0
	lbl.visible = false
	unit.add_child(lbl)
	unit._state_label = lbl


static func hide_death_indicators(unit: CharacterBody3D) -> void:
	if unit._hp_bg != null:
		unit._hp_bg.visible = false
	if unit._hp_fill != null:
		unit._hp_fill.visible = false
	if unit._selection_ring != null:
		unit._selection_ring.visible = false
	if unit._state_label != null:
		unit._state_label.visible = false
	if unit._leader_nameplate != null:
		unit._leader_nameplate.hide()


static func start_death_visuals(unit: CharacterBody3D, hit_dir_body: Vector3, hit_zone: GameData.HitZone) -> void:
	if unit._ragdoll_requested:
		unit._ragdoll_direction = (unit.global_basis * hit_dir_body).normalized()
		match hit_zone:
			GameData.HitZone.HEAD:
				unit._ragdoll_bone = "Head"
			GameData.HitZone.ARMS:
				unit._ragdoll_bone = "UpperArm.R" if hit_dir_body.x < 0.0 else "UpperArm.L"
			GameData.HitZone.LEGS:
				unit._ragdoll_bone = "UpperLeg.R" if hit_dir_body.x < 0.0 else "UpperLeg.L"
	var dv := -1
	if unit.is_caveman or (unit.role == GameData.Role.WARRIOR and unit.warrior_class == GameData.WarriorClass.BRUTE):
		dv = TribesmanAnimator.DeathVariant.KNEE_CRUMPLE
	elif absf(hit_dir_body.x) > 0.50:
		dv = TribesmanAnimator.DeathVariant.SIDE_COLLAPSE
	elif hit_dir_body.z < -0.25:
		dv = TribesmanAnimator.DeathVariant.KNEE_CRUMPLE
	else:
		dv = TribesmanAnimator.DeathVariant.BACKWARD_STAGGER
	unit._animator.trigger_death(dv, hit_dir_body)
	if dv == TribesmanAnimator.DeathVariant.KNEE_CRUMPLE:
		unit._death_anim_state = "DEATH_FORWARD"
	elif dv == TribesmanAnimator.DeathVariant.SIDE_COLLAPSE:
		unit._death_anim_state = "DEATH_SIDE_COLLAPSE"
	else:
		unit._death_anim_state = "DEATH_BACK"
	if unit._skinned_trial != null:
		_set_trial_visible(unit, true)
		if not unit.physical_corpse and not unit._ragdoll_requested:
			_start_death_clip(unit)
	CombatVFX.spawn_damage_popup(unit, "SLAIN!", Color(1.0, 0.20, 0.16), 1.35)
	CombatVFX.spawn_blood_pool(unit, 0.72)


static func update_procedural_animation(unit: CharacterBody3D, delta: float) -> void:
	var horiz_speed := 0.0
	if unit.velocity.x != 0.0 or unit.velocity.z != 0.0:
		horiz_speed = Vector2(unit.velocity.x, unit.velocity.z).length()
	if unit._last_anim_pos != Vector3.ZERO and unit._last_anim_pos != unit.global_position and delta > 0.0001:
		var dp := Vector2(unit.global_position.x - unit._last_anim_pos.x, unit.global_position.z - unit._last_anim_pos.z).length() / delta
		horiz_speed = maxf(horiz_speed, dp * 0.85)
	unit._last_anim_pos = unit.global_position

	if unit._swing_timer > 0.0:
		if not unit._animator.is_attacking():
			play_attack_animation(unit, "", unit._swing_duration)
		unit._swing_timer = maxf(0.0, unit._swing_timer - delta)

	var player: Node = GameState.player_controller
	var player_pose: bool = unit.is_player_controlled and is_instance_valid(player) and player.leader_unit == unit
	var rolling: bool = player._dash_timer > 0.0 if player_pose else unit._npc_roll_remaining > 0.0
	var jumps: int = player._foot_jumps if player_pose else unit._npc_jumps
	if unit._first_person_hidden:
		if rolling or jumps > 0 or unit.bow_draw_ratio >= 0.0 or unit._animator.is_attacking() or unit._animator.is_taking_damage() or unit._is_working_this_frame or horiz_speed > 0.15 or unit._mounted:
			unit._fp_anim_idle_time = 0.0
		elif unit._fp_anim_idle_time >= 0.24:
			return
		else:
			# Leave time for the standing pose to blend in before freezing its shadow.
			unit._fp_anim_idle_time += delta

	var cdef: Dictionary = unit._get_class_def()
	var resting_arms: bool = unit._mounted and not unit.airborne and not unit._animator.is_attacking() \
		and unit._ranged_aim_remaining <= 0.0 and unit._npc_guard_remaining <= 0.0
	if resting_arms and unit.is_player_controlled and is_instance_valid(player) and player.leader_unit == unit:
		var combat: RefCounted = player._chieftain_combat
		resting_arms = not combat.guarding and not combat.windup and not combat.active()
	if unit._skinned_trial == null:
		unit._animator.update(delta, {
			"horiz_speed": horiz_speed,
			"mounted": unit._mounted,
			"riding_leg_spread": unit._riding_leg_spread,
			"resting_arms": resting_arms,
			"is_working": unit._is_working_this_frame,
			"idle_stance": str(cdef.get("idle_stance", "RELAXED")),
			"work_anim": str(cdef.get("work_anim", "WORK_BUILD")),
		})
		return

	unit._animator.advance_action_timers(delta)
	if unit.bow_recoil_time >= 0.0:
		unit.bow_recoil_time += delta
		if unit.bow_recoil_time >= CragBornTrial.BowPose.RECOIL_SECONDS:
			unit.bow_recoil_time = -1.0
			unit.bow_draw_ratio = -1.0
	var bow_pull: float = unit.bow_draw_ratio
	var bow_aim: Vector3 = unit.bow_aim_point
	if unit._ranged_aim_remaining > 0.0 and unit.projectile_type == "ARROW" and is_instance_valid(unit._ranged_aim_target):
		bow_pull = smoothstep(0.0, TacticalCombat.RANGED_AIM_TELEGRAPH_SEC, TacticalCombat.RANGED_AIM_TELEGRAPH_SEC - unit._ranged_aim_remaining)
		bow_aim = unit._ranged_aim_target.projectile_aim_point() if unit._ranged_aim_target.has_method("projectile_aim_point") else unit._ranged_aim_target.global_position + Vector3.UP
	var anim_state := "IDLE"
	if unit._stun_remaining > 0.0:
		anim_state = "STUNNED"
	elif rolling:
		anim_state = "ROLL"
	elif unit._animator.is_taking_damage() and (unit._skinned_hit_priority or not unit._animator.is_attacking()):
		anim_state = "DAMAGE_HEAVY"
	elif unit._ranged_aim_remaining > 0.0:
		if unit.projectile_type == "ARROW":
			anim_state = "BOW_DRAW"
		elif unit.projectile_type == "SLING_STONE":
			anim_state = "SLING_SPIN"
		else:
			anim_state = "JAVELIN_AIM"
	elif bow_pull >= 0.0 and unit.bow_recoil_time < 0.0 and unit.is_player_controlled:
		anim_state = "BOW_DRAW"
	elif unit._animator.is_attacking():
		if unit._active_attack_anim != "":
			anim_state = unit._active_attack_anim
		else:
			var eff_wid: String = unit.get_equipped_weapon_id()
			if eff_wid != "" and GameData.WEAPON_DEFS.has(eff_wid):
				anim_state = str(GameData.WEAPON_DEFS[eff_wid].get("attack_anim", cdef.get("attack_anim", "TOOL_SWING")))
			else:
				anim_state = str(cdef.get("attack_anim", "TOOL_SWING"))
	elif jumps > 0:
		anim_state = "DOUBLE_JUMP" if jumps == 2 else "JUMP"
	elif unit._npc_guard_remaining > 0.0:
		anim_state = "NPC_GUARD"
	elif unit._is_working_this_frame:
		if unit._work_activity == UnitAIRoutines.WorkActivity.IDLE:
			anim_state = "TOOL_SWING"
		elif unit._work_activity == UnitAIRoutines.WorkActivity.PRAY:
			anim_state = "RITUAL_CHANT" if unit.is_shaman else "WORK_PRAY"
		elif unit._work_activity == UnitAIRoutines.WorkActivity.FISH:
			anim_state = "WORK_FISH"
		elif unit._work_activity == UnitAIRoutines.WorkActivity.CRAFT:
			anim_state = "WORK_CRAFT"
		elif unit._work_activity == UnitAIRoutines.WorkActivity.BUILD:
			anim_state = "WORK_BUILD"
		elif unit.role == GameData.Role.FARMER:
			anim_state = "WORK_FARM"
		elif unit.role == GameData.Role.LUMBERJACK:
			anim_state = "WORK_CHOP"
		elif unit.role == GameData.Role.STONEKNAPPER:
			anim_state = "WORK_MINE"
		elif unit.role == GameData.Role.FORAGER:
			anim_state = "WORK_FORAGE"
		else:
			anim_state = str(cdef.get("work_anim", "WORK_BUILD"))
	elif not unit._mounted and unit.village_emote_seconds > 0.0 and not unit.village_emote.is_empty():
		anim_state = unit.village_emote
	elif unit.is_crouching and not unit._mounted:
		anim_state = "STALK_CROUCH_WALK" if horiz_speed > 0.25 else "STALK_CROUCH"
	elif horiz_speed > 0.25 and not unit._mounted:
		if float(unit._carry_amount) > 0.0 or unit.has_meta("capital_review_food_carry") or (unit.has_meta("hunt_review_carry") or unit.has_meta("raid_review_carry") or unit.has_meta("smith_review_carry")):
			anim_state = "CARRY_HEAVY"
		else:
			anim_state = "KITE" if unit._kiting_this_frame else "WALK"
			if unit.is_child:
				anim_state = "CHILD_RUN"
			elif unit.life_stage == Generations.LifeStage.ELDER and anim_state == "WALK":
				anim_state = "ELDER_WALK"
	elif not str(unit.relax_activity).is_empty() and not unit._mounted:
		anim_state = str(unit.relax_activity)
		if anim_state == "RELAX_TALK" and Time.get_ticks_msec() < int(unit._band_talk_until):
			# A wild band talking a takeover over stays on its feet; RELAX_TALK sits only in the hearth ring.
			anim_state = "RELAX_GESTURE"
		elif anim_state == "CHILD_PLAY":
			anim_state = "CHILD_PLAY_BALL" if unit.appearance_seed % 2 == 0 else "CHILD_PLAY_DOLL"
		elif anim_state == "WORK_PRAY" and unit.is_shaman:
			anim_state = "RITUAL_CHANT"
	elif (float(unit._carry_amount) > 0.0 or (unit.has_meta("hunt_review_carry") or unit.has_meta("raid_review_carry") or unit.has_meta("smith_review_carry"))) and not unit._mounted:
		# Standing with cargo; at the hearth or in bed the relax pose above wins and the load rests on the ground.
		anim_state = "CARRY_IDLE"
	elif unit.life_stage == Generations.LifeStage.ELDER and not unit._mounted:
		anim_state = "ELDER_IDLE"
	if unit.is_player_controlled and anim_state in ["IDLE", "WALK", "STALK_CROUCH", "STALK_CROUCH_WALK"] and is_instance_valid(GameState.world_node):
		var expedition: Node = GameState.world_node.get("cave_expedition")
		if is_instance_valid(expedition):
			var cave_animation: String = expedition.player_animation(unit, horiz_speed)
			if not cave_animation.is_empty():
				anim_state = cave_animation
	# Job 34: cargo shows in the villager's arms until it is set down at the drop-off.
	var check_cargo: bool = unit._carry_amount > 0.0 or unit.village_emote_seconds > 0.0 or unit.has_node(CarryLoad.NODE) or unit.has_meta("capital_review_food_carry") or unit.has_meta("smith_review_carry")
	if check_cargo:
		var cargo: Array = CarryLoad.shown_cargo(unit)
		if unit.has_meta("capital_review_food_carry"):
			cargo=["food",1.0]
		if unit.has_meta("smith_review_carry"):
			cargo=["smith_bundle",1.0]
		CarryLoad.sync(unit, str(cargo[0]), float(cargo[1]),
			not unit._mounted and not unit.is_dead and not unit.is_wounded and not unit._first_person_hidden and unit.visible
				and str(unit.relax_activity) != "RELAX_SLEEP",
			unit.is_child)
	if unit.is_child and unit._skinned_trial is CragBornTrial:
		unit._skinned_trial.sync_child_toy(MeshFactory, "CHILD_PLAY" if anim_state.begins_with("CHILD_PLAY_") else "", unit.appearance_seed)
	var pose_cadence_id: int = unit.unit_id if not unit.is_player_controlled else -1
	var animation_delta := delta * float(unit._npc_melee_swing.clip_speed) if unit._npc_melee_swing != null else delta
	var has_tier_a: bool = unit._physical_body != null and is_instance_valid(unit._physical_body) and unit._physical_body.built
	var ranged_action := anim_state in ["BOW_DRAW", "BOW_SHOT", "SLING_SPIN", "SLING_THROW", "JAVELIN_AIM", "JAVELIN_THROW"]
	var allow_half_rate: bool = not (ranged_action and TacticalCombat.in_fidelity_radius(unit)) and not unit.is_player_controlled and not unit.is_arena_combatant and not unit.is_arena_opponent \
		and (unit._npc_melee_swing == null or not bool(unit._npc_melee_swing.in_contact_window()))
	unit._skinned_trial.update_action(anim_state, horiz_speed, animation_delta, not unit._first_person_hidden and unit._is_psx_jitter_enabled(),
		unit._hit_flash_ratio(), pose_cadence_id, allow_half_rate)
	if unit._npc_guard_remaining > 0.0 and not unit._duel_guard_zone.is_empty() and not unit._skinned_trial.last_update_deferred and unit._skinned_trial._skeleton != null:
		NpcDuelAI.apply_guard_pose(unit._skinned_trial._skeleton, unit._duel_guard_zone, TacticalCombat.has_shield(unit))
	if not has_tier_a and unit._procedural_hit != null and unit._procedural_hit.active and unit._skinned_trial._skeleton != null:
		unit._procedural_hit.apply_to_skeleton(unit._skinned_trial._skeleton, delta, not unit._skinned_trial.last_update_deferred)
	if unit._mounted and (not unit._skinned_trial.last_update_deferred or unit._skinned_trial._riding_pose_spread != unit._riding_leg_spread):
		unit._skinned_trial.apply_riding_pose(unit._riding_leg_spread, resting_arms and bow_pull < 0.0)
	elif not unit._mounted and not unit._skinned_trial.last_update_deferred:
		if float(unit._wild_greeting_remaining) > 0.0:
			unit._skinned_trial.apply_greeting_nod(float(unit._wild_greeting_remaining))
		var playing_ga: bool = String(unit._skinned_trial._current_clip).begins_with("ga/")
		if unit.is_crouching and not unit._animator.is_attacking() and not anim_state.begins_with("cave/"):
			if playing_ga:
				unit._skinned_trial.last_living_pose = "STALK_CROUCH"
			else:
				unit._skinned_trial.apply_living_pose("STALK_CROUCH", GameState.wound_visual_time + float(unit.unit_id) * 0.73)
		elif anim_state.begins_with("RELAX_") or anim_state.begins_with("WORK_") or anim_state in ["CARRY_HEAVY", "CARRY_IDLE"]:
			if playing_ga or String(unit._skinned_trial._current_clip).begins_with("village/"):
				unit._skinned_trial.last_living_pose = anim_state
			else:
				unit._skinned_trial.apply_living_pose(anim_state, GameState.wound_visual_time + float(unit.unit_id) * 0.73)
	# Job 34: the bundle rides in the hands while it is set down or picked up.
	if check_cargo:
		CarryLoad.follow_hands(unit, unit._skinned_trial._skeleton, unit.is_child, not str(unit.relax_activity).is_empty())

	if unit._skinned_trial is CragBornTrial and unit.get_equipped_weapon_id() == "HUNTING_BOW":
		var safe_pull := -1.0 if unit.airborne or unit.is_staggered() else bow_pull
		var recoil_ratio: float = unit.bow_recoil_time / CragBornTrial.BowPose.RECOIL_SECONDS
		unit._skinned_trial.pose_hunting_bow(bow_aim, safe_pull, recoil_ratio, unit._mounted)
	if has_tier_a and not unit.is_player_controlled and not unit._skinned_trial.last_update_deferred and unit._skinned_trial._skeleton != null and unit._physical_body.wants_capture(Engine.get_physics_frames()):
		unit._physical_body.capture_targets(unit._skinned_trial._skeleton)
	if unit.is_player_controlled and unit._skinned_trial is CragBornTrial and is_instance_valid(GameState.player_controller):
		var pc_node: Node = GameState.player_controller
		if not pc_node.is_first_person or has_tier_a:
			var c_combat: RefCounted = pc_node._chieftain_combat
			if pc_node.held_shot.active():
				unit._skinned_trial.pose_held_shot(pc_node.held_shot, pc_node.is_first_person)
			elif c_combat != null and c_combat.solid != null and c_combat.solid.any_active():
				unit._skinned_trial.pose_solid_melee(c_combat)
			elif c_combat != null and c_combat.held != null:
				unit._skinned_trial.pose_held_melee(c_combat)
			if c_combat != null:
				unit._skinned_trial.recover_melee_arms(c_combat.solid, delta,
					unit._mounted or unit.airborne or unit.knocked_down or unit.is_staggered()
					or pc_node.held_shot.active() or pc_node._javelin_time > 0.0 or pc_node._dash_timer > 0.0, pc_node._physical_chief)
	if has_tier_a and unit.is_player_controlled and not unit.knocked_down:
		unit._physical_body.capture_targets(unit._skinned_trial._skeleton)


static func _sync_profession_gear(unit: CharacterBody3D, rig: CragBornTrial, kit_weapon: String) -> void:
	if unit.is_child or unit.is_dead or unit.is_wounded:
		return
	if unit._is_warhorn_militia() and unit.role != GameData.Role.HUNTER:
		return
	var state: Dictionary = GameState.factions.get(unit.faction_id, {})
	rig.sync_profession_gear(MeshFactory, int(state.get("tech_tier", 1)), unit.is_shaman, unit.appearance_seed, kit_weapon)


static func _sync_village_adornments(unit: CharacterBody3D, rig: CragBornTrial) -> void:
	var elder: bool = unit.life_stage == Generations.LifeStage.ELDER
	var fringe := ""
	# R3 (Job 17): the Hunter's capelet and the Shaman's trophy pelt drape over the chest where the fringe hangs,
	# so they go without it, as armour already does.
	var pelt_over_chest: bool = unit._get_class_key() in ["HUNTER", "SHAMAN"]
	if not unit.is_leader and not unit.is_shaman and not pelt_over_chest and unit.appearance_seed % 7 == 0 \
			and unit.get_equipped_armor_id() == "NONE":
		fringe = "caveman" if unit.is_caveman else CragBornTrial.LINEAGE_KEYS.get(unit.lineage, "")
	var can_hold_staff: bool = not unit.is_player_controlled and unit.get_equipped_weapon_id() == "UNARMED"
	rig.sync_village_adornments(MeshFactory, fringe, elder, unit.is_shaman, can_hold_staff)


static func present_carried_child(child: CharacterBody3D, delta: float) -> void:
	var adult: CharacterBody3D = child.carried_by
	var rig: Node3D = adult._skinned_trial
	if rig == null or adult.is_out_of_commission() or adult.is_staggered() or adult._mounted:
		child.release_family_carry()
		return
	var skeleton: Skeleton3D = rig._skeleton
	var chest := skeleton.get_bone_global_pose(skeleton.find_bone("Chest"))
	var pose := skeleton.global_transform * chest
	var offset := adult.global_basis * Vector3(-0.25, -0.57, -0.27)
	child.global_position = pose.origin + offset
	child.rotation.y = adult.rotation.y - 0.6
	child.velocity = Vector3.ZERO
	# The hearth's cross-legged sit would sit on the adult's arm; a carried child keeps the old seated clip.
	child._skinned_trial.update_action("CARRIED_SIT", 0.0, delta, child._is_psx_jitter_enabled())
	GameState.spatial_index.update_unit(child)


static func play_festival_pose(unit: CharacterBody3D, pose: String, elapsed: float) -> void:
	if unit._skinned_trial != null:
		unit._skinned_trial.update_action(pose, 0.0, 0.016, unit._is_psx_jitter_enabled())
		if str(unit._skinned_trial._current_clip).begins_with("village/"):
			unit._skinned_trial.last_living_pose = pose
		else:
			unit._skinned_trial.apply_living_pose(pose, elapsed)
	else:
		unit._animator.update(0.016, {"is_working": pose != "IDLE", "work_anim": "WORK_PRAY"})


static func animate_dead_corpse(unit: CharacterBody3D, delta: float) -> void:
	_update_hit_flash(unit, delta)
	if unit.physical_corpse:
		return
	if unit._ragdoll_requested and HumanRagdoll.request_build_slot():
		unit._ragdoll_requested = false
		unit._ragdoll = HumanRagdoll.start(unit._skinned_trial._skeleton, unit._ragdoll_direction, unit._ragdoll_bone)
		if unit._ragdoll == null:
			_start_death_clip(unit)
	if unit._skinned_trial == null:
		unit._animator.update(delta, {"is_dead": true})
	elif unit._ragdoll == null and not unit._ragdoll_requested:
		unit._skinned_trial.update_action(unit._death_anim_state, 0.0, delta, unit._is_psx_jitter_enabled(), unit._hit_flash_ratio())


static func shrink_corpse(unit: CharacterBody3D) -> void:
	if unit._death_timer <= 1.0 and unit._ragdoll == null:
		var s := clampf(unit._death_timer, 0.05, 1.0)
		if unit._visual_root != null:
			unit._visual_root.scale = Vector3(-1.0 if unit.is_leader and unit.faction_id == 0 else 1.0, s, 1.0)
		if unit._skinned_trial != null:
			unit._skinned_trial.squash_corpse(s)
