extends RefCounted
## Candidate B "Waymarks and Weather" dressing profiles for the eight Crown Ridges regions.
##
## Each region has four layers. `verge` dresses road corridors, `field` places sparse large silhouettes for
## vistas, `band` follows a local feature (riverbank, lake margin, lava edge or cliff foot), and `accent` is the
## hand-composed set used for camp approaches, landmark vignettes and roadside points of interest.
##
## Species keys:
##   asset    environment GLB name under res://assets/models/environment
##   spacing  sample spacing in metres along a road, or the grid step for field and band layers
##   clear    minimum distance from any road centreline, metres
##   reach    furthest distance from the road (verge) or the feature (band)
##   view     visibility range in metres
##   scale    [min, max] uniform scale
##   chance   acceptance at the road edge before grouping
##   cluster  [min, max] instances per accepted point, spread within `radius`
##   stack    number of stacked layers (canyon slabs and peaks cairns)
##   turn     "random", "wind", "road", "slope" or "feature"
##   tint     optional Color multiplied into the model's albedo
##   frost    optional blend toward frost white (0..1)
##   wet      true when the prop may stand in shallows (reeds)
##   shadow   true to cast shadows

const WIND_YAW := {
	"home": 35.0, "forest": 0.0, "shore": 255.0, "ridge": 62.0,
	"badlands": 0.0, "canyon": 118.0, "peaks": 41.0, "marsh": 300.0,
}

## Group frequency (lower is broader clumps) and how hard clumps carve open ground.
const GROUPING := {
	"home": [0.031, 0.55], "forest": [0.045, 0.25], "shore": [0.022, 0.60], "ridge": [0.018, 0.70],
	"badlands": [0.027, 0.75], "canyon": [0.020, 0.65], "peaks": [0.024, 0.72], "marsh": [0.052, 0.45],
}

const CHARRED := Color(0.27, 0.23, 0.22)
const DROWNED := Color(0.52, 0.58, 0.48)
const DUSTY := Color(0.86, 0.72, 0.56)
const BASALT := Color(0.46, 0.43, 0.46)
const OCHRE_STONE := Color(1.0, 0.74, 0.55)
const SLATE := Color(0.74, 0.77, 0.80)
const DRY_GRASS := Color(0.95, 0.86, 0.62)

const REGIONS := {
	"home": {
		"name": "Awakening Valley",
		"verge": [
			{"asset": "flora_valley_meadow_tuft", "spacing": 6.25, "clear": 6.0, "reach": 120.0, "view": 135.0, "scale": [1.0, 2.25], "chance": 0.85},
			{"asset": "flora_valley_flowering_tussock", "spacing": 15.0, "clear": 6.5, "reach": 48.0, "view": 85.0, "scale": [1.1, 2.0], "chance": 0.6, "cluster": [1, 3], "radius": 2.6},
			{"asset": "berry_thicket", "spacing": 52.0, "clear": 11.0, "reach": 80.0, "view": 170.0, "scale": [0.9, 1.4], "chance": 0.5, "shadow": true},
			{"asset": "flora_valley_forked_alder", "spacing": 58.0, "clear": 13.0, "reach": 150.0, "view": 300.0, "scale": [1.0, 1.7], "chance": 0.45, "cluster": [1, 2], "radius": 6.0, "shadow": true},
			{"asset": "flora_valley_oak", "spacing": 19.0, "clear": 12.0, "reach": 205.0, "view": 540.0, "scale": [1.0, 1.95], "chance": 0.7, "shadow": true},
			{"asset": "rock_outcrop_temperate_valley", "spacing": 29.0, "clear": 14.0, "reach": 205.0, "view": 300.0, "scale": [0.6, 1.2], "chance": 0.6, "shadow": true},
		],
		"field": [
			{"asset": "flora_valley_oak", "spacing": 46.0, "clear": 30.0, "view": 980.0, "scale": [1.5, 2.3], "chance": 0.55, "cluster": [2, 5], "radius": 12.0, "shadow": true},
			{"asset": "flora_valley_forked_alder", "spacing": 120.0, "clear": 30.0, "view": 560.0, "scale": [1.3, 1.9], "chance": 0.4, "cluster": [1, 2], "radius": 8.0, "shadow": true},
		],
		"band": {"kind": "river", "species": [
			{"asset": "flora_valley_willow_sedge", "spacing": 7.0, "reach": 9.0, "view": 110.0, "scale": [0.9, 1.6], "chance": 0.7, "wet": true, "cluster": [1, 2], "radius": 1.8},
			{"asset": "riverbank_reeds", "spacing": 8.0, "reach": 5.0, "view": 110.0, "scale": [0.8, 1.3], "chance": 0.65, "wet": true},
		]},
		"accent": {"tall": "flora_valley_oak", "mid": "flora_valley_forked_alder", "rock": "rock_outcrop_temperate_valley",
			"cover": "flora_valley_flowering_tussock", "stone": "rock_outcrop_temperate_valley"},
		"atmosphere": "pollen",
	},
	"forest": {
		"name": "Sunbough Forest",
		"verge": [
			{"asset": "flora_forest_fern_cluster", "spacing": 6.5, "clear": 5.5, "reach": 140.0, "view": 145.0, "scale": [1.0, 2.1], "chance": 0.9},
			{"asset": "flora_forest_understory_yew", "spacing": 26.0, "clear": 9.5, "reach": 70.0, "view": 190.0, "scale": [0.8, 1.35], "chance": 0.65},
			{"asset": "flora_forest_hollow_log", "spacing": 42.0, "clear": 8.5, "reach": 26.0, "view": 190.0, "scale": [1.0, 1.4], "chance": 0.55, "turn": "road"},
			{"asset": "rock_forest_split_boulder", "spacing": 36.0, "clear": 10.0, "reach": 60.0, "view": 230.0, "scale": [0.8, 1.5], "chance": 0.5, "shadow": true},
			{"asset": "flora_forest_canopy_giant", "spacing": 9.0, "clear": 14.0, "reach": 260.0, "view": 660.0, "scale": [1.15, 2.55], "chance": 0.95, "shadow": true},
			{"asset": "rock_outcrop_dense_forest", "spacing": 23.0, "clear": 15.0, "reach": 260.0, "view": 300.0, "scale": [0.7, 1.4], "chance": 0.6, "shadow": true},
		],
		"field": [
			{"asset": "flora_forest_canopy_giant", "spacing": 26.0, "clear": 40.0, "view": 1000.0, "scale": [1.8, 2.7], "chance": 0.85, "shadow": true},
		],
		"band": {"kind": "river", "species": [
			{"asset": "flora_forest_fern_cluster", "spacing": 5.0, "reach": 8.0, "view": 140.0, "scale": [1.0, 1.8], "chance": 0.7},
			{"asset": "riverbank_reeds", "spacing": 9.0, "reach": 5.0, "view": 110.0, "scale": [0.8, 1.2], "chance": 0.55, "wet": true},
		]},
		"accent": {"tall": "flora_forest_canopy_giant", "mid": "flora_forest_understory_yew", "rock": "rock_forest_split_boulder",
			"cover": "flora_forest_fern_cluster", "stone": "rock_outcrop_dense_forest", "log": "flora_forest_hollow_log"},
		"atmosphere": "motes",
	},
	"shore": {
		"name": "Reedwater Shore",
		"verge": [
			{"asset": "flora_shore_reed_fans", "spacing": 10.0, "clear": 6.0, "reach": 50.0, "view": 115.0, "scale": [0.9, 1.6], "chance": 0.7, "cluster": [1, 3], "radius": 2.2, "turn": "wind"},
			{"asset": "flora_valley_meadow_tuft", "spacing": 8.0, "clear": 6.0, "reach": 110.0, "view": 130.0, "scale": [0.9, 1.7], "chance": 0.6, "tint": DRY_GRASS},
			{"asset": "rock_shore_cobble_shelf", "spacing": 24.0, "clear": 8.0, "reach": 44.0, "view": 160.0, "scale": [0.9, 1.6], "chance": 0.55, "turn": "road"},
			{"asset": "flora_valley_forked_alder", "spacing": 48.0, "clear": 16.0, "reach": 160.0, "view": 520.0, "scale": [1.1, 1.6], "chance": 0.45, "cluster": [1, 2], "radius": 5.0, "shadow": true},
		],
		"field": [
			{"asset": "flora_valley_forked_alder", "spacing": 95.0, "clear": 30.0, "view": 820.0, "scale": [1.3, 1.9], "chance": 0.4, "cluster": [1, 3], "radius": 9.0, "shadow": true},
			{"asset": "rock_outcrop_temperate_valley", "spacing": 120.0, "clear": 30.0, "view": 650.0, "scale": [0.9, 1.5], "chance": 0.35, "tint": SLATE, "shadow": true},
		],
		"band": {"kind": "lake", "species": [
			{"asset": "flora_shore_reed_fans", "spacing": 6.0, "reach": 7.0, "view": 150.0, "scale": [1.0, 1.9], "chance": 0.9, "wet": true, "turn": "feature", "cluster": [1, 3], "radius": 1.6},
			{"asset": "rock_shore_cobble_shelf", "spacing": 12.0, "reach": 4.0, "view": 170.0, "scale": [1.0, 1.9], "chance": 0.7, "wet": true, "turn": "feature"},
			{"asset": "riverbank_reeds", "spacing": 8.0, "reach": 3.0, "view": 110.0, "scale": [0.9, 1.4], "chance": 0.6, "wet": true},
		]},
		"accent": {"tall": "flora_valley_forked_alder", "mid": "flora_shore_reed_fans", "rock": "rock_shore_cobble_shelf",
			"cover": "flora_shore_reed_fans", "stone": "moss_limestone"},
		"atmosphere": "spray",
	},
	"ridge": {
		"name": "Earthroot Highlands",
		"verge": [
			{"asset": "flora_highlands_wind_turf", "spacing": 9.0, "clear": 6.0, "reach": 100.0, "view": 105.0, "scale": [1.0, 2.0], "chance": 0.85, "turn": "wind"},
			{"asset": "rock_highlands_flint_scree", "spacing": 13.0, "clear": 7.0, "reach": 80.0, "view": 200.0, "scale": [0.9, 1.9], "chance": 0.55, "turn": "slope", "cluster": [1, 3], "radius": 2.8},
			{"asset": "windbent_pine", "spacing": 26.0, "clear": 13.0, "reach": 190.0, "view": 560.0, "scale": [1.0, 1.6], "chance": 0.5, "turn": "wind", "cluster": [1, 4], "radius": 7.0, "shadow": true},
			{"asset": "moss_limestone", "spacing": 34.0, "clear": 12.0, "reach": 150.0, "view": 300.0, "scale": [0.9, 1.7], "chance": 0.45, "tint": SLATE, "shadow": true},
		],
		"field": [
			{"asset": "windbent_pine", "spacing": 62.0, "clear": 30.0, "view": 950.0, "scale": [1.3, 2.0], "chance": 0.5, "turn": "wind", "cluster": [2, 5], "radius": 10.0, "shadow": true},
			{"asset": "rock_outcrop_temperate_valley", "spacing": 90.0, "clear": 30.0, "view": 700.0, "scale": [1.1, 1.9], "chance": 0.45, "tint": SLATE, "shadow": true},
		],
		"band": {"kind": "slope", "species": [
			{"asset": "rock_highlands_flint_scree", "spacing": 9.0, "reach": 10.0, "view": 240.0, "scale": [1.2, 2.4], "chance": 0.8, "turn": "slope", "cluster": [1, 3], "radius": 2.5},
		]},
		"accent": {"tall": "windbent_pine", "mid": "moss_limestone", "rock": "rock_highlands_flint_scree",
			"cover": "flora_highlands_wind_turf", "stone": "moss_limestone"},
		"atmosphere": "wind",
	},
	"badlands": {
		"name": "Embercrest Badlands",
		"verge": [
			{"asset": "rock_badlands_cooled_lava", "spacing": 12.0, "clear": 6.5, "reach": 80.0, "view": 130.0, "scale": [1.0, 2.2], "chance": 0.6, "turn": "random"},
			{"asset": "rock_badlands_broken_basalt", "spacing": 21.0, "clear": 10.0, "reach": 170.0, "view": 420.0, "scale": [0.9, 1.8], "chance": 0.55, "cluster": [2, 6], "radius": 3.2, "shadow": true},
			{"asset": "flora_valley_forked_alder", "spacing": 52.0, "clear": 13.0, "reach": 160.0, "view": 480.0, "scale": [1.0, 1.5], "chance": 0.4, "tint": CHARRED, "shadow": true},
		],
		"field": [
			{"asset": "rock_badlands_broken_basalt", "spacing": 58.0, "clear": 30.0, "view": 1000.0, "scale": [2.2, 3.8], "chance": 0.5, "cluster": [3, 7], "radius": 7.0, "shadow": true},
			{"asset": "flora_valley_forked_alder", "spacing": 110.0, "clear": 30.0, "view": 700.0, "scale": [1.2, 1.7], "chance": 0.4, "tint": CHARRED, "shadow": true},
		],
		"band": {"kind": "lava", "species": [
			{"asset": "rock_badlands_cooled_lava", "spacing": 7.0, "reach": 26.0, "view": 220.0, "scale": [1.2, 2.6], "chance": 0.85, "turn": "feature"},
			{"asset": "rock_badlands_broken_basalt", "spacing": 14.0, "reach": 30.0, "view": 420.0, "scale": [1.2, 2.4], "chance": 0.55, "cluster": [2, 5], "radius": 3.0, "shadow": true},
		]},
		"accent": {"tall": "rock_badlands_broken_basalt", "mid": "flora_valley_forked_alder", "rock": "rock_badlands_broken_basalt",
			"cover": "rock_badlands_cooled_lava", "stone": "rock_badlands_broken_basalt", "tint_mid": CHARRED},
		"atmosphere": "ash",
	},
	"canyon": {
		"name": "Splitstone Canyon",
		"verge": [
			{"asset": "rock_canyon_sandstone_chips", "spacing": 11.0, "clear": 6.0, "reach": 80.0, "view": 115.0, "scale": [0.9, 1.9], "chance": 0.65, "cluster": [1, 3], "radius": 2.0},
			{"asset": "rock_canyon_layered_ochre", "spacing": 19.0, "clear": 10.0, "reach": 170.0, "view": 480.0, "scale": [1.0, 2.1], "chance": 0.6, "stack": 3, "shadow": true},
			{"asset": "rock_outcrop_temperate_valley", "spacing": 40.0, "clear": 12.0, "reach": 140.0, "view": 360.0, "scale": [0.8, 1.5], "chance": 0.45, "tint": OCHRE_STONE, "cluster": [1, 3], "radius": 4.0, "shadow": true},
			{"asset": "windbent_pine", "spacing": 58.0, "clear": 14.0, "reach": 150.0, "view": 460.0, "scale": [0.7, 1.1], "chance": 0.4, "tint": DUSTY, "turn": "wind", "shadow": true},
		],
		"field": [
			{"asset": "rock_canyon_layered_ochre", "spacing": 60.0, "clear": 30.0, "view": 1000.0, "scale": [2.4, 4.0], "chance": 0.5, "stack": 4, "shadow": true},
			{"asset": "rock_outcrop_temperate_valley", "spacing": 100.0, "clear": 30.0, "view": 700.0, "scale": [1.2, 2.0], "chance": 0.4, "tint": OCHRE_STONE, "shadow": true},
		],
		"band": {"kind": "slope", "species": [
			{"asset": "rock_canyon_sandstone_chips", "spacing": 9.0, "reach": 10.0, "view": 180.0, "scale": [1.1, 2.2], "chance": 0.85, "turn": "slope", "cluster": [2, 4], "radius": 2.4},
		]},
		"accent": {"tall": "rock_canyon_layered_ochre", "mid": "windbent_pine", "rock": "rock_canyon_sandstone_chips",
			"cover": "rock_canyon_sandstone_chips", "stone": "rock_canyon_layered_ochre", "tint_mid": DUSTY},
		"atmosphere": "dust",
	},
	"peaks": {
		"name": "Crown Peaks",
		"verge": [
			{"asset": "flora_peaks_alpine_cushion", "spacing": 10.0, "clear": 6.0, "reach": 95.0, "view": 100.0, "scale": [1.0, 2.0], "chance": 0.75, "cluster": [1, 2], "radius": 1.8},
			{"asset": "rock_peaks_frost_chert", "spacing": 12.0, "clear": 7.0, "reach": 110.0, "view": 240.0, "scale": [0.9, 2.0], "chance": 0.6, "turn": "wind", "cluster": [1, 3], "radius": 2.4},
			{"asset": "windbent_pine", "spacing": 30.0, "clear": 13.0, "reach": 170.0, "view": 560.0, "scale": [1.0, 1.7], "chance": 0.5, "frost": 0.42, "turn": "wind", "cluster": [1, 3], "radius": 6.0, "shadow": true},
		],
		"field": [
			{"asset": "windbent_pine", "spacing": 66.0, "clear": 30.0, "view": 950.0, "scale": [1.3, 2.1], "chance": 0.45, "frost": 0.48, "turn": "wind", "cluster": [2, 4], "radius": 9.0, "shadow": true},
			{"asset": "rock_peaks_frost_chert", "spacing": 54.0, "clear": 30.0, "view": 900.0, "scale": [2.4, 4.2], "chance": 0.5, "turn": "wind", "cluster": [1, 3], "radius": 5.0, "shadow": true},
		],
		"band": {"kind": "slope", "species": [
			{"asset": "rock_peaks_frost_chert", "spacing": 8.5, "reach": 10.0, "view": 260.0, "scale": [1.2, 2.6], "chance": 0.8, "turn": "slope", "cluster": [1, 3], "radius": 2.4},
		]},
		"accent": {"tall": "windbent_pine", "mid": "rock_peaks_frost_chert", "rock": "rock_peaks_frost_chert",
			"cover": "flora_peaks_alpine_cushion", "stone": "rock_peaks_frost_chert", "frost_tall": 0.45},
		"atmosphere": "snow",
	},
	"marsh": {
		"name": "Siltfen Marsh",
		"verge": [
			{"asset": "flora_marsh_grass_hummocks", "spacing": 9.0, "clear": 6.0, "reach": 100.0, "view": 110.0, "scale": [1.0, 2.1], "chance": 0.8, "cluster": [1, 3], "radius": 2.6},
			{"asset": "riverbank_reeds", "spacing": 8.0, "clear": 6.0, "reach": 70.0, "view": 140.0, "scale": [0.9, 1.5], "chance": 0.55, "cluster": [1, 3], "radius": 1.6},
			{"asset": "flora_valley_forked_alder", "spacing": 30.0, "clear": 12.0, "reach": 170.0, "view": 480.0, "scale": [1.0, 1.6], "chance": 0.55, "tint": DROWNED, "shadow": true, "ring": "flora_marsh_root_knees"},
			{"asset": "flora_marsh_root_knees", "spacing": 17.0, "clear": 8.0, "reach": 90.0, "view": 190.0, "scale": [0.9, 1.6], "chance": 0.5, "cluster": [2, 4], "radius": 2.2},
		],
		"field": [
			{"asset": "flora_valley_forked_alder", "spacing": 64.0, "clear": 30.0, "view": 820.0, "scale": [1.2, 1.9], "chance": 0.5, "tint": DROWNED, "cluster": [1, 3], "radius": 7.0, "shadow": true},
			{"asset": "flora_marsh_grass_hummocks", "spacing": 44.0, "clear": 20.0, "view": 190.0, "scale": [1.6, 2.6], "chance": 0.55, "cluster": [3, 6], "radius": 4.0},
		],
		"band": {},
		"accent": {"tall": "flora_valley_forked_alder", "mid": "flora_marsh_root_knees", "rock": "moss_limestone",
			"cover": "flora_marsh_grass_hummocks", "stone": "moss_limestone", "tint_tall": DROWNED},
		"atmosphere": "mist",
	},
}

## Every regional extra terrain prop approved in O8 and its home environment.
const EXTRA_PROPS := {
	"home": ["flora_valley_forked_alder", "flora_valley_willow_sedge", "flora_valley_flowering_tussock"],
	"forest": ["flora_forest_understory_yew", "flora_forest_hollow_log", "rock_forest_split_boulder"],
	"shore": ["flora_shore_reed_fans", "rock_shore_cobble_shelf"],
	"ridge": ["flora_highlands_wind_turf", "rock_highlands_flint_scree"],
	"badlands": ["rock_badlands_broken_basalt", "rock_badlands_cooled_lava"],
	"canyon": ["rock_canyon_layered_ochre", "rock_canyon_sandstone_chips"],
	"peaks": ["rock_peaks_frost_chert", "flora_peaks_alpine_cushion"],
	"marsh": ["flora_marsh_root_knees", "flora_marsh_grass_hummocks"],
}
