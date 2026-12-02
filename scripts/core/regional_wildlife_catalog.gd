extends RefCounted
## Track B Regional Wildlife Catalog: maps all 160 promoted regional fauna GLBs across all 8 Crown Ridges regions
## to ecological tiers, display names, and compatible GameData.WILDLIFE_DATA base archetypes.

const REGIONAL_ROOT := "res://assets/models/wildlife/regional"

const REGION_ID_TO_FOLDER := {
	"home": "awakening_valley",
	"forest": "sunbough_forest",
	"shore": "reedwater_shore",
	"ridge": "earthroot_highlands",
	"canyon": "splitstone_canyon",
	"peaks": "crown_peaks",
	"badlands": "embercrest_badlands",
	"marsh": "siltfen_marsh",
}

## Each entry: [slug, display_name, base_animal_type, ecology_tier]
## ecology_tier: "SKITTISH_PREY" | "PASSIVE_GRAZER" | "TERRITORIAL_PREDATOR" | "AMBIENT_FAUNA"
const REGION_SPECIES := {
	"awakening_valley": [
		["elk_wapiti", "Wapiti Elk", "DEER", "SKITTISH_PREY"],
		["western_horse", "Western Horse", "DEER", "SKITTISH_PREY"],
		["stockoceros", "Stockoceros", "DEER", "SKITTISH_PREY"],
		["dryosaurus", "Dryosaurus", "DEER", "SKITTISH_PREY"],
		["hypsilophodon", "Hypsilophodon", "DEER", "SKITTISH_PREY"],
		["orodromeus", "Orodromeus", "DEER", "SKITTISH_PREY"],
		["struthiomimus", "Struthiomimus", "DEER", "SKITTISH_PREY"],
		["maiasaura", "Maiasaura", "BOAR", "PASSIVE_GRAZER"],
		["jefferson_ground_sloth", "Ground Sloth", "BOAR", "PASSIVE_GRAZER"],
		["glyptotherium", "Glyptotherium", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["psittacosaurus", "Psittacosaurus", "BOAR", "PASSIVE_GRAZER"],
		["red_fox", "Red Fox", "WOLF", "TERRITORIAL_PREDATOR"],
		["barn_owl", "Barn Owl", "DEER", "AMBIENT_FAUNA"],
		["grey_partridge", "Grey Partridge", "DEER", "AMBIENT_FAUNA"],
		["european_hare", "Valley Hare", "DEER", "AMBIENT_FAUNA"],
		["nuralagus", "Giant Hare", "DEER", "AMBIENT_FAUNA"],
		["paenemarmota", "Giant Marmot", "DEER", "AMBIENT_FAUNA"],
		["european_hedgehog", "Hedgehog", "DEER", "AMBIENT_FAUNA"],
		["harvest_mouse", "Harvest Mouse", "DEER", "AMBIENT_FAUNA"],
		["european_grass_snake", "Grass Snake", "DEER", "AMBIENT_FAUNA"],
	],
	"sunbough_forest": [
		["roe_deer", "Roe Deer", "DEER", "SKITTISH_PREY"],
		["heterodontosaurus", "Heterodontosaurus", "DEER", "SKITTISH_PREY"],
		["sinosauropteryx", "Sinosauropteryx", "DEER", "SKITTISH_PREY"],
		["sivatherium", "Sivatherium", "BOAR", "PASSIVE_GRAZER"],
		["chalicotherium", "Chalicotherium", "BOAR", "PASSIVE_GRAZER"],
		["american_mastodon", "Forest Mastodon", "MAMMOTH", "PASSIVE_GRAZER"],
		["brachiosaurus_fernback", "Fernback Brachiosaurus", "MAMMOTH", "PASSIVE_GRAZER"],
		["stegosaurus_mossplate", "Mossplate Stegosaurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["gigantopithecus", "Gigantopithecus", "CAVE_BEAR", "PASSIVE_GRAZER"],
		["brown_bear", "Brown Bear", "CAVE_BEAR", "TERRITORIAL_PREDATOR"],
		["eurasian_lynx", "Forest Lynx", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["amphicyon", "Bear-Dog", "WOLF", "TERRITORIAL_PREDATOR"],
		["allosaurus", "Forest Allosaurus", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["european_badger", "Forest Badger", "BOAR", "AMBIENT_FAUNA"],
		["pine_marten", "Pine Marten", "DEER", "AMBIENT_FAUNA"],
		["red_squirrel", "Red Squirrel", "DEER", "AMBIENT_FAUNA"],
		["mesopithecus", "Canopy Monkey", "DEER", "AMBIENT_FAUNA"],
		["microraptor", "Microraptor", "DEER", "AMBIENT_FAUNA"],
		["tawny_owl", "Tawny Owl", "DEER", "AMBIENT_FAUNA"],
		["wild_turkey", "Wild Turkey", "DEER", "AMBIENT_FAUNA"],
	],
	"reedwater_shore": [
		["oryctodromeus", "Oryctodromeus", "DEER", "SKITTISH_PREY"],
		["anzu", "Anzu", "DEER", "SKITTISH_PREY"],
		["parasaurolophus_reedbank", "Reedbank Parasaurolophus", "BOAR", "PASSIVE_GRAZER"],
		["scelidosaurus", "Scelidosaurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["giant_beaver", "Giant Beaver", "BOAR", "PASSIVE_GRAZER"],
		["stupendemys", "Stupendemys", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["baryonyx", "Baryonyx", "REEDJAW", "TERRITORIAL_PREDATOR"],
		["champsosaurus", "Champsosaurus", "REEDJAW", "TERRITORIAL_PREDATOR"],
		["north_american_river_otter", "River Otter", "DEER", "AMBIENT_FAUNA"],
		["painted_turtle", "Painted Turtle", "DEER", "AMBIENT_FAUNA"],
		["common_kingfisher", "Kingfisher", "DEER", "AMBIENT_FAUNA"],
		["common_loon", "Shore Loon", "DEER", "AMBIENT_FAUNA"],
		["great_crested_grebe", "Crested Grebe", "DEER", "AMBIENT_FAUNA"],
		["osprey", "Osprey", "DEER", "AMBIENT_FAUNA"],
		["archaeopteryx", "Archaeopteryx", "DEER", "AMBIENT_FAUNA"],
		["pterodaustro", "Pterodaustro", "DEER", "AMBIENT_FAUNA"],
		["rhamphorhynchus", "Rhamphorhynchus", "DEER", "AMBIENT_FAUNA"],
		["lake_sturgeon", "Lake Sturgeon", "DEER", "AMBIENT_FAUNA"],
		["northern_pike", "Northern Pike", "DEER", "AMBIENT_FAUNA"],
		["knightia", "Knightia", "DEER", "AMBIENT_FAUNA"],
	],
	"earthroot_highlands": [
		["irish_elk", "Irish Elk", "DEER", "SKITTISH_PREY"],
		["saiga", "Steppe Saiga", "DEER", "SKITTISH_PREY"],
		["plains_zebra", "Highland Zebra", "DEER", "SKITTISH_PREY"],
		["european_mouflon", "Highland Mouflon", "DEER", "SKITTISH_PREY"],
		["steppe_bison", "Steppe Bison", "BOAR", "PASSIVE_GRAZER"],
		["wild_yak", "Wild Yak", "BOAR", "PASSIVE_GRAZER"],
		["toxodon", "Toxodon", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["titanohyrax", "Titanohyrax", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["iguanodon", "Iguanodon", "BOAR", "PASSIVE_GRAZER"],
		["pachycephalosaurus", "Pachycephalosaurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["ankylosaurus", "Ankylosaurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["styracosaurus", "Styracosaurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["paraceratherium", "Paraceratherium", "MAMMOTH", "PASSIVE_GRAZER"],
		["diplodocus", "Highland Diplodocus", "MAMMOTH", "PASSIVE_GRAZER"],
		["homotherium", "Scimitar Cat", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["albertosaurus", "Albertosaurus", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["corsac_fox", "Corsac Fox", "WOLF", "TERRITORIAL_PREDATOR"],
		["common_kestrel", "Highland Kestrel", "DEER", "AMBIENT_FAUNA"],
		["great_bustard", "Great Bustard", "DEER", "AMBIENT_FAUNA"],
		["european_ground_squirrel", "Ground Squirrel", "DEER", "AMBIENT_FAUNA"],
	],
	"splitstone_canyon": [
		["desert_bighorn_sheep", "Canyon Bighorn", "DEER", "SKITTISH_PREY"],
		["macrauchenia", "Macrauchenia", "DEER", "SKITTISH_PREY"],
		["coelophysis", "Coelophysis", "DEER", "SKITTISH_PREY"],
		["kentrosaurus", "Kentrosaurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["therizinosaurus", "Therizinosaurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["amargasaurus", "Amargasaurus", "MAMMOTH", "PASSIVE_GRAZER"],
		["cougar", "Canyon Cougar", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["cave_hyena", "Cave Hyena", "WOLF", "TERRITORIAL_PREDATOR"],
		["golden_jackal", "Canyon Jackal", "WOLF", "TERRITORIAL_PREDATOR"],
		["daeodon", "Daeodon", "SLATEBACK_BOAR", "TERRITORIAL_PREDATOR"],
		["arctodus", "Short-Faced Bear", "CAVE_BEAR", "TERRITORIAL_PREDATOR"],
		["dilophosaurus", "Dilophosaurus", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["acrocanthosaurus", "Acrocanthosaurus", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["megalania", "Megalania", "REEDJAW", "TERRITORIAL_PREDATOR"],
		["bearded_vulture", "Bearded Vulture", "DEER", "AMBIENT_FAUNA"],
		["canyon_wren", "Canyon Wren", "DEER", "AMBIENT_FAUNA"],
		["ringtail", "Ringtail", "DEER", "AMBIENT_FAUNA"],
		["rock_hyrax", "Rock Hyrax", "DEER", "AMBIENT_FAUNA"],
		["leptictidium", "Leptictidium", "DEER", "AMBIENT_FAUNA"],
		["chuckwalla", "Chuckwalla", "DEER", "AMBIENT_FAUNA"],
	],
	"crown_peaks": [
		["siberian_ibex", "Siberian Ibex", "DEER", "SKITTISH_PREY"],
		["himalayan_tahr", "Himalayan Tahr", "DEER", "SKITTISH_PREY"],
		["harrington_goat", "Mountain Goat", "DEER", "SKITTISH_PREY"],
		["broad_fronted_moose", "Broad-Fronted Moose", "DEER", "SKITTISH_PREY"],
		["leaellynasaura", "Leaellynasaura", "DEER", "SKITTISH_PREY"],
		["bootherium", "Helmeted Muskox", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["woolly_rhinoceros", "Woolly Rhinoceros", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["edmontosaurus", "Edmontosaurus", "BOAR", "PASSIVE_GRAZER"],
		["pachyrhinosaurus", "Pachyrhinosaurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["scolosaurus", "Scolosaurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["snow_leopard", "Snow Leopard", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["cave_lion", "Cave Lion", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["wolverine", "Mountain Wolverine", "WOLF", "TERRITORIAL_PREDATOR"],
		["cryolophosaurus", "Cryolophosaurus", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["nanuqsaurus", "Nanuqsaurus", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["golden_eagle", "Golden Eagle", "DEER", "AMBIENT_FAUNA"],
		["alpine_chough", "Alpine Chough", "DEER", "AMBIENT_FAUNA"],
		["rock_ptarmigan", "Rock Ptarmigan", "DEER", "AMBIENT_FAUNA"],
		["giant_pika", "Giant Pika", "DEER", "AMBIENT_FAUNA"],
		["himalayan_marmot", "Alpine Marmot", "DEER", "AMBIENT_FAUNA"],
	],
	"embercrest_badlands": [
		["pronghorn", "Badlands Pronghorn", "DEER", "SKITTISH_PREY"],
		["camelops", "Camelops", "DEER", "SKITTISH_PREY"],
		["oviraptor", "Oviraptor", "DEER", "SKITTISH_PREY"],
		["collared_peccary", "Collared Peccary", "BOAR", "PASSIVE_GRAZER"],
		["protoceratops", "Protoceratops", "BOAR", "PASSIVE_GRAZER"],
		["doedicurus", "Doedicurus", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["uintatherium", "Uintatherium", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["coyote", "Badlands Coyote", "WOLF", "TERRITORIAL_PREDATOR"],
		["hyaenodon", "Hyaenodon", "WOLF", "TERRITORIAL_PREDATOR"],
		["inostrancevia", "Inostrancevia", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["fasolasuchus", "Fasolasuchus", "REEDJAW", "TERRITORIAL_PREDATOR"],
		["utahraptor", "Utahraptor", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["ceratosaurus", "Ceratosaurus", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["carnotaurus", "Carnotaurus", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["blackcrown", "Blackcrown", "DEER", "AMBIENT_FAUNA"],
		["greater_roadrunner", "Roadrunner", "DEER", "AMBIENT_FAUNA"],
		["mojave_desert_tortoise", "Desert Tortoise", "DEER", "AMBIENT_FAUNA"],
		["gila_monster", "Gila Monster", "DEER", "AMBIENT_FAUNA"],
		["sidewinder", "Sidewinder", "DEER", "AMBIENT_FAUNA"],
		["texas_horned_lizard", "Horned Lizard", "DEER", "AMBIENT_FAUNA"],
	],
	"siltfen_marsh": [
		["capybara", "Marsh Capybara", "DEER", "SKITTISH_PREY"],
		["corythosaurus", "Corythosaurus", "DEER", "SKITTISH_PREY"],
		["ouranosaurus", "Ouranosaurus", "BOAR", "PASSIVE_GRAZER"],
		["moeritherium", "Moeritherium", "BOAR", "PASSIVE_GRAZER"],
		["diprotodon", "Diprotodon", "SLATEBACK_BOAR", "PASSIVE_GRAZER"],
		["nigersaurus", "Nigersaurus", "BOAR", "PASSIVE_GRAZER"],
		["fishing_cat", "Fishing Cat", "WOLF", "TERRITORIAL_PREDATOR"],
		["austroraptor", "Austroraptor", "SABERTOOTH", "TERRITORIAL_PREDATOR"],
		["suchomimus", "Suchomimus", "REEDJAW", "TERRITORIAL_PREDATOR"],
		["spinosaurus", "Spinosaurus", "REEDJAW", "TERRITORIAL_PREDATOR"],
		["deinosuchus", "Deinosuchus", "REEDJAW", "TERRITORIAL_PREDATOR"],
		["titanoboa", "Titanoboa", "REEDJAW", "TERRITORIAL_PREDATOR"],
		["koolasuchus", "Koolasuchus", "REEDJAW", "TERRITORIAL_PREDATOR"],
		["beelzebufo", "Beelzebufo", "BOAR", "AMBIENT_FAUNA"],
		["alligator_snapping_turtle", "Snapping Turtle", "SLATEBACK_BOAR", "AMBIENT_FAUNA"],
		["cottonmouth", "Cottonmouth", "DEER", "AMBIENT_FAUNA"],
		["alligator_gar", "Alligator Gar", "DEER", "AMBIENT_FAUNA"],
		["great_blue_heron", "Great Blue Heron", "DEER", "AMBIENT_FAUNA"],
		["roseate_spoonbill", "Roseate Spoonbill", "DEER", "AMBIENT_FAUNA"],
		["shoebill", "Marsh Shoebill", "DEER", "AMBIENT_FAUNA"],
	],
}

static var _flat_index: Dictionary = {}


static func _ensure_index() -> void:
	if not _flat_index.is_empty():
		return
	for folder: String in REGION_SPECIES:
		var list: Array = REGION_SPECIES[folder]
		for entry: Array in list:
			var key := "%s/%s" % [folder, str(entry[0])]
			_flat_index[key] = {
				"key": key,
				"folder": folder,
				"slug": str(entry[0]),
				"name": str(entry[1]),
				"base_type": str(entry[2]),
				"tier": str(entry[3]),
				"glb_path": "%s/%s/%s.glb" % [REGIONAL_ROOT, folder, str(entry[0])],
			}


static func get_entry(regional_key: String) -> Dictionary:
	if regional_key.is_empty():
		return {}
	_ensure_index()
	return _flat_index.get(regional_key, {})


static func has_species(regional_key: String) -> bool:
	if regional_key.is_empty():
		return false
	_ensure_index()
	return _flat_index.has(regional_key)


static func glb_path_for(regional_key: String) -> String:
	var e := get_entry(regional_key)
	return str(e.get("glb_path", ""))


static func species_for_region(region_id: String) -> Array[Dictionary]:
	_ensure_index()
	var folder: String = str(REGION_ID_TO_FOLDER.get(region_id, region_id))
	var out: Array[Dictionary] = []
	if not REGION_SPECIES.has(folder):
		return out
	for entry: Array in REGION_SPECIES[folder]:
		var key := "%s/%s" % [folder, str(entry[0])]
		out.append(_flat_index[key])
	return out


static func total_species_count() -> int:
	_ensure_index()
	return _flat_index.size()


## Picks a balanced ecological selection (prey, grazer, predator, ambient) for one region using a deterministic RNG.
static func pick_region_fauna(region_id: String, rng: RandomNumberGenerator, count: int = 5) -> Array[Dictionary]:
	var pool := species_for_region(region_id)
	if pool.is_empty():
		return []
	var by_tier := {"SKITTISH_PREY": [], "PASSIVE_GRAZER": [], "TERRITORIAL_PREDATOR": [], "AMBIENT_FAUNA": []}
	for item in pool:
		var t: String = str(item["tier"])
		if by_tier.has(t):
			by_tier[t].append(item)
	var chosen: Array[Dictionary] = []
	for t in ["SKITTISH_PREY", "PASSIVE_GRAZER", "TERRITORIAL_PREDATOR", "AMBIENT_FAUNA"]:
		var arr: Array = by_tier[t]
		if not arr.is_empty() and chosen.size() < count:
			chosen.append(arr[rng.randi() % arr.size()])
	while chosen.size() < count and chosen.size() < pool.size():
		var pick: Dictionary = pool[rng.randi() % pool.size()]
		if not chosen.has(pick):
			chosen.append(pick)
	return chosen
