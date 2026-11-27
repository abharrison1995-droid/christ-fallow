extends RefCounted
## Compact pixel marks for combat readouts. All surfaces share the same silhouettes.

enum Mark { BLUNT, SLASH, STAB, HEAD, TORSO, ARMS, LEGS, BLEEDING, ARM_INJURY, LEG_INJURY, DAZE }

const CELL := 12
const INK := Color("#1a1713")
const BONE := Color("#f2dfae")
const OCHRE := Color("#dfa15b")
const BLOOD := Color("#ec8873")
const SHAPES := {
	Mark.BLUNT: [
		"     ###", "    #####", "   #####", "   ####", "    ##", "   ##", "  ##", " ##",
	],
	Mark.SLASH: [
		"        ##", "      ####", "    ###", "   ##", "  ##", " ##", " ##", " #",
	],
	Mark.STAB: [
		"       ###", "       ###", "      ###", "     ##", "    ##", "   ##", "  ##", " #",
	],
	Mark.HEAD: [
		"    +++", "    +++", "     +", "  #######", "  # ### #", "    ###", "    # #", "    # #",
	],
	Mark.TORSO: [
		"    ###", "    ###", "     #", "  ##+++##", "  # +++ #", "    +++", "    # #", "    # #",
	],
	Mark.ARMS: [
		"    ###", "    ###", "     #", "  ++###++", "  + ### +", "    ###", "    # #", "    # #",
	],
	Mark.LEGS: [
		"    ###", "    ###", "     #", "  #######", "  # ### #", "    +++", "    + +", "    + +",
	],
	Mark.BLEEDING: [
		"     +", "     +", "    +++", "    +++", "   +++++", "   +++++", "    +++", "     +",
	],
	Mark.ARM_INJURY: [
		"       ##", "      ###", "     +##", "    ++", "   ++", "  ###", "  ####", "   ###",
	],
	Mark.LEG_INJURY: [
		"    ###", "    ###", "    ++", "    ++", "    +##", "     ##", "     ###", "     ###",
	],
	Mark.DAZE: [
		" ##    ##", " ##    ##", "    ++", "   ++++", " ## ++ ##", " ##    ##", "    ##", "    ##",
	],
}
const WOUND_KEYS := ["bleeding", "arm_days", "leg_days", "daze_seconds"]

static var _cache: Dictionary = {}


static func wound_mask(wounds: Dictionary) -> int:
	var mask := 0
	for i in WOUND_KEYS.size():
		if wounds.has(WOUND_KEYS[i]):
			mask |= 1 << i
	return mask


static func wounds(mask: int) -> Texture2D:
	if mask == 0:
		return null
	var key := 64 + mask
	if not _cache.has(key):
		var marks: Array[int] = []
		for i in WOUND_KEYS.size():
			if mask & (1 << i):
				marks.append(Mark.BLEEDING + i)
		_cache[key] = _draw(marks)
	return _cache[key]


static func hit(damage_type: int, zone: int) -> Texture2D:
	if damage_type < 0 or damage_type > 2 or zone < 0 or zone > 3:
		return null
	var key := damage_type * 4 + zone
	if not _cache.has(key):
		_cache[key] = _draw([damage_type, Mark.HEAD + zone])
	return _cache[key]


static func add_wound_readout(parent: Control) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.visible = false
	parent.add_child(icon)
	return icon


static func update_wound_readout(icon: TextureRect, unit: Node) -> void:
	var texture: Texture2D = unit.wound_marker_texture()
	if icon.texture == texture:
		return
	icon.texture = texture
	icon.visible = texture != null
	if texture != null:
		icon.custom_minimum_size = texture.get_size() * 1.5
		icon.tooltip_text = unit.wound_status()
	else:
		icon.tooltip_text = ""


static func _draw(marks: Array[int]) -> Texture2D:
	var image := Image.create(CELL * marks.size(), CELL, false, Image.FORMAT_RGBA8)
	for index in marks.size():
		var mark := marks[index]
		var rows: Array = SHAPES[mark]
		# Dark one-pixel outline reads over lit terrain and on the dock.
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				if row[x] != " ":
					image.fill_rect(Rect2i(index * CELL + x, y + 1, 3, 3), INK)
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				if row[x] == "+":
					image.set_pixel(index * CELL + x + 1, y + 2, BLOOD if mark == Mark.BLEEDING else OCHRE)
				elif row[x] == "#":
					image.set_pixel(index * CELL + x + 1, y + 2, BONE)
	return ImageTexture.create_from_image(image)
