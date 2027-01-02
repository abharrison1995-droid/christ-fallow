extends CanvasLayer
## Crisp 2D screen-space world nameplates, landmark labels, and the unified two-stage
## floating Interact keycap. Mounted above the 3D viewport and PSX post-process pass
## (layer 2) and below the HUD/modals layer (layer 3).

const Iron = preload("res://scripts/ui/iron_oxblood_theme.gd")
const FeralRecruitment = preload("res://scripts/core/feral_recruitment.gd")
const Farming = preload("res://scripts/core/farming_rules.gd")
const Gathering = preload("res://scripts/core/gathering_rules.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const OchreHud = preload("res://scripts/ui/ochre_hud.gd")
## Iron & Oxblood obsidian plates and keycaps with tarnished brass rim.
const PLATE_STONE := Iron.SLAB
const PLATE_RIM := Iron.BRASS
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const PlayerInteraction = preload("res://scripts/entities/player_interaction.gd")
const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const HomePeek = preload("res://scripts/ui/household_peek.gd")

## Tiered nameplate visibility ranges (metres from active camera / leader).
const RANGE_LEADER := 44.0
const FADE_LEADER := 34.0
const RANGE_BOSS := 40.0
const FADE_BOSS := 30.0
const RANGE_LANDMARK := 28.0
const FADE_LANDMARK := 20.0
const RANGE_RALLY := 48.0
const FADE_RALLY := 36.0
const RANGE_REGULAR_UNIT := 10.0
const FADE_REGULAR_UNIT := 7.0
const RANGE_STATUS_UNIT := 14.0
const FADE_STATUS_UNIT := 10.0
const RANGE_WILDLIFE := 10.0
const FADE_WILDLIFE := 7.0
const APPROACH_PAD := 4.5

var _hud: Control = null
var _canvas: Control = null
var _home_peek: PanelContainer
var _custom_anchors: Dictionary = {}

## Computed each frame for drawing and verifier inspection.
var _battle_pips: Array[Dictionary] = []
var _focus: Dictionary = {}
var _chief_level := 1
var _drawn_nameplates: Array[Dictionary] = []
var _drawn_keycaps: Array[Dictionary] = []
var _active_keycap: Dictionary = {}
var _overlay_active: bool = false


func _init() -> void:
	name = "WorldPromptsOverlay"
	layer = 2


func bind_hud(hud: Control) -> void:
	_hud = hud


func _ready() -> void:
	_canvas = Control.new()
	_canvas.name = "PromptsCanvas"
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)
	_home_peek=HomePeek.new()
	_canvas.add_child(_home_peek)
	if Preferences != null and Preferences.has_signal("changed") and not Preferences.changed.is_connected(refresh_now):
		Preferences.changed.connect(refresh_now)


func _exit_tree() -> void:
	if Preferences != null and Preferences.has_signal("changed") and Preferences.changed.is_connected(refresh_now):
		Preferences.changed.disconnect(refresh_now)


func register_anchor(id: String, spec: Dictionary) -> void:
	if id.is_empty():
		return
	_custom_anchors[id] = spec.duplicate()


func unregister_anchor(id: String) -> void:
	_custom_anchors.erase(id)


func clear_custom_anchors() -> void:
	_custom_anchors.clear()


func is_overlay_active() -> bool:
	return _overlay_active


func get_visible_nameplates() -> Array[Dictionary]:
	return _drawn_nameplates


func get_visible_keycaps() -> Array[Dictionary]:
	return _drawn_keycaps


func get_active_keycap() -> Dictionary:
	return _active_keycap


func refresh_now() -> void:
	_rebuild_entries()
	if is_instance_valid(_canvas):
		_canvas.queue_redraw()


func _process(_delta: float) -> void:
	refresh_now()


func _should_display() -> bool:
	if not GameState.game_active or GameState.is_paused or GameState.campaign_finished:
		return false
	if is_instance_valid(_hud):
		if not _hud.visible or _hud.blocks_world_input():
			return false
	return true


func _rebuild_entries() -> void:
	_battle_pips.clear()
	_focus = {}
	_drawn_nameplates.clear()
	_drawn_keycaps.clear()
	_active_keycap = {}
	_overlay_active = false

	if not _should_display():
		if is_instance_valid(_home_peek):_home_peek.reset()
		visible = false
		return

	var viewport: Viewport = get_viewport()
	if viewport == null:
		if is_instance_valid(_home_peek):_home_peek.reset()
		visible = false
		return
	var camera: Camera3D = viewport.get_camera_3d()
	if not is_instance_valid(camera):
		if is_instance_valid(_home_peek):_home_peek.reset()
		visible = false
		return

	visible = true
	_overlay_active = true

	var vp_size: Vector2 = viewport.get_visible_rect().size
	var pc: Node = GameState.player_controller if is_instance_valid(GameState.player_controller) else null
	var leader: Node3D = pc.leader_unit as Node3D if pc != null and is_instance_valid(pc.leader_unit) else (GameState.get_faction_leader(0) as Node3D)
	_chief_level = int(leader.get("unit_level")) if is_instance_valid(leader) else 1
	var leader_pos: Vector3 = leader.global_position if is_instance_valid(leader) else camera.global_position
	var cam_pos: Vector3 = camera.global_position
	var interact_key: String = Preferences.keybind_text("interact") if Preferences != null else "E"

	# 1. Single active interact target from PlayerInteraction authority
	var active_target: Dictionary = {}
	if pc != null and is_instance_valid(leader):
		active_target = PlayerInteraction.get_active_interact_target(pc)
	var active_id: String = str(active_target.get("id", ""))

	# 2. Gather world nameplates & approach keycaps
	var active_interior: Node = GameState.active_interior() if GameState.has_method("active_interior") else null
	if active_interior != null and active_interior.is_active():
		_collect_interior_entries(active_interior, camera, vp_size, cam_pos, leader_pos, active_id, interact_key)
	else:
		_collect_overworld_entries(camera, vp_size, cam_pos, leader, leader_pos, pc, active_id, interact_key)

	if not _focus.is_empty():
		var actor: Node3D = _focus.actor
		_try_add_nameplate("focus:%d" % actor.get_instance_id(), "regular", _focus.anchor,
			_focus.title, "", Iron.BONE, RANGE_LEADER, FADE_LEADER, camera, vp_size, cam_pos, actor)

	# 3. Collect custom registered anchors
	for anchor_id: String in _custom_anchors:
		var spec: Dictionary = _custom_anchors[anchor_id]
		var world_pos: Vector3 = spec.get("position", Vector3.INF) as Vector3
		if not world_pos.is_finite():
			continue
		var max_d: float = float(spec.get("max_dist", RANGE_LANDMARK))
		var fade_d: float = float(spec.get("fade_dist", max_d * 0.72))
		_try_add_nameplate(anchor_id, str(spec.get("tier", "landmark")), world_pos, str(spec.get("title", "")),
			str(spec.get("subtitle", "")), spec.get("color", Look.BONE) as Color, max_d, fade_d,
			camera, vp_size, cam_pos)

	# 4. Always emit the single active interact keycap if in front of camera
	if not active_target.is_empty():
		var pos_v: Variant = active_target.get("position", Vector3.INF)
		if pos_v is Vector3 and (pos_v as Vector3).is_finite():
			var wp: Vector3 = pos_v as Vector3
			var proj: Dictionary = _project_point(camera, vp_size, wp, 36.0)
			if bool(proj["visible"]):
				var kc := {
					"id": active_id,
					"active": true,
					"key": interact_key,
					"verb": str(active_target.get("verb", "Interact")),
					"display_verb": "Offer Food | Move clear to gather" if active_target.get("gather_conflict",false) else str(active_target.get("verb","Interact")),
					"label": str(active_target.get("label", "")),
					"kind": str(active_target.get("kind", "")),
					"screen_pos": proj["pos"] as Vector2,
					"distance": leader_pos.distance_to(wp),
					"alpha": 1.0,
				}
				_active_keycap = kc
				_drawn_keycaps.append(kc)

	if is_instance_valid(_home_peek):
		if _active_keycap.get("kind","")=="home":
			_home_peek.sync_target(active_target.get("target") as Node3D,interact_key,_active_keycap.screen_pos,vp_size)
		else:
			_home_peek.reset()

	# Sort nameplates back-to-front so closer plates draw on top
	_drawn_nameplates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["distance"]) > float(b["distance"])
	)


func _collect_overworld_entries(camera: Camera3D, vp_size: Vector2, cam_pos: Vector3,
		leader: Node3D, leader_pos: Vector3, pc: Node, active_id: String, interact_key: String) -> void:
	var now := Time.get_ticks_msec()
	var custom := GameState.is_custom_battle()
	# Units: leaders (far), status/feral units (medium), regular villagers (close)
	if GameState.units_container != null:
		for u_node: Node in GameState.units_container.get_children():
			var u := u_node as Node3D
			if not is_instance_valid(u) or not u.visible or u.has_meta("arena_finished") or u.get("is_dead") == true:
				continue
			if u.get("_first_person_hidden") == true:
				continue
			if u.has_meta("opening_captive") or u.has_meta("opening_boss"):
				continue
			var fid: int = int(u.get("faction_id"))
			var is_leader: bool = u.get("is_leader") == true
			var u_pos: Vector3 = u.global_position
			var dist_cam: float = cam_pos.distance_to(u_pos)
			var dist_leader: float = leader_pos.distance_to(u_pos)
			var rider_lift: float = float(u.get("_rider_lift")) if u.get("_rider_lift") != null else 0.0
			var height_scale: float = 1.0
			var lin_v: Variant = u.get("lineage")
			if lin_v != null:
				var eff_lin: int = GameData.resolve_effective_lineage(int(lin_v), u.get("is_caveman") == true)
				height_scale = float(GameData.LINEAGE_DATA[eff_lin]["height_scale"])

			var fighting: bool = custom or u.get("is_arena_combatant") == true \
				or u.get("is_arena_opponent") == true or u.get("_band_engaged") == true \
				or int(u.get("battle_marker_until")) > now \
				or is_instance_valid(u.get("_self_defense_target")) or u.get("_npc_melee_swing") != null
			if fighting and u.get("is_wounded") != true:
				var point := u_pos + Vector3.UP * (2.28 * height_scale + rider_lift)
				_add_pip(u, fid, point, str(u.get("unit_name")), camera, vp_size)
				continue

			if is_leader:
				if dist_cam > RANGE_LEADER or u.get("is_wounded") == true:
					continue
				var identity: Array = GameData.LEADER_IDENTITIES.get(fid, [])
				if identity.is_empty() and GameState.factions.has(fid) and fid >= 7:
					var fdata: Dictionary = GameState.factions[fid]
					identity = [str(fdata.get("leader_title", "Founder")), str(fdata.get("name", "Emergent Tribe"))]
				if identity.is_empty():
					continue
				var anchor: Vector3 = u_pos + Vector3.UP * (2.35 * height_scale + (0.45 if fid == 0 else 0.6) + rider_lift)
				var tint: Color = GameState.faction_color(fid).lightened(0.45)
				var title: String = "%s %s" % [str(identity[0]), str(u.get("unit_name"))]
				var sub: String = str(identity[1])
				_try_add_nameplate("leader:%d" % int(u.get("unit_id")), "leader", anchor, title, sub,
					tint, RANGE_LEADER, FADE_LEADER, camera, vp_size, cam_pos, u)
				if fid > 0:
					var nid := "rival:%d" % int(u.get("unit_id"))
					if nid != active_id and dist_leader <= Layout.SCAN_RANGE_NEGOTIATE + APPROACH_PAD:
						_try_add_approach_keycap(nid, anchor + Vector3.UP * 0.45, interact_key, dist_leader,
							Layout.SCAN_RANGE_NEGOTIATE + APPROACH_PAD, camera, vp_size)
				continue

			# Non-leader units: check special states first
			var is_wounded: bool = u.get("is_wounded") == true
			var is_revolting: bool = u.get("is_revolting") == true or fid == -2
			var arena_rec: float = float(u.get("arena_recovery_remaining")) if u.get("arena_recovery_remaining") != null else 0.0
			var is_feral: bool = fid == -1
			var uid: int = int(u.get("unit_id"))
			var uname: String = str(u.get("unit_name"))

			if is_wounded:
				if dist_cam <= RANGE_STATUS_UNIT:
					var wl_text := ""
					var wl_col := Color(1.0, 0.72, 0.22)
					if u.get("is_healing_in_shack") == true:
						wl_text = "Healing at Shack"
						wl_col = Color(0.45, 0.95, 0.60)
					elif u.get("being_rescued") == true:
						wl_text = "Being Rescued"
						wl_col = Color(0.55, 0.85, 1.0)
					else:
						wl_text = "Wounded · %ds" % ceili(maxf(float(u.get("wounded_timer")), 0.0))
					var w_anchor: Vector3 = u_pos + Vector3.UP * 1.45
					_try_add_nameplate("unit:%d" % uid, "regular", w_anchor, uname, wl_text,
						wl_col, RANGE_STATUS_UNIT, FADE_STATUS_UNIT, camera, vp_size, cam_pos, u)
					if u.get("is_healing_in_shack") != true and int(u.get("original_faction_id")) == 0:
						var aid_id := "wounded:%d" % uid
						if aid_id != active_id and dist_leader <= Layout.SCAN_RANGE_FIELD_AID + APPROACH_PAD:
							_try_add_approach_keycap(aid_id, w_anchor + Vector3.UP * 0.45, interact_key, dist_leader,
								Layout.SCAN_RANGE_FIELD_AID + APPROACH_PAD, camera, vp_size)
			elif is_feral:
				var fstate: String = str(u.get("feral_state"))
				var max_r: float = RANGE_STATUS_UNIT if fstate in ["subdued", "captive"] else RANGE_REGULAR_UNIT
				var fade_r: float = FADE_STATUS_UNIT if fstate in ["subdued", "captive"] else FADE_REGULAR_UNIT
				if dist_leader <= max_r:
					var sub_f := "Captive" if fstate == "captive" else ("Subdued" if fstate == "subdued" else "Wanderer")
					var f_anchor: Vector3 = u_pos + Vector3.UP * (2.35 * height_scale)
					_try_add_nameplate("unit:%d" % uid, "regular", f_anchor, uname if not uname.is_empty() else "Wanderer",
						sub_f if not uname.is_empty() else "", Look.GOLD, max_r + 14.0, fade_r + 12.0, camera, vp_size, cam_pos, u)
				var f_reach: float = Layout.SCAN_RANGE_FIELD_AID if fstate in ["subdued", "captive"] else 4.2
				var f_key_id: String = ("captive:%d" if fstate == "captive" else ("subdued:%d" if fstate == "subdued" else "feral:%d")) % uid
				if f_key_id != active_id and dist_leader <= f_reach + APPROACH_PAD:
					_try_add_approach_keycap(f_key_id, u_pos + Vector3.UP * (2.65 * height_scale), interact_key,
						dist_leader, f_reach + APPROACH_PAD, camera, vp_size)
			elif is_revolting or arena_rec > 0.0:
				if dist_cam <= RANGE_STATUS_UNIT:
					var st_text := "Revolting" if is_revolting else ("Recovering (%ds)" % ceili(arena_rec))
					var st_col := Look.DANGER if is_revolting else Color(0.95, 0.72, 0.28)
					_try_add_nameplate("unit:%d" % uid, "regular", u_pos + Vector3.UP * (2.55 * height_scale + rider_lift),
						uname, st_text, st_col, RANGE_STATUS_UNIT, FADE_STATUS_UNIT, camera, vp_size, cam_pos, u)
			elif dist_leader <= RANGE_REGULAR_UNIT:
				var r_anchor: Vector3 = u_pos + Vector3.UP * (2.30 * height_scale + rider_lift)
				var r_col: Color = Look.BONE if fid == 0 else GameState.faction_color(fid).lightened(0.4)
				_try_add_nameplate("unit:%d" % uid, "regular", r_anchor, uname, "",
					r_col, RANGE_REGULAR_UNIT + 14.0, FADE_REGULAR_UNIT + 12.0, camera, vp_size, cam_pos, u)

	# Wildlife: bosses (far), regular animals & mounts (close)
	if GameState.wildlife_container != null:
		for w_node: Node in GameState.wildlife_container.get_children():
			var w := w_node as Node3D
			if not is_instance_valid(w) or not w.visible or w.has_meta("arena_finished") or w.get("is_dead") == true:
				continue
			if int(w.get("rider_unit_id")) != 0:
				continue
			var is_boss: bool = w.get("is_boss") == true
			var w_pos: Vector3 = w.global_position
			var dist_cam: float = cam_pos.distance_to(w_pos)
			var dist_leader: float = leader_pos.distance_to(w_pos)
			var w_name: String = str(w.get("animal_name"))
			var w_anchor: Vector3 = w_pos + Vector3.UP * (3.1 if is_boss else 1.85)
			var wid: int = w.get_instance_id()

			if w.get("is_arena_opponent") == true or is_instance_valid(w.get("_target_unit")) or w.get("is_raiding") == true:
				_add_pip(w, 5 if w.get("is_arena_opponent") == true else -6, w_anchor, w_name, camera, vp_size)
				if not is_boss:
					continue
			if is_boss:
				if dist_cam <= RANGE_BOSS:
					_try_add_nameplate("boss:%d" % wid, "boss", w_anchor, w_name, "Apex",
						Look.DANGER.lightened(0.2), RANGE_BOSS, FADE_BOSS, camera, vp_size, cam_pos, w)
			elif dist_leader <= RANGE_WILDLIFE:
				var status: String = _wildlife_status(w)
				var w_col: Color = Look.MOSS if int(w.get("owner_faction")) == 0 else Look.BONE
				_try_add_nameplate("wildlife:%d" % wid, "regular", w_anchor, w_name, status,
					w_col, RANGE_WILDLIFE + 14.0, FADE_WILDLIFE + 12.0, camera, vp_size, cam_pos, w)

			if w.has_method("can_interact") and w.can_interact(0):
				var w_key_id := "wildlife:%d" % wid
				if w_key_id != active_id and dist_leader <= Layout.SCAN_RANGE_LIVESTOCK + APPROACH_PAD:
					_try_add_approach_keycap(w_key_id, w_anchor + Vector3.UP * 0.45, interact_key,
						dist_leader, Layout.SCAN_RANGE_LIVESTOCK + APPROACH_PAD, camera, vp_size)

	# Cave mouths (landmarks — visible from farther out)
	var opening: Node = GameState.opening_cavern() if GameState.has_method("opening_cavern") else null
	if opening != null and is_instance_valid(opening.get("_exterior")) and not opening.is_active():
		var mouth_pos: Vector3 = opening.mouth_target()
		if mouth_pos.is_finite():
			var d_mouth: float = leader_pos.distance_to(mouth_pos)
			var m_anchor: Vector3 = (opening.get("_exterior") as Node3D).to_global(Vector3(0.0, 4.4, 1.2))
			var m_sub := "Sealed by rockfall" if (str(opening.get("state")) != "pending" or opening.get("left_cave") == true) else "Cave Entrance"
			_try_add_nameplate("landmark:waking_hollow", "landmark", m_anchor, "The Waking Hollow", m_sub,
				Color(1.0, 0.93, 0.48), RANGE_LANDMARK, FADE_LANDMARK, camera, vp_size, cam_pos)
			if "outside:waking_hollow" != active_id and str(opening.get("state")) == "pending" and opening.get("left_cave") != true \
					and d_mouth <= float(opening.MOUTH_REACH) + APPROACH_PAD:
				_try_add_approach_keycap("outside:waking_hollow", m_anchor + Vector3.UP * 0.45, interact_key,
					d_mouth, float(opening.MOUTH_REACH) + APPROACH_PAD, camera, vp_size)

	var cave_exp: Node = GameState.world_node.cave_expedition if is_instance_valid(GameState.world_node) else null
	if cave_exp != null and not cave_exp.is_active() and cave_exp.has_method("_pilot_cave"):
		var pilot_cave: Node3D = cave_exp.call("_pilot_cave") as Node3D
		if is_instance_valid(pilot_cave):
			var c_anchor: Vector3 = pilot_cave.to_global(Vector3(0.0, 4.5, 4.6))
			var d_cave: float = leader_pos.distance_to(pilot_cave.global_position + Vector3(0.0, 0.0, 4.0))
			var c_sub := "Torch %d%%" % roundi(float(cave_exp.torch_fuel) / float(cave_exp.STARTER_FUEL) * 100.0)
			if is_instance_valid(leader) and pc != null and not cave_exp.can_enter(leader, pc):
				c_sub = str(cave_exp.call("_entry_prompt_refusal", leader, pc))
			_try_add_nameplate("landmark:hollow_jaw", "landmark", c_anchor, "Hollow Jaw", c_sub,
				Look.BONE, RANGE_LANDMARK, FADE_LANDMARK, camera, vp_size, cam_pos)
			if "outside:hollow_jaw" != active_id and d_cave <= 5.5 + APPROACH_PAD:
				_try_add_approach_keycap("outside:hollow_jaw", c_anchor + Vector3.UP * 0.45, interact_key,
					d_cave, 5.5 + APPROACH_PAD, camera, vp_size)

	# Shrines, Obsidian Cache, Signature & Seasonal Deposits, Weapon Bench
	_collect_overworld_sites(camera, vp_size, cam_pos, leader_pos, active_id, interact_key)

	# Approach keycaps for nearby hand-collectible resource nodes
	if GameState.resources_container != null:
		var approach_r: float = Layout.SCAN_RANGE_HARVEST + APPROACH_PAD
		for n_node: Node in GameState.resources_container.get_children():
			var n := n_node as Node3D
			if not is_instance_valid(n) or not n.visible:
				continue
			if not Gathering.can_hand_collect(n, GameState):
				continue
			var d_n: float = leader_pos.distance_to(n.global_position)
			if d_n > approach_r:
				continue
			var gid := "gather:%d" % n.get_instance_id()
			if gid != active_id:
				_try_add_approach_keycap(gid, n.global_position + Vector3.UP * 1.15, interact_key,
					d_n, approach_r, camera, vp_size)

	# Rally marker
	var cmd: Node = GameState.combat_command_system if is_instance_valid(GameState.combat_command_system) else null
	if cmd != null and is_instance_valid(cmd.get("_rally_marker")):
		var rally: Node3D = cmd.get("_rally_marker") as Node3D
		if rally.visible:
			_try_add_nameplate("landmark:rally", "landmark", rally.global_position + Vector3.UP * 2.6,
				"Rally", "", Color(0.95, 0.78, 0.25), RANGE_RALLY, FADE_RALLY, camera, vp_size, cam_pos)

	# Tutorial beacon non-interact prompts (e.g. [LMB] Swing, [LMB] Place Here)
	if pc != null and pc.has_method("get_tutorial_beacon"):
		var beacon: Node3D = pc.get_tutorial_beacon()
		if is_instance_valid(beacon) and beacon.visible and beacon.has_method("get_prompt_text"):
			var ptext: String = str(beacon.get_prompt_text())
			if not ptext.is_empty() and ptext.begins_with("[LMB]"):
				_try_add_nameplate("beacon:prompt", "landmark", beacon.global_position + Vector3.UP * 2.15,
					ptext, "", Color(1.0, 0.93, 0.48), 18.0, 13.0, camera, vp_size, cam_pos)


func _collect_overworld_sites(camera: Camera3D, vp_size: Vector2, cam_pos: Vector3,
		leader_pos: Vector3, active_id: String, interact_key: String) -> void:
	var world: Node = GameState.world_node if is_instance_valid(GameState.world_node) else null
	if world == null:
		return

	# Shrines
	var sites: Node = world.get("_world_sites") as Node
	if sites != null and GameState.shrines != null:
		var models: Dictionary = sites.get("shrine_models") if sites.get("shrine_models") is Dictionary else {}
		var active_shrine: Dictionary = GameState.shrines.active
		if active_shrine.get("id") == GameState.shrines.camp.ID:
			var captive: Node3D = active_shrine.get("victim")
			if is_instance_valid(captive):
				_try_add_nameplate("camp_victim", "landmark", captive.global_position + Vector3.UP * 1.8,
					"Possessed villager", "Protect", Look.BONE, RANGE_LANDMARK, FADE_LANDMARK, camera, vp_size, cam_pos)
		for sid: String in models:
			var root_n: Node3D = models[sid] as Node3D
			if not is_instance_valid(root_n):
				continue
			var interact_node: Node3D = root_n.get_node_or_null("Interact") as Node3D
			var anchor: Vector3 = (interact_node.global_position if interact_node != null else root_n.global_position) + Vector3.UP * 2.5
			var d_s: float = leader_pos.distance_to(root_n.global_position)
			if active_shrine.get("id") == sid:
				var terms: Dictionary = active_shrine["terms"]
				var sub := ""
				if terms.event == "possession":
					sub = "Slay the masked demon"
					var victim: Node3D = active_shrine.get("victim")
					if is_instance_valid(victim):
						_try_add_nameplate("possessed:" + sid, "landmark", victim.global_position + Vector3.UP * 1.8,
							"Possessed villager", "Break the demon’s hold", Look.BONE, RANGE_LANDMARK, FADE_LANDMARK, camera, vp_size, cam_pos)
				elif str(terms.get("event", "")) == "hold_the_ritual":
					sub = "%ds remaining" % ceili(float(active_shrine["remaining"]))
				elif str(terms.get("event", "")) == "raid_waves":
					sub = "Wave %d" % int(active_shrine["wave"])
				_try_add_nameplate("shrine:" + sid, "landmark", anchor, str(terms.get("title", "Shrine")), sub,
					Look.GOLD, RANGE_LANDMARK, FADE_LANDMARK, camera, vp_size, cam_pos)
			elif GameState.shrines.status(sid, GameState) == "armed" and d_s <= RANGE_LANDMARK:
				var s_title := "Bone Shrine" if sid.contains("bone") else "Ritual Site"
				var threat = GameState.shrines.infestation
				var status := "Armed"
				if threat.fronts.has(sid):
					status = "Demon pressure %d/3" % threat.fronts[sid] if threat.threatened(sid) else "Liberated · Trial ready"
				if GameState.shrines.regions.locked(sid):
					status = "Region locked"
				_try_add_nameplate("shrine:" + sid, "landmark", anchor, s_title, status,
					Look.GOLD, RANGE_LANDMARK, FADE_LANDMARK, camera, vp_size, cam_pos)
				if "shrine:" + sid != active_id and d_s <= 6.0 + APPROACH_PAD:
					_try_add_approach_keycap("shrine:" + sid, anchor + Vector3.UP * 0.45, interact_key,
						d_s, 6.0 + APPROACH_PAD, camera, vp_size)

	# Obsidian cache
	var cache: Node3D = world.get("_obsidian_cache") as Node3D
	if is_instance_valid(cache) and cache.visible and not GameState.obsidian_cache_claimed:
		var d_c: float = leader_pos.distance_to(cache.global_position)
		if d_c <= 18.0:
			var c_anchor := cache.global_position + Vector3.UP * 1.1
			_try_add_nameplate("landmark:obsidian_cache", "landmark", c_anchor, "Obsidian Cache", "",
				Look.GOLD, 18.0, 13.0, camera, vp_size, cam_pos)
			if "obsidian_cache" != active_id and d_c <= 5.5 + APPROACH_PAD:
				_try_add_approach_keycap("obsidian_cache", c_anchor + Vector3.UP * 0.45, interact_key,
					d_c, 5.5 + APPROACH_PAD, camera, vp_size)

	# Signature deposits
	var sig_deps: Variant = world.get("_signature_deposits")
	if sig_deps is Dictionary:
		for res: String in (sig_deps as Dictionary):
			if GameState.signature_samples.has(res):
				continue
			var dep: Node3D = (sig_deps as Dictionary)[res] as Node3D
			if not is_instance_valid(dep):
				continue
			var d_dep: float = leader_pos.distance_to(dep.global_position)
			if d_dep <= 18.0:
				_try_add_nameplate("sig:" + res, "landmark", dep.global_position + Vector3.UP * 2.15,
					GameData.resource_label(res), "Deposit", Look.GOLD, 18.0, 13.0, camera, vp_size, cam_pos)

	# Seasonal deposits
	var sea_deps: Variant = world.get("_seasonal_deposits")
	if sea_deps is Dictionary:
		for dep_id: String in (sea_deps as Dictionary):
			if not Seasonal.active(dep_id, GameState.get_season_index(), GameState.seasonal_deposits_collected):
				continue
			var dep: Node3D = (sea_deps as Dictionary)[dep_id] as Node3D
			if not is_instance_valid(dep):
				continue
			var d_dep: float = leader_pos.distance_to(dep.global_position)
			if d_dep <= 18.0:
				_try_add_nameplate("sea:" + dep_id, "landmark", dep.global_position + Vector3.UP * 1.65,
					str(Seasonal.DEPOSITS[dep_id][0]), "Seasonal", Look.MOSS, 18.0, 13.0, camera, vp_size, cam_pos)

	# Player Weapon Bench, Arena, Outpost approach keycaps
	if GameState.buildings_container != null:
		for b_node: Node in GameState.buildings_container.get_children():
			var b := b_node as Node3D
			if not is_instance_valid(b) or int(b.get("faction_id")) != 0 or b.get("is_destroyed") == true:
				continue
			var btype: String = str(b.get("building_type"))
			var d_b: float = leader_pos.distance_to(b.global_position)
			if b.get("is_constructed") != true:
				var bp_id := "blueprint:%d" % b.get_instance_id()
				if bp_id != active_id and d_b <= Layout.SCAN_RANGE_CONSTRUCTION_ASSIST + APPROACH_PAD:
					_try_add_approach_keycap(bp_id, b.global_position + Vector3.UP * 1.9, interact_key,
						d_b, Layout.SCAN_RANGE_CONSTRUCTION_ASSIST + APPROACH_PAD, camera, vp_size)
				continue
			if btype == "WEAPON_BENCH" and d_b <= 10.5:
				var b_anchor := b.global_position + Vector3.UP * 1.95
				_try_add_nameplate("bench:%d" % b.get_instance_id(), "landmark", b_anchor, "Weapon Bench", "",
					Look.BONE, 12.0, 9.0, camera, vp_size, cam_pos)
				var b_key_id := "weapon_bench:%d" % b.get_instance_id()
				if b_key_id != active_id:
					_try_add_approach_keycap(b_key_id, b_anchor + Vector3.UP * 0.45, interact_key,
						d_b, 10.5, camera, vp_size)
			elif btype == "ARENA" and d_b <= 7.2 + APPROACH_PAD:
				var a_id := "arena:%d" % b.get_instance_id()
				if a_id != active_id:
					_try_add_approach_keycap(a_id, b.global_position + Vector3.UP * 2.4, interact_key,
						d_b, 7.2 + APPROACH_PAD, camera, vp_size)
			elif btype == "OUTPOST" and d_b <= 6.5 + APPROACH_PAD:
				var o_id := "outpost:%d" % b.get_instance_id()
				if o_id != active_id:
					_try_add_approach_keycap(o_id, b.global_position + Vector3.UP * 2.4, interact_key,
						d_b, 6.5 + APPROACH_PAD, camera, vp_size)


func _collect_interior_entries(interior: Node, camera: Camera3D, vp_size: Vector2, cam_pos: Vector3,
		leader_pos: Vector3, active_id: String, interact_key: String) -> void:
	if not interior.has_method("get_overlay_prompts"):
		return
	var entries: Array = interior.get_overlay_prompts(leader_pos)
	for entry_v: Variant in entries:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		var eid: String = str(entry.get("id", ""))
		if entry.get("boss_actor") != null and is_instance_valid(_hud) and _hud.shows_boss_bar_for(entry.boss_actor):
			continue
		var wp: Vector3 = entry.get("position", Vector3.INF) as Vector3
		if not wp.is_finite():
			continue
		var title: String = str(entry.get("title", ""))
		var sub: String = str(entry.get("subtitle", ""))
		var tier: String = str(entry.get("tier", "landmark"))
		var col: Color = entry.get("color", Color("f1ddbf")) as Color
		var max_d: float = float(entry.get("max_dist", 14.0))
		var fade_d: float = max_d * 0.72
		if not title.is_empty():
			_try_add_nameplate(eid, tier, wp, title, sub, col, max_d, fade_d, camera, vp_size, cam_pos)
		if entry.get("interactable") == true:
			var interact_id: String = str(entry.get("interact_id", eid))
			var approach_r: float = float(entry.get("approach_dist", 7.0))
			var d_l: float = leader_pos.distance_to(wp)
			if interact_id != active_id and d_l <= approach_r:
				_try_add_approach_keycap(interact_id, wp + Vector3.UP * 0.42, interact_key,
					d_l, approach_r, camera, vp_size)


func _wildlife_status(animal: Node3D) -> String:
	var owner_fid: int = int(animal.get("owner_faction"))
	var atype: String = str(animal.get("animal_type"))
	if owner_fid < 0:
		if animal.get("is_rare_alpha") == true:
			return "Rare Alpha"
		if GameState.has_building(0, Farming.home_building(atype), true):
			return "Wild"
		var b_def: Dictionary = GameData.BUILDINGS.get(Farming.home_building(atype), {})
		return "Build " + str(b_def.get("name", "Pen"))
	if animal.has_method("can_mount") and animal.can_mount(0):
		var profile: Variant = animal.get("mount_profile")
		if profile is Dictionary and not (profile as Dictionary).is_empty() and animal.get("_nests_in_wild") != true:
			return "+%d%% speed" % roundi((float((profile as Dictionary).get("speed_mult", 1.0)) - 1.0) * 100.0)
		return "Mount"
	if animal.has_method("is_trained_mount") and animal.is_trained_mount(0):
		return preload("res://scripts/entities/wildlife_husbandry.gd").mount_refusal(animal)
	if owner_fid == 0:
		if float(animal.get("maturity_remaining")) > 0.0:
			return "Young"
		var profile2: Variant = animal.get("mount_profile")
		if profile2 is Dictionary and not (profile2 as Dictionary).is_empty():
			return "Training %d/%d" % [int(animal.get("training_feeds")), Farming.MOUNT_TRAINING]
		return "Tamed"
	return ""


func _project_point(camera: Camera3D, vp_size: Vector2, world_pos: Vector3, margin: float = 16.0) -> Dictionary:
	if camera.is_position_behind(world_pos):
		return {"visible": false, "pos": Vector2.ZERO}
	var sp: Vector2 = camera.unproject_position(world_pos)
	if sp.x < -margin or sp.x > vp_size.x + margin or sp.y < -margin or sp.y > vp_size.y + margin:
		return {"visible": false, "pos": sp}
	var clamped := Vector2(
		clampf(sp.x, margin, maxf(margin, vp_size.x - margin)),
		clampf(sp.y, margin, maxf(margin, vp_size.y - margin))
	)
	return {"visible": true, "pos": clamped}


func _try_add_nameplate(id: String, tier: String, world_pos: Vector3, title: String, subtitle: String,
		color: Color, max_dist: float, fade_dist: float, camera: Camera3D, vp_size: Vector2, cam_pos: Vector3, actor: Node = null) -> void:
	if title.is_empty() or (actor != null and is_instance_valid(_hud) and _hud.shows_boss_bar_for(actor)):
		return
	var dist: float = cam_pos.distance_to(world_pos)
	if dist > max_dist:
		return
	var proj: Dictionary = _project_point(camera, vp_size, world_pos, 24.0)
	if not bool(proj["visible"]):
		return
	var alpha: float = 1.0
	if dist > fade_dist and max_dist > fade_dist:
		alpha = clampf(1.0 - (dist - fade_dist) / (max_dist - fade_dist), 0.0, 1.0)
	if alpha <= 0.03:
		return
	var side := 0
	var threat := false
	if actor != null:
		side = int(actor.get("faction_id")) if actor.get("faction_id") != null else int(actor.get("owner_faction"))
		if actor.get("is_arena_opponent") == true:
			side = 5
		elif side == -3:
			side = int(actor.get("original_faction_id"))
		elif actor.get("owner_faction") == -1:
			side = -6
		if side != 0:
			var level_value := int(actor.get("unit_level"))
			title += "  ·  Lv. %d" % level_value
			threat = level_value > _chief_level
	_drawn_nameplates.append({
		"banner": GameState.faction_color(side) if actor != null else Color.TRANSPARENT,
		"mark": side,
		"threat": threat,
		"id": id,
		"tier": tier,
		"title": title,
		"subtitle": subtitle,
		"color": color,
		"screen_pos": proj["pos"] as Vector2,
		"distance": dist,
		"alpha": alpha,
	})


func _try_add_approach_keycap(id: String, world_pos: Vector3, key_text: String, dist: float,
		max_dist: float, camera: Camera3D, vp_size: Vector2) -> void:
	var proj: Dictionary = _project_point(camera, vp_size, world_pos, 28.0)
	if not bool(proj["visible"]):
		return
	var alpha: float = clampf(1.0 - maxf(0.0, (dist - max_dist * 0.65) / maxf(max_dist * 0.35, 0.5)), 0.25, 0.72)
	_drawn_keycaps.append({
		"id": id,
		"active": false,
		"key": key_text,
		"verb": "",
		"label": "",
		"kind": "approach",
		"screen_pos": proj["pos"] as Vector2,
		"distance": dist,
		"alpha": alpha,
	})


## Nameplate rectangles drawn this frame, so approach keycaps can clear them.
var _plate_rects: Array[Rect2] = []
var _cap_rects: Array[Rect2] = []


func get_battle_pips() -> Array[Dictionary]:
	return _battle_pips


func _add_pip(actor: Node3D, side: int, anchor: Vector3, title: String, camera: Camera3D, size: Vector2) -> void:
	var dist := camera.global_position.distance_to(anchor)
	if dist > RANGE_LEADER or camera.is_position_behind(anchor):
		return
	# Clear the actor's health bar in screen space at any camera distance.
	var pos := camera.unproject_position(anchor).round() - Vector2(0, 10)
	if not Rect2(Vector2.ZERO, size).grow(-7).has_point(pos):
		return
	var alpha := 1.0 - smoothstep(FADE_LEADER, RANGE_LEADER, dist)
	var banner := GameState.faction_color(side)
	_battle_pips.append({"pos": pos, "side": side, "accent": Color(banner, alpha)})
	if side == 0 or GameState.spectating_battle() or actor.get("is_boss") == true:
		return
	var aim := camera.unproject_position(actor.global_position + Vector3.UP)
	var score := aim.distance_to(size * 0.5)
	if score < float(_focus.get("score", 90.0)):
		_focus = {"actor": actor, "title": title, "anchor": anchor + Vector3.UP * 0.35, "score": score}


# The first two silhouettes read as a diamond and a downward pennant even without colour.
const MARKS := [
	[Vector2(0,-6), Vector2(5,0), Vector2(0,6), Vector2(-5,0)],
	[Vector2(-6,-4), Vector2(6,-4), Vector2(0,6)],
	[Vector2(-6,4), Vector2(0,-6), Vector2(6,4)],
	[Vector2(-5,-5), Vector2(5,-5), Vector2(5,2), Vector2(0,6), Vector2(-5,2)],
	[Vector2(-5,-4), Vector2(0,-1), Vector2(5,-4), Vector2(5,1), Vector2(0,6), Vector2(-5,1)],
	[Vector2(-5,-5), Vector2(5,-5), Vector2(5,5), Vector2(-5,5)],
	[Vector2(-6,0), Vector2(-3,-5), Vector2(3,-5), Vector2(6,0), Vector2(3,5), Vector2(-3,5)],
]


func _draw_mark(pos: Vector2, side: int, accent: Color) -> void:
	var shape: Array = MARKS[posmod(side, MARKS.size())]
	var outline := PackedVector2Array()
	var fill := PackedVector2Array()
	for point: Vector2 in shape:
		outline.append(pos + point * 1.4)
		fill.append(pos + point)
	_canvas.draw_colored_polygon(outline, Color(PLATE_STONE, accent.a))
	_canvas.draw_colored_polygon(fill, accent)
	if side < 0 or side >= 7:
		_canvas.draw_rect(Rect2(pos - Vector2(2,1), Vector2(4,2)), Color(PLATE_STONE, accent.a))


func _draw_canvas() -> void:
	if not _overlay_active or not is_instance_valid(_canvas):
		return
	var font_bold: Font = Look.body_bold_font()
	var font_reg: Font = Look.body_font()

	var player = GameState.player_controller
	if is_instance_valid(player) and player.target_lock.engaged():
		player.target_lock.draw(_canvas, player.camera)
	# 1. Draw nameplates
	_plate_rects.clear()
	_cap_rects.clear()
	for pip in _battle_pips:
		_draw_mark(pip.pos, pip.side, pip.accent)
	for np: Dictionary in _drawn_nameplates:
		_draw_nameplate(np, font_bold, font_reg)

	# 2. Draw dim/hollow approach keycaps first
	for kc: Dictionary in _drawn_keycaps:
		if kc.get("active") != true:
			_draw_approach_keycap(kc, font_bold)

	# 3. Draw the single active glowing keycap on top
	if not _active_keycap.is_empty() and not (is_instance_valid(_home_peek) and _home_peek.visible and _active_keycap.get("kind","")=="home"):
		_draw_active_keycap(_active_keycap, font_bold)


func _draw_nameplate(np: Dictionary, font_bold: Font, font_reg: Font) -> void:
	var pos: Vector2 = np["screen_pos"] as Vector2
	var tier: String = str(np["tier"])
	var title: String = str(np["title"])
	var sub: String = str(np["subtitle"])
	var col: Color = np["color"] as Color
	var alpha: float = float(np["alpha"])

	var title_size: int = 16 if tier in ["leader", "boss"] else (15 if tier == "landmark" else 14)
	var sub_size: int = 12
	var t_dim: Vector2 = font_bold.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, title_size)
	var s_dim: Vector2 = font_reg.get_string_size(sub, HORIZONTAL_ALIGNMENT_CENTER, -1, sub_size) if not sub.is_empty() else Vector2.ZERO

	var banner: Color = np.banner
	var inset := 19.0 if banner.a > 0 else 0.0
	var pad_x: float = 9.0
	var pad_y: float = 4.0
	var gap: float = 2.0 if not sub.is_empty() else 0.0
	var box_w: float = maxf(t_dim.x, s_dim.x) + pad_x * 2.0 + inset
	var box_h: float = t_dim.y + s_dim.y + gap + pad_y * 2.0
	var bounds := _canvas.get_viewport_rect().size
	pos.x = clampf(pos.x, box_w * 0.5 + 3.0, bounds.x - box_w * 0.5 - 3.0)
	pos.y = maxf(box_h + 3.0, pos.y)
	var rect := Rect2(Vector2(pos.x - box_w * 0.5, pos.y - box_h), Vector2(box_w, box_h))

	# Keep the banner separate from threat and status text.
	var ink: Color = OchreHud.plate_ink(col)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PLATE_STONE.r, PLATE_STONE.g, PLATE_STONE.b, 0.94 * alpha)
	var rim: Color = banner if inset > 0 else PLATE_RIM
	sb.border_color = Color(rim.r, rim.g, rim.b, 0.9 * alpha)
	sb.set_border_width_all(2 if tier in ["leader", "boss"] else 1)
	sb.set_corner_radius_all(3)
	sb.shadow_color = Color(0.06, 0.045, 0.035, 0.28 * alpha)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(0, 1)
	_canvas.draw_style_box(sb, rect)
	_plate_rects.append(rect)

	if inset > 0:
		var accent := Color(banner, alpha)
		_canvas.draw_rect(Rect2(rect.position.round(), Vector2(3, box_h)), accent)
		_draw_mark(Vector2(rect.position.x + 14, rect.get_center().y).round(), np.mark, accent)
		pos.x += inset * 0.5
		ink = Color("#f6ad83") if np.threat else Iron.BONE
	var text_col := Color(ink.r, ink.g, ink.b, alpha)
	var title_y: float = rect.position.y + pad_y + font_bold.get_ascent(title_size)
	var title_x: float = pos.x - t_dim.x * 0.5
	_canvas.draw_string(font_bold, Vector2(title_x, title_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, text_col)

	if not sub.is_empty():
		var sub_col := Color(Iron.ASH, alpha)
		var sub_y: float = rect.position.y + pad_y + t_dim.y + gap + font_reg.get_ascent(sub_size)
		var sub_x: float = pos.x - s_dim.x * 0.5
		_canvas.draw_string(font_reg, Vector2(sub_x, sub_y), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, sub_col)


func _draw_approach_keycap(kc: Dictionary, font_bold: Font) -> void:
	var pos: Vector2 = kc["screen_pos"] as Vector2
	var key_text: String = str(kc["key"])
	var alpha: float = float(kc["alpha"])
	var font_size: int = 12
	var k_dim: Vector2 = font_bold.get_string_size(key_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var cap_w: float = maxf(24.0, k_dim.x + 12.0)
	var cap_h: float = 24.0
	var rect := Rect2(pos - Vector2(cap_w * 0.5, cap_h * 0.5), Vector2(cap_w, cap_h))
	# A keycap that lands on a nameplate is drawn just above the plate, so it never covers the name or the role.
	for plate: Rect2 in _plate_rects:
		if plate.intersects(rect):
			rect.position.y = plate.position.y - cap_h - 3.0
	# Two dim keycaps in the same spot read as one: the second is not drawn.
	for drawn: Rect2 in _cap_rects:
		if drawn.intersects(rect.grow(2.0)):
			return
	_cap_rects.append(rect)

	var bg_alpha: float = 0.62 * alpha
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PLATE_STONE.r, PLATE_STONE.g, PLATE_STONE.b, minf(1.0, bg_alpha + 0.1))
	sb.border_color = Color(PLATE_RIM.r, PLATE_RIM.g, PLATE_RIM.b, 0.85 * alpha)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	_canvas.draw_style_box(sb, rect)

	var text_col := Color(OchreHud.INK.r, OchreHud.INK.g, OchreHud.INK.b, 0.92 * alpha)
	var tx: float = rect.position.x + (cap_w - k_dim.x) * 0.5
	var ty: float = rect.position.y + (cap_h - k_dim.y) * 0.5 + font_bold.get_ascent(font_size)
	_canvas.draw_string(font_bold, Vector2(tx, ty), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_col)


func _draw_active_keycap(kc: Dictionary, font_bold: Font) -> void:
	var pos: Vector2 = kc["screen_pos"] as Vector2
	var key_text: String = str(kc["key"])
	var verb: String = str(kc.get("display_verb",kc["verb"]))
	var key_font_size: int = 14
	var verb_font_size: int = 14

	var k_dim: Vector2 = font_bold.get_string_size(key_text, HORIZONTAL_ALIGNMENT_CENTER, -1, key_font_size)
	var v_dim: Vector2 = font_bold.get_string_size(verb, HORIZONTAL_ALIGNMENT_LEFT, -1, verb_font_size)
	var cap_w: float = maxf(28.0, k_dim.x + 14.0)
	var cap_h: float = 28.0
	var gap: float = 7.0
	var verb_pad_x: float = 9.0
	var total_w: float = cap_w + gap + v_dim.x + verb_pad_x * 2.0
	var start_x: float = pos.x - total_w * 0.5
	if verb!=str(kc["verb"]):start_x=clampf(start_x,8.0,maxf(8.0,_canvas.size.x-total_w-8.0))
	var top_y: float = pos.y - cap_h * 0.5
	# The lit prompt rises above a nameplate it would cover, so the name stays readable.
	var prompt_rect := Rect2(Vector2(start_x - 4.0, top_y - 4.0), Vector2(total_w + 8.0, cap_h + 8.0))
	for plate: Rect2 in _plate_rects:
		if plate.intersects(prompt_rect):
			top_y = minf(top_y, plate.position.y - cap_h - 7.0)

	# A soft red ochre glow around the whole active prompt
	var glow_sb := StyleBoxFlat.new()
	glow_sb.bg_color = Color(Look.OCHRE_RED.r, Look.OCHRE_RED.g, Look.OCHRE_RED.b, 0.22)
	glow_sb.set_corner_radius_all(8)
	_canvas.draw_style_box(glow_sb, Rect2(Vector2(start_x - 4.0, top_y - 4.0), Vector2(total_w + 8.0, cap_h + 8.0)))

	# Verb pill backing behind both cap & verb
	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = Color(PLATE_STONE.r, PLATE_STONE.g, PLATE_STONE.b, 0.96)
	pill_sb.border_color = PLATE_RIM
	pill_sb.set_border_width_all(1)
	pill_sb.set_corner_radius_all(6)
	_canvas.draw_style_box(pill_sb, Rect2(Vector2(start_x, top_y), Vector2(total_w, cap_h)))

	# The kit's honed soot keycap with bone lettering
	var cap_rect := Rect2(Vector2(start_x, top_y), Vector2(cap_w, cap_h))
	var cap_sb := StyleBoxFlat.new()
	cap_sb.bg_color = Color("2a221c")
	cap_sb.border_color = PLATE_RIM
	cap_sb.set_border_width_all(1)
	cap_sb.set_corner_radius_all(6)
	_canvas.draw_style_box(cap_sb, cap_rect)

	var kx: float = cap_rect.position.x + (cap_w - k_dim.x) * 0.5
	var ky: float = cap_rect.position.y + (cap_h - k_dim.y) * 0.5 + font_bold.get_ascent(key_font_size)
	_canvas.draw_string(font_bold, Vector2(kx, ky), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, key_font_size, Color("f4ecdd"))

	# Soot ink verb on the limestone
	var vx: float = start_x + cap_w + gap + verb_pad_x * 0.5
	var vy: float = top_y + (cap_h - v_dim.y) * 0.5 + font_bold.get_ascent(verb_font_size)
	_canvas.draw_string(font_bold, Vector2(vx, vy), verb, HORIZONTAL_ALIGNMENT_LEFT, -1, verb_font_size, OchreHud.INK)
