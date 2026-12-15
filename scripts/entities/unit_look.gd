extends RefCounted
## A unit's own look (C2, Job 13; docs/design/CHIEFTAIN_CREATOR.md): a skin tone and a face preset. Stateless.
## A skin tone shifts the lineage's own skin colour lighter or darker, so a Fen-Tidal stays green and an Ash-Walker
## grey. A face preset adds face paint and a small hair and skin tint, with no shape keys. Both ride the merged-mesh
## palette in skinned_tribesman_trial.gd: the tints recolour the skin and hair ranges, and the paint recolours the
## face's own skin triangles, so the look adds no triangles, meshes or draw calls.

## The palette key that carries a face preset's paint into the merge.
const PAINT_KEY := "@face_paint"
const DEFAULT_SKIN_TONE := "natural"
const DEFAULT_FACE := "bare"
const SKIN_TONES := ["pale", "light", "natural", "deep", "dark"]
## value and saturation scale the lineage skin's HSV value and saturation.
const SKIN_TONE_DATA := {
	"pale": {"name": "Pale", "value": 1.30, "saturation": 0.78},
	"light": {"name": "Light", "value": 1.14, "saturation": 0.90},
	"natural": {"name": "Natural", "value": 1.0, "saturation": 1.0},
	"deep": {"name": "Deep", "value": 0.78, "saturation": 1.06},
	"dark": {"name": "Dark", "value": 0.58, "saturation": 1.10},
}
const FACE_PRESETS := ["bare", "ochre_mask", "ash_brow", "charcoal_jaw", "clay_split"]
## paint is the sRGB paint colour. bands are [low, high, left, right] in the shared rig's rest metres: the height
## of a face triangle's centre and its side (x; the rig's own right is negative). pilot_bands replace bands on a
## Job 32 pilot head (the EmberChief and Brine), whose eyes are their own pigment surfaces where a lineage face has
## skin. hair and skin are [sRGB, weight] tints toward a colour.
const FACE_DATA := {
	"bare": {"name": "Bare"},
	"ochre_mask": {"name": "Ochre Mask", "paint": Color("#a83c18"), "bands": [[1.685, 1.752, -1.0, 1.0]],
		"pilot_bands": [[1.655, 1.75, -1.0, 1.0]],
		"hair": [Color("#6a2a12"), 0.30], "skin": [Color("#b46a44"), 0.10]},
	"ash_brow": {"name": "Ash Brow", "paint": Color("#e2dccd"), "bands": [[1.742, 1.84, -1.0, 1.0]],
		"hair": [Color("#bdb7aa"), 0.45], "skin": [Color("#a9a49b"), 0.14]},
	"charcoal_jaw": {"name": "Charcoal Jaw", "paint": Color("#221e1b"), "bands": [[1.58, 1.638, -1.0, 1.0]],
		"hair": [Color("#110e0d"), 0.50]},
	"clay_split": {"name": "Clay Split", "paint": Color("#d8c296"), "bands": [[1.58, 1.84, 0.0, 1.0]],
		"hair": [Color("#8c6a42"), 0.25], "skin": [Color("#c8ab84"), 0.06]},
}
## A face triangle faces forward (-Z) and sits in front of the head's centre.
const FACE_NORMAL_Z := -0.30
const FACE_FRONT_Z := -0.05


static func is_skin_tone(tone: Variant) -> bool:
	return tone is String and SKIN_TONE_DATA.has(tone)


static func is_face_preset(face: Variant) -> bool:
	return face is String and FACE_DATA.has(face)


static func skin_tone_label(tone: String) -> String:
	return str((SKIN_TONE_DATA.get(tone, {}) as Dictionary).get("name", tone.capitalize()))


static func face_label(face: String) -> String:
	return str((FACE_DATA.get(face, {}) as Dictionary).get("name", face.capitalize()))


## Names the look in the merged-mesh cache. "" for no look, the natural tone or the bare face, which share the
## lineage's own mesh.
static func key(skin_tone: String, face_preset: String) -> String:
	var tone := skin_tone if is_skin_tone(skin_tone) and skin_tone != DEFAULT_SKIN_TONE else ""
	var face := face_preset if is_face_preset(face_preset) and face_preset != DEFAULT_FACE else ""
	return "" if tone.is_empty() and face.is_empty() else "%s/%s" % [tone, face]


## Skin surfaces: Mat_Skin, Mat_SkinShade and each lineage's or region's own (Mat_FenSkin, Mat_AshDustManSkin...).
## Fen-Tidal fins and painted skin keep their colour.
static func is_skin_material(material_name: String) -> bool:
	return material_name.begins_with("Mat_") and (material_name.ends_with("Skin") or material_name.ends_with("SkinShade")) \
		and not material_name.contains("Fin") and not material_name.contains("Paint")


static func is_hair_material(material_name: String) -> bool:
	return material_name.begins_with("Mat_") and (material_name.contains("Hair") or material_name == "Mat_Auburn")


## A skin colour in this tone and face tint.
static func skin_color(base: Color, skin_tone: String, face_preset: String = "") -> Color:
	var out := base
	if is_skin_tone(skin_tone):
		var tone: Dictionary = SKIN_TONE_DATA[skin_tone]
		out = Color.from_hsv(base.h, clampf(base.s * float(tone["saturation"]), 0.0, 1.0),
			clampf(base.v * float(tone["value"]), 0.0, 1.0), base.a)
	var tint: Array = (FACE_DATA.get(face_preset, {}) as Dictionary).get("skin", [])
	return out.lerp(tint[0], float(tint[1])) if tint.size() == 2 else out


static func hair_color(base: Color, face_preset: String) -> Color:
	var tint: Array = (FACE_DATA.get(face_preset, {}) as Dictionary).get("hair", [])
	return base.lerp(tint[0], float(tint[1])) if tint.size() == 2 else base


## Source material name to sRGB colour for the skin and hair of `model`, plus the face paint under PAINT_KEY.
## Empty for no look.
static func palette_for(model: Node, skin_tone: String, face_preset: String) -> Dictionary:
	var out := {}
	if key(skin_tone, face_preset).is_empty():
		return out
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if instance.mesh == null:
			continue
		for surface in range(instance.mesh.get_surface_count()):
			var source := instance.get_surface_override_material(surface) as StandardMaterial3D
			if source == null:
				source = instance.mesh.surface_get_material(surface) as StandardMaterial3D
			if source == null or out.has(source.resource_name):
				continue
			if is_skin_material(source.resource_name):
				out[source.resource_name] = skin_color(source.albedo_color, skin_tone, face_preset)
			elif is_hair_material(source.resource_name):
				var hair := hair_color(source.albedo_color, face_preset)
				if hair != source.albedo_color:
					out[source.resource_name] = hair
	var face: Dictionary = FACE_DATA.get(face_preset, {})
	if face.has("paint"):
		var body := model.find_child("TribesmanMesh", true, false)
		if face.has("pilot_bands") and body != null and not str(body.get_meta("pilot_body", "")).is_empty():
			face = face.duplicate()
			face["bands"] = face["pilot_bands"]
		out[PAINT_KEY] = face
	return out


## The face's skin triangles that one preset paints, as index-buffer offsets. ranges are the merged bucket's
## [vertex count, is trim, albedo, wound response, material name] runs.
static func paint_triangles(arrays: Array, ranges: Array, face: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var skin := PackedByteArray()
	skin.resize(verts.size())
	var cursor := 0
	for r: Array in ranges:
		var count := int(r[0])
		var flag := 1 if r.size() > 4 and is_skin_material(str(r[4])) else 0
		for k in range(count):
			skin[cursor + k] = flag
		cursor += count
	if cursor != verts.size() or normals.size() != verts.size():
		return out
	var bands: Array = face.get("bands", [])
	for t in range(0, indices.size() - 2, 3):
		var a := indices[t]
		var b := indices[t + 1]
		var c := indices[t + 2]
		if skin[a] == 0 or skin[b] == 0 or skin[c] == 0:
			continue
		var centre := (verts[a] + verts[b] + verts[c]) / 3.0
		if centre.z > FACE_FRONT_Z or (normals[a] + normals[b] + normals[c]).normalized().z > FACE_NORMAL_Z:
			continue
		for band: Array in bands:
			if centre.y >= float(band[0]) and centre.y <= float(band[1]) and centre.x >= float(band[2]) and centre.x <= float(band[3]):
				out.append(t)
				break
	return out


## Paints the face in one merged surface's arrays. Each painted triangle gets its own copies of its three vertices
## in the paint colour, so the paint keeps hard facet edges and adds no triangles. Returns the painted triangles.
static func paint_face(arrays: Array, geo: Dictionary, face: Dictionary) -> int:
	var painted := paint_triangles(arrays, geo["ranges"], face)
	if painted.is_empty():
		return 0
	var verts: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var normals: PackedVector3Array = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var uvs: PackedVector2Array = (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).duplicate()
	var colors: PackedColorArray = (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
	var indices: PackedInt32Array = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
	var has_bones: bool = arrays[Mesh.ARRAY_BONES] != null
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var stride := 0
	if has_bones:
		bones = (arrays[Mesh.ARRAY_BONES] as PackedInt32Array).duplicate()
		weights = (arrays[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).duplicate()
		stride = bones.size() / maxi(verts.size(), 1)
	var has_rest: bool = arrays[Mesh.ARRAY_CUSTOM0] != null
	var rest := PackedFloat32Array()
	if has_rest:
		rest = (arrays[Mesh.ARRAY_CUSTOM0] as PackedFloat32Array).duplicate()
	var shade: PackedColorArray = geo.get("source_colors", PackedColorArray())
	var paint: Color = (face["paint"] as Color).srgb_to_linear()
	for t in painted:
		for k in range(3):
			var v := indices[t + k]
			var copy := verts.size()
			verts.append(verts[v])
			normals.append(normals[v])
			uvs.append(uvs[v])
			var s := shade[v] if v < shade.size() else Color.WHITE
			colors.append(Color(paint.r * s.r, paint.g * s.g, paint.b * s.b, colors[v].a))
			for j in range(stride):
				bones.append(bones[v * stride + j])
				weights.append(weights[v * stride + j])
			if has_rest:
				for j in range(3):
					rest.append(rest[v * 3 + j])
			indices[t + k] = copy
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	if has_bones:
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
	if has_rest:
		arrays[Mesh.ARRAY_CUSTOM0] = rest
	return painted.size()
