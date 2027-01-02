extends StaticBody3D

const Data = preload("res://scripts/core/game_data.gd")
const Projectile3D = preload("res://scripts/entities/projectile_3d.gd")
const CombatVFX = preload("res://scripts/core/combat_vfx.gd")
const UnitAIRoutines = preload("res://scripts/entities/unit_ai_routines.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const Gate = preload("res://scripts/core/standing_stone_gate.gd")
const PenReview = preload("res://scripts/core/modular_pen_review.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const ArenaRules = preload("res://scripts/core/arena_rules.gd")
const ColonyUpkeep = preload("res://scripts/core/colony_upkeep.gd")
const OutpostRules = preload("res://scripts/core/outpost_rules.gd")
const SettlementProps = preload("res://scripts/systems/settlement_props.gd")
const Dressing = preload("res://scripts/core/building_dressing.gd")
const Foundation = preload("res://scripts/core/building_foundation.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const HousingSystem = preload("res://scripts/core/housing_system.gd")

const DUSK_HEAL_INTERVAL := 2.0 * GameData.DAILY_INTERVAL_MULT
const BIRTH_CHECK_INTERVAL := 14.0 * GameData.DAILY_INTERVAL_MULT
const BIRTH_FOOD_COST := 10.0
const FISH_CATCH_TIME := 3.6
const FISH_CATCH_YIELD := 8.0
const FISH_RESERVATION_TIME := 2.0
const FISH_RETRY_DELAY := 5.0

var building_type: String = "CAMPFIRE"
var faction_id: int = 0:
	set(value):
		if value == faction_id:
			return
		_clear_crop_reservation()
		_clear_fishing_reservation()
		var old_fid: int = faction_id
		faction_id = value
		if _index_registered:
			GameState.spatial_index.on_building_faction_changed(self, old_fid, value)
var is_constructed: bool = false
var build_progress: float = 0.0
var pen_review_columns:=0
var pen_review_rows:=0
var pen_review_gate_open:=false
var _pen_restoring:=false
var build_time: float = 5.0
var hp: float = 200.0
var max_hp: float = 200.0
var damage_stage: int = 0 # 0=INTACT, 1=DAMAGED, 2=CRITICAL, 3=DESTROYED
var is_destroyed: bool = false
var is_persistent_ruin: bool = false
var settlement_id: String = ""
var crop_stage: int = Farming.CropStage.EMPTY
var crop_progress := 0.0
var crop_work := 0.0
var crop_tended := false
var _crop_worker: Node
var _crop_reservation_left := 0.0
var _crop_approach_position := Vector2.ZERO
var _pen_clock := 0.0
var review_preferred_breed_species:String=""
var _fishing_worker: Node
var _fishing_reservation_left := 0.0
var _fishing_approach_position := Vector3.ZERO
var _fishing_progress := 0.0
var outpost_site_id: String = ""
var outpost_storage: Dictionary = {}
var _outpost_porter_cd: float = 0.0

var _settlement_props: Node3D
var _visual_root: Node3D = null
var _status_bar_mesh: MeshInstance3D = null
var _col_shape: CollisionShape3D = null
## Horizontal reach of the collider from the building origin, or -1 when it has none.
var physics_reach := -1.0
var _other_pier: CollisionShape3D
var _critical_particles: GPUParticles3D = null

var _watchtower_cd: float = 0.0
var _repro_timer: float = 0.0
var _dusk_heal_timer: float = 0.0
var _combat_timer: float = 0.0
var _bar_alpha: float = 0.0
var _flash_timer: float = 0.0
var _sink_timer: float = 0.0
var _index_registered: bool = false
var _obstacle_registered: bool = false
var _scan_cd: float = 0.0

static var _bar_shader: Shader = null


static func _get_bar_shader() -> Shader:
	if _bar_shader == null:
		_bar_shader = Shader.new()
		_bar_shader.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled, unshaded, shadows_disabled, fog_disabled;

instance uniform float fill_ratio : hint_range(0.0, 1.0) = 1.0;
instance uniform float bar_alpha : hint_range(0.0, 1.0) = 1.0;
instance uniform vec4 fill_color : source_color = vec4(0.25, 0.85, 0.35, 1.0);
instance uniform vec4 bg_color : source_color = vec4(0.08, 0.08, 0.08, 0.85);

void vertex() {
	float scale_x = length(MODEL_MATRIX[0].xyz);
	float scale_y = length(MODEL_MATRIX[1].xyz);
	float scale_z = length(MODEL_MATRIX[2].xyz);

	vec3 cameradir_x = INV_VIEW_MATRIX[0].xyz;
	vec3 cameradir_y = INV_VIEW_MATRIX[1].xyz;
	vec3 cameradir_z = INV_VIEW_MATRIX[2].xyz;

	vec4 scaled_x = vec4(cameradir_x * scale_x, 0.0);
	vec4 scaled_y = vec4(cameradir_y * scale_y, 0.0);
	vec4 scaled_z = vec4(cameradir_z * scale_z, 0.0);

	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(scaled_x, scaled_y, scaled_z, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	if (bar_alpha <= 0.001) {
		discard;
	}
	vec2 uv = UV;
	float border_x = 0.02;
	float border_y = 0.15;
	vec3 col = bg_color.rgb;
	float a = bg_color.a;

	if (uv.x >= border_x && uv.x <= (1.0 - border_x) && uv.y >= border_y && uv.y <= (1.0 - border_y)) {
		float inner_x = (uv.x - border_x) / (1.0 - 2.0 * border_x);
		if (inner_x <= fill_ratio) {
			col = fill_color.rgb;
			a = fill_color.a;
		}
	}
	ALBEDO = col;
	ALPHA = a * bar_alpha;
}
"""
	return _bar_shader


func setup(p_type: String, p_faction_id: int, p_pos: Vector3, p_rot_y: float = 0.0, p_constructed: bool = false) -> void:
	building_type = p_type
	faction_id = p_faction_id
	if not _pen_restoring and PenReview.enabled() and p_type=="ANIMAL_PEN" and p_faction_id==0:
		pen_review_columns=1
		pen_review_rows=1
		pen_review_gate_open=false
	global_position = GameState.ground_for_overhaul(p_pos)
	rotation.y = p_rot_y
	is_constructed = p_constructed

	var b_info: Dictionary = GameData.BUILDINGS.get(building_type, GameData.BUILDINGS["CAMPFIRE"])
	build_time = float(b_info["build_time"])
	var hp_mult := 1.0
	var faction_dict: Dictionary = GameState.factions.get(faction_id, {})
	if Data.patron_of(faction_dict) == GameData.PatronGod.KRAG_UL:
		hp_mult = 1.25
	hp_mult *= PerkSystem.get_building_hp_mult(faction_dict)
	max_hp = float(b_info["max_hp"]) * hp_mult
	hp = max_hp if is_constructed else max_hp * 0.25
	build_progress = build_time if is_constructed else 0.0
	damage_stage = 0
	is_destroyed = false

	var col_shape := CollisionShape3D.new()
	var collider_size: Vector3 = b_info.get("collider_size", Vector3.ZERO)
	if building_type == Gate.TYPE:
		var pier := BoxShape3D.new()
		pier.size = Gate.PIER_SIZE
		col_shape.shape = pier
		col_shape.position = Vector3(-Gate.PIER_OFFSET, pier.size.y * 0.5, 0.0)
		_other_pier = CollisionShape3D.new()
		_other_pier.shape = pier
		_other_pier.position = Vector3(Gate.PIER_OFFSET, pier.size.y * 0.5, 0.0)
		add_child(_other_pier)
	elif collider_size != Vector3.ZERO:
		var box := BoxShape3D.new()
		box.size = collider_size
		col_shape.shape = box
		col_shape.position.y = box.size.y * 0.5
	else:
		var cyl := CylinderShape3D.new()
		cyl.radius = float(b_info["radius"]) * 0.72
		cyl.height = 2.5
		col_shape.shape = cyl
		col_shape.position.y = cyl.height * 0.5
	col_shape.disabled = _is_walkable_interior() or building_type == "GRAND_ARENA"
	add_child(col_shape)
	_col_shape = col_shape
	if _is_walkable_interior() or building_type == "GRAND_ARENA":
		physics_reach = -1.0
	elif building_type == Gate.TYPE:
		physics_reach = Gate.PIER_OFFSET + Vector2(Gate.PIER_SIZE.x, Gate.PIER_SIZE.z).length() * 0.5
	elif collider_size != Vector3.ZERO:
		physics_reach = Vector2(collider_size.x, collider_size.z).length() * 0.5
	else:
		physics_reach = float(b_info["radius"]) * 0.72

	_rebuild_visual()
	_create_status_bar()
	_scan_cd = 0.0
	if is_inside_tree() and not _index_registered:
		_index_registered = true
		GameState.spatial_index.register_building(self)
	_sync_nav_obstacle()


func _is_walkable_interior() -> bool:
	return building_type in GameData.WALKABLE_BUILDINGS


func _sync_nav_obstacle() -> void:
	_sync_nav_registration()
	if is_constructed and is_inside_tree():
		var world: Node = GameState.world_node
		if is_instance_valid(world) and world.has_method("refresh_settlement_props_around"):
			world.refresh_settlement_props_around(self)


## Constructed, intact buildings block pathing; blueprints and rubble do not.
func _sync_nav_registration() -> void:
	var should_block: bool = is_constructed and not is_destroyed and is_inside_tree() and (not _is_walkable_interior() or PenReview.applies(self))
	if should_block and PenReview.applies(self):
		_obstacle_registered=true
		GameState.valley_nav.register_building_obstacle(self,building_type,_nav_footprint_radius())
		return
	if should_block and not _obstacle_registered:
		_obstacle_registered = true
		GameState.valley_nav.register_building_obstacle(self, building_type, _nav_footprint_radius())
	elif not should_block and _obstacle_registered:
		_obstacle_registered = false
		GameState.valley_nav.unregister_building_obstacle(self)


func _nav_footprint_radius() -> float:
	if PenReview.applies(self):return PenReview.radius_for(self)
	var info: Dictionary = GameData.BUILDINGS.get(building_type, GameData.BUILDINGS["CAMPFIRE"])
	if building_type == "PALISADE_WALL":
		return 2.0
	return float(info["radius"]) + 0.4


func _disable_collision() -> void:
	if PenReview.applies(self):
		PenReview.rebuild(self)
		if is_destroyed and is_instance_valid(_visual_root):_visual_root.show()
	if _col_shape != null:
		_col_shape.set_deferred("disabled", true)
	if _other_pier != null:
		_other_pier.set_deferred("disabled", true)


func _exit_tree() -> void:
	_clear_crop_reservation()
	_clear_fishing_reservation()
	if GameState != null and GameState.activity_registry != null:
		for lease_kind in ["BLUEPRINT", "CRAFTING_PIT", "HEARTH_SEAT", "TOTEM_PRAY", "CROP_FIELD", "FISH_WEIR", "GUARD_POST"]:
			GameState.activity_registry.release_target(lease_kind, self)
	if _obstacle_registered:
		_obstacle_registered = false
		GameState.valley_nav.unregister_building_obstacle(self)
	if _index_registered:
		_index_registered = false
		GameState.spatial_index.unregister_building(self)


const GrandArena = preload("res://scripts/systems/grand_arena.gd")
var ring: RefCounted
var gates_locked := false
var arena_master: Node3D
var ring_body: StaticBody3D


func lock_ring(locked: bool) -> void:
	if ring == null:
		return
	gates_locked = locked
	for side in ["North", "South"]:
		ring.set_open(side, not locked)
	if _obstacle_registered:
		GameState.valley_nav.register_building_obstacle(self, building_type, _nav_footprint_radius())


func _rebuild_visual() -> void:
	if _visual_root != null:
		remove_child(_visual_root)
		_visual_root.queue_free()
	var col: Color = GameState.faction_color(faction_id)
	var faction: Dictionary = GameState.factions.get(faction_id, {})
	var lineage: int = faction.get("primary_lineage", GameData.Lineage.CRAG_BORN)
	var layout := GameState.valley_layout
	var region := Dressing.region_at(layout, global_position)
	_visual_root = MeshFactory.build_building_stages(building_type, col, not is_constructed, lineage, region)
	add_child(_visual_root)
	if building_type == "GRAND_ARENA":
		_visual_root.position.y = 0.32
		if is_constructed:
			ring = GrandArena.new()
			ring_body = ring.mount(_visual_root.get_node("Stage_Intact"))
			arena_master = MeshFactory.build_human_mesh(lineage, Data.Gender.MALE, col, false, false, Data.Role.SHAMAN)
			arena_master.name = "ArenaMaster"
			_visual_root.get_node("Stage_Intact").add_child(arena_master)
			arena_master.global_position = GameState.ground_for_overhaul(to_global(Vector3(3,0,21.5)))
			arena_master.rotation.y = PI
			lock_ring(false)
	# Block the footprint first. A prop placed in its own building's footprint would be
	# dropped and rebuilt by the neighbour refresh in the frame it was made.
	_sync_nav_registration()
	if PenReview.applies(self):
		# Old merged perimeter omitted; the actual new modular fence owns visual and physical contact.
		_visual_root.visible=is_destroyed
		_settlement_props=null
		PenReview.rebuild(self)
	else:
		_settlement_props = SettlementProps.mount(self, GameState.get_overhaul_navigation())
	if is_constructed and _visual_root.get_meta("o9_dressing", false) == true and layout.heightfield != null:
		_add_terrain_foundation(layout.heightfield.height_at, region)
	_apply_damage_stage()


func _add_terrain_foundation(height_at: Callable, region: String) -> void:
	if _is_walkable_interior() or building_type in [Gate.TYPE, "RIVER_FISH_WEIR"]:
		return
	var color := Dressing.material_color(region, Dressing.STONE, Color("777065"))
	var material := MeshFactory.make_mat(color, 0.96)
	var skirt := Foundation.build(global_transform, _col_shape.shape, height_at, material)
	if skirt != null:
		_visual_root.add_child(skirt)


func refresh_faction_color() -> void:
	_rebuild_visual()


func _create_status_bar() -> void:
	if _status_bar_mesh != null:
		return
	var sm := ShaderMaterial.new()
	sm.shader = _get_bar_shader()

	var qm := QuadMesh.new()
	qm.size = Vector2(2.2, 0.22)

	var mi := MeshInstance3D.new()
	mi.name = "StatusBarMesh"
	mi.mesh = qm
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, _get_bar_height(), 0.0)
	add_child(mi)
	_status_bar_mesh = mi
	_update_status_bar()


func _get_bar_height() -> float:
	match building_type:
		"CAMPFIRE":
			return 2.4
		"WATCHTOWER":
			return 4.8
		"SKY_ROOST":
			return 7.0
		"SACRED_TOTEM":
			return 4.4
		"GRAND_ARENA":
			return 3.6
		"OUTPOST":
			return 3.6
		"RIVER_FISH_WEIR":
			return 1.5
		"SLEEPING_HUT", "FORAGER_LODGE", "CRAFTING_PIT", "BARRACKS", "SHAMAN_SHACK":
			return 3.5
		_:
			return 3.0


func _update_status_bar() -> void:
	if _status_bar_mesh == null or is_destroyed:
		return

	var ratio: float = 0.0
	var col: Color = Color.WHITE

	if not is_constructed:
		ratio = clampf(build_progress / maxf(build_time, 0.1), 0.02, 1.0)
		if _flash_timer > 0.0:
			col = Color(1.0, 0.25, 0.2)
		else:
			col = Color(0.25, 0.85, 1.0)
		_status_bar_mesh.visible = true
		_bar_alpha = 1.0
	else:
		ratio = clampf(hp / maxf(max_hp, 1.0), 0.02, 1.0)
		if _flash_timer > 0.0:
			col = Color(1.0, 0.2, 0.15)
		elif ratio > 0.5:
			col = Color(0.32, 0.88, 0.32).lerp(Color(0.95, 0.85, 0.2), (1.0 - ratio) * 2.0)
		else:
			col = Color(0.95, 0.85, 0.2).lerp(Color(0.92, 0.22, 0.22), (0.5 - ratio) * 2.0)

		if _combat_timer > 0.0 and hp < max_hp * 0.999:
			_status_bar_mesh.visible = true
			if _combat_timer <= 1.0:
				_bar_alpha = clampf(_combat_timer / 1.0, 0.0, 1.0)
			else:
				_bar_alpha = 1.0
		else:
			_bar_alpha = 0.0
			_status_bar_mesh.visible = false

	_status_bar_mesh.set_instance_shader_parameter("fill_ratio", ratio)
	_status_bar_mesh.set_instance_shader_parameter("bar_alpha", _bar_alpha)
	_status_bar_mesh.set_instance_shader_parameter("fill_color", col)


func _sync_damage_stage() -> void:
	var new_stage := 0
	if hp <= 0.0:
		new_stage = 3
	elif is_constructed and hp <= max_hp * 0.33:
		new_stage = 2
	elif is_constructed and hp <= max_hp * 0.66:
		new_stage = 1
	else:
		new_stage = 0

	if new_stage != damage_stage:
		damage_stage = new_stage
		_apply_damage_stage()


func _apply_damage_stage() -> void:
	if _visual_root == null:
		return
	SettlementProps.sync(self, _settlement_props, GameState.factions.get(faction_id, {}))
	var s_intact := _visual_root.get_node_or_null("Stage_Intact")
	var s_damaged := _visual_root.get_node_or_null("Stage_Damaged")
	var s_critical := _visual_root.get_node_or_null("Stage_Critical")
	var s_rubble := _visual_root.get_node_or_null("Stage_Rubble")

	if s_intact != null:
		s_intact.visible = (damage_stage == 0)
	if s_damaged != null:
		s_damaged.visible = (damage_stage == 1)
	if s_critical != null:
		s_critical.visible = (damage_stage == 2)
	if s_rubble != null:
		s_rubble.visible = (damage_stage == 3)

	if is_instance_valid(ring_body):
		ring_body.collision_layer = 1 if damage_stage == 0 else 0
		ring_body.collision_mask = ring_body.collision_layer
	_sync_stage_lights()
	_sync_crop_visual()
	_sync_outpost_stock_visual()

	if damage_stage == 2 and not is_destroyed:
		_ensure_critical_particles()
		_dim_lights_for_critical()
	elif _critical_particles != null:
		_critical_particles.emitting = false


func _get_active_stage_node() -> Node3D:
	if _visual_root == null:
		return null
	match damage_stage:
		0:
			return _visual_root.get_node_or_null("Stage_Intact") as Node3D
		1:
			return _visual_root.get_node_or_null("Stage_Damaged") as Node3D
		2:
			return _visual_root.get_node_or_null("Stage_Critical") as Node3D
		3:
			return _visual_root.get_node_or_null("Stage_Rubble") as Node3D
		_:
			return null


func _find_in_active_stage(node_name: String) -> Node:
	var st := _get_active_stage_node()
	if st == null:
		return null
	var node := st.get_node_or_null(node_name)
	# Blender and the glTF importer may suffix names that repeat across stages.
	return node if node != null else st.find_child(node_name + "*", false, false)


func _sync_stage_lights() -> void:
	if _visual_root == null:
		return
	var stage_names := ["Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble"]
	for stage_idx in range(4):
		var st := _visual_root.get_node_or_null(stage_names[stage_idx])
		if st != null:
			var is_active: bool = (stage_idx == damage_stage) and not is_destroyed
			for l in st.find_children("*", "Light3D", true, false):
				if l is Light3D:
					(l as Light3D).visible = is_active


func _dim_lights_for_critical() -> void:
	var cl := _find_in_active_stage("CampfireLight") as OmniLight3D
	if cl != null:
		cl.light_energy = 0.9
	var sl := _find_in_active_stage("ShamanLight") as OmniLight3D
	if sl != null:
		sl.light_energy = 0.6


func _ensure_critical_particles() -> void:
	if _critical_particles == null:
		var p := GPUParticles3D.new()
		var pmat := ParticleProcessMaterial.new()
		pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pmat.emission_sphere_radius = 0.8
		pmat.direction = Vector3(0.0, 1.0, 0.0)
		pmat.spread = 20.0
		pmat.initial_velocity_min = 1.0
		pmat.initial_velocity_max = 2.2
		pmat.gravity = Vector3(0.0, 0.5, 0.0)
		pmat.scale_min = 0.08
		pmat.scale_max = 0.18

		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		sm.radial_segments = 4
		sm.rings = 1
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 0.2, 0.2, 0.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.material = mat

		p.process_material = pmat
		p.draw_pass_1 = sm
		p.amount = 7
		p.lifetime = 1.6
		p.position = Vector3(0.0, 1.8, 0.0)
		add_child(p)
		_critical_particles = p
	_critical_particles.emitting = true


func _spawn_debris_burst() -> void:
	var particles := GPUParticles3D.new()
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 1.0
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 65.0
	pmat.initial_velocity_min = 3.5
	pmat.initial_velocity_max = 7.0
	pmat.gravity = Vector3(0.0, -12.0, 0.0)
	pmat.scale_min = 0.15
	pmat.scale_max = 0.35

	var box := BoxMesh.new()
	box.size = Vector3(0.25, 0.25, 0.25)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.28, 0.18)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.roughness = 0.95
	box.material = mat

	particles.process_material = pmat
	particles.draw_pass_1 = box
	particles.amount = 22
	particles.lifetime = 1.8
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.position = Vector3(0.0, 0.8, 0.0)
	add_child(particles)
	particles.emitting = true


func sync_visual_from_state() -> void:
	_sync_damage_stage()
	_sync_outpost_stock_visual()
	_update_status_bar()


func refresh_settlement_props() -> void:
	if PenReview.applies(self):return
	if _visual_root == null or not is_constructed or is_destroyed:
		return
	_settlement_props = SettlementProps.remount(self, GameState.get_overhaul_navigation(), _settlement_props)


func _sync_outpost_stock_visual() -> void:
	if _visual_root == null or building_type != "OUTPOST":
		return
	var s_empty := _visual_root.get_node_or_null("Stock_Empty") as Node3D
	var s_half := _visual_root.get_node_or_null("Stock_Half") as Node3D
	var s_full := _visual_root.get_node_or_null("Stock_Full") as Node3D
	var standing: bool = is_constructed and not is_destroyed and damage_stage < 3
	var stored := OutpostRules.total_stored(outpost_storage)
	if s_empty != null:
		s_empty.visible = standing and stored <= 0.01
	if s_half != null:
		s_half.visible = standing and stored > 0.01 and stored < GameData.OUTPOST_STORAGE_CAPACITY * 0.5
	if s_full != null:
		s_full.visible = standing and stored >= GameData.OUTPOST_STORAGE_CAPACITY * 0.5


func advance_construction(amount: float) -> void:
	if is_constructed or is_destroyed:
		return
	build_progress = minf(build_time, build_progress + amount)
	hp = lerpf(max_hp * 0.25, max_hp, build_progress / maxf(build_time, 0.1))
	if build_progress >= build_time:
		var had_constructed_campfire := false
		if building_type == "CAMPFIRE":
			had_constructed_campfire = GameState.has_building(faction_id, "CAMPFIRE", true)
		is_constructed = true
		hp = max_hp
		damage_stage = 0
		_rebuild_visual()
		_sync_nav_obstacle()
		var sm: Node = GameState.get_node_or_null("/root/SoundManager")
		if sm != null:
			sm.play_sfx_3d("building_complete", global_position, 0.04, 0.0)
		if building_type == "CAMPFIRE" and GameState.factions.has(faction_id):
			if not bool(GameState.factions[faction_id].get("is_founded", false)) or not had_constructed_campfire:
				GameState.factions[faction_id]["camp_position"] = global_position
		if faction_id == 0:
			var b_name: String = GameData.BUILDINGS[building_type]["name"]
			GameState.push_log("%s construction completed!" % b_name, "success")
			if building_type == "CAMPFIRE" and not GameState.factions[0]["is_founded"]:
				GameState.factions[0]["is_founded"] = true
				GameState.factions[0]["camp_position"] = global_position
				GameState.push_log("Your tribal colony is founded! Open [C] Colony & [R] Religion." if Data.FAITH_ENABLED else "Your tribal colony is founded! Open [C] Colony.", "success")
			elif building_type == "SACRED_TOTEM":
				GameState.push_log("Sacred Totem raised! Open [R] Religion to choose your Patron God." if Data.FAITH_ENABLED else "Sacred Totem raised!", "success")
		GameState.award_construction_xp(faction_id, building_type)
	_update_status_bar()


func convert_to_persistent_ruin(p_settlement_id: String) -> void:
	_clear_crop_reservation()
	_clear_fishing_reservation()
	if GameState.activity_registry != null:
		for lease_kind in ["BLUEPRINT", "CRAFTING_PIT", "HEARTH_SEAT", "TOTEM_PRAY", "CROP_FIELD", "FISH_WEIR", "GUARD_POST"]:
			GameState.activity_registry.release_target(lease_kind, self)
	is_persistent_ruin = true
	settlement_id = p_settlement_id
	is_destroyed = false
	is_constructed = true
	faction_id = -1
	hp = maxf(1.0, max_hp * 0.25)
	damage_stage = 2
	_sink_timer = 0.0
	_sync_nav_obstacle()
	_apply_damage_stage()
	if _status_bar_mesh != null:
		_status_bar_mesh.visible = false


func reclaim_from_ruin(new_faction_id: int) -> void:
	is_persistent_ruin = false
	is_destroyed = false
	is_constructed = true
	faction_id = new_faction_id
	hp = max_hp * 0.65
	damage_stage = 1
	_sync_nav_obstacle()
	refresh_faction_color()
	_apply_damage_stage()
	_update_status_bar()


func repair(amount: float) -> void:
	if is_destroyed or not is_constructed:
		return
	hp = minf(max_hp, hp + amount)
	_sync_damage_stage()
	_update_status_bar()


func take_damage(amount: float, attacker_faction: int) -> void:
	if has_meta("liberated_site") or is_destroyed or is_persistent_ruin or GameState.has_truce(faction_id, attacker_faction):
		return

	hp -= amount
	_flash_timer = 0.25

	if attacker_faction == 0 and faction_id > 0 and faction_id != 5:
		GameState.set_diplomatic_state(0, faction_id, GameData.DiplomaticState.AT_WAR)
	elif attacker_faction > 0 and attacker_faction != 5 and faction_id == 0:
		GameState.set_diplomatic_state(0, attacker_faction, GameData.DiplomaticState.AT_WAR)

	if attacker_faction != faction_id and GameState.is_hostile(faction_id, attacker_faction):
		_combat_timer = 5.0
		if faction_id == 0:
			GameState.notify_combat_audio(14.0)
			if amount > 0.0:
				var b_label: String = str(GameData.BUILDINGS.get(building_type, {}).get("name", building_type))
				GameState.notify_map_alert("building_damaged", global_position, "%s damaged" % b_label)
		if not is_constructed:
			CombatVFX.spawn_damage_popup(self, "BLUEPRINT DAMAGED!", Color(1.0, 0.35, 0.2), 1.2)

	if hp <= 0.0:
		_destroy(attacker_faction)
	else:
		_sync_damage_stage()
		_update_status_bar()


func _destroy(attacker_faction: int) -> void:
	if is_destroyed:
		return
	is_destroyed = true
	if has_meta("capital_review_tier"):set_meta("capital_collapse_attacker",attacker_faction)
	_clear_crop_reservation()
	_clear_fishing_reservation()
	if building_type == "SHAMAN_SHACK" and faction_id == 0:
		FeralRecruitment.on_shack_destroyed(GameState, self)
	if building_type == "SLEEPING_HUT":
		HousingSystem.on_hut_destroyed(GameState, faction_id, self)
	if GameState.activity_registry != null:
		for lease_kind in ["BLUEPRINT", "CRAFTING_PIT", "HEARTH_SEAT", "TOTEM_PRAY", "CROP_FIELD", "FISH_WEIR", "GUARD_POST"]:
			GameState.activity_registry.release_target(lease_kind, self)
	hp = 0.0
	damage_stage = 3
	_sync_nav_obstacle()
	if _index_registered:
		_index_registered = false
		GameState.spatial_index.unregister_building(self)
	_apply_damage_stage()

	_disable_collision()

	if _critical_particles != null:
		_critical_particles.emitting = false

	if _status_bar_mesh != null:
		_status_bar_mesh.visible = false

	_spawn_debris_burst()

	if building_type == "OUTPOST":
		var lost: Dictionary = OutpostRules.destroy_storage(self)
		var lost_total: float = OutpostRules.total_stored(lost)
		for w in OutpostRules.get_outpost_workers(GameState, faction_id, outpost_site_id):
			OutpostRules.recall_worker_from_outpost(w)
		if faction_id == 0 and lost_total > 0.0:
			var site_name := OutpostRules.site_label(OutpostRules.site_by_id(GameState.valley_layout, outpost_site_id))
			GameState.push_log("Raiders destroyed %.0f stored goods at %s!" % [lost_total, site_name], "danger")

	if building_type == "CAMPFIRE" and GameState.factions.has(faction_id):
		var remaining_camps := GameState.get_faction_buildings(faction_id, "CAMPFIRE", true)
		if not remaining_camps.is_empty():
			GameState.factions[faction_id]["camp_position"] = (remaining_camps[0] as Node3D).global_position

	if faction_id == 0:
		var b_name: String = GameData.BUILDINGS[building_type]["name"]
		GameState.push_log("ALERT: Our %s was destroyed!" % b_name, "danger")
	elif faction_id >= 1 and faction_id != 5:
		if building_type == "CAMPFIRE" or building_type == "SACRED_TOTEM":
			GameState.trigger_conquest_if_eligible(faction_id, attacker_faction)
		else:
			GameState.call_deferred("check_victory_conditions")

	_sync_stage_lights()
	if _visual_root != null:
		for l in _visual_root.find_children("*", "Light3D", true, false):
			if l is Light3D:
				(l as Light3D).visible = false
		for f in _visual_root.find_children("FlameMesh*", "MeshInstance3D", true, false):
			if f is MeshInstance3D:
				(f as MeshInstance3D).visible = false
		for bf in _visual_root.find_children("ArenaBrazierFlame*", "MeshInstance3D", true, false):
			if bf is MeshInstance3D:
				(bf as MeshInstance3D).visible = false

	_sink_timer = 8.0


func _physics_process(delta: float) -> void:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return

	if is_persistent_ruin:
		return

	if is_destroyed:
		_sink_timer -= delta
		if _sink_timer <= 3.0:
			global_position.y -= delta * 0.15
		if _sink_timer <= 0.0:
			queue_free()
		return

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_update_status_bar()

	if _combat_timer > 0.0:
		_combat_timer = maxf(0.0, _combat_timer - delta)
		_update_status_bar()

	if not is_constructed:
		return
	var faction_dict: Dictionary = GameState.factions.get(faction_id, {})
	if (building_type in ["ANIMAL_PEN", "SKY_ROOST"] or (building_type == "STORAGE_PIT" and "--earthroot-food-stock-review" in OS.get_cmdline_user_args())) and Engine.get_physics_frames() % 30 == 0:
		SettlementProps.sync(self, _settlement_props, faction_dict)
	if damage_stage < 3 and hp < max_hp and _combat_timer <= 0.0:
		var regen: float = PerkSystem.get_building_regen_per_sec(faction_dict)
		if regen > 0.0:
			hp = minf(max_hp, hp + regen * delta)
			sync_visual_from_state()
	if building_type == "CROP_FIELD":
		_tick_crop_reservation(delta)
		if crop_stage == Farming.CropStage.GROWING:
			_grow_crop(delta)
	elif building_type in ["ANIMAL_PEN", "SKY_ROOST"]:
		_pen_clock += delta
		if _pen_clock >= Farming.PEN_INTERVAL:
			_pen_clock = fmod(_pen_clock, Farming.PEN_INTERVAL)
			if "--earthroot-husbandry-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review") and self==GameState.get_meta("earthroot_husbandry_review").pen:
				var pilot:Variant=GameState.get_meta("earthroot_husbandry_review")
				var before:float=GameState.factions[faction_id].resources.food
				var herd_before:Array=pilot.herd_snapshot()
				_feed_and_breed()
				pilot.note_pen_tick(before,herd_before)
			else:
				_feed_and_breed()
	elif _fishing_worker != null:
		_tick_fishing_reservation(delta)
	elif building_type == "OUTPOST" and damage_stage < 3:
		_outpost_porter_cd = maxf(0.0, _outpost_porter_cd - delta)
		if _outpost_porter_cd <= 0.0 and OutpostRules.total_stored(outpost_storage) >= GameData.OUTPOST_PORTER_BATCH:
			var camp_pos: Vector3 = faction_dict.get("camp_position", global_position)
			for w in OutpostRules.get_outpost_workers(GameState, faction_id, outpost_site_id):
				if w.get("_porter_returning") == true or int(w.get("travel_group_id")) >= 0 or (w.has_method("is_out_of_commission") and w.is_out_of_commission()):
					continue
				if w.get("is_wounded") == true or w.get("is_dead") == true:
					continue
				if (w as Node3D).global_position.distance_to(global_position) <= 20.0:
					var batch := OutpostRules.take_porter_batch(self, GameData.OUTPOST_PORTER_BATCH)
					if not batch.is_empty():
						w._carry_amount = 0.0
						w._carry_type = ""
						var gid := -1
						if GameState.travelling_groups != null:
							gid = GameState.travelling_groups.launch_group(
								GameState, "porter", faction_id, [w],
								global_position, camp_pos, faction_id, batch, outpost_site_id, false)
						if gid < 0:
							w._porter_cargo = batch
							w._porter_returning = true
						_outpost_porter_cd = GameData.OUTPOST_PORTER_COOLDOWN
						break

	# Campfire Dusk & Hearth aura healing + organic ember flicker
	if building_type == "CAMPFIRE":
		if _visual_root != null and damage_stage < 3:
			var t_sec := float(Time.get_ticks_msec()) * 0.001
			var flicker := 1.0 + sin(t_sec * 13.0 + global_position.x) * 0.14 + cos(t_sec * 21.0) * 0.08
			var flame := _find_in_active_stage("FlameMesh") as MeshInstance3D
			if flame != null:
				var scale_f := 0.5 if damage_stage == 2 else 1.0
				flame.scale = Vector3(1.0 + (flicker - 1.0) * 0.4, flicker, 1.0 + (flicker - 1.0) * 0.4) * scale_f
			var c_light := _find_in_active_stage("CampfireLight") as OmniLight3D
			if c_light != null:
				var energy_base := 1.0 if damage_stage == 2 else 3.2
				c_light.light_energy = energy_base * flicker
		if damage_stage < 3 and GameState.current_phase == GameData.SchedulePhase.DUSK_HEARTH:
			_dusk_heal_timer += delta
			if _dusk_heal_timer >= DUSK_HEAL_INTERVAL:
				_dusk_heal_timer = 0.0
				var heal_amt := 5.0
				if Data.patron_of(faction_dict) == GameData.PatronGod.SOL_KAR:
					heal_amt = 8.5
				heal_amt *= PerkSystem.get_campfire_heal_mult(faction_dict)
				for u in GameState.get_faction_units(faction_id, true):
					if not u.is_arena_combatant and u.global_position.distance_to(global_position) <= 10.0 and float(u.get("_campfire_heal_cd")) <= 0.0:
						u._campfire_heal_cd = 1.95 * GameData.DAILY_INTERVAL_MULT
						u.heal(heal_amt)

	# Sleeping Hut natural reproduction at night
	if building_type == "SLEEPING_HUT" and damage_stage < 3 and GameState.current_phase == GameData.SchedulePhase.NIGHT_SLEEP:
		_repro_timer += delta
		if _repro_timer >= BIRTH_CHECK_INTERVAL:
			_repro_timer = 0.0
			_try_reproduce()

	# Watchtower defensive arrow fire
	if building_type == "WATCHTOWER" and damage_stage < 3 and not has_meta("capital_review_tier"):
		_watchtower_cd = maxf(0.0, _watchtower_cd - delta)
		_scan_cd -= delta
		if _watchtower_cd <= 0.0 and _scan_cd <= 0.0:
			_scan_cd = randf_range(0.18, 0.28)
			var tower_range: float = 22.0 + PerkSystem.get_watchtower_range_bonus(faction_dict)
			var target := _find_nearest_hostile(tower_range)
			if target != null:
				_fire_watchtower_arrow(target)
				_watchtower_cd = 1.65 / PerkSystem.get_watchtower_mult(faction_dict)


func crop_needs_work() -> bool:
	if building_type != "CROP_FIELD" or not is_constructed or is_destroyed:
		return false
	return crop_stage != Farming.CropStage.GROWING or (not crop_tended and crop_progress >= Farming.CROP_GROW_TIME * Farming.CROP_TEND_FRACTION)


func get_fishing_worker() -> Node:
	if _fishing_reservation_left > 0.0 and _can_reserve_fishing(_fishing_worker) and _fishing_worker._fishing_weir == self:
		return _fishing_worker
	return null


func _can_reserve_fishing(worker: Node) -> bool:
	return building_type == "RIVER_FISH_WEIR" and is_constructed and not is_destroyed \
		and is_instance_valid(worker) and worker.faction_id == faction_id and worker.role == GameData.Role.FORAGER \
		and not worker.is_child and not worker.is_leader and not worker.is_dead and not worker.is_wounded \
		and not worker.is_out_of_commission() and not worker.is_arena_combatant and not worker._is_warhorn_militia() \
		and worker._carry_amount <= 0.0 and GameState.current_phase == GameData.SchedulePhase.DAY_WORK


func try_reserve_fishing(worker: Node) -> bool:
	if not _can_reserve_fishing(worker):
		return false
	if is_instance_valid(worker._fishing_weir) and worker._fishing_weir != self:
		return false
	var owner := get_fishing_worker()
	if owner != null and owner != worker:
		return false
	var approach: Vector3 = worker.global_position
	if owner == null:
		_clear_fishing_reservation()
		_fishing_worker = worker
		worker._fishing_weir = self
	if owner == null or approach.distance_squared_to(_fishing_approach_position) >= 0.16:
		_fishing_approach_position = approach
		_fishing_reservation_left = FISH_RESERVATION_TIME
	return true


func work_fishing(worker: Node, amount: float) -> float:
	if worker == null or get_fishing_worker() != worker or GameState.is_paused:
		return 0.0
	_fishing_reservation_left = FISH_RESERVATION_TIME
	_fishing_progress += amount
	if _fishing_progress < FISH_CATCH_TIME:
		return 0.0
	_clear_fishing_reservation()
	var eco_script := load("res://scripts/entities/wildlife_ecology.gd")
	var season_mult: float = float(eco_script.seasonal_fish_yield_mult(GameState.day_count)) if eco_script != null else 1.0
	return snappedf(FISH_CATCH_YIELD * season_mult, 0.5)


func release_fishing_reservation(worker: Node) -> void:
	if worker == _fishing_worker:
		_clear_fishing_reservation()


func _tick_fishing_reservation(delta: float) -> void:
	if get_fishing_worker() == null:
		_clear_fishing_reservation()
		return
	_fishing_reservation_left -= delta
	if _fishing_reservation_left <= 0.0:
		_fishing_worker._fishing_retry_remaining = FISH_RETRY_DELAY
		_clear_fishing_reservation()


func _clear_fishing_reservation() -> void:
	if is_instance_valid(_fishing_worker) and _fishing_worker._fishing_weir == self:
		_fishing_worker._fishing_weir = null
	_fishing_worker = null
	_fishing_reservation_left = 0.0
	_fishing_progress = 0.0


func get_crop_worker() -> Node:
	if _crop_reservation_left > 0.0 and crop_needs_work() and _can_reserve_crop(_crop_worker):
		return _crop_worker
	return null


func try_reserve_crop(worker: Node) -> bool:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished or not crop_needs_work() or not _can_reserve_crop(worker):
		return false
	if is_instance_valid(worker._crop_field) and worker._crop_field != self:
		return false
	var owner := get_crop_worker()
	if owner != null and owner != worker:
		return false
	var pos: Vector3 = worker.global_position
	var approach := Vector2(pos.x, pos.z)
	if owner == null:
		_clear_crop_reservation()
		_crop_worker = worker
		worker._crop_field = self
	if owner == null or approach.distance_squared_to(_crop_approach_position) >= Farming.CROP_APPROACH_PROGRESS * Farming.CROP_APPROACH_PROGRESS:
		_crop_approach_position = approach
		_crop_reservation_left = Farming.CROP_RESERVATION_TIME
	return true


func release_crop_reservation(worker: Node) -> void:
	if worker == _crop_worker:
		_clear_crop_reservation()


func _can_reserve_crop(worker: Node) -> bool:
	return GameState.current_phase == GameData.SchedulePhase.DAY_WORK and is_instance_valid(worker) \
		and worker.is_inside_tree() and not worker.is_queued_for_deletion() and worker.faction_id == faction_id \
		and worker.role == GameData.Role.FARMER and worker._carry_amount <= 0.0 \
		and not (worker.is_dead or worker.is_wounded or worker.is_child or worker.is_leader or worker.is_caveman \
			or worker.is_arena_combatant or worker.is_out_of_commission() or worker._is_warhorn_militia())


func _tick_crop_reservation(delta: float) -> void:
	if _crop_reservation_left <= 0.0:
		return
	if get_crop_worker() == null:
		_clear_crop_reservation()
		return
	_crop_reservation_left -= delta
	if _crop_reservation_left <= 0.0:
		_clear_crop_reservation(true)


func _clear_crop_reservation(blocked: bool = false) -> void:
	var worker := _crop_worker
	_crop_worker = null
	_crop_reservation_left = 0.0
	if is_instance_valid(worker) and worker._crop_field == self:
		worker._crop_field = null
		if blocked:
			worker._crop_blocked_field = self
			worker._crop_retry_remaining = Farming.CROP_RETRY_DELAY
			worker._crop_wait = Farming.CropWait.BLOCKED


func work_crop(worker: Node, delta: float) -> float:
	if worker == null or get_crop_worker() != worker or not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return 0.0
	_crop_reservation_left = Farming.CROP_RESERVATION_TIME
	crop_work += maxf(0.0, delta)
	if crop_work < Farming.CROP_WORK_TIMES[crop_stage]:
		return 0.0
	crop_work = 0.0
	var harvested := 0.0
	match crop_stage:
		Farming.CropStage.EMPTY:
			crop_stage = Farming.CropStage.GROWING
		Farming.CropStage.GROWING:
			crop_tended = true
			_grow_crop(Farming.CROP_TEND_BOOST)
		Farming.CropStage.RIPE:
			harvested = (24.0 if crop_tended else 18.0) * PerkSystem.get_lodge_crop_yield_mult(GameState.factions.get(faction_id, {}))
			if faction_id == 0:
				harvested *= 1.0 + GameState.festival_buff("harvest", 0.25, 0.40)
			crop_stage = Farming.CropStage.EMPTY
			crop_progress = 0.0
			crop_tended = false
			GameState.award_xp(faction_id, 3.0, "Crop harvest")
	_clear_crop_reservation()
	_sync_crop_visual()
	return harvested


func _grow_crop(delta: float) -> void:
	var rain_mult: float = GameState.weather_system.get_crop_growth_mult() if GameState.weather_system != null else 1.0
	crop_progress = minf(Farming.CROP_GROW_TIME, crop_progress + delta * rain_mult)
	if crop_progress >= Farming.CROP_GROW_TIME:
		crop_stage = Farming.CropStage.RIPE
		crop_work = 0.0
	_sync_crop_visual()


func _sync_crop_visual() -> void:
	if building_type != "CROP_FIELD":
		return
	var crops := _find_in_active_stage("Crops") as Node3D
	if crops != null:
		crops.visible = is_constructed and crop_stage != Farming.CropStage.EMPTY
		crops.scale.y = lerpf(0.12, 1.0, crop_progress / Farming.CROP_GROW_TIME)


func get_herd() -> Array[Node]:
	var herd: Array[Node] = []
	if building_type not in ["ANIMAL_PEN", "SKY_ROOST"] or is_destroyed or not is_constructed or GameState.wildlife_container == null:
		return herd
	for animal in GameState.wildlife_container.get_children():
		if not animal.is_dead and animal.owner_faction == faction_id and animal.pen_position is Vector3 \
				and global_position.is_equal_approx(animal.pen_position):
			herd.append(animal)
	return herd


func _feed_and_breed() -> void:
	var herd := get_herd()
	var fed_adults := {}
	var trained_pairs := {}
	for animal in herd:
		var species: String = animal.animal_type
		if animal.rider_unit_id != 0 or not PenReview.contains(self,animal.global_position,0.0,species):
			continue
		if animal.is_trained_mount(faction_id) and animal.missed_rations < Farming.MISSED_RATION_LIMIT:
			if animal.deer_saddle_fitted or animal.boar_saddle_fitted:
				continue # already fed by native mount rations; not an available breeding adult
			var trained: Array = trained_pairs.get(species, [])
			trained.append(animal)
			trained_pairs[species] = trained
			continue
		if GameState.spend_resources(faction_id, {"food": Farming.FEED_COST}):
			if "--earthroot-husbandry-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review") and GameState.get_meta("earthroot_husbandry_review").pen==self:
				GameState.get_meta("earthroot_husbandry_review").note_pen_cost("feed",species,Farming.FEED_COST,animal.livestock_id)
			animal.feed_livestock()
			if animal.maturity_remaining <= 0.0 and not (animal.deer_saddle_fitted or animal.boar_saddle_fitted):
				fed_adults[species] = int(fed_adults.get(species, 0)) + 1
	# Rival herds grow only through RivalMounts, in detail and off camera.
	if building_type == "SKY_ROOST" or faction_id != 0:
		return
	var pen_cap: int = PenReview.capacity(self,faction_id)
	if herd.size() >= pen_cap:
		return
	# Already-fed adults can breed with trained adults that only need feeding for this pair.
	var candidates := fed_adults.duplicate()
	candidates.merge(trained_pairs)
	var breed_order:Array=candidates.keys()
	if "--earthroot-mixed-herd-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review"):
		var mixed:Variant=GameState.get_meta("earthroot_husbandry_review")
		if mixed.pen==self:breed_order=mixed.breeding_order(breed_order)
	for species: String in breed_order:
		var needs_feed := maxi(0, 2 - int(fed_adults.get(species, 0)))
		var cost := Farming.BREED_COST + float(needs_feed) * Farming.FEED_COST
		var trained: Array = trained_pairs.get(species, [])
		if trained.size() < needs_feed:
			continue
		if "--earthroot-provisions-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review"):
			var pilot:Variant=GameState.get_meta("earthroot_husbandry_review")
			if pilot.pen==self and not pilot.allow_optional_breeding(species,cost):continue
		if GameState.spend_resources(faction_id, {"food": cost}):
			if "--earthroot-husbandry-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review") and GameState.get_meta("earthroot_husbandry_review").pen==self:
				GameState.get_meta("earthroot_husbandry_review").note_pen_cost("breed_and_pair_feed",species,cost)
			for i in range(needs_feed):
				trained[i].feed_livestock()
			var offspring: Node = GameState.world_node._spawn_animal(species, global_position + Vector3(0.7, 0.0, 0.7))
			offspring.domesticate(faction_id, global_position, Farming.MATURITY_TIME)
			if faction_id == 0:
				GameState.push_log("A young %s was born in the Animal Pen." % offspring.animal_name, "success")
			break


func harvest_surplus_livestock() -> bool:
	if building_type != "ANIMAL_PEN" or not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return false
	if "--earthroot-mixed-herd-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review"):
		var mixed:Variant=GameState.get_meta("earthroot_husbandry_review")
		if mixed.pen==self and mixed.mixed_herd_enabled():
			var chosen:Node=mixed.surplus_candidate()
			if not mixed.harvest_requested or not is_instance_valid(chosen) or not mixed.hunt.register_pen_harvest(chosen,self):return false
			chosen.harvest_livestock()
			return true
	var adults := {}
	for animal in get_herd():
		if animal.maturity_remaining <= 0.0 and animal.rider_unit_id == 0 and animal.bonded_rider_id == 0 and not (animal.deer_saddle_fitted or animal.boar_saddle_fitted) \
				and PenReview.contains(self,animal.global_position):
			var species: String = animal.animal_type
			var stock: Array = adults.get(species, [])
			stock.append(animal)
			adults[species] = stock
			if stock.size() >= 3:
				if "--earthroot-husbandry-review" in OS.get_cmdline_user_args() and GameState.has_meta("earthroot_husbandry_review"):
					var pilot:Variant=GameState.get_meta("earthroot_husbandry_review")
					if pilot.harvest_requested and pilot.pen==self:
						if species!=pilot.species:continue
						if not pilot.hunt.register_pen_harvest(animal,self):return false
				animal.harvest_livestock()
				return true
	return false


func _try_reproduce() -> void:
	if not GameState.factions.has(faction_id):
		return
	var fdata: Dictionary = GameState.factions[faction_id]
	var units := GameState.get_faction_units(faction_id, true)
	var cap := mini(GameState.get_housing_capacity(faction_id), GameState.get_max_population_cap(faction_id))
	if units.size() >= cap:
		return
	var required_food := GameState.get_daily_food_cost(faction_id) + ColonyUpkeep.CIVILIAN_FOOD + BIRTH_FOOD_COST
	if float(fdata["resources"]["food"]) < required_food:
		return

	var males := []
	var females := []
	for u in units:
		if not u.is_child:
			if u.gender == GameData.Gender.MALE:
				males.append(u)
			else:
				females.append(u)

	if males.is_empty() or females.is_empty():
		return

	var dad: Node = males[randi() % males.size()]
	var mom: Node = females[randi() % females.size()]
	var repro_mult := (float(GameData.LINEAGE_DATA[dad.lineage]["repro_mult"]) + float(GameData.LINEAGE_DATA[mom.lineage]["repro_mult"])) * 0.5
	if Data.patron_of(fdata) == GameData.PatronGod.GAIA_MAR:
		repro_mult *= 1.35
	repro_mult *= PerkSystem.get_repro_chance_mult(fdata)

	var chance := clampf(0.28 * repro_mult, 0.10, 0.85)
	if randf() <= chance:
		var child_lineage: int = dad.lineage if randf() < 0.5 else mom.lineage
		var child_gender: int = GameData.Gender.MALE if randf() < 0.5 else GameData.Gender.FEMALE
		var fc = GameState.faction_controllers.get(faction_id)
		if fc != null and fc.has_method("spawn_colonist"):
			var spawn_pos := global_position + Vector3(randf_range(-2.2, 2.2), 0.0, randf_range(-2.2, 2.2))
			var child = fc.spawn_colonist(spawn_pos, child_lineage, child_gender, GameData.Role.FORAGER, false, true)
			if child != null:
				GameState.spend_resources(faction_id, {"food": BIRTH_FOOD_COST})
				child.base_hp_stat = clampf(((float(dad.base_hp_stat) + float(mom.base_hp_stat)) * 0.5) * randf_range(0.94, 1.06), 80.0, 145.0)
				child.base_melee_stat = clampf(((float(dad.base_melee_stat) + float(mom.base_melee_stat)) * 0.5) * randf_range(0.94, 1.06), 8.0, 22.0)
				child.base_ranged_stat = clampf(((float(dad.base_ranged_stat) + float(mom.base_ranged_stat)) * 0.5) * randf_range(0.94, 1.06), 8.0, 21.0)
				GameState.apply_recruit_perks(faction_id, child)
				GameState.award_xp(faction_id, 3.0, "Birth")
			if faction_id == 0 and child != null:
				GameState.push_log("New birth in your tribe! %s (%s) was born in a Sleeping Hut." % [child.unit_name, GameData.LINEAGE_DATA[child_lineage]["short_name"]], "success")


func _find_nearest_hostile(max_range: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_range
	var unit_candidates: Array = []
	if GameState.spatial_index.is_populated():
		unit_candidates = GameState.spatial_index.query_units_in_radius(global_position, max_range)
	elif GameState.units_container != null:
		unit_candidates = GameState.units_container.get_children()
	for u in unit_candidates:
		if not is_instance_valid(u) or u.get("is_dead") == true:
			continue
		if ArenaRules.is_in_bout(u):
			continue
		if not GameState.is_hostile(faction_id, int(u.get("faction_id"))):
			continue
		var u3d := u as Node3D
		if u3d == null:
			continue
		var d := global_position.distance_to(u3d.global_position)
		if d < best_d:
			best_d = d
			best = u3d
	var wild_candidates: Array = []
	if GameState.spatial_index.is_populated():
		wild_candidates = GameState.spatial_index.query_wildlife_in_radius(global_position, max_range)
	elif GameState.wildlife_container != null:
		wild_candidates = GameState.wildlife_container.get_children()
	if true:
		for w in wild_candidates:
			if not UnitAIRoutines.is_wildlife_hostile_to_faction(w, faction_id):
				continue
			var w3d := w as Node3D
			if w3d == null:
				continue
			var d := global_position.distance_to(w3d.global_position)
			if d < best_d:
				best_d = d
				best = w3d
	return best


func _fire_watchtower_arrow(target: Node3D) -> void:
	if GameState.projectiles_container == null:
		return
	var dmg := 20.0
	if GameState.has_tenet(faction_id, "ANCESTRAL_STONE"):
		dmg *= 1.25
	dmg *= PerkSystem.get_watchtower_mult(GameState.factions.get(faction_id, {}))
	var origin := global_position + Vector3(0.0, 4.2, 0.0)
	var stage := _get_active_stage_node()
	if stage != null:
		var marker := stage.find_child("ArrowOrigin*", true, false) as Node3D
		if marker != null and marker.global_position.y - global_position.y >= 1.0:
			origin = marker.global_position
	var aim: Vector3 = target.global_position + Vector3(0.0, 1.0, 0.0)
	if target.has_method("projectile_hit_center"):
		aim = target.projectile_hit_center()
	elif target.airborne:
		aim = target.projectile_aim_point()
	var tier := 1
	if GameState.factions.has(faction_id):
		tier = int(GameState.factions[faction_id].get("tech_tier", 1))
	Projectile3D.spawn(self, faction_id, origin, aim, dmg, 30.0, "ARROW", tier, false)
	var sm: Node = GameState.get_node_or_null("/root/SoundManager")
	if sm != null:
		sm.play_sfx_3d("bow_release", origin, 0.08, -1.5)


func recalculate_max_hp(preserve_ratio: bool = true) -> void:
	if is_destroyed:
		return
	var b_info: Dictionary = GameData.BUILDINGS.get(building_type, GameData.BUILDINGS["CAMPFIRE"])
	var hp_mult := 1.0
	var faction_dict: Dictionary = GameState.factions.get(faction_id, {})
	if Data.patron_of(faction_dict) == GameData.PatronGod.KRAG_UL:
		hp_mult = 1.25
	hp_mult *= PerkSystem.get_building_hp_mult(faction_dict)
	var new_max: float = float(b_info["max_hp"]) * hp_mult
	if is_equal_approx(new_max, max_hp):
		return
	var ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	max_hp = new_max
	if preserve_ratio:
		hp = clampf(max_hp * ratio, 0.0, max_hp)
	else:
		hp = clampf(hp, 0.0, max_hp)
	sync_visual_from_state()


func restore_snapshot(snapshot: Dictionary) -> void:
	_clear_crop_reservation()
	_clear_fishing_reservation()
	_pen_restoring=true
	pen_review_columns=int(snapshot.get("pen_review_columns",0))
	pen_review_rows=int(snapshot.get("pen_review_rows",0))
	pen_review_gate_open=snapshot.get("pen_review_gate_open",false)==true
	setup(snapshot["building_type"], int(snapshot["faction_id"]), snapshot["pos"], float(snapshot["rot_y"]), snapshot["is_constructed"])
	_pen_restoring=false
	build_progress = clampf(float(snapshot["build_progress"]), 0.0, build_time)
	hp = clampf(float(snapshot["hp"]), 0.0, max_hp)
	crop_stage = int(snapshot.get("crop_stage", Farming.CropStage.EMPTY))
	crop_progress = float(snapshot.get("crop_progress", 0.0))
	crop_work = float(snapshot.get("crop_work", 0.0))
	crop_tended = snapshot.get("crop_tended") == true
	_pen_clock = float(snapshot.get("pen_clock", 0.0))
	review_preferred_breed_species=str(snapshot.get("review_preferred_breed_species","")) if building_type=="ANIMAL_PEN" and faction_id==0 else ""
	if has_meta("review_raid_pit"):remove_meta("review_raid_pit")
	if "--earthroot-raid-loot-review" in OS.get_cmdline_user_args() and building_type=="STORAGE_PIT" and snapshot.has("review_raid_pit"):set_meta("review_raid_pit",str(snapshot.review_raid_pit))
	outpost_site_id = str(snapshot.get("outpost_site_id", ""))
	outpost_storage.clear()
	var saved_storage: Variant = snapshot.get("outpost_storage", {})
	if typeof(saved_storage) == TYPE_DICTIONARY:
		for rk in (saved_storage as Dictionary):
			var amt := maxf(0.0, float((saved_storage as Dictionary)[rk]))
			if amt > 0.0:
				outpost_storage[str(rk)] = amt
	if snapshot.get("is_persistent_ruin") == true:
		convert_to_persistent_ruin(str(snapshot.get("settlement_id", "")))
		hp = clampf(float(snapshot["hp"]), 1.0, max_hp)
	elif hp <= 0.0:
		is_destroyed = true
		damage_stage = 3
		_sync_nav_obstacle()
		if _index_registered:
			_index_registered = false
			GameState.spatial_index.unregister_building(self)
		_disable_collision()
		if _status_bar_mesh != null:
			_status_bar_mesh.visible = false
		_sink_timer = 8.0
	sync_visual_from_state()


func serialize() -> Dictionary:
	var snapshot := {
		"building_type": building_type,
		"faction_id": faction_id,
		"pos": [global_position.x, global_position.y, global_position.z],
		"rot_y": rotation.y,
		"is_constructed": is_constructed,
		"build_progress": build_progress,
		"hp": hp,
	}
	if building_type=="STORAGE_PIT" and has_meta("review_raid_pit") and "--earthroot-raid-loot-review" in OS.get_cmdline_user_args():snapshot["review_raid_pit"]=str(get_meta("review_raid_pit"))
	if is_persistent_ruin:
		snapshot["is_persistent_ruin"] = true
		snapshot["settlement_id"] = settlement_id
	if building_type == "CROP_FIELD":
		snapshot.merge({"crop_stage": crop_stage, "crop_progress": crop_progress, "crop_work": crop_work, "crop_tended": crop_tended})
	elif building_type in ["ANIMAL_PEN", "SKY_ROOST"]:
		snapshot["pen_clock"] = _pen_clock
		if building_type=="ANIMAL_PEN" and faction_id==0 and pen_review_columns in [1,2] and pen_review_rows in [1,2]:
			snapshot.merge({"pen_review_columns":pen_review_columns,"pen_review_rows":pen_review_rows,"pen_review_gate_open":pen_review_gate_open})
		if building_type=="ANIMAL_PEN" and faction_id==0 and review_preferred_breed_species in ["DEER","BOAR"]:
			snapshot["review_preferred_breed_species"]=review_preferred_breed_species
	elif building_type == "OUTPOST":
		snapshot["outpost_site_id"] = outpost_site_id
		snapshot["outpost_storage"] = outpost_storage.duplicate(true)
	return snapshot
