extends RefCounted
## Calendar-driven presentation and stable gathering landmarks for Crown Ridges.

const ROOT := "res://assets/models/environment/seasonal/"
const PICKS := {
	"TREE": [
		["pine_spring", "flora_windbent_pine_spring", "windbent_pine_spring"], [],
		["windbent_pine_autumn", "flora_windbent_pine_autumn"],
		["flora_windbent_pine_winter", "windbent_pine_winter"],
	],
	"BERRY_BUSH": [
		["flora_berry_thicket_spring", "berry_thicket_spring"], [],
		["flora_berry_thicket_autumn", "berry_thicket_autumn"],
		["berry_thicket_snow", "berry_thicket_winter"],
	],
}
## Label, existing payout, region, availability (-1 is year-round).
const DEPOSITS := {
	"ember_berries": ["Ember Berries", "food", "badlands", 2],
	"frostcap": ["Frostcap", "food", "peaks", 3],
	"fairy_ring": ["Fairy Ring", "food", "forest", 0],
	"fly_agaric": ["Fly Agaric", "", "forest", 2],
	"landmark_flint_outcrop": ["Flint Outcrop", "flint", "ridge", -1],
	"clay_pit": ["Clay Pit", "river_clay", "marsh", -1],
	"ochre_seam": ["Ochre Seam", "red_ochre", "canyon", -1],
	"salt_pan": ["Salt Pan", "stone", "shore", -1],
}
const WINTER_TYPES := ["WINTER_MAMMOTH_ALPHA", "WOOLLY_RHINOCEROS"]
const WINTER_REGIONS := ["ridge", "peaks"]
## 6R R2: the road each encounter waits beside, and how its spot is chosen (WorldSpawners.winter_encounter_ground).
const WINTER_ROUTES := ["home_ridge_main", "forest_ridge_rim"]
const WINTER_ROUTE_STEP_M := 20.0
const WINTER_ROAD_OFFSETS_M := [26.0, -26.0, 36.0, -36.0, 18.0, -18.0, 12.0, -12.0]
const WINTER_CAMP_CLEAR_M := 120.0
const WINTER_SNOW_COVERAGE := 0.75
const WINTER_MAX_RISE_M := 1.05
const WINTER_CLEAR_M := 4.5


static func model(id: String) -> Node3D:
	var scene := load(ROOT + id + ".glb") as PackedScene
	return scene.instantiate() as Node3D if scene != null else null


## A node carrying this meta as true is felled or depleted: its art stays hidden through every season swap.
const FELLED_META := "resource_felled"


## Shows this season's art for a tree or berry bush. `kind` overrides the node's own type, so a player tree's visual
## can follow the seeded trees. Children marked "season_keep" (stakes, worked marks) are never toggled here.
## A felled node still swaps which art it will wear when it regrows, but none of it shows until then.
static func swap_resource(node: Node3D, season: int, kind: String = "") -> void:
	if kind.is_empty():
		kind = node.get_meta("node_type", "")
	if not PICKS.has(kind):
		return
	var pick: int = node.get_meta("seasonal_pick", 0)
	var variants: Array = PICKS[kind][season]
	var id := ""
	if not variants.is_empty():
		id = variants[0]
		if pick % 8 == 0 and variants.size() > 1:
			id = variants[1 + posmod(floori(float(pick) / 8.0), variants.size() - 1)]
	var prior := node.get_node_or_null("SeasonVisual") as Node3D
	if prior != null and prior.get_meta("id", "") == id:
		if node.has_meta(FELLED_META):
			apply_visibility(node)
		return
	if prior != null:
		node.remove_child(prior)
		prior.queue_free()
	var layer: Node3D = null
	if not id.is_empty():
		if kind == "TREE" and node.has_meta("player_pine_v2"):
			var path := "res://assets/models/environment/player_pine_v2/seasonal/" + id + ".glb"
			var variant: String = node.get_meta("eden_variant", "")
			if not variant.is_empty():
				var candidate := "res://assets/models/final_four/eden/%s_v2__%s.glb" % [id, variant]
				if ResourceLoader.exists(candidate, "PackedScene"):
					path = candidate
			if ResourceLoader.exists(path, "PackedScene"):
				layer = (load(path) as PackedScene).instantiate() as Node3D
		else:
			layer = model(id)
	if layer != null:
		layer.name = "SeasonVisual"
		layer.set_meta("id", id)
		for part: Node in layer.find_children("*", "MeshInstance3D", true, false):
			(part as MeshInstance3D).visibility_range_end = 380.0 if kind == "TREE" else 180.0
			if kind == "BERRY_BUSH":
				(part as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(layer)
	apply_visibility(node)


## Shows the season layer, or the base model when the season has none, unless the node is felled. Bodies and
## children marked "season_keep" keep their own visibility.
static func apply_visibility(node: Node3D) -> void:
	var felled: bool = node.get_meta(FELLED_META, false) == true
	var layer := node.get_node_or_null("SeasonVisual") as Node3D
	if layer != null and layer.is_queued_for_deletion():
		layer = null
	for child: Node in node.get_children():
		if not child is Node3D or child is CollisionObject3D or child is CollisionShape3D \
				or child.has_meta("season_keep") or child.is_queued_for_deletion():
			continue
		if child == layer:
			layer.visible = not felled
		else:
			(child as Node3D).visible = layer == null and not felled


static func active(id: String, season: int, collected: Dictionary) -> bool:
	var data: Array = DEPOSITS.get(id, [])
	return not data.is_empty() and data[1] != "" and not collected.has(id) and int(data[3]) in [-1, season]
