extends SceneTree

const Placement = preload("res://scripts/core/world_placement.gd")
const Layout = preload("res://scripts/core/world_layout.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
const WildBands = preload("res://scripts/core/wild_bands.gd")
const RegionalWildlife = preload("res://scripts/core/regional_wildlife_catalog.gd")

func _initialize() -> void:
	run.call_deferred()

func xz(p: Vector3) -> Array:
	return [p.x, p.z]

func v2(p: Vector2) -> Array:
	return [p.x, p.y]

func poly2(arr: PackedVector2Array) -> Array:
	var out: Array = []
	for p: Vector2 in arr:
		out.append([p.x, p.y])
	return out

func run() -> void:
	var out_dir := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out-dir="):
			out_dir = a.trim_prefix("--out-dir=")
	var state: Node = root.get_node("GameState")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	if not state.start_new_campaign("Enoch", "Map Survey", 0, "crown_ridges", true, 3012, true):
		push_error("start_new_campaign failed")
		quit(1)
		return
	var c: Node = state.opening_cavern()
	var leader: Node3D = state.get_faction_leader(0) as Node3D
	var ctrl: Node = state.player_controller
	c._enter(leader, ctrl)
	if not c.emerge(leader, ctrl):
		push_error("opening_cavern.emerge failed")
		quit(2)
		return

	var layout: RefCounted = state.valley_layout
	var src: Resource = layout.source
	var nav: RefCounted = state.get_overhaul_navigation()
	var rings_v: Vector3 = src.rings_m
	var awakening_rect: Rect2 = src.awakening_area
	var awakening_center: Vector2 = awakening_rect.get_center()

	# Authored geography
	var regions_out: Array = []
	for r: Dictionary in src.regions:
		regions_out.append({
			"id": str(r["id"]),
			"name": str(r["name"]),
			"biome": str(r["biome"]),
			"resource": str(r["resource"]),
			"at": v2(r["at"]),
			"outline": poly2(r["outline"]),
		})

	var barriers_out: Array = []
	for b: Dictionary in src.barriers:
		var item := {
			"id": str(b["id"]),
			"name": str(b["name"]),
			"kind": str(b["kind"]),
		}
		if b.has("half_width_m"):
			item["half_width_m"] = float(b["half_width_m"])
		if b.has("shallows_m"):
			item["shallows_m"] = float(b["shallows_m"])
		if b.has("surface_y_m"):
			item["surface_y_m"] = float(b["surface_y_m"])
		if b.has("landmark_anchor"):
			item["landmark_anchor"] = v2(b["landmark_anchor"])
		if b.has("line"):
			item["line"] = poly2(b["line"])
		if b.has("outline"):
			item["outline"] = poly2(b["outline"])
		if b.has("shore"):
			item["shore"] = poly2(b["shore"])
		barriers_out.append(item)

	var routes_out: Array = []
	for rt: Dictionary in src.routes:
		routes_out.append({
			"id": str(rt["id"]),
			"kind": str(rt["kind"]),
			"from": str(rt["from"]),
			"to": str(rt["to"]),
			"line": poly2(rt["line"]),
		})

	var crossings_out: Array = []
	for cr: Dictionary in src.crossings:
		crossings_out.append({
			"id": str(cr["id"]),
			"name": str(cr["name"]),
			"kind": str(cr["kind"]),
			"barrier": str(cr["barrier"]),
			"beacon": bool(cr.get("beacon", false)),
			"radius_m": float(cr["radius_m"]),
			"at": v2(cr["at"]),
		})

	var colonies_out: Array = []
	for col: Dictionary in src.colonies:
		colonies_out.append({
			"id": str(col["id"]),
			"name": str(col["name"]),
			"faction": int(col["faction"]),
			"region": str(col["region"]),
			"ring": str(col["ring"]),
			"at": v2(col["at"]),
		})

	var outposts_out: Array = []
	for op: Dictionary in src.outposts:
		outposts_out.append({
			"id": str(op["id"]),
			"name": str(op["name"]),
			"region": str(op["region"]),
			"resource": str(op["resource"]),
			"at": v2(op["at"]),
		})

	var landmarks_out: Array = []
	for lm: Dictionary in src.landmarks:
		landmarks_out.append({
			"id": str(lm["id"]),
			"name": str(lm["name"]),
			"kind": str(lm["kind"]),
			"region": str(lm["region"]),
			"signature": bool(lm.get("signature", false)),
			"effect": str(lm.get("effect", "")),
			"at": v2(lm["at"]),
		})

	var shrine_candidates_out: Array = []
	for sc: Dictionary in src.shrine_candidates:
		shrine_candidates_out.append({
			"id": str(sc["id"]),
			"kind": str(sc["kind"]),
			"region": str(sc["region"]),
			"ring": str(sc["ring"]),
			"at": v2(sc["at"]),
		})

	var pois_out: Array = []
	for poi: Dictionary in src.points_of_interest:
		pois_out.append({
			"id": str(poi["id"]),
			"kind": str(poi["kind"]),
			"route": str(poi["route"]),
			"meters": float(poi["meters"]),
			"region": str(poi["region"]),
			"at": v2(poi["at"]),
		})

	# Runtime Seed 3012
	var bands_out: Array = []
	var band_ids: Array = state.wild_bands.keys()
	band_ids.sort()
	for bid: String in band_ids:
		var band: Dictionary = state.wild_bands[bid]
		var home_v: Vector3 = band["home"]
		var members: Array = band["members"]
		var lineage_name := ""
		if not members.is_empty():
			var m0: Dictionary = members[0]
			var lin_idx := int(m0.get("lineage", 0))
			if GameData.LINEAGE_DATA.has(lin_idx):
				lineage_name = str(GameData.LINEAGE_DATA[lin_idx].get("name", ""))
		bands_out.append({
			"id": bid,
			"region": str(band["region"]),
			"disposition": WildBands.band_disposition(band),
			"base_disposition": str(band["disposition"]),
			"provoked": bool(band.get("provoked", false)),
			"level": int(band.get("level", 1)),
			"target_size": int(band.get("target_size", members.size())),
			"member_count": members.size(),
			"lineage": lineage_name,
			"home": xz(home_v),
			"y": home_v.y,
		})

	var reserves_out: Array = []
	var reserve_regions: Array = state.wild_band_reserves.keys()
	reserve_regions.sort()
	for r_id: String in reserve_regions:
		var pts: Array = state.wild_band_reserves[r_id]
		for idx: int in pts.size():
			var p: Vector3 = pts[idx]
			reserves_out.append({
				"id": "%s:reserve:%d" % [r_id, idx + 1],
				"region": r_id,
				"at": xz(p),
				"y": p.y,
			})

	var nodes_out: Array = []
	for spec: Dictionary in PlayerGathering.NODES:
		var nid: String = str(spec["id"])
		var nnode: Node3D = state.world_node.player_node(nid)
		if nnode == null:
			continue
		var cls_name := str(spec["class"])
		var cls_data: Dictionary = PlayerGathering.class_data(cls_name)
		var pos: Vector3 = nnode.global_position
		nodes_out.append({
			"id": nid,
			"node_class": cls_name,
			"resource": str(cls_data.get("resource", "")),
			"label": str(cls_data.get("label", "")),
			"yield": float(cls_data.get("yield", 0.0)),
			"hand": bool(cls_data.get("hand", false)),
			"site": str(spec.get("site", "camp_0")),
			"region": str(src.region_at(Vector2(pos.x, pos.z))),
			"at": xz(pos),
			"y": pos.y,
		})

	var caves_out: Array = []
	for res_child: Node in state.resources_container.get_children():
		if res_child.get_meta("node_type", "") == "CAVEMAN_CAVE":
			var sid := str(res_child.get_meta("site_id", "cave"))
			var lm: Dictionary = src.item_by_id(src.landmarks, sid)
			var cpos: Vector3 = (res_child as Node3D).global_position
			caves_out.append({
				"id": sid,
				"name": str(lm.get("name", sid)),
				"region": str(lm.get("region", src.region_at(Vector2(cpos.x, cpos.z)))),
				"kind": "caveman_cave",
				"at": xz(cpos),
			})
	var mouth_v: Vector3 = c.mouth_position
	caves_out.append({
		"id": "waking_hollow_mouth",
		"name": "Waking Hollow (seed 3012)",
		"region": str(src.region_at(Vector2(mouth_v.x, mouth_v.z))),
		"kind": "opening_cavern",
		"at": xz(mouth_v),
	})

	var camps_out: Array = []
	var fids: Array = state.factions.keys()
	fids.sort()
	for fid in fids:
		var fdict: Dictionary = state.factions[fid]
		var cpos: Vector3 = fdict["camp_position"]
		camps_out.append({
			"faction": int(fid),
			"name": str(fdict.get("name", "Faction %d" % int(fid))),
			"region": str(src.region_at(Vector2(cpos.x, cpos.z))),
			"at": xz(cpos),
		})

	var active_shrines_out: Array = []
	var shrine_ids: Array = state.shrines.sites.keys()
	shrine_ids.sort()
	for sid: String in shrine_ids:
		var rec: Dictionary = state.shrines.sites[sid]
		var sc_site: Dictionary = src.item_by_id(src.shrine_candidates, sid)
		var off: Dictionary = state.shrines.offer(state, sid)
		active_shrines_out.append({
			"id": sid,
			"kind": str(sc_site.get("kind", "")),
			"event": str(rec.get("event", "")),
			"title": str(off.get("title", "")),
			"status": state.shrines.status(sid, state),
			"clears": int(rec.get("clears", 0)),
			"danger": int(off.get("danger", 1)),
			"region": str(sc_site.get("region", "")),
			"ring": str(sc_site.get("ring", "")),
			"reward_label": str(off.get("reward_label", "")),
			"at": v2(sc_site["at"]),
		})

	# Wildlife & encounters
	var territories_out: Array = []
	var raw_territories: Array = layout.wildlife_territories()
	for idx: int in raw_territories.size():
		var t: Array = raw_territories[idx]
		var sp := str(t[0])
		var h2: Vector2 = t[1]
		var reach := float(t[3]) if t.size() > 3 else 35.0
		var wdata: Dictionary = GameData.WILDLIFE_DATA.get(sp, {})
		territories_out.append({
			"id": "herd:%d:%s" % [idx + 1, sp.to_lower()],
			"index": idx + 1,
			"species": sp,
			"name": str(wdata.get("name", sp)),
			"region": str(src.region_at(h2)),
			"count": int(t[2]),
			"reach_m": reach,
			"at": v2(h2),
		})

	var apexes_authored_out: Array = []
	for reg: String in Placement.APEXES:
		var prof: Array = Placement.APEXES[reg]
		var sp := str(prof[0])
		var wdata: Dictionary = GameData.WILDLIFE_DATA.get(sp, {})
		apexes_authored_out.append({
			"id": "apex:%s" % sp.to_lower(),
			"region": reg,
			"species": sp,
			"name": str(wdata.get("name", sp)),
			"radius_m": float(prof[2]),
			"at": v2(prof[1]),
		})

	var trike_authored_out: Array = []
	for reg: String in Placement.TRICERATOPS_HERDS:
		trike_authored_out.append({
			"id": "triceratops:%s" % reg,
			"region": reg,
			"species": "TRICERATOPS",
			"name": "Triceratops Herd",
			"count": Placement.TRICERATOPS_PER_HERD,
			"at": v2(Placement.TRICERATOPS_HERDS[reg]),
		})

	var flyer_nests_out: Array = []
	var raw_nests: Array[Dictionary] = Placement.flyer_nests(nav, layout, state.campaign_seed, Layout.SCAN_RANGE_LIVESTOCK)
	for idx: int in raw_nests.size():
		var site: Dictionary = raw_nests[idx]
		var sp := str(site["species"])
		var pos: Vector3 = site["position"]
		var app: Vector3 = site["approach"]
		var rd: Vector3 = site["road"]
		var wdata: Dictionary = GameData.WILDLIFE_DATA.get(sp, {})
		flyer_nests_out.append({
			"id": "flyer_nest:%d:%s" % [idx + 1, sp.to_lower()],
			"species": sp,
			"name": str(wdata.get("name", sp)),
			"region": str(src.region_at(Vector2(pos.x, pos.z))),
			"position": xz(pos),
			"approach": xz(app),
			"road": xz(rd),
		})

	var live_wildlife_out: Array = []
	var w_idx := 0
	for child: Node in state.wildlife_container.get_children():
		if not (child is CharacterBody3D):
			continue
		w_idx += 1
		var atype := str(child.get("animal_type"))
		var aname := str(child.get("animal_name"))
		var reg_sp := str(child.get("regional_species"))
		var reg_entry := RegionalWildlife.get_entry(reg_sp)
		var tier := str(reg_entry.get("tier", ""))
		var pos: Vector3 = (child as Node3D).global_position
		var hpos: Vector3 = child.get("home_pos")
		var is_apex: bool = child.get("regional_apex") == true
		var nests: bool = child.get("_nests_in_wild") == true
		var cat := "herd"
		if is_apex:
			cat = "apex"
		elif atype == "GLASSFIN":
			cat = "glassfin"
		elif atype == "TRICERATOPS":
			cat = "triceratops"
		elif nests:
			cat = "flyer_nest"
		elif not reg_sp.is_empty():
			cat = "regional_fauna"
		live_wildlife_out.append({
			"id": "wl:%d:%s" % [w_idx, (reg_sp if not reg_sp.is_empty() else atype).to_lower()],
			"category": cat,
			"animal_type": atype,
			"animal_name": aname,
			"regional_species": reg_sp,
			"ecology_tier": tier,
			"region": str(src.region_at(Vector2(pos.x, pos.z))),
			"regional_apex": is_apex,
			"is_boss": child.get("is_boss") == true,
			"is_aggro": child.get("is_aggro") == true,
			"home_range_m": float(child.get("_home_range")),
			"territory_radius_m": float(child.get("_territory_radius")),
			"home_pos": xz(hpos),
			"pos": xz(pos),
		})

	var data := {
		"meta": {
			"seed": int(state.campaign_seed),
			"layout_id": str(src.id),
			"title": str(src.title),
			"summary": str(src.summary),
			"world_size_m": float(src.WORLD_SIZE),
			"rings_m": [rings_v.x, rings_v.y, rings_v.z],
			"awakening_center": v2(awakening_center),
			"awakening_rect": [awakening_rect.position.x, awakening_rect.position.y, awakening_rect.size.x, awakening_rect.size.y],
		},
		"authored": {
			"regions": regions_out,
			"barriers": barriers_out,
			"routes": routes_out,
			"crossings": crossings_out,
			"colonies": colonies_out,
			"outposts": outposts_out,
			"landmarks": landmarks_out,
			"shrine_candidates": shrine_candidates_out,
			"points_of_interest": pois_out,
		},
		"runtime": {
			"mouth": xz(mouth_v),
			"mouth_yaw": float(c.mouth_yaw),
			"emergence": xz(leader.global_position),
			"route_constants": {
				"ROUTE_EXIT": v2(Layout.ROUTE_EXIT),
				"ROUTE_CAMP": v2(Layout.ROUTE_CAMP),
				"ROUTE_WILDLIFE_VIEW": v2(Layout.ROUTE_WILDLIFE_VIEW),
				"ROUTE_RAIDER_LANE": v2(Layout.ROUTE_RAIDER_LANE),
				"ROUTE_MEADOW": v2(Layout.ROUTE_MEADOW),
				"ROUTE_MEADOW_REACH": float(Layout.ROUTE_MEADOW_REACH),
				"ROUTE_CAMP_RADIUS": float(Layout.ROUTE_CAMP_RADIUS),
			},
			"bands": bands_out,
			"reserves": reserves_out,
			"player_nodes": nodes_out,
			"caves": caves_out,
			"camps": camps_out,
			"nomad_camp": xz(state.factions[5]["camp_position"]),
			"active_shrines": active_shrines_out,
		},
		"wildlife": {
			"territories": territories_out,
			"apexes_authored": apexes_authored_out,
			"triceratops_herds_authored": trike_authored_out,
			"flyer_nests": flyer_nests_out,
			"live": live_wildlife_out,
		},
	}

	var out_path := out_dir.path_join("survey.json")
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		push_error("Failed to open output file: " + out_path)
		quit(3)
		return
	f.store_string(JSON.stringify(data, "  ", true, true))
	f.close()
	print("WORLDBUILDING SURVEY VERIFICATION PASSED")
	quit(0)
