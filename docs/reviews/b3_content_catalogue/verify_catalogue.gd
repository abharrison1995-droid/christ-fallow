extends SceneTree

const D = preload("res://scripts/core/game_data.gd")
const R = preload("res://scripts/core/regional_wildlife_catalog.gd")
const P = preload("res://scripts/core/world_placement.gd")
var B: Script
var C: Script
var F: Script
const A = preload("res://scripts/core/arena_rules.gd")
var total := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	total += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	B = load("res://scripts/core/boss_mechanics.gd")
	C = load("res://scripts/systems/cave_expedition.gd")
	F = load("res://scripts/systems/opening_cavern_foes.gd")
	var world = load("res://data/world/crown_ridges.tres")
	check(world.regions.size() == 8, "eight actual regions")
	check(world.shrine_candidates.size() == 32, "32 actual candidate shrines")
	check(world.landmarks.filter(func(x): return x.kind == "cave").size() == 4, "four authored cave mouths")
	check(R.total_species_count() == 160, "160 registered regional species")
	check(D.WILDLIFE_DATA.size() == 23, "23 base wildlife archetypes")
	check(C.CAVE_ACTOR_CATALOG.size() == 9, "nine Hollow Jaw fauna")
	check(F.ROSTER.size() == 3, "three Waking Hollow tutorial foes")
	check(P.APEXES.size() == 8, "eight apex lairs")
	check(A.BOUT_TIERS.size() == 5, "five arena tiers")
	check(B.MOVES.size() == 7, "seven shared special moves")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3012
	var tiers := {}
	for region in world.regions:
		var entries = R.species_for_region(region.id)
		check(entries.size() == 20, region.id + " 20 entries")
		for entry in entries:
			check(D.WILDLIFE_DATA.has(entry.base_type), str(entry.key) + " base stats")
			check(ResourceLoader.exists(R.glb_path_for(entry.key)), str(entry.key) + " model resource")
		for i in range(16):
			var picks = R.pick_region_fauna(region.id, rng, 2)
			check(picks.size() == 2 and picks[0].tier == "SKITTISH_PREY" and picks[1].tier == "PASSIVE_GRAZER", region.id + " seed pick " + str(i))
	print("B3 engine data checks=", total, " failures=", failures)
	quit(1 if failures > 0 else 0)
