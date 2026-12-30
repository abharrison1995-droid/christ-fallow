extends "res://scripts/entities/skinned_tribesman_trial.gd"

const EquipmentArt = preload("res://scripts/entities/equipment_art.gd")

const ChiefFit = preload("res://scripts/entities/normal_chief_fit.gd")
const BowPose = preload("res://scripts/entities/hunting_bow_pose.gd")
const Data = preload("res://scripts/core/game_data.gd")
const WeaponGeometry = preload("res://scripts/entities/weapon_geometry.gd")
const CaveArt = preload("res://scripts/entities/cave_art.gd")
const ShieldArt = preload("res://scripts/entities/shield_art.gd")
const PILOT_FLAG := "--crag-born-trial"
const BODIES := "res://assets/models/characters/lineages"
const REGIONAL_BODIES := "res://assets/models/characters/regional"
const UNIFORM_BODIES := "res://assets/models/characters/uniform"
const UNIFORM_NODE := "TribalUniform"
const GA_MOVES_PATH := "res://assets/models/characters/moves/ga_living_and_combat_clips.glb"
const V2_MOVES_PATH := "res://assets/models/characters/moves/tribesman_v2_moves.glb"
const KIT_TO_REGION_SLUG := {
	"hearth_weave": "awakening_valley", "meadow_hide": "awakening_valley", "river_clay": "awakening_valley", "split_antler": "awakening_valley",
	"barkwrap": "sunbough_forest", "feather_stitch": "sunbough_forest", "leaf_fringe": "sunbough_forest", "sun_ochre": "sunbough_forest",
	"mud_stripe": "reedwater_shore", "net_stitch": "reedwater_shore", "rush_weave": "reedwater_shore", "shell_cord": "reedwater_shore",
	"fleece_wrap": "earthroot_highlands", "flint_clasp": "earthroot_highlands", "ochre_seam": "earthroot_highlands", "stone_beads": "earthroot_highlands",
	"chert_flakes": "splitstone_canyon", "ember_beads": "splitstone_canyon", "ochre_lines": "splitstone_canyon", "rim_cloak": "splitstone_canyon",
	"bone_toggles": "crown_peaks", "grey_pelt": "crown_peaks", "white_stitch": "crown_peaks", "wind_wrap": "crown_peaks",
	"ash_dust": "embercrest_badlands", "obsidian_cord": "embercrest_badlands", "red_hide": "embercrest_badlands", "tusk_toggle": "embercrest_badlands",
	"bog_hide": "siltfen_marsh", "reed_cloak": "siltfen_marsh", "shell_scale": "siltfen_marsh", "silt_paint": "siltfen_marsh",
}
const LINEAGE_KEYS := {
	GameData.Lineage.CRAG_BORN: "crag_born",
	GameData.Lineage.GOLIATH: "goliath",
	GameData.Lineage.SWIFT_KIN: "swift_kin",
	GameData.Lineage.STALKER: "stalker",
	GameData.Lineage.ASH_WALKER: "ash_walker",
	GameData.Lineage.FEN_TIDAL: "fen_tidal",
	GameData.Lineage.CAVEMAN: "caveman",
	GameData.Lineage.PEAKSMEN: "peaksmen",
}
const GEAR := "res://assets/models/gear"
const CHILD_SCALE := 0.68
const GRIP_R := Vector3(-0.012, -0.054, -0.006)
const GRIP_L := Vector3(0.012, -0.054, -0.006)
const ROLE_MOVES := "res://assets/models/characters/moves"
const COMBAT_CLIPS := {
	"KNIFE_RAIDER": &"KnifeSlash", "ARCHER": &"BowRelease",
	"BRUTE": &"ClubSmash", "JAVELINEER": &"JavelinCast", "SLINGER": &"JavelinCast",
}
const SPECIALIST_CLIPS := {
	"HUNTER": [&"combat", &"BowRelease"], "SHAMAN": [&"specialist", &"ShamanCast"],
	"LEADER": [&"leader", &"LeaderCleave"],
}
const WORKFORCE_KITS := ["HUNTER", "LUMBERJACK", "STONEKNAPPER", "BUILDER_CRAFTER", "SHAMAN", "TRAINEE"]
const WEAPON_MOUNT_TRANSFORMS := {
	"GREAT_SPEAR": {
		"offset": GRIP_R, "rot": Vector3(0.4448, 0.4657, -2.3273),
		"offhand_offset": GRIP_L, "offhand_rot": Vector3(-0.70, 0.0, 0.0),
	},
	"STONE_SPEAR": {
		"offset": GRIP_R, "rot": Vector3(-2.20, 0.0, 0.0),
		"offhand_offset": GRIP_L, "offhand_rot": Vector3(-0.70, 0.0, 0.0),
	},
	"FLINT_DIRK": {
		"offset": GRIP_R, "rot": Vector3(-2.40, 0.0, 0.20),
		"offhand_offset": GRIP_L, "offhand_rot": Vector3(-2.40, 0.0, -0.20),
	},
	"HUNTING_BOW": {
		"offset": GRIP_R, "rot": Vector3(-1.45, 0.0, 0.0),
		"offhand_offset": GRIP_L, "offhand_rot": Vector3(-0.20, 0.14, -0.26),
	},
	"WAR_CLUB": {
		"offset": GRIP_R, "rot": Vector3(-1.92, 0.0, 0.0),
	},
	"DEEP_SHIV": {
		"offset": GRIP_R, "rot": Vector3(-2.35, 0.0, 0.14),
	},
	"GLOOM_CLUB": {
		"offset": GRIP_R, "rot": Vector3(-1.86, 0.0, 0.06),
	},
	"OBSIDIAN_CLEAVER": {
		"offset": GRIP_R, "rot": Vector3(-1.92, 0.0, 0.0),
	},
	"BARBED_JAVELIN": {
		"offset": GRIP_R, "rot": Vector3(-0.0545, -1.1120, 2.6586),
		"offhand_offset": GRIP_L, "offhand_rot": Vector3(-0.70, 0.0, 0.0),
	},
	"RAWHIDE_SLING": {
		"offset": GRIP_R, "rot": Vector3.ZERO,
	},
}
const KIT_ITEMS := {
	"KNIFE_RAIDER": [
		["Hand.R", "Weapon", "knife_raider/dirk", GRIP_R, Vector3(-0.47, 0, 0.22)],
		["Hand.L", "Offhand", "knife_raider/dirk", GRIP_L, Vector3(-0.48, 0, -0.22)],
		["Chest", "Back", "knife_raider/sheaths", Vector3(0, 0, 0.22), Vector3.ZERO],
	],
	"ARCHER": [
		["Hand.R", "Weapon", "archer/arrow", GRIP_R, Vector3(-1.45, 0, 0)],
		["Hand.L", "Offhand", "archer/bow", GRIP_L, Vector3(-0.20, 0.14, -0.26)],
		["Chest", "Back", "archer/quiver", Vector3(0, 0, 0.23), Vector3.ZERO],
	],
	"BRUTE": [
		["Hand.R", "Weapon", "brute/flint_maul", GRIP_R, Vector3(-0.40, 0, 0.34)],
		["Chest", "Back", "brute/trophy_rack", Vector3(0, 0, 0.21), Vector3.ZERO],
	],
	"JAVELINEER": [
		["Hand.R", "Weapon", "javelineer/barbed_javelin", GRIP_R, Vector3(-0.78, 0, 0.21)],
		["Hand.L", "Offhand", "spearman/hide_buckler", GRIP_L, Vector3(-0.70, 0, 0)],
		["Chest", "Back", "javelineer/javelin_bundle", Vector3(0, 0.04, 0.26), Vector3.ZERO],
	],
	"SLINGER": [
		["Hand.R", "Weapon", "slinger/sling_rawhide", GRIP_R, Vector3.ZERO],
		["Hips", "Pouch", "slinger/sling_pouch", Vector3.ZERO, Vector3.ZERO],
	],
	"HUNTER": [
		["Hand.R", "Weapon", "archer/arrow", GRIP_R, Vector3(-1.45, 0, 0)],
		["Hand.L", "Offhand", "archer/bow", GRIP_L, Vector3(-0.26, 0.14, -0.26)],
		["Chest", "Back", "archer/quiver", Vector3(0, 0, 0.23), Vector3.ZERO],
		["Chest", "Chestwear", "hunter/pelt_capelet", Vector3.ZERO, Vector3.ZERO],
	],
	"LUMBERJACK": [
		["Hand.R", "Weapon", "lumberjack/axe", GRIP_R, Vector3(-0.45, 0, 0.26)],
		["Chest", "Back", "lumberjack/timber_pack", Vector3(0, 0, 0.27), Vector3.ZERO],
	],
	"STONEKNAPPER": [
		["Hand.R", "Weapon", "stoneknapper/pick", GRIP_R, Vector3(-0.39, 0, 0.26)],
		["Chest", "Back", "stoneknapper/stone_satchel", Vector3(0, -0.09, 0.24), Vector3.ZERO],
	],
	"BUILDER_CRAFTER": [
		["Hand.R", "Weapon", "builder_crafter/mallet", GRIP_R, Vector3(-0.38, 0, 0.20)],
		["Hand.L", "Offhand", "builder_crafter/adze", GRIP_L, Vector3(-0.35, 0, -0.27)],
		["Chest", "Back", "lumberjack/timber_pack", Vector3(0, -0.07, 0.26), Vector3(0, 0, 0.41)],
	],
	"SHAMAN": [
		["Hand.R", "Weapon", "shaman/spirit_staff", GRIP_R, Vector3(-0.32, 0, 0.22)],
		["Hand.L", "Offhand", "shaman/ritual_charm", GRIP_L, Vector3(-0.34, 0, -0.24)],
		["Chest", "Chestwear", "caveman/trophy_pelt", Vector3.ZERO, Vector3.ZERO],
	],
	"TRAINEE": [
		["Hand.R", "Weapon", "trainee/sparring_spear", GRIP_R, Vector3(-0.51, 0, 0.24)],
		["Hand.L", "Offhand", "spearman/hide_buckler", GRIP_L, Vector3(-0.60, 0, 0)],
		["Chest", "Chestwear", "forager/workwear", Vector3.ZERO, Vector3.ZERO],
	],
	"LEADER": [
		["Hand.R", "Weapon", "leader/great_spear", GRIP_R, Vector3(-0.37, 0, 0.23)],
		["Hand.L", "Offhand", "spearman/hide_buckler", GRIP_L, Vector3(-0.70, 0, 0)],
		["Chest", "Cape", "leader/split_mantle", Vector3(0, 0.05, 0.206), Vector3.ZERO],
		["Chest", "Back", "javelineer/javelin_bundle", Vector3(0.06, 0.05, 0.272), Vector3(0, 0, -0.18)],
		["Head", "Crown", "leader/bone_crown", Vector3(0, 0.177, 0.005), Vector3.ZERO],
	],
	"FLINTMASK_SCOUT": [
		["Hand.R", "Weapon", "flintmask_scout/hooked_club", GRIP_R, Vector3(-0.40, 0, 0.30)],
		["Chest", "Chestwear", "caveman/trophy_pelt", Vector3.ZERO, Vector3.ZERO],
	],
}

static var _move_libraries := {}
static var _base_clips_cache: Dictionary = {}
static var _scene_cache: Dictionary = {}
# Only isolated QA sessions opt in. Preserve original resource paths and cache keys.
static var _review_gear: Dictionary = {}
static var _review_pending := not OS.get_environment("CHRIST_FALLOW_QA_APPDATA").is_empty()
static var _scene_requests: Dictionary = {} # path -> true while a background load runs
static var _warmed_regional_bodies: Dictionary = {}
static var _gear_warmed := false
## The shared uniform approach (C0, Job 10). The review captures and verifiers switch it.
static var uniform_approach: String = Data.UNIFORM_APPROACH
var _held_bow: Node3D
var _held_arrow: Node3D
var _bow_rest := Transform3D.IDENTITY
var _arrow_rest := Transform3D.IDENTITY
var _bow_was_posed := false
var _armor: Node3D
var _tier_surfaces: Array[ShaderMaterial] = []
var _faction_color: Color = Color.WHITE
var _class_key: String = ""
var _equipped_weapon_id: String = ""
var _equipped_armor_id: String = ""
var _extra_gear: Dictionary = {}
var _force_obsidian_weapon: bool = false
## The tribal attire this rig wears, or "" when it wears its own clothes.
var _attire: String = ""
var normal_pilot := false
var roster_set := ""
var _normal_key := ""
var _normal_source: Mesh
var _normal_layers: PackedByteArray
var _normal_body: MeshInstance3D
var _normal_near: Mesh
var _normal_far: Mesh
var _normal_is_far := false
static var _lod_frame := -1
static var _lod_cam: Camera3D = null
static var _lod_ortho := false
static var _lod_cam_pos := Vector3.ZERO
# Preserve the leader's unmerged material colour for the camera-space arms.
var arm_skin := Color.TRANSPARENT
var _release_rotations := [{}, {}]
var _knife_wrist := [null, null]
var _return_age := [0.0, 0.0]
var last_solid_wrist_world: Array[Vector3] = [Vector3.INF, Vector3.INF]
var last_solid_wrist_tick := PackedInt64Array([-1, -1])
## The unit's own skin tone and face preset (C2, Job 13) as UnitLook.key() names them, or "" for the lineage look.
var look_key: String = ""


static func supports_lineage(lineage: int) -> bool:
	return LINEAGE_KEYS.has(lineage)


static func supports_kit(class_key: String, is_child: bool) -> bool:
	return class_key == "FORAGER" or (not is_child and (class_key in ["SPEARMAN", "CAVEMAN"] or KIT_ITEMS.has(class_key)))


## Scene files that setup_kit() and equip_gear() load for one rig, so callers can load them early.
static func rig_scene_paths(lineage: int, variant: String, class_key: String,
		weapon_id: String = "", armor_id: String = "", attire: String = "") -> PackedStringArray:
	var out := PackedStringArray()
	if not supports_lineage(lineage):
		return out
	var key: String = LINEAGE_KEYS[lineage]
	if class_key == GameData.FLINTMASK_SCOUT:
		out.append("res://assets/models/characters/archetypes/flintmask_scout.glb")
	else:
		out.append("%s/%s/%s_%s.glb" % [BODIES, key, key, variant])
		var candidate := _roster_path(key, variant, class_key)
		if not candidate.is_empty() and ResourceLoader.exists(candidate, "PackedScene"):
			out.append(candidate)
		if uniform_palette(attire, variant).has("Mat_UniformTunic"):
			out.append(uniform_garment_path(variant))
	var gear: Array = []
	if KIT_ITEMS.has(class_key):
		for item in KIT_ITEMS[class_key]:
			gear.append(item[2])
		if COMBAT_CLIPS.has(class_key):
			gear.append("spearman/bone_guard")
			out.append("%s/combat.glb" % ROLE_MOVES)
		elif SPECIALIST_CLIPS.has(class_key):
			out.append("%s/%s.glb" % [ROLE_MOVES, SPECIALIST_CLIPS[class_key][0]])
	elif class_key == "CAVEMAN":
		gear.append_array(["caveman/bone_club", "caveman/trophy_pelt"])
	elif class_key == "SPEARMAN":
		gear.append_array(["spearman/spear", "spearman/hide_buckler", "spearman/bone_guard"])
	else:
		gear.append_array(["forager/flint_sickle", "forager/reed_basket", "forager/workwear"])
	for item in gear:
		out.append("%s/%s.glb" % [GEAR, item])
	if GameData.WEAPON_DEFS.has(weapon_id):
		var wdef: Dictionary = GameData.WEAPON_DEFS[weapon_id]
		for field in ["glb_path", "offhand_glb"]:
			var path: String = str(wdef.get(field, ""))
			if path != "":
				out.append(path)
	if GameData.ARMOR_DEFS.has(armor_id):
		var a_path: String = str((GameData.ARMOR_DEFS[armor_id] as Dictionary).get("glb_path", ""))
		if a_path != "":
			out.append(a_path)
	return out


## Starts background loads for scenes not loaded yet. Returns how many started.
## Merges every kit and equipment mesh while a campaign loads. The first use of one reads it back from the GPU, which
## costs up to 30 ms a mesh when it happens during play.
static func warm_gear() -> void:
	if _gear_warmed:
		return
	_gear_warmed = true
	var held := {}
	var worn := {}
	for kit: Array in KIT_ITEMS.values():
		for item: Array in kit:
			(held if item[1] in ["Weapon", "Offhand"] else worn)["%s/%s.glb" % [GEAR, item[2]]] = true
	held["%s/caveman/bone_club.glb" % GEAR] = true
	for weapon: Dictionary in GameData.WEAPON_DEFS.values():
		held[str(weapon.get("glb_path", ""))] = true
		held[str(weapon.get("offhand_glb", ""))] = true
	for offhand: Dictionary in GameData.OFFHAND_DEFS.values():
		held[str(offhand.get("glb_path", ""))] = true
	for catalog: Dictionary in [GameData.ARMOR_DEFS, GameData.HEAD_DEFS, GameData.LEGS_DEFS, GameData.FEET_DEFS]:
		for armor: Dictionary in catalog.values():
			worn[str(armor.get("glb_path", ""))] = true
	for group: Dictionary in [held, worn]:
		group.erase("")
		for path: String in group:
			var model := _instantiate_model(path)
			if model == null:
				continue
			for node in model.find_children("*", "MeshInstance3D", true, false):
				var instance := node as MeshInstance3D
				if instance.mesh != null and not instance.material_override is StandardMaterial3D:
					_cached_geometry(instance, instance.mesh, is_same(group, held), false)
			model.free()
	for variant: String in ["broad", "braided"]:
		var garment := _instantiate_model(uniform_garment_path(variant))
		if garment == null:
			continue
		for node in garment.find_children("*", "MeshInstance3D", true, false):
			var instance := node as MeshInstance3D
			if instance.mesh != null:
				_cached_geometry(instance, instance.mesh, false, true)
		garment.free()


static func request_scenes(paths: PackedStringArray) -> int:
	var started := 0
	for path in paths:
		if path.is_empty() or _scene_cache.has(path) or _scene_requests.has(path) or ResourceLoader.has_cached(path):
			continue
		if not ResourceLoader.exists(path, "PackedScene"):
			continue
		if ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
			_scene_requests[path] = true
			started += 1
	return started


## Merge regional body surfaces while the campaign loads. Fetching source arrays from the GPU
## on the first live rig creation otherwise stalls the same frame as streaming the member.
static func warm_regional_bodies(mesh_factory: Node, paths: Dictionary, trim_color: Color) -> void:
	for path: String in paths:
		if _warmed_regional_bodies.has(path):
			continue
		var model := _instantiate_model(path)
		if model == null:
			continue
		# Keep the overrides alive while the renderer releases the temporary mesh instances.
		var materials := merge_and_apply_materials(mesh_factory, model, trim_color, false, true)
		model.free()
		materials.clear()
		_warmed_regional_bodies[path] = true


static func has_scene_requests() -> bool:
	return not _scene_requests.is_empty()


static func scene_requests_pending(paths: PackedStringArray) -> bool:
	for path: String in paths:
		if _scene_requests.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return true
	return false


## Moves finished background loads into the scene cache without waiting on the rest.
static func poll_scene_requests() -> void:
	for path: String in _scene_requests.keys():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_scene_requests.erase(path)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var scene := ResourceLoader.load_threaded_get(path) as PackedScene
			if scene != null:
				_scene_cache[path] = scene


## A chosen adult body (the Chieftain's, from Create Your Chieftain) wins when it fits the gender.
static func select_body_variant(gender: int, is_child: bool, unit_id: int, chosen: String = "") -> String:
	var male := gender == GameData.Gender.MALE
	if is_child:
		return "boy" if male else "child"
	if chosen in (["broad", "cropped"] if male else ["braided", "twin_knots"]):
		return chosen
	# Use the second ID bit so alternating male and female spawns can both vary.
	if (unit_id & 2) != 0:
		return "cropped" if male else "twin_knots"
	return "broad" if male else "braided"


static func curated_body_path(outfit_id: String, gender: int, is_child: bool) -> String:
	var suffix := "child" if is_child else ("woman" if gender == GameData.Gender.FEMALE else "man")
	if outfit_id in ["deeproot", "gloomcap"]:
		var cave_path := "res://assets/models/cave/deep_dwellers/%s_%s.glb" % [outfit_id, suffix]
		return cave_path if ResourceLoader.exists(cave_path, "PackedScene") else ""
	var path := "%s/curated/%s_%s.glb" % [REGIONAL_BODIES, outfit_id, suffix]
	return path if not outfit_id.is_empty() and ResourceLoader.exists(path, "PackedScene") else ""


func sync_village_adornments(mesh_factory: Node, fringe_key: String, elder: bool, shaman: bool,
		can_hold_staff: bool) -> void:
	var fringe := fringe_key + "_fringe" if not fringe_key.is_empty() else ""
	var medal := "elder_rank_medallion" if elder and not shaman else ""
	var staff := "elder_staff" if elder and not shaman and can_hold_staff else ""
	_sync_curated_prop(mesh_factory, "Fringe", "Chest", fringe, Vector3(0.0, 0.0, -0.038))
	_sync_curated_prop(mesh_factory, "ElderMedallion", "Chest", medal, Vector3(0.0, -0.14, -0.155), 0.58)
	_sync_curated_prop(mesh_factory, "ElderStaff", "Hand.L", staff, GRIP_L, 0.78,
		Basis.from_euler(WEAPON_MOUNT_TRANSFORMS["GREAT_SPEAR"]["rot"]))


func sync_child_toy(mesh_factory: Node, activity: String, seed_value: int) -> void:
	var toy := ""
	if activity == "CHILD_PLAY":
		toy = "child_hide_ball" if seed_value % 2 == 0 else "child_rag_doll"
	_sync_curated_prop(mesh_factory, "ChildToy", "Hand.R", toy, GRIP_R,
		1.0, Basis(Vector3.RIGHT, -PI / 2.0) if toy == "child_rag_doll" else Basis.IDENTITY)


func sync_profession_gear(mesh_factory: Node, tier: int, consecrated: bool, appearance_seed: int,
		combat_weapon: String) -> void:
	if _skeleton == null or _class_key == "LEADER":
		return
	var chestwear := _class_key == "HUNTER"
	if not chestwear and not combat_weapon in ["UNARMED", "__KEEP__"]:
		return
	var item := ""
	var fallback := ""
	var slot := "Weapon"
	var bone := "Hand.R"
	var offset := GRIP_R
	var pose := Basis.IDENTITY
	match _class_key:
		"FORAGER":
			item = "sickle_worn" if tier == 1 else ("flint_sickle_t2" if tier == 2 else "sickle_repaired")
			fallback = "forager/flint_sickle"
			pose = Basis(Vector3.RIGHT, -0.58) * Basis(Vector3.BACK, 0.56)
		"LUMBERJACK":
			item = "axe_worn" if tier == 1 else "axe_repaired"
			fallback = "lumberjack/axe"
			pose = Basis.from_euler(Vector3(-0.45, 0.0, 0.26))
		"STONEKNAPPER":
			item = "pick_worn" if tier == 1 else "pick_repaired"
			fallback = "stoneknapper/pick"
			pose = Basis.from_euler(Vector3(-0.39, 0.0, 0.26))
		"HUNTER":
			item = "pelt_capelet_t2" if tier >= 2 else ""
			fallback = "hunter/pelt_capelet"
			slot = "Chestwear"
			bone = "Chest"
			offset = Vector3.ZERO
		"TRAINEE":
			item = "sparring_spear_t%d" % tier if tier >= 2 else ""
			fallback = "trainee/sparring_spear"
			pose = Basis.from_euler(Vector3(-0.51, 0.0, 0.24))
		"SHAMAN":
			if consecrated:
				return
			item = "spirit_staff_t2" if tier >= 2 else ""
			fallback = "shaman/spirit_staff"
			pose = Basis.from_euler(Vector3(-0.32, 0.0, 0.22))
		_:
			return
	var id := fallback if item.is_empty() else "seasonal/" + item
	if _sync_gear_piece(mesh_factory, slot, bone, id, "%s/%s.glb" % [GEAR, id], offset, pose, Color.WHITE, slot == "Weapon"):
		_rebuild_body_material_list()
	if _class_key == "TRAINEE" and appearance_seed % 5 == 0:
		var mask := "res://assets/models/environment/settlement/practice_mask.glb"
		if _sync_gear_piece(mesh_factory, "PracticeMask", "Hips", "practice_mask", mask,
				Vector3(0.20, -0.07, 0.14), Basis(Vector3.UP, PI), Color.WHITE, false):
			_rebuild_body_material_list()


func _sync_curated_prop(mesh_factory: Node, slot: String, bone: String, id: String,
		offset: Vector3, mesh_scale: float = 1.0, pose: Basis = Basis.IDENTITY) -> void:
	var path := "%s/curated/%s.glb" % [GEAR, id] if not id.is_empty() else ""
	if _sync_gear_piece(mesh_factory, slot, bone, id, path, offset, pose, Color.WHITE, false):
		var attachment := _skeleton.get_node_or_null(slot) as BoneAttachment3D
		if attachment != null and attachment.get_child_count() > 0:
			var piece := attachment.get_child(0) as Node3D
			piece.scale *= mesh_scale
		_rebuild_body_material_list()


## The tunic overlay for an adult body variant, or "" for children (approach B has no child garment).
static func uniform_garment_path(variant: String) -> String:
	if variant in ["broad", "cropped"]:
		return "%s/tribal_tunic_man.glb" % UNIFORM_BODIES
	if variant in ["braided", "twin_knots"]:
		return "%s/tribal_tunic_woman.glb" % UNIFORM_BODIES
	return ""


## Source material name to sRGB colour for one attire under the current approach. Approach A recolours the
## lineage body's clothing; B colours the overlay and leaves the body alone. Children fall back to A under B.
## Empty when the attire is unknown.
static func uniform_palette(attire: String, variant: String) -> Dictionary:
	var spec: Dictionary = Data.TRIBAL_ATTIRES.get(attire, {})
	if spec.is_empty():
		return {}
	if uniform_approach == "B" and not uniform_garment_path(variant).is_empty():
		return {"Mat_UniformTunic": spec["tunic"], "Mat_UniformKilt": spec["hide"], "Mat_UniformBelt": spec["leather"]}
	var fur: Color = spec["fur"]
	return {"Mat_Hide": spec["tunic"], "Mat_FurDark": spec["hide"], "Mat_Leather": spec["leather"], "Mat_Fur": fur}


## Moves the overlay's skinned mesh under this body's skeleton. Both share the 17-joint rig at node scale 1.
func _mount_uniform(skeleton: Skeleton3D, path: String) -> bool:
	var garment := _instantiate_model(path)
	if garment == null:
		return false
	var mesh := garment.find_child(UNIFORM_NODE, true, false) as MeshInstance3D
	if mesh == null or mesh.skin == null:
		garment.free()
		return false
	if normal_pilot:
		mesh.mesh = ChiefFit.tunic(_normal_body.mesh, mesh.mesh, _normal_layers)
		mesh.skin = _normal_body.skin
	mesh.get_parent().remove_child(mesh)
	garment.free()
	mesh.owner = null
	skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	return true


static func regional_body_path(outfit_kit: String, gender: int, is_child: bool) -> String:
	if outfit_kit.is_empty() or not KIT_TO_REGION_SLUG.has(outfit_kit):
		return ""
	var region_slug: String = str(KIT_TO_REGION_SLUG[outfit_kit])
	var age_slug := "child" if is_child else ("woman" if gender == GameData.Gender.FEMALE else "man")
	var path := "%s/%s/%s_%s.glb" % [REGIONAL_BODIES, region_slug, outfit_kit, age_slug]
	return path if ResourceLoader.exists(path, "PackedScene") else ""


## Opt-in art review. The saved unit ID scopes Brine to a single recruit.
## Reuse the live rig, skin, gameplay clips and gear. Only the mesh changes.
static func pilot_body(lineage: int, variant: String, leader: bool, unit_id: int = 0) -> String:
	var args := OS.get_cmdline_user_args()
	if not args.has("--ember-brine"):
		return ""
	if leader and lineage == Data.Lineage.CRAG_BORN and variant == "broad":
		return "EmberChief"
	if not leader and lineage == Data.Lineage.FEN_TIDAL and variant == "twin_knots" \
			and unit_id > 0 and args.has("--brine-id=%d" % unit_id):
		return "Brine"
	return ""


static func _apply_pilot_mesh(model: Node, body: String) -> void:
	var target := model.find_child("TribesmanMesh", true, false) as MeshInstance3D
	if target == null or target.skin == null:
		return
	var source := _instantiate_model("res://assets/models/characters/pilot/%s.glb" % body)
	if source == null:
		return
	var donor := source.find_child("TribesmanMesh", true, false) as MeshInstance3D
	if donor != null and donor.mesh != null and donor.skin != null and donor.skin.get_bind_count() == target.skin.get_bind_count():
		target.mesh = donor.mesh
		target.set_meta("pilot_body", body)
	source.free()


## Encounter identity is supplied by the site before setup. Never infer it from
## a translated name, faction, job or equipment. Keep explicit QA routes isolated.
static func _roster_choice(key: String, variant: String, kit: String, identity: String = "") -> String:
	var args := OS.get_cmdline_user_args()
	if "--legacy-roster" in args or identity == "legacy" or key == "caveman" or variant not in ["broad", "cropped", "braided", "twin_knots"]:
		return ""
	var chief := kit == "LEADER" or identity == "possessed_chief"
	var female := variant in ["braided", "twin_knots"]
	if "--possessed-roster" in args:
		return "possessed"
	if "--worshipper-roster" in args:
		return "normal" if chief else "worshipper"
	if "--mixed-roster" in args:
		return "normal" if chief else ("possessed" if variant in ["broad", "braided"] else "worshipper")
	if "--normal-roster" in args or ("--normal-lineage=" + key) in args:
		return "normal"
	if "--normal-chief" in args or Array(args).any(func(arg): return arg.begins_with("--normal-lineage=")):
		return "normal" if "--normal-chief" in args and chief and key == "crag_born" and variant == "broad" else ""
	# Restored candidate routes after the targeted Goliath chest-weight and
	# Peaksmen coat-fit qualification. Keep the earlier hold as rollback.
	if "--legacy-roster-fit" in args and ((key == "goliath" and female) or (key == "peaksmen" and variant == "twin_knots" and not chief)):
		return ""
	if identity in ["possessed", "possessed_chief"]:
		return "possessed"
	return "worshipper" if identity == "worshipper" and not chief else "normal"


static func _roster_path(key: String, variant: String, kit: String, identity: String = "") -> String:
	var group := _roster_choice(key, variant, kit, identity)
	if group.is_empty():
		return ""
	var slot := variant
	if kit == "LEADER" or identity == "possessed_chief":
		slot = "chief_female" if variant in ["braided", "twin_knots"] else "chief_male"
	if group == "normal":
		return "res://assets/models/characters/normal/%s_%s.glb" % [key, slot]
	return "res://assets/models/characters/variants/%s_%s_%s.scn" % [group, key, slot]


func setup_kit(mesh_factory: Node, faction_color: Color, variant: String, class_key: String,
		lineage: int = GameData.Lineage.CRAG_BORN, regional_body_override: String = "", consecrated: bool = false,
		attire: String = "", skin_tone: String = "", face_preset: String = "", pilot: String = "", identity: String = "") -> bool:
	if not supports_lineage(lineage):
		return false
	_faction_color = faction_color
	_class_key = class_key
	var guard := class_key in ["SPEARMAN", "CAVEMAN", "TRAINEE"]
	_idle_clip = &"GuardIdle" if guard else &"Idle"
	_walk_clip = &"GuardWalk" if guard else &"Walk"
	var key: String = LINEAGE_KEYS[lineage]
	var fallback_body_path := "%s/%s/%s_%s.glb" % [BODIES, key, key, variant]
	var body_path := fallback_body_path
	var using_regional := false
	if class_key == GameData.FLINTMASK_SCOUT:
		body_path = "res://assets/models/characters/archetypes/flintmask_scout.glb"
	elif not regional_body_override.is_empty() and ResourceLoader.exists(regional_body_override, "PackedScene"):
		body_path = regional_body_override
		using_regional = true
	normal_pilot = false
	roster_set = ""
	var model: Node3D
	if pilot.is_empty() and body_path == fallback_body_path:
		var candidate := _roster_path(key, variant, class_key, identity)
		if not candidate.is_empty() and ResourceLoader.exists(candidate, "PackedScene"):
			model = _instantiate_model(candidate)
			if model != null:
				roster_set = _roster_choice(key, variant, class_key, identity)
				normal_pilot = true
				_normal_key = key
	if model == null:
		model = _instantiate_model(body_path)
	if model == null:
		return false
	add_child(model)
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	_skeleton = skeleton
	_animation = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if skeleton == null:
		return false
	for child in skeleton.get_children():
		if child is MeshInstance3D:
			var sm := child as MeshInstance3D
			if sm.skin != null and sm.skeleton.is_empty():
				sm.skeleton = NodePath("..")
	if using_regional and _animation == null:
		_animation = AnimationPlayer.new()
		_animation.name = "AnimationPlayer"
		model.add_child(_animation)
	if _animation == null:
		return false
	if using_regional or normal_pilot:
		if skeleton.get_parent() != null:
			skeleton.get_parent().name = "TribesmanArmature"
		_ensure_base_clips_from_fallback(fallback_body_path)
	if not _animation.has_animation(_idle_clip) or not _animation.has_animation(_walk_clip):
		return false
	_attach_ga_library()
	_attach_v2_library()
	_attach_village_library()

	if not pilot.is_empty() and body_path == fallback_body_path:
		_apply_pilot_mesh(model, pilot)

	if normal_pilot:
		_normal_body = model.find_child("TribesmanMesh", true, false) as MeshInstance3D
		var fit_repair := "--legacy-roster-fit" not in OS.get_cmdline_user_args()
		if fit_repair and key == "goliath":
			_normal_body.mesh = ChiefFit.repair_goliath_chest(_normal_body.mesh, _normal_body.skin, skeleton)
		var peak_coat := fit_repair and key == "peaksmen" and variant == "twin_knots" and class_key != "LEADER" and identity != "possessed_chief"
		_normal_layers = ChiefFit.classify(_normal_body.mesh, peak_coat)

	# The tribal uniform dresses only the lineage body: regional, curated and scout bodies keep their own clothes.
	var palette := {}
	_attire = ""
	if not attire.is_empty() and not using_regional and class_key != GameData.FLINTMASK_SCOUT:
		palette = uniform_palette(attire, variant)
		if normal_pilot and palette.has("Mat_UniformTunic"):
			for kilt_mat in ["Mat_Hide", "Mat_BarkCloth", "Mat_ForestHide", "Mat_CanyonDarkHide", "Mat_CanyonHide", "Mat_BogHide", "Mat_ReedDark", "Mat_DarkPeat"]:
				palette[kilt_mat] = palette["Mat_UniformKilt"]
			for belt_mat in ["Mat_Leather", "Mat_DeepBark", "Mat_CanyonCharcoal", "Mat_DriftLeather"]:
				palette[belt_mat] = palette["Mat_UniformBelt"]
		if not palette.is_empty():
			_attire = attire
			if palette.has("Mat_UniformTunic") and not _mount_uniform(skeleton, uniform_garment_path(variant)):
				return false
	# The unit's own skin tone, hair tint and face paint ride the same palette, on any body it wears.
	look_key = ""
	if class_key != GameData.FLINTMASK_SCOUT:
		look_key = UnitLook.key(skin_tone, face_preset)
		palette.merge(UnitLook.palette_for(model, skin_tone, face_preset), true)
	if class_key == "LEADER":
		arm_skin = Color.TRANSPARENT
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if part.mesh == null:
				continue
			for i in part.mesh.get_surface_count():
				var source := part.mesh.surface_get_material(i) as StandardMaterial3D
				if source != null and UnitLook.is_skin_material(source.resource_name) and not source.resource_name.ends_with("Shade"):
					arm_skin = palette.get(source.resource_name, source.albedo_color)
					break
			if arm_skin.a > 0.0:
				break
	_body_materials = merge_and_apply_materials(mesh_factory, model, faction_color, false, true,
		palette, "%s:%s:%s" % [uniform_approach, attire, look_key])

	if normal_pilot:
		_prepare_normal_lod(fallback_body_path, mesh_factory, palette)
		_fit_normal_gear(false, false)

	if KIT_ITEMS.has(class_key):
		for item in KIT_ITEMS[class_key]:
			var asset: String = item[2]
			if consecrated and item[1] == "Weapon" and ResourceLoader.exists(GameData.CONSECRATED_STAFF_SCENE, "PackedScene"):
				asset = "shaman/shaman_staff"
			if not _mount(skeleton, item[0], item[1], asset, item[3], Basis.from_euler(item[4])):
				return false
		if COMBAT_CLIPS.has(class_key):
			if not _mount(skeleton, "Chest", "Armor", "spearman/bone_guard", Vector3.ZERO):
				return false
			_armor = skeleton.get_node("Armor")
			_armor.hide()
			if class_key == "SLINGER" and _animation.has_animation(&"ga/Combat_SlingRelease"):
				_attack_clip = &"ga/Combat_SlingRelease"
			elif not _set_role_clip(&"combat", COMBAT_CLIPS[class_key]):
				return false
		elif SPECIALIST_CLIPS.has(class_key):
			var clips: Array = SPECIALIST_CLIPS[class_key]
			if not _set_role_clip(clips[0], clips[1]):
				return false
	elif class_key == "CAVEMAN":
		if not _mount(skeleton, "Hand.R", "Weapon", "caveman/bone_club", GRIP_R, Basis(Vector3.RIGHT, -0.39)):
			return false
		if not _mount(skeleton, "Chest", "Chestwear", "caveman/trophy_pelt", Vector3.ZERO):
			return false
	elif guard:
		if not _mount(skeleton, "Hand.R", "Weapon", "spearman/spear", GRIP_R,
				Basis(Quaternion(Vector3.UP, Vector3(-0.085, 0.84, -0.54).normalized()))):
			return false
		if not _mount(skeleton, "Hand.L", "Offhand", "spearman/hide_buckler", GRIP_L,
				Basis(Vector3.RIGHT, -0.70)):
			return false
		if not _mount(skeleton, "Chest", "Chestwear", "spearman/bone_guard", Vector3.ZERO):
			return false
	else:
		if not _mount(skeleton, "Hand.R", "Weapon", "forager/flint_sickle", GRIP_R,
				Basis(Vector3.RIGHT, -0.58) * Basis(Vector3.BACK, 0.56)):
			return false
		if not _mount(skeleton, "Chest", "Back", "forager/reed_basket", Vector3(0.0, 0.0, 0.326)):
			return false
		if not _mount(skeleton, "Chest", "Chestwear", "forager/workwear", Vector3(0, 0, -0.038)):
			return false

	for child in skeleton.get_children():
		if child is BoneAttachment3D:
			var keep_stone := child.name == "Weapon" or child.name == "Offhand"
			_body_materials.append_array(merge_and_apply_materials(mesh_factory, child, faction_color, keep_stone, false))

	_equipped_weapon_id = ""
	_equipped_armor_id = "BONE_GUARD" if class_key == "SPEARMAN" else "NONE"

	if _body_materials.is_empty():
		return false
	if COMBAT_CLIPS.has(class_key):
		_collect_tier_surfaces(skeleton)
	_capture_base_emissions()
	# Bodies and kit grip origins share Crag-Born rest dimensions. Scale them together.
	var profile: Dictionary = GameData.LINEAGE_DATA[lineage]
	var reference: Dictionary = GameData.LINEAGE_DATA[GameData.Lineage.CRAG_BORN]
	var relative_width := float(profile["width_scale"]) / float(reference["width_scale"])
	var age_scale := 1.0 if using_regional else (CHILD_SCALE if variant in ["child", "boy"] else 1.0)
	set_rig_scale(Vector3(relative_width, float(profile["height_scale"]), relative_width) * age_scale)
	_animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return true


func _set_role_clip(library_name: StringName, clip: StringName) -> bool:
	var moves := _get_moves(library_name)
	if moves == null or not moves.has_animation(clip):
		return false
	if not _animation.has_animation_library(library_name):
		_animation.add_animation_library(library_name, moves)
	_attack_clip = StringName("%s/%s" % [library_name, clip])
	return true


static func _get_moves(library_name: StringName) -> AnimationLibrary:
	if _move_libraries.has(library_name):
		return _move_libraries[library_name]
	var glb_path := GA_MOVES_PATH if library_name == &"ga" else (V2_MOVES_PATH if library_name == &"v2" else ("%s/%s.glb" % [ROLE_MOVES, library_name]))
	var model := _instantiate_model(glb_path)
	if model == null:
		return null
	var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var moves: AnimationLibrary
	if player != null and player.has_animation_library(&""):
		moves = player.get_animation_library(&"")
		_move_libraries[library_name] = moves
	model.free()
	return moves


func _attach_ga_library() -> void:
	if _animation == null or _animation.has_animation_library(&"ga"):
		return
	var ga_moves := _get_moves(&"ga")
	if ga_moves != null:
		_animation.add_animation_library(&"ga", ga_moves)


func _attach_v2_library() -> void:
	if _animation == null or _animation.has_animation_library(&"v2"):
		return
	var v2_moves := _get_moves(&"v2")
	if v2_moves != null:
		_animation.add_animation_library(&"v2", v2_moves)


# Keep skinning, attachments and the live wound shader on the same instance.
func _prepare_normal_lod(path: String, factory: Node, palette: Dictionary) -> void:
	_normal_source = _normal_body.mesh
	_normal_near = _normal_source
	if not _normal_near.has_meta("normal_far"):
		var original := _instantiate_model(path)
		merge_and_apply_materials(factory, original, _faction_color, false, true, palette,
			"normal_far:%s:%s" % [_attire, look_key])
		var body := original.find_child("TribesmanMesh", true, false) as MeshInstance3D
		if body != null and body.mesh != null and body.mesh.get_surface_count() >= 1:
			_normal_near.set_meta("normal_far", body.mesh)
		clear_surface_overrides(original)
		original.free()
	_normal_far = _normal_near.get_meta("normal_far", null) if _normal_near.has_meta("normal_far") else null


func _fit_normal_gear(helmet: bool, plate: bool) -> void:
	var mask := ChiefFit.COVER_HEAD if helmet else 0
	if plate or _skeleton.has_node(UNIFORM_NODE):
		mask |= ChiefFit.COVER_CHEST
	_normal_near = ChiefFit.covered(_normal_source, _normal_layers, mask)
	if not _normal_is_far:
		_normal_body.mesh = _normal_near


func update_action(anim_state: String, speed: float, delta: float, jitter_enabled: bool, hit_flash: float = 0.0,
		npc_id: int = -1, allow_half_rate: bool = false) -> void:
	if _normal_far != null:
		var frame := Engine.get_process_frames()
		if frame != _lod_frame or not is_instance_valid(_lod_cam):
			_lod_frame = frame
			_lod_cam = get_viewport().get_camera_3d() if is_inside_tree() else null
			if _lod_cam != null:
				_lod_ortho = _lod_cam.projection == Camera3D.PROJECTION_ORTHOGONAL
				_lod_cam_pos = _lod_cam.global_position
		if _lod_cam != null:
			if _lod_ortho:
				var span := _lod_cam.size
				if not _normal_is_far and span > 32.0:
					_normal_is_far = true
					_normal_body.mesh = _normal_far
				elif _normal_is_far and span < 27.0:
					_normal_is_far = false
					_normal_body.mesh = _normal_near
			else:
				var dist_sq := global_position.distance_squared_to(_lod_cam_pos)
				if not _normal_is_far and dist_sq > 484.0:
					_normal_is_far = true
					_normal_body.mesh = _normal_far
				elif _normal_is_far and dist_sq < 324.0:
					_normal_is_far = false
					_normal_body.mesh = _normal_near
	super.update_action(anim_state, speed, delta, jitter_enabled, hit_flash, npc_id, allow_half_rate)


func _ensure_base_clips_from_fallback(fallback_path: String) -> void:
	if _animation == null:
		return
	var base_lib: AnimationLibrary = _base_clips_cache.get(fallback_path) as AnimationLibrary
	if base_lib == null:
		var src := _instantiate_model(fallback_path)
		if src != null:
			var src_player := src.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if src_player != null and src_player.has_animation_library(&""):
				base_lib = src_player.get_animation_library(&"")
				_base_clips_cache[fallback_path] = base_lib
			src.free()
	if base_lib == null:
		return
	if _animation.has_animation_library(&""):
		_animation.remove_animation_library(&"")
	_animation.add_animation_library(&"", base_lib)


func _collect_tier_surfaces(skeleton: Skeleton3D) -> void:
	_tier_surfaces.clear()
	for slot_name in ["Weapon", "Offhand"]:
		var slot := skeleton.get_node_or_null(slot_name)
		if slot == null:
			continue
		for node in slot.find_children("*", "MeshInstance3D", true, false):
			var mesh_node := node as MeshInstance3D
			if mesh_node == null or mesh_node.mesh == null:
				continue
			for surface in range(mesh_node.mesh.get_surface_count()):
				var source := mesh_node.mesh.surface_get_material(surface)
				var shader := mesh_node.get_surface_override_material(surface) as ShaderMaterial
				if shader != null and (shader.has_meta("stone_tier_surface") or (source != null and _resolve_texture_kind(source.resource_name) == "stone")):
					if not shader.has_meta("base_tint"):
						shader.set_meta("base_tint", shader.get_shader_parameter("base_color"))
					_tier_surfaces.append(shader)


func _rebuild_body_material_list() -> void:
	_body_materials.clear()
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if mi.material_override is ShaderMaterial:
			_body_materials.append(mi.material_override as ShaderMaterial)
			continue
		for surface in range(mi.mesh.get_surface_count()):
			var mat := mi.get_surface_override_material(surface) as ShaderMaterial
			if mat != null:
				_body_materials.append(mat)
	_capture_base_emissions()
	_last_hit_flash = -1.0


## The throw prop borrows the weapon socket until release. Return true when its meshes are new.
func pose_player_javelin(mesh_factory: Node, active: bool, held: bool) -> bool:
	var slot := _skeleton.get_node_or_null("Weapon") as BoneAttachment3D
	if slot == null or slot.get_child_count() == 0:
		return false
	var weapon := slot.get_child(0) as Node3D
	var javelin := slot.get_node_or_null("ThrowJavelin") as Node3D
	var added := false
	if held and javelin == null:
		javelin = _instantiate_model(Data.javelin_model(_equipped_weapon_id))
		if javelin != null:
			javelin.name = "ThrowJavelin"
			slot.add_child(javelin)
			var rest_inverse := _skeleton.get_bone_global_rest(slot.bone_idx).basis.inverse()
			var aim := Basis(Vector3.RIGHT, -PI * 0.5)
			javelin.transform = Transform3D(rest_inverse * aim, rest_inverse * GRIP_R)
			javelin.set_meta("quick_throw_pose", javelin.transform)
			merge_and_apply_materials(mesh_factory, javelin, _faction_color, true, false)
			for mesh in javelin.find_children("*", "MeshInstance3D", true, false):
				(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			added = true
	if javelin != null:
		javelin.visible = held
		if held:
			javelin.transform = javelin.get_meta("quick_throw_pose", javelin.transform)
	weapon.visible = not active or (held and javelin == null)
	return added


func equip_gear(mesh_factory: Node, weapon_id: String, armor_id: String, weapon_tier: int, extra: Dictionary = {}) -> void:
	if _skeleton == null or mesh_factory == null:
		return
	var materials_dirty := false

	if weapon_id != "__KEEP__":
		_knife_wrist.fill(null)
		for rotations: Dictionary in _release_rotations:
			rotations.clear()
		_force_obsidian_weapon = (weapon_id == "OBSIDIAN_CLEAVER")
		var unequip := weapon_id.is_empty() or weapon_id == "UNARMED"
		if weapon_id != _equipped_weapon_id:
			_extra_gear.erase("Weapon")
			var old_slot := _skeleton.get_node_or_null("Weapon")
			if old_slot != null:
				clear_surface_overrides(old_slot)
				_skeleton.remove_child(old_slot)
				old_slot.queue_free()
				materials_dirty = true
		if not unequip and weapon_id != _equipped_weapon_id and GameData.WEAPON_DEFS.has(weapon_id):
			var wdef: Dictionary = GameData.WEAPON_DEFS[weapon_id]
			var model_id: String = wdef.get("model_id", weapon_id)
			var tf: Dictionary = WEAPON_MOUNT_TRANSFORMS.get(model_id, {"offset": GRIP_R, "rot": Vector3(-0.37, 0.0, 0.23)})
			var w_basis := Basis.from_euler(tf["rot"])
			var w_path: String = str(wdef.get("glb_path", ""))
			if model_id == "WOODEN_CLUB" and not ResourceLoader.exists(w_path, "PackedScene"):
				var club := Node3D.new()
				mesh_factory.build_wooden_club(club)
				if not _mount_item(_skeleton, "Hand.R", "Weapon", club, GRIP_R, w_basis):
					club.free()
			elif w_path != "" and _mount_glb(_skeleton, "Hand.R", "Weapon", w_path, tf.get("offset", GRIP_R), w_basis):
				var w_slot := _skeleton.get_node_or_null("Weapon")
				if w_slot != null:
					merge_and_apply_materials(mesh_factory, w_slot, _faction_color, true, false)
			_update_clips_for_weapon(model_id)
			var slot := _skeleton.get_node_or_null("Weapon")
			if slot != null and slot.get_child_count() > 0:
				var item := slot.get_child(0) as Node3D
				item.set_meta("rest_position", item.position)
			_equipped_weapon_id = weapon_id
			materials_dirty = true
		elif unequip and (weapon_id != _equipped_weapon_id or materials_dirty):
			_update_clips_for_weapon("UNARMED")
			_equipped_weapon_id = weapon_id

	if weapon_id != "__KEEP__" or extra.get("equipped_offhand_id", "NONE") != "NONE":
		var wdef: Dictionary = GameData.WEAPON_DEFS.get(_equipped_weapon_id, {})
		var offhand_id: String = extra.get("equipped_offhand_id", Data.resolve_offhand_id(_equipped_weapon_id, ""))
		var offhand: Dictionary = GameData.OFFHAND_DEFS.get(offhand_id, {})
		if wdef.get("uses_both_hands") == true:
			var mount: Dictionary = WEAPON_MOUNT_TRANSFORMS[wdef.get("model_id", _equipped_weapon_id)]
			var paired_path: String = wdef["offhand_glb"]
			var paired_basis := Basis.from_euler(mount["offhand_rot"])
			materials_dirty = _sync_gear_piece(mesh_factory, "Offhand", "Hand.L", _equipped_weapon_id,
				paired_path, GRIP_L, paired_basis, Color.WHITE, true) or materials_dirty
		else:
			var offhand_offset: Vector3 = offhand.get("mount_offset", GRIP_L)
			var offhand_basis := Basis.from_euler(offhand.get("mount_rot", Vector3(-0.70, 0.0, 0.0)))
			if offhand_id in ["WOOD_SHIELD", "BONE_SHIELD"]:
				offhand_basis = offhand_basis * Basis(Vector3.UP, PI)
			materials_dirty = _sync_gear_piece(mesh_factory, "Offhand", "Hand.L", offhand_id,
				offhand.get("glb_path", ""), offhand_offset, offhand_basis, Color.WHITE, true) or materials_dirty
		if _equipped_weapon_id == "HUNTING_BOW" and materials_dirty:
			var bow_mount := _skeleton.get_node_or_null("Offhand")
			var arrow_mount := _skeleton.get_node_or_null("Weapon")
			if bow_mount != null and bow_mount.get_child_count() > 0 and arrow_mount != null and arrow_mount.get_child_count() > 0:
				_held_bow = bow_mount.get_child(0) as Node3D
				_held_arrow = arrow_mount.get_child(0) as Node3D
				_bow_rest = _held_bow.transform
				_arrow_rest = _held_arrow.transform
				BowPose.set_string(_held_bow, BowPose.REST_NOCK)
		elif _equipped_weapon_id != "HUNTING_BOW":
			_held_bow = null
			_held_arrow = null
			_bow_was_posed = false
	for mount: Array in [
		["equipped_head_id", "Headgear", "Head"],
		["equipped_legs_id", "LegwearL", "LowerLeg.L"], ["equipped_legs_id", "LegwearR", "LowerLeg.R"],
		["equipped_feet_id", "FootwearL", "Foot.L"], ["equipped_feet_id", "FootwearR", "Foot.R"],
	]:
		var item_id: String = extra.get(mount[0], "NONE")
		var def: Dictionary = GameData.EQUIPMENT_SLOTS[mount[0]]["defs"].get(item_id, {})
		materials_dirty = _sync_gear_piece(mesh_factory, mount[1], mount[2], item_id,
			def.get("glb_path", ""), Vector3.ZERO, Basis.IDENTITY, def.get("tint", Color.WHITE), false) or materials_dirty

	if normal_pilot:
		var crown := _skeleton.get_node_or_null("Crown") as Node3D
		if crown != null:
			crown.visible = not _skeleton.has_node("Headgear")
	var eff_armor_id: String = armor_id if (armor_id != "" and GameData.ARMOR_DEFS.has(armor_id)) else "NONE"
	if eff_armor_id == "NONE":
		if _armor != null and is_instance_valid(_armor):
			_armor.visible = false
		if _class_key == "SPEARMAN":
			var cw := _skeleton.get_node_or_null("Chestwear") as Node3D
			if cw != null:
				cw.visible = false
		_equipped_armor_id = "NONE"
	elif eff_armor_id == "BONE_GUARD" and _class_key == "SPEARMAN" and _armor == null:
		var cw := _skeleton.get_node_or_null("Chestwear") as Node3D
		if cw != null:
			cw.visible = true
		_equipped_armor_id = "BONE_GUARD"
	else:
		if _class_key == "SPEARMAN":
			var cw := _skeleton.get_node_or_null("Chestwear") as Node3D
			if cw != null:
				cw.visible = false
		if eff_armor_id != _equipped_armor_id or _armor == null or not is_instance_valid(_armor):
			if _armor != null and is_instance_valid(_armor):
				clear_surface_overrides(_armor)
				_skeleton.remove_child(_armor)
				_armor.queue_free()
				_armor = null
			var adef: Dictionary = GameData.ARMOR_DEFS[eff_armor_id]
			var a_path: String = str(adef.get("glb_path", ""))
			var a_off := Vector3(0.0, 0.0, -0.038) if "workwear.glb" in a_path else Vector3.ZERO
			var fit := Basis.IDENTITY
			if normal_pilot and a_path.ends_with("bone_guard.glb"):
				fit = Basis.from_scale(Vector3(0.96, 0.92, 0.88 if _normal_key == "goliath" else 0.86))
				a_off = Vector3(0.0, 0.015, -0.044 if _normal_key == "goliath" else -0.036)
			if a_path != "" and _mount_glb(_skeleton, "Chest", "Armor", a_path, a_off, fit):
				_armor = _skeleton.get_node_or_null("Armor") as Node3D
				if _armor != null:
					var armor_mats := merge_and_apply_materials(mesh_factory, _armor, _faction_color, false, false)
					var a_tint: Color = adef.get("tint", Color.WHITE)
					if a_tint != Color.WHITE:
						for smat in armor_mats:
							var cur_v: Variant = smat.get_shader_parameter("base_color")
							var cur_col: Color = cur_v if cur_v is Color else Color.WHITE
							smat.set_shader_parameter("base_color", cur_col.lerp(a_tint, 0.82))
					materials_dirty = true
			_equipped_armor_id = eff_armor_id
		if _armor != null and is_instance_valid(_armor):
			_armor.visible = true

	if normal_pilot:
		_fit_normal_gear(_skeleton.has_node("Headgear"), eff_armor_id != "NONE")
	if materials_dirty:
		_collect_tier_surfaces(_skeleton)
		_rebuild_body_material_list()
		for smat in _body_materials:
			smat.set_shader_parameter("enable_jitter", _jitter_enabled)
	sync_equipment(weapon_tier, eff_armor_id != "NONE")


func pose_held_shot(shot: RefCounted, first_person: bool) -> void:
	var inv := _skeleton.global_transform.affine_inverse()
	var facing := inv.basis * get_parent_node_3d().global_basis
	var shoulder := _skeleton.get_bone_global_pose(_skeleton.find_bone("UpperArm.R")).origin
	var wrist := _pose_arm("R", shoulder + facing * shot.hand, facing * Vector3(1.0, -0.4, 0.2))
	_skeleton.force_update_all_bone_transforms()
	var grip := _skeleton.get_bone_global_pose(wrist)
	if shot.sling:
		if not first_person:
			shot.pose_prop(_skeleton.to_global(grip.origin), get_parent_node_3d().global_basis * shot.radial(), 1.0)
		return
	var javelin := _skeleton.get_node_or_null("Weapon/ThrowJavelin") as Node3D
	if javelin != null:
		var axis: Vector3 = (inv.basis * (shot.aim - _skeleton.to_global(grip.origin))).normalized()
		if axis.is_normalized():
			var rot := Basis(Quaternion(Vector3.UP, axis))
			javelin.transform = grip.affine_inverse() * Transform3D(rot, grip.origin + grip.basis * (_skeleton.get_bone_global_rest(wrist).basis.inverse() * GRIP_R))


func pose_hunting_bow(world_aim: Vector3, pull: float, recoil: float, mounted: bool) -> Vector3:
	if not is_instance_valid(_held_bow) or not is_instance_valid(_held_arrow):
		return Vector3.INF
	if pull < 0.0:
		if _bow_was_posed:
			_held_bow.transform = _bow_rest
			_held_arrow.transform = _arrow_rest
			_held_arrow.show()
			BowPose.set_string(_held_bow, BowPose.REST_NOCK)
			_bow_was_posed = false
		return Vector3.INF

	var owner := get_parent_node_3d()
	var left_shoulder := _skeleton.get_bone_global_pose(_skeleton.find_bone("UpperArm.L")).origin
	var right_shoulder := _skeleton.get_bone_global_pose(_skeleton.find_bone("UpperArm.R")).origin
	var toward_left := (left_shoulder - right_shoulder).normalized()
	var up := (_skeleton.global_basis.inverse() * Vector3.UP).normalized()
	var anchor := left_shoulder.lerp(right_shoulder, 0.5)
	anchor += toward_left * (0.19 if mounted else 0.06) + up * (0.30 if mounted else 0.06)
	var line := _skeleton.to_local(world_aim) - anchor
	var forward := line.normalized() if line.length_squared() > 0.01 else (_skeleton.global_basis.inverse() * -owner.global_basis.z).normalized()
	var bow_basis := BowPose.bow_basis(forward, up)
	var rest := anchor + forward * 0.34
	var grip := rest - bow_basis * BowPose.ARROW_REST
	var draw_distance := lerpf(0.17, 0.46 if mounted else 0.52, smoothstep(0.0, 1.0, pull))
	var nock := rest - forward * draw_distance
	var left_hand := _pose_arm("L", grip, -up + toward_left * 0.25)
	var right_hand := _pose_arm("R", nock - toward_left * maxf(0.0, recoil) * 0.1, -up - toward_left * 0.3)
	_skeleton.force_update_all_bone_transforms()

	var arrow_basis := BowPose.arrow_basis(forward, up)
	var left := _skeleton.get_bone_global_pose(left_hand)
	var right := _skeleton.get_bone_global_pose(right_hand)
	var bow_slot := _held_bow.get_parent_node_3d()
	var arrow_slot := _held_arrow.get_parent_node_3d()
	# Apply both attachments now. Release can sample the arrow before the next skeleton notification.
	bow_slot.transform = left
	arrow_slot.transform = right
	_held_bow.transform = left.affine_inverse() * Transform3D(bow_basis, grip)
	_held_arrow.transform = right.affine_inverse() * Transform3D(arrow_basis, nock - arrow_basis * BowPose.ARROW_NOCK)
	var string_nock := bow_basis.inverse() * (nock - grip)
	if recoil >= 0.0:
		string_nock = string_nock.lerp(BowPose.REST_NOCK, smoothstep(0.0, 0.62, recoil))
	BowPose.set_string(_held_bow, string_nock)
	_held_arrow.visible = recoil < 0.0
	_bow_was_posed = true
	return _held_arrow.global_position


func release_hunting_bow() -> void:
	if is_instance_valid(_held_arrow):
		_held_arrow.hide()


## Use the same two-link reach as the bow, with the right elbow out and down.
## Rotate the hand around the grip. The weapon and Hand.L attachments stay on their bones.
func pose_held_melee(combat: RefCounted) -> void:
	var shoulder := _skeleton.find_bone("UpperArm.R")
	var elbow := _skeleton.find_bone("LowerArm.R")
	var wrist := _skeleton.find_bone("Hand.R")
	var origin := _skeleton.get_bone_global_pose(shoulder).origin
	var length := _skeleton.get_bone_pose_position(elbow).length() + _skeleton.get_bone_pose_position(wrist).length()
	var local: Basis = _skeleton.global_basis.inverse() * combat.swing_basis
	var axis: Vector3 = (local * combat.held.direction(combat.held.aim)).normalized()
	var extension: float = 0.94 - 0.13 * combat.impact_recoil()
	_pose_arm("R", origin + axis * length * extension, local * Vector3(0.7, -1.0, 0.0))
	if combat.weapon.id == "STONE_SPEAR" and measure_melee_weapon():
		_point_carry_bone(wrist, _melee_shaft[1] - _melee_shaft[0], axis)


## K1b solid melee rig pose: drives ONLY the active arm(s) to the clamped physical grip & tip,
## and places Hand.L onto the forward haft in 2H.
func pose_solid_melee(combat: RefCounted) -> void:
	if _skeleton == null or combat == null or combat.solid == null:
		return
	var solid: RefCounted = combat.solid
	if not solid.any_active():
		return
	var shared: bool = solid.shared_haft()
	var primary: int = solid.primary_side() if shared else 1
	var left_haft: bool = not shared and solid.is_arm_active(0) and not solid.is_arm_active(1) and solid.active_weapon_for_side(0) != "UNARMED"
	sync_solid_weapon_scale(true, left_haft, solid.grip_slide)
	var sk_inv := _skeleton.global_transform.affine_inverse()
	var local_basis: Basis = _skeleton.global_basis.inverse() * combat.swing_basis
	if solid.haft != null or has_knife():
		_pose_driven_weapon(solid, sk_inv, local_basis)
		return
	# Spearman two-hand torso twist: bring the left shoulder forward toward the forward haft and
	# pull the right hip slightly back so the 0.62 m spear butt stays clear of the ribs.
	if solid.two_handed and solid.haft == null:
		var lead_rad := clampf(-float(solid.aim_yaw[1]) * 0.35 + 0.26, -0.22, 0.48)
		var spine := _skeleton.find_bone("Spine")
		var chest := _skeleton.find_bone("Chest")
		if spine >= 0:
			var spine_up := (_skeleton.get_bone_global_rest(spine).basis.inverse() * Vector3.UP).normalized()
			_skeleton.set_bone_pose_rotation(spine, _skeleton.get_bone_pose_rotation(spine) * Quaternion(spine_up, lead_rad * 0.45))
		if chest >= 0:
			var chest_up := (_skeleton.get_bone_global_rest(chest).basis.inverse() * Vector3.UP).normalized()
			_skeleton.set_bone_pose_rotation(chest, _skeleton.get_bone_pose_rotation(chest) * Quaternion(chest_up, lead_rad * 0.55))
		_skeleton.force_update_all_bone_transforms()

	if (solid.is_arm_active(1) or solid.two_handed or shared) and solid.world_ready[primary]:
		var grip_r_local := sk_inv * (solid.world_grip[primary] as Vector3)
		var wrist_r := _pose_arm("R", grip_r_local, local_basis * Vector3(0.75, -1.0, 0.12))
		if solid.weapon_id != "UNARMED" and measure_melee_weapon():
			var tip_r_local := sk_inv * (solid.world_tip[primary] as Vector3)
			var shaft_dir := (tip_r_local - grip_r_local).normalized()
			if shaft_dir.is_normalized():
				_point_carry_bone(wrist_r, _melee_shaft[1] - _melee_shaft[0], shaft_dir)
		_skeleton.force_update_all_bone_transforms()

	if shared and solid.world_ready[primary]:
		var axis: Vector3 = solid.world_grip[primary].direction_to(solid.world_tip[primary])
		var support: Vector3 = solid.world_grip[primary] + axis * solid.haft.spacing
		_pose_arm("L", sk_inv * support, local_basis * Vector3(-0.75, -1.0, 0.12))
		_skeleton.force_update_all_bone_transforms()
	elif solid.is_arm_active(0) and (solid.two_handed or solid.world_ready[0]):
		var grip_l_local := sk_inv * (solid.world_grip[0] as Vector3)
		var wrist_l := _pose_arm("L", grip_l_local, local_basis * Vector3(-0.75, -1.0, 0.12))
		if not solid.offhand_free:
			_face_shield(wrist_l, sk_inv.basis * (solid.world_tip[0] - solid.world_grip[0]))
		if left_haft and measure_melee_weapon():
			var shaft := (sk_inv * (solid.world_tip[0] as Vector3) - grip_l_local).normalized()
			if shaft.is_normalized():
				_point_carry_bone(wrist_l, _melee_shaft[1] - _melee_shaft[0], shaft)
		_skeleton.force_update_all_bone_transforms()


func _face_shield(wrist: int, direction: Vector3) -> void:
	var slot := _skeleton.get_node_or_null("Offhand")
	if slot != null and slot.get_child_count() > 0:
		var item := slot.get_child(0)
		if item.has_meta("shield_face"):
			_point_carry_bone(wrist, item.get_meta("shield_face"), direction)


## The drive tracks the purchase inside the palm, not the wrist joint.
## Solve the wrist from the actual attachment, including the left knife's
## mirrored rest frame. Neither the bones nor the mesh steer the weapon.
func _pose_driven_weapon(solid, inv: Transform3D, facing: Basis) -> void:
	var shared: bool = solid.shared_haft()
	var primary: int = solid.primary_side()
	for side in 2:
		var driver: int = primary if shared else side
		if not solid.is_arm_active(driver) or not solid.world_ready[driver]:
			continue
		var drive: RefCounted = solid.drive_for(driver)
		if solid.active_weapon_for_side(driver) == "UNARMED" or (drive != null and not is_instance_valid(drive.weapon)):
			continue
		var right := side == 1
		var suffix := "R" if right else "L"
		var index := _skeleton.find_bone("Hand." + suffix)
		var pose := _skeleton.get_bone_global_pose(index)
		var pole := facing * Vector3(0.75 if right else -0.75, -1.0, 0.12)
		var axis: Vector3 = (inv.basis * (solid.world_tip[driver] - solid.world_grip[driver])).normalized()
		var centre: Vector3 = inv * solid.world_grip[driver]
		var wrist: Transform3D
		if shared and not right:
			centre += inv.basis * (drive.weapon.global_basis.y * drive.spacing)
			var rest := _skeleton.get_bone_global_rest(index).basis.inverse()
			var channel := rest * Vector3.FORWARD
			wrist.basis = Basis(Quaternion((pose.basis * channel).normalized(), axis)) * pose.basis
			wrist.origin = centre - wrist.basis * (rest * GRIP_L)
		else:
			var slot := _skeleton.get_node_or_null("Weapon" if right else "Offhand")
			if slot == null or slot.get_child_count() == 0:
				continue
			var item := slot.get_child(0) as Node3D
			var mount := item.transform
			if drive == null or drive.blade:
				# A mirrored skeleton reverses handedness. Rebuild the third
				# axis locally so a wrist never blends through zero scale.
				var edge := (facing.x * (-1.0 if right else 1.0)).slide(axis).normalized()
				if drive != null:
					edge = (inv.basis * drive.edge_basis.x).slide(axis).normalized()
				var blade := Basis(edge, axis, edge.cross(axis))
				wrist.basis = (blade * mount.basis.inverse()).orthonormalized()
			else:
				var channel := (pose.basis * mount.basis.y).normalized()
				wrist.basis = Basis(Quaternion(channel, axis)) * pose.basis
			wrist.origin = centre - wrist.basis * (mount.origin + mount.basis.y * solid.grip_slide)
		_pose_arm(suffix, wrist.origin, pole)
		_skeleton.set_bone_global_pose(index, wrist)
		last_solid_wrist_world[side] = _skeleton.global_transform * wrist.origin
		last_solid_wrist_tick[side] = Engine.get_physics_frames()
		if drive == null or drive.blade:
			_knife_wrist[side] = wrist
	_skeleton.force_update_all_bone_transforms()


func has_knife() -> bool:
	return WeaponGeometry.spec_for(_equipped_weapon_id).get("frame") in ["FLINT_DIRK", "DEEP_SHIV"]


## The lower arm comes from Jolt after the local return has been sampled.
## Blend from the last actual wrist in skeleton space so the blade cannot
## snap back through the face when the pin is released.
func finish_knife_return() -> void:
	for side in 2:
		if _knife_wrist[side] == null or _release_rotations[side].is_empty() or _return_age[side] <= 0.0:
			continue
		var suffix := "R" if side else "L"
		var index := _skeleton.find_bone("Hand." + suffix)
		var t := smoothstep(0.0, 0.28, _return_age[side])
		var start: Transform3D = _knife_wrist[side]
		var wrist := start.interpolate_with(_skeleton.get_bone_global_pose(index), t)
		_pose_arm(suffix, wrist.origin, Vector3(0.75 if side else -0.75, -1.0, 0.12))
		_skeleton.set_bone_global_pose(index, wrist)


## Ease the three local joint targets per released arm before the body motor
## captures them. Animation keeps running underneath, including while walking.
func recover_melee_arms(solid, delta: float, cancel: bool, drive = null) -> void:
	for side in 2:
		var rotations: Dictionary = _release_rotations[side]
		if cancel or _skeleton == null or solid == null or (drive != null and drive.holding(side)):
			rotations.clear()
			_knife_wrist[side] = null
		elif solid.is_arm_active(side) or solid.shared_haft():
			_return_age[side] = 0.0
			var suffix := ".L" if side == 0 else ".R"
			for joint in ["UpperArm", "LowerArm", "Hand"]:
				var bone := _skeleton.find_bone(joint + suffix)
				rotations[bone] = _skeleton.get_bone_pose_rotation(bone)
		elif not rotations.is_empty():
			_return_age[side] += delta
			var t := smoothstep(0.0, 0.28, _return_age[side])
			for bone: int in rotations:
				var start: Quaternion = rotations[bone]
				_skeleton.set_bone_pose_rotation(bone, start.slerp(_skeleton.get_bone_pose_rotation(bone), t))
			if t >= 1.0:
				rotations.clear()


func sync_solid_weapon_scale(enabled: bool, left_haft := false, slide := 0.0) -> void:
	if _skeleton == null:
		return
	var mount := _skeleton.get_node_or_null("Weapon") as Node3D
	if mount == null or mount.get_child_count() == 0:
		return
	var child := mount.get_child(0) as Node3D
	if child == null:
		return
	if mount is BoneAttachment3D and WeaponGeometry.heavy_haft(_equipped_weapon_id):
		var hand := "Hand.L" if left_haft else "Hand.R"
		if mount.bone_name != hand:
			mount.bone_name = hand
	var spec := WeaponGeometry.spec_for(_equipped_weapon_id)
	if spec.get("frame") == "GREAT_SPEAR" and child.has_meta("rest_position"):
		child.position = child.get_meta("rest_position") - child.basis.y.normalized() * (slide if enabled else 0.0)


func _pose_arm(side: String, target: Vector3, pole: Vector3) -> int:
	var shoulder := _skeleton.find_bone("UpperArm." + side)
	var elbow := _skeleton.find_bone("LowerArm." + side)
	var hand := _skeleton.find_bone("Hand." + side)
	var origin := _skeleton.get_bone_global_pose(shoulder).origin
	var upper := _skeleton.get_bone_pose_position(elbow)
	var lower := _skeleton.get_bone_pose_position(hand)
	var a := upper.length()
	var b := lower.length()
	var axis := (target - origin).normalized()
	var reach := clampf(origin.distance_to(target), 0.02, a + b - 0.002)
	var bend := pole.slide(axis).normalized()
	var along := (a * a - b * b + reach * reach) / (2.0 * reach)
	var joint := origin + axis * along + bend * sqrt(maxf(0.0, a * a - along * along))
	_point_carry_bone(shoulder, upper, joint - origin)
	var elbow_pose := _skeleton.get_bone_global_pose(elbow)
	elbow_pose.origin = joint
	_skeleton.set_bone_global_pose(elbow, elbow_pose)
	var wrist := origin + axis * reach
	_point_carry_bone(elbow, lower, wrist - joint)
	var hand_pose := _skeleton.get_bone_global_pose(hand)
	hand_pose.origin = wrist
	_skeleton.set_bone_global_pose(hand, hand_pose)
	return hand


func _sync_gear_piece(mesh_factory: Node, slot: String, bone: String, item_id: String, path: String,
		offset: Vector3, basis: Basis, tint: Color, held: bool) -> bool:
	if _extra_gear.get(slot, "") == item_id:
		return false
	_extra_gear[slot] = item_id
	var old := _skeleton.get_node_or_null(slot)
	if old != null:
		clear_surface_overrides(old)
		_skeleton.remove_child(old)
		old.queue_free()
	if normal_pilot and item_id == "HIDE_HOOD":
		offset = Vector3(0, 0.058, 0.016)
		basis = Basis.from_scale(Vector3(1.06, 1.08, 1.12))
	if not path.is_empty() and _mount_glb(_skeleton, bone, slot, path, offset, basis):
		if slot == "Offhand" and GameData.OFFHAND_DEFS.get(item_id, {}).get("kind") == "SHIELD":
			var shield := _skeleton.get_node(slot).get_child(0) as Node3D
			if not shield.has_meta("shield_grip_anchored"):
				var handle := WeaponGeometry.fit_shield_handle(shield, mesh_factory)
				shield.position -= shield.basis * handle
			shield.set_meta("shield_face", shield.basis.z * (-1.0 if item_id == "HIDE_BUCKLER" else 1.0))
		var materials := merge_and_apply_materials(mesh_factory, _skeleton.get_node(slot), _faction_color, held, false)
		if tint != Color.WHITE:
			for material in materials:
				var base: Color = material.get_shader_parameter("base_color")
				material.set_shader_parameter("base_color", base.lerp(tint, 0.82))
	return true


func _update_clips_for_weapon(weapon_id: String) -> void:
	if _animation == null:
		return
	var use_guard := (weapon_id == "STONE_SPEAR")
	_idle_clip = &"GuardIdle" if (use_guard and _animation.has_animation(&"GuardIdle")) else &"Idle"
	_walk_clip = &"GuardWalk" if (use_guard and _animation.has_animation(&"GuardWalk")) else &"Walk"
	match weapon_id:
		"UNARMED":
			# An unarmed Shaman still fights with the spirit staff's cast (the class attack is SHAMAN_CAST).
			if not (_class_key == "SHAMAN" and _set_role_clip(&"specialist", &"ShamanCast")):
				_attack_clip = &"Attack"
		"WOODEN_CLUB":
			_set_role_clip(&"combat", &"ClubSmash")
		"GREAT_SPEAR":
			_set_role_clip(&"leader", &"LeaderCleave")
		"STONE_SPEAR":
			_attack_clip = &"Attack"
		"FLINT_DIRK", "DEEP_SHIV":
			_set_role_clip(&"combat", &"KnifeSlash")
		"HUNTING_BOW":
			_set_role_clip(&"combat", &"BowRelease")
		"WAR_CLUB", "OBSIDIAN_CLEAVER", "GLOOM_CLUB":
			_set_role_clip(&"combat", &"ClubSmash")
		"BARBED_JAVELIN":
			_set_role_clip(&"combat", &"JavelinCast")
		"RAWHIDE_SLING":
			if _animation.has_animation(&"ga/Combat_SlingRelease"):
				_attack_clip = &"ga/Combat_SlingRelease"
			else:
				_set_role_clip(&"combat", &"JavelinCast")


func sync_equipment(tier: int, armored: bool) -> void:
	if _armor != null:
		_armor.visible = armored
	var eff_tier := maxi(tier, 3) if _force_obsidian_weapon else tier
	for shader in _tier_surfaces:
		if not is_instance_valid(shader):
			continue
		var base: Color = shader.get_meta("base_tint")
		var tint := base.lightened(0.24) if eff_tier == 2 else base
		if eff_tier >= 3:
			tint = base.lerp(Color(0.11, 0.09, 0.14), 0.65)
		shader.set_shader_parameter("base_color", tint)


func _mount(skeleton: Skeleton3D, bone_name: String, slot_name: String, asset: String,
		offset: Vector3, orientation := Basis.IDENTITY) -> bool:
	return _mount_glb(skeleton, bone_name, slot_name, "%s/%s.glb" % [GEAR, asset], offset, orientation)


func _mount_glb(skeleton: Skeleton3D, bone_name: String, slot_name: String, glb_path: String,
		offset: Vector3, orientation := Basis.IDENTITY) -> bool:
	var item := _instantiate_model(glb_path)
	if item == null:
		return false
	if _mount_item(skeleton, bone_name, slot_name, item, offset, orientation):
		# The static role kits and dynamic loadout both need the authored
		# grip anchor. Mark the fit so sync cannot subtract it a second time.
		if slot_name == "Offhand" and ShieldArt.is_refit(item.scene_file_path):
			var handle := WeaponGeometry.fit_shield_handle(item, null)
			item.position -= item.basis * handle
			item.set_meta("shield_grip_anchored", true)
			item.set_meta("shield_face", item.basis.z * (-1.0 if glb_path.ends_with("hide_buckler.glb") else 1.0))
		return true
	item.free()
	return false


func _mount_item(skeleton: Skeleton3D, bone_name: String, slot_name: String, item: Node3D,
		offset: Vector3, orientation: Basis) -> bool:
	var bone := skeleton.find_bone(bone_name)
	if bone < 0:
		return false
	var slot := BoneAttachment3D.new()
	slot.name = slot_name
	slot.bone_name = bone_name
	skeleton.add_child(slot)
	slot.add_child(item)
	for node in item.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Gear is authored in Godot model axes. Convert the rest-axis offset to bone space.
	var inverse_rest := skeleton.get_bone_global_rest(bone).basis.inverse()
	item.transform = Transform3D(inverse_rest * orientation, inverse_rest * offset)
	return true


static func _instantiate_model(path: String) -> Node3D:
	if ShieldArt.is_source(path):
		var selected := ShieldArt.resolve(path)
		var shield := _instantiate_original(selected)
		return shield if shield != null else _instantiate_original(path)
	if _review_pending:
		_review_pending = false
		for group in ["weapons30", "wearables30"]:
			if not ("--" + group) in OS.get_cmdline_user_args():
				continue
			var table: String = "res://scripts/entities/" + group + ".json"
			if FileAccess.file_exists(table):
				var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(table))
				if parsed is Dictionary:
					_review_gear.merge(parsed)
	if _review_gear.has(path):
		var candidate: String = _review_gear[path].path
		if ResourceLoader.exists(candidate, "PackedScene"):
			var replacement := _instantiate_original(candidate)
			if replacement != null:
				return replacement
	var chosen := CaveArt.kin(EquipmentArt.resolve(path))
	var model := _instantiate_original(chosen)
	return model if model != null or chosen == path else _instantiate_original(path)


static func _instantiate_original(path: String) -> Node3D:
	var scene: PackedScene = null
	if _scene_cache.has(path):
		scene = _scene_cache[path] as PackedScene
	elif _scene_requests.has(path):
		# A background load is still running. Collect it rather than loading the file twice.
		_scene_requests.erase(path)
		scene = ResourceLoader.load_threaded_get(path) as PackedScene
		if scene != null:
			_scene_cache[path] = scene
	else:
		if not ResourceLoader.exists(path, "PackedScene"):
			return null
		scene = load(path) as PackedScene
		if scene != null:
			_scene_cache[path] = scene
	if scene == null:
		return null
	return scene.instantiate() as Node3D
