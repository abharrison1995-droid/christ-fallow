extends RefCounted
## Generalized component classifier and torso-tunic builder for the 42 reviewed
## normal adult GLBs. Classifies whole connected pieces in rest metres + bone
## ownership once, before the material merge discards source names.
const UnitLook = preload("res://scripts/entities/unit_look.gd")
const COVER_HEAD := 1
const COVER_CHEST := 2
const TUNIC := 4
const BONE_SPINE := 1
const BONE_CHEST := 2
const BONE_HEAD := 4


static func _dominant_bone(bones: PackedInt32Array, weights: PackedFloat32Array, v_idx: int) -> int:
	if bones.is_empty() or weights.is_empty():
		return -1
	var stride := bones.size() / maxi(1, weights.size() / 4)
	if stride < 4:
		stride = 4
	var base := v_idx * 4
	if base + 3 >= bones.size() or base + 3 >= weights.size():
		return -1
	var best_b := bones[base]
	var best_w := weights[base]
	for k in range(1, 4):
		if weights[base + k] > best_w:
			best_w = weights[base + k]
			best_b = bones[base + k]
	return best_b


static func _is_eye(material: String) -> bool:
	return material.contains("Eye")


static func _piece(material: String, box: AABB, dom_bone: int) -> int:
	var top := box.end.y
	var bottom := box.position.y
	var is_skin := UnitLook.is_skin_material(material)
	var is_hair := UnitLook.is_hair_material(material)
	if is_skin and not material.ends_with("Shade") and bottom < 0.85 and top > 1.75:
		return TUNIC
	if is_hair and top > 1.78 and bottom > 1.22:
		return COVER_HEAD
	if not is_skin and not _is_eye(material) and bottom > 1.71:
		return COVER_HEAD
	if not is_skin and not is_hair and not _is_eye(material) \
			and (dom_bone == BONE_SPINE or dom_bone == BONE_CHEST or dom_bone < 0) \
			and bottom > 1.00 and top > 1.30 and top < 1.68 and box.size.x < 0.54:
		return COVER_CHEST
	return 0


## Weld split normals by position within each material, preserving the
## original indices, weights and skin. Match the body bucket's surface order.
static func classify(source: Mesh) -> PackedByteArray:
	if source.has_meta("chief_layers"):
		return source.get_meta("chief_layers")
	var layers := PackedByteArray()
	var has_skin_tunic := false
	var surf_data: Array[Dictionary] = []
	for s in source.get_surface_count():
		var smat := source.surface_get_material(s) as StandardMaterial3D
		if smat != null and smat.emission_enabled and smat.emission_energy_multiplier > 0.0:
			continue
		var arrays := source.surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] is PackedInt32Array else PackedInt32Array()
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array else PackedFloat32Array()
		var material := smat.resource_name if smat != null else ""
		var neighbors := {}
		var v_bone := {}
		for i in range(0, indices.size(), 3):
			for k in 3:
				var idx := indices[i + k]
				var v := vertices[idx]
				if not neighbors.has(v):
					neighbors[v] = []
					v_bone[v] = _dominant_bone(bones, weights, idx)
				neighbors[v].append(vertices[indices[i + (k + 1) % 3]])
		var tags := {}
		for start: Vector3 in neighbors:
			if tags.has(start):
				continue
			var box := AABB(start, Vector3.ZERO)
			var queue: Array[Vector3] = [start]
			tags[start] = 0
			var bone_votes := {}
			var cursor := 0
			while cursor < queue.size():
				var v := queue[cursor]
				cursor += 1
				box = box.expand(v)
				var b: int = v_bone.get(v, -1)
				if b >= 0:
					bone_votes[b] = int(bone_votes.get(b, 0)) + 1
				for other: Vector3 in neighbors[v]:
					if not tags.has(other):
						tags[other] = 0
						queue.append(other)
			var dom := -1
			var best_votes := 0
			for b in bone_votes:
				if int(bone_votes[b]) > best_votes:
					best_votes = int(bone_votes[b])
					dom = int(b)
			var tag := _piece(material, box, dom)
			if tag:
				for v in queue:
					tags[v] = tag
		var surf_tags := PackedByteArray()
		for i in range(0, indices.size(), 3):
			var tag: int = tags[vertices[indices[i]]]
			if tag == TUNIC:
				var y := (vertices[indices[i]].y + vertices[indices[i + 1]].y + vertices[indices[i + 2]].y) / 3.0
				var tb := _dominant_bone(bones, weights, indices[i])
				if y < 0.98 or y > 1.50 or (tb >= 0 and tb != BONE_SPINE and tb != BONE_CHEST):
					tag = 0
				else:
					has_skin_tunic = true
			surf_tags.append(tag)
		surf_data.append({"mat": material, "verts": vertices, "indices": indices, "bones": bones, "weights": weights, "tags": surf_tags})
	# Fallback for parka-clad lineages (e.g. Fellmen / peaksmen) whose torso is clothed in hide/fur rather than bare skin.
	if not has_skin_tunic:
		for sd in surf_data:
			var mname: String = sd["mat"]
			if mname not in ["Mat_Hide", "Mat_FurDark"]:
				continue
			var vertices: PackedVector3Array = sd["verts"]
			var indices: PackedInt32Array = sd["indices"]
			var bones: PackedInt32Array = sd["bones"]
			var weights: PackedFloat32Array = sd["weights"]
			var surf_tags: PackedByteArray = sd["tags"]
			for t in surf_tags.size():
				if surf_tags[t] != 0:
					continue
				var i := t * 3
				var y := (vertices[indices[i]].y + vertices[indices[i + 1]].y + vertices[indices[i + 2]].y) / 3.0
				var tb := _dominant_bone(bones, weights, indices[i])
				if y >= 0.98 and y <= 1.50 and (tb == BONE_SPINE or tb == BONE_CHEST):
					surf_tags[t] = TUNIC
			sd["tags"] = surf_tags
	for sd in surf_data:
		layers.append_array(sd["tags"] as PackedByteArray)
	source.set_meta("chief_layers", layers)
	return layers


## Swap just the index buffer on a cached variant of the coloured body.
static func covered(body: Mesh, layers: PackedByteArray, mask: int) -> Mesh:
	if mask == 0:
		return body
	var key := "covered_%d" % mask
	if body.has_meta(key):
		return body.get_meta(key)
	var arrays := body.surface_get_arrays(0)
	var original: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if body.get_surface_count() < 1 or original.size() != layers.size() * 3:
		push_error("Unexpected normal chief mesh layout")
		return body
	var indices := PackedInt32Array()
	for i in layers.size():
		if (layers[i] & mask) == 0:
			for k in 3:
				indices.append(original[3*i+k])
	arrays[Mesh.ARRAY_INDEX] = indices
	var fitted := ArrayMesh.new()
	fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	fitted.surface_set_material(0, body.surface_get_material(0))
	for extra_s in range(1, body.get_surface_count()):
		var extra_arr := body.surface_get_arrays(extra_s)
		fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, extra_arr, [], {},
				Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		fitted.surface_set_material(extra_s, body.surface_get_material(extra_s))
	fitted.set_meta("face_paint_triangles", body.get_meta("face_paint_triangles"))
	body.set_meta(key, fitted)
	return fitted


## Copy only torso faces, including their actual weights, to the uniform node.
static func tunic(source: Mesh, garment: Mesh, layers: PackedByteArray) -> Mesh:
	if source.has_meta("chief_tunic"):
		return source.get_meta("chief_tunic")
	var fitted := ArrayMesh.new()
	var offset := 0
	for s in source.get_surface_count():
		var smat := source.surface_get_material(s) as StandardMaterial3D
		if smat != null and smat.emission_enabled and smat.emission_energy_multiplier > 0.0:
			continue
		var arrays := source.surface_get_arrays(s)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i in range(0, indices.size(), 3):
			if layers[offset] == TUNIC:
				for k in 3:
					keep.append(indices[i+k])
			offset += 1
		if keep.is_empty():
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			vertices[i] *= Vector3(1.022, 1.0, 1.028)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_INDEX] = keep
		var surface_idx := fitted.get_surface_count()
		fitted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		for j in garment.get_surface_count():
			var mat := garment.surface_get_material(j)
			if mat.resource_name == "Mat_UniformTunic":
				fitted.surface_set_material(surface_idx, mat)
	source.set_meta("chief_tunic", fitted)
	return fitted
