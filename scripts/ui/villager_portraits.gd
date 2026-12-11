extends RefCounted
## O14F VillagerPortraits: cached headshot portrait thumbnails for the Household Directory and UnitInspector.
## Automatically uses promoted Blender headshot PNGs under res://assets/ui/portraits/ when available,
## and renders distinct stylized lineage/outfit/age/gender bust portraits as an instant zero-hitch fallback.
## The player's Chieftain gets a cached live render of their own rig instead (C2, Job 13): skin tone, face paint,
## body and attire. It renders once per look, and the stock portrait shows until it is ready.

const Generations = preload("res://scripts/core/generations_system.gd")
## Loaded on first use: the studio calls autoloads, which main-loop verifiers that preload this script lack at compile time.
const LIVE_PORTRAIT_PATH := "res://scripts/ui/live_portrait.gd"
const UnitLook = preload("res://scripts/entities/unit_look.gd")

const PORTRAIT_SIZE := 64
const PORTRAIT_ROOT := "res://assets/ui/portraits/"

static var _cache: Dictionary = {}
## Live renders by live_portrait_key(), and the keys whose render has started (true) or cannot run (false).
static var _live: Dictionary = {}
static var _live_requests: Dictionary = {}

const LINEAGE_REGIONS := {
	GameData.Lineage.CRAG_BORN: "04-earthroot-highlands",
	GameData.Lineage.GOLIATH: "07-embercrest-badlands",
	GameData.Lineage.SWIFT_KIN: "03-reedwater-shore",
	GameData.Lineage.STALKER: "02-sunbough-forest",
	GameData.Lineage.ASH_WALKER: "05-splitstone-canyon",
	GameData.Lineage.FEN_TIDAL: "08-siltfen-marsh",
}
## Job 12: Peaksmen have lineage headshots of their own, whatever kit they wear.
const PEAKSMEN_FOLDER := "09-peaksmen"
const PEAKSMEN_KIT := "peaksmen"

const KIT_TO_REGION_FOLDER := {
	"hearth_weave": "01-awakening-valley", "meadow_hide": "01-awakening-valley", "river_clay": "01-awakening-valley", "split_antler": "01-awakening-valley",
	"barkwrap": "02-sunbough-forest", "feather_stitch": "02-sunbough-forest", "leaf_fringe": "02-sunbough-forest", "sun_ochre": "02-sunbough-forest",
	"mud_stripe": "03-reedwater-shore", "net_stitch": "03-reedwater-shore", "rush_weave": "03-reedwater-shore", "shell_cord": "03-reedwater-shore",
	"fleece_wrap": "04-earthroot-highlands", "flint_clasp": "04-earthroot-highlands", "ochre_seam": "04-earthroot-highlands", "stone_beads": "04-earthroot-highlands",
	"chert_flakes": "05-splitstone-canyon", "ember_beads": "05-splitstone-canyon", "ochre_lines": "05-splitstone-canyon", "rim_cloak": "05-splitstone-canyon",
	"bone_toggles": "06-crown-peaks", "grey_pelt": "06-crown-peaks", "white_stitch": "06-crown-peaks", "wind_wrap": "06-crown-peaks",
	"ash_dust": "07-embercrest-badlands", "obsidian_cord": "07-embercrest-badlands", "red_hide": "07-embercrest-badlands", "tusk_toggle": "07-embercrest-badlands",
	"bog_hide": "08-siltfen-marsh", "reed_cloak": "08-siltfen-marsh", "shell_scale": "08-siltfen-marsh", "silt_paint": "08-siltfen-marsh",
	"deeproot": "round2_cave", "gloomcap": "round2_cave",
}

const LINEAGE_SKIN := {
	GameData.Lineage.CRAG_BORN: Color("b78663"),
	GameData.Lineage.GOLIATH: Color("a57d63"),
	GameData.Lineage.SWIFT_KIN: Color("c4926c"),
	GameData.Lineage.STALKER: Color("9c7456"),
	GameData.Lineage.ASH_WALKER: Color("6c6870"),
	GameData.Lineage.FEN_TIDAL: Color("5b8571"),
	GameData.Lineage.PEAKSMEN: Color("9a6a52"),
}

const LINEAGE_HAIR := {
	GameData.Lineage.CRAG_BORN: Color("423127"),
	GameData.Lineage.GOLIATH: Color("382923"),
	GameData.Lineage.SWIFT_KIN: Color("5c4130"),
	GameData.Lineage.STALKER: Color("2a2925"),
	GameData.Lineage.ASH_WALKER: Color("c8c3ba"),
	GameData.Lineage.FEN_TIDAL: Color("224b39"),
	GameData.Lineage.PEAKSMEN: Color("2a2b2e"),
}

const KIT_COLORS := {
	"reed_cloak": [Color("8c8256"), Color("c4ba86")],
	"shell_scale": [Color("59635a"), Color("dcd6c6")],
	"bog_hide": [Color("3a3f34"), Color("6c755d")],
	"silt_paint": [Color("787766"), Color("d2cbb2")],
	"obsidian_cord": [Color("3f383a"), Color("b86f54")],
	"red_hide": [Color("99483d"), Color("c97b65")],
	"tusk_toggle": [Color("876c52"), Color("d4c1a4")],
	"ash_dust": [Color("8d887e"), Color("d1c6b0")],
	"barkwrap": [Color("6b523d"), Color("9d7c58")],
	"leaf_fringe": [Color("4f6443"), Color("8ca16b")],
	"sun_ochre": [Color("b07a42"), Color("e2bc78")],
	"feather_stitch": [Color("584a42"), Color("cf9863")],
	"rush_weave": [Color("8d8258"), Color("c8be8b")],
	"shell_cord": [Color("5a6a66"), Color("dfd8c8")],
	"mud_stripe": [Color("766353"), Color("c2ae92")],
	"net_stitch": [Color("6b5c49"), Color("bfa67f")],
	"flint_clasp": [Color("59534c"), Color("a3a7a2")],
	"fleece_wrap": [Color("8f7d69"), Color("d9cbb7")],
	"ochre_seam": [Color("8a533c"), Color("d49862")],
	"stone_beads": [Color("666058"), Color("b8ac98")],
	"ochre_lines": [Color("6e4c41"), Color("d47948")],
	"chert_flakes": [Color("5e554e"), Color("b8aa93")],
	"rim_cloak": [Color("7a5a44"), Color("c69c72")],
	"ember_beads": [Color("494246"), Color("d66038")],
	"grey_pelt": [Color("6d6c69"), Color("bab7b0")],
	"bone_toggles": [Color("5e5045"), Color("dfd1b8")],
	"wind_wrap": [Color("746f68"), Color("cfc8bc")],
	"white_stitch": [Color("595552"), Color("e6dfd2")],
	"river_clay": [Color("9c5b48"), Color("d8b892")],
	"meadow_hide": [Color("7a5c44"), Color("c6a277")],
	"split_antler": [Color("664f3e"), Color("e0caa3")],
	"hearth_weave": [Color("7d6850"), Color("d4b689")],
}


static func get_portrait(unit: Node) -> Texture2D:
	if not is_instance_valid(unit):
		return _fallback_portrait(GameData.Lineage.CRAG_BORN, false, GameData.Gender.MALE, Generations.LifeStage.ADULT, "hearth_weave", 1, false, Color("b78663"))
	var lin: int = int(unit.get("lineage"))
	var is_cave: bool = unit.get("is_caveman") == true
	var gender: int = int(unit.get("gender"))
	var stage: int = int(unit.get("life_stage"))
	var kit: String = str(unit.get("outfit_kit"))
	if kit.is_empty():
		kit = Generations.pick_outfit_kit(lin, is_cave, int(unit.get("appearance_seed")))
	var seed_val: int = maxi(1, int(unit.get("appearance_seed")))
	var is_lead: bool = unit.get("is_leader") == true
	var fid: int = int(unit.get("faction_id"))
	var trim: Color = GameData.FACTION_COLORS.get(fid, Color("c49d5a"))
	if wants_live_portrait(unit):
		var live := live_portrait(unit)
		if live != null:
			return live

	if lin == GameData.Lineage.PEAKSMEN and not is_cave:
		var peak := load_age_portrait(PEAKSMEN_FOLDER, PEAKSMEN_KIT, gender, stage)
		if peak != null:
			return peak
	var reg_folder: String = KIT_TO_REGION_FOLDER.get(kit, "06-crown-peaks" if is_cave else LINEAGE_REGIONS.get(lin, "01-awakening-valley"))
	var loaded := load_age_portrait(reg_folder, kit, gender, stage)
	if loaded != null:
		return loaded

	return _fallback_portrait(lin, is_cave, gender, stage, kit, seed_val, is_lead, trim)


## The player's living Chieftain on a gameplay rig. A successor qualifies as soon as they lead.
static func wants_live_portrait(unit: Node) -> bool:
	return unit.get("is_leader") == true and int(unit.get("faction_id")) == 0 and unit.get("is_dead") != true and unit.get("_skinned_trial") != null


## Everything a live portrait shows: the unit, its lineage, body, age, attire and own look.
static func live_portrait_key(unit: Node) -> String:
	var lineage: int = (Engine.get_main_loop() as SceneTree).root.get_node("GameData").resolve_effective_lineage(int(unit.get("lineage")), unit.get("is_caveman") == true)
	var gs := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameState")
	return "%d|%d|%d|%d|%s|%s|%s" % [int(unit.get("unit_id")), lineage, int(unit.get("gender")), int(unit.get("life_stage")),
		str(unit.get("body_variant")), gs.tribal_attire_for(unit) if gs != null else "",
		UnitLook.key(str(unit.get("skin_tone")), str(unit.get("face_preset")))]


## The cached live render, or null while it renders (the first call starts it) or where it cannot.
static func live_portrait(unit: Node) -> Texture2D:
	var key := live_portrait_key(unit)
	if _live.has(key):
		return _live[key] as Texture2D
	if not _live_requests.has(key):
		var live_script: GDScript = load(LIVE_PORTRAIT_PATH)
		var studio = live_script.new()
		var trim: Color = GameData.FACTION_COLORS.get(int(unit.get("faction_id")), Color("c49d5a"))
		_live_requests[key] = studio.begin(live_script.build_rig(unit), key, _live, Color("2a2621").lerp(trim, 0.14))
		if not _live_requests[key]:
			studio.free()
	return null


## A roster with its own portrait directory can use the same age suffixes.
static func load_age_portrait(folder: String, kit: String, gender: int, stage: int) -> Texture2D:
	var adult := "woman" if gender == GameData.Gender.FEMALE else "man"
	var age_slug := adult
	match stage:
		Generations.LifeStage.CHILD:
			age_slug = "child"
		Generations.LifeStage.ELDER:
			age_slug = "elder_" + adult
	var path := "%s%s/%s_%s.png" % [PORTRAIT_ROOT, folder, kit, age_slug]
	return load(path) as Texture2D if ResourceLoader.exists(path, "Texture2D") else null


static func set_portrait(rect: TextureRect, unit: Node) -> void:
	rect.texture = get_portrait(unit)
	var overlay := rect.get_node_or_null("ElderFrame") as TextureRect
	var elder := is_instance_valid(unit) and int(unit.get("life_stage")) == Generations.LifeStage.ELDER
	if elder and overlay == null:
		overlay = TextureRect.new()
		overlay.name = "ElderFrame"
		overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		overlay.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.texture = load("res://assets/ui/portraits/elder_frame.png") as Texture2D
		rect.add_child(overlay)
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if overlay != null:
		overlay.visible = elder


static func _fallback_portrait(
		lineage: int, is_caveman: bool, gender: int, stage: int, kit: String,
		seed_val: int, is_leader: bool, faction_trim: Color) -> Texture2D:
	var key := "%d_%d_%d_%d_%s_%d_%d_%s" % [
		lineage, 1 if is_caveman else 0, gender, stage, kit, seed_val % 12,
		1 if is_leader else 0, faction_trim.to_html(false),
	]
	if _cache.has(key):
		return _cache[key] as Texture2D

	var img := Image.create(PORTRAIT_SIZE, PORTRAIT_SIZE, false, Image.FORMAT_RGBA8)
	var bg_top := Color("2a2621").lerp(faction_trim, 0.14)
	var bg_bot := Color("191613").lerp(faction_trim, 0.08)
	for y in range(PORTRAIT_SIZE):
		var t := float(y) / float(PORTRAIT_SIZE - 1)
		var row_c := bg_top.lerp(bg_bot, t)
		for x in range(PORTRAIT_SIZE):
			img.set_pixel(x, y, row_c)

	var skin: Color = Color("9c6a4a") if is_caveman else LINEAGE_SKIN.get(lineage, Color("b78663"))
	var shade_delta := (float(posmod(seed_val, 7)) - 3.0) * 0.025
	skin = Color(clampf(skin.r + shade_delta, 0.12, 0.92), clampf(skin.g + shade_delta * 0.9, 0.12, 0.92), clampf(skin.b + shade_delta * 0.8, 0.12, 0.92), 1.0)
	var skin_dark := skin.darkened(0.22)
	var hair: Color = Color("3b281c") if is_caveman else LINEAGE_HAIR.get(lineage, Color("423127"))
	if stage == Generations.LifeStage.ELDER:
		hair = hair.lerp(Color("d6d1c6"), 0.72)

	var kc: Array = KIT_COLORS.get(kit, [Color("786049"), Color("cbb387")])
	var coat_col: Color = kc[0]
	var trim_col: Color = kc[1]

	var cx := 32.0
	var is_child := stage == Generations.LifeStage.CHILD
	var head_y := 30.0 if is_child else 26.0
	var head_rx := 11.5 if is_child else (13.0 if lineage == GameData.Lineage.GOLIATH else 11.0)
	var head_ry := 12.5 if is_child else 14.0
	var shoulder_w := 17.0 if is_child else (24.0 if lineage == GameData.Lineage.GOLIATH else (19.0 if gender == GameData.Gender.FEMALE else 22.0))

	# Shoulders & outfit tunic
	_fill_ellipse(img, cx, 61.0, shoulder_w, 18.0, coat_col)
	_fill_ellipse(img, cx, 60.0, shoulder_w * 0.72, 12.0, coat_col.lightened(0.08))
	# Diagonal strap / trim
	for y in range(44, PORTRAIT_SIZE):
		var sx := int(cx - shoulder_w * 0.48 + float(y - 44) * 0.72)
		for dx in range(-2, 3):
			_set_px(img, sx + dx, y, trim_col)
	# Neck
	_fill_rect(img, int(cx - 4), int(head_y + head_ry - 3), int(cx + 4), 48, skin_dark)

	# Back hair silhouette
	var hair_style: int = posmod(seed_val, 5)
	if gender == GameData.Gender.FEMALE or hair_style in [1, 3]:
		_fill_ellipse(img, cx, head_y + 4.0, head_rx + 3.5, head_ry + 4.0, hair.darkened(0.18))

	# Fen-Tidal cheek fins
	if lineage == GameData.Lineage.FEN_TIDAL and not is_caveman:
		var fin_col := Color("499275")
		for s in [-1.0, 1.0]:
			_fill_ellipse(img, cx + s * (head_rx + 3.0), head_y - 1.0, 4.2, 6.2, fin_col)
	else:
		# Ears
		for s in [-1.0, 1.0]:
			_fill_ellipse(img, cx + s * (head_rx + 1.0), head_y + 1.0, 2.2, 3.5, skin_dark)

	# Head & jaw
	_fill_ellipse(img, cx, head_y, head_rx, head_ry, skin)
	# Subtle cheek highlight
	_fill_ellipse(img, cx - 3.0, head_y - 2.0, head_rx * 0.45, head_ry * 0.35, skin.lightened(0.08))

	# Hair cap & style variation
	_fill_ellipse(img, cx, head_y - head_ry * 0.56, head_rx + 1.2, head_ry * 0.58, hair)
	if hair_style == 0: # Topknot / bun
		_fill_ellipse(img, cx, head_y - head_ry - 2.0, 4.5, 4.5, hair)
		_fill_rect(img, int(cx - 3), int(head_y - head_ry + 1), int(cx + 3), int(head_y - head_ry + 3), trim_col)
	elif hair_style == 2 and gender == GameData.Gender.MALE and not is_child: # Beard
		_fill_ellipse(img, cx, head_y + head_ry * 0.72, head_rx * 0.72, 5.2, hair)
	elif hair_style == 4: # Side braids
		for s in [-1.0, 1.0]:
			_fill_rect(img, int(cx + s * (head_rx - 1) - 1), int(head_y), int(cx + s * (head_rx - 1) + 2), int(head_y + 16), hair)

	# Eyes & brows
	var eye_col := Color("1c1816")
	if lineage == GameData.Lineage.FEN_TIDAL and not is_caveman:
		eye_col = Color("e0a33a")
	elif lineage == GameData.Lineage.ASH_WALKER and not is_caveman:
		eye_col = Color("eb5a24")
	var ey := int(head_y + 0.5)
	for s in [-1, 1]:
		var ex := int(cx + float(s) * 4.2)
		_fill_rect(img, ex - 2, ey - 3, ex + 2, ey - 2, hair.darkened(0.2))
		_fill_rect(img, ex - 1, ey - 1, ex + 1, ey + 1, eye_col)

	# Nose & mouth
	_fill_rect(img, int(cx) - 1, ey + 2, int(cx) + 1, ey + 5, skin_dark)
	_fill_rect(img, int(cx) - 3, ey + 7, int(cx) + 3, ey + 8, skin_dark.darkened(0.15))

	# Stalker green warpaint accent
	if lineage == GameData.Lineage.STALKER and not is_caveman:
		var wp := Color("436843")
		for s in [-1, 1]:
			_fill_rect(img, int(cx + float(s) * 6) - 2, ey + 3, int(cx + float(s) * 6) + 2, ey + 4, wp)

	# Elder golden wisdom headband or Chieftain crown band
	if is_leader:
		_fill_rect(img, int(cx - head_rx), int(head_y - head_ry * 0.35), int(cx + head_rx), int(head_y - head_ry * 0.35) + 2, Color("f0c451"))
	elif stage == Generations.LifeStage.ELDER:
		_fill_rect(img, int(cx - head_rx), int(head_y - head_ry * 0.32), int(cx + head_rx), int(head_y - head_ry * 0.32) + 2, Color("d8c59e"))

	# Crisp frame border tinted by faction
	var border := Color("e6bc5c") if is_leader else (Color("c7ba9c") if stage == Generations.LifeStage.ELDER else faction_trim.darkened(0.25))
	for i in range(PORTRAIT_SIZE):
		img.set_pixel(i, 0, border)
		img.set_pixel(i, 1, border)
		img.set_pixel(i, PORTRAIT_SIZE - 1, border)
		img.set_pixel(i, PORTRAIT_SIZE - 2, border)
		img.set_pixel(0, i, border)
		img.set_pixel(1, i, border)
		img.set_pixel(PORTRAIT_SIZE - 1, i, border)
		img.set_pixel(PORTRAIT_SIZE - 2, i, border)

	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < PORTRAIT_SIZE and y >= 0 and y < PORTRAIT_SIZE:
		img.set_pixel(x, y, col)


static func _fill_rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	for y in range(maxi(0, y0), mini(PORTRAIT_SIZE - 1, y1) + 1):
		for x in range(maxi(0, x0), mini(PORTRAIT_SIZE - 1, x1) + 1):
			img.set_pixel(x, y, col)


static func _fill_ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	if rx <= 0.5 or ry <= 0.5:
		return
	var x0 := maxi(0, int(floor(cx - rx)))
	var x1 := mini(PORTRAIT_SIZE - 1, int(ceil(cx + rx)))
	var y0 := maxi(0, int(floor(cy - ry)))
	var y1 := mini(PORTRAIT_SIZE - 1, int(ceil(cy + ry)))
	for y in range(y0, y1 + 1):
		var dy := (float(y) - cy) / ry
		var dy2 := dy * dy
		if dy2 > 1.0:
			continue
		for x in range(x0, x1 + 1):
			var dx := (float(x) - cx) / rx
			if dx * dx + dy2 <= 1.0:
				img.set_pixel(x, y, col)
