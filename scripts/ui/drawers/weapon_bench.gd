extends RefCounted
## The nearby bench crafts immediately. The remote Crafting Pit keeps its queue.
const Data = preload("res://scripts/core/game_data.gd")
const Geometry = preload("res://scripts/entities/weapon_geometry.gd")
const Look = preload("res://scripts/ui/fallow_theme.gd")
const Icons = preload("res://scripts/ui/ochre_hud.gd")
const FAMILIES := ["Spears", "Clubs", "Knives", "Cleavers", "Javelins", "Slings", "Gear"]


static func family(key: String) -> String:
	for group: String in FAMILIES:
		if key.ends_with(group.to_lower()):
			return group
	return "Gear"


static func _label(parent: Control, value: String, size: int, color := Look.SLAB_INK) -> Label:
	var label := Look.label(value, &"", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


static func _select(drawer, key: String) -> void:
	drawer._bench_recipe = key
	drawer.refresh()


static func populate(drawer, faction: Dictionary) -> void:
	var groups := {}
	for key: String in Data.CRAFT_RECIPES:
		if Data.CRAFT_RECIPES[key].get("weapon_bench") == true:
			var group := family(key)
			if not groups.has(group):
				groups[group] = []
			groups[group].append(key)
	var selected: String = drawer._bench_recipe
	var current := family(selected)
	var panel: PanelContainer = drawer._card(drawer, Look.GOLD)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	panel.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var title := _label(header, "Weapon Bench", 24, Look.HEADING_INK)
	title.add_theme_font_override("font", Look.display_font())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(header, "Gear tier %d" % faction.tech_tier, 16, Look.UMBER_INK)
	var tabs := HBoxContainer.new()
	body.add_child(tabs)
	for group: String in FAMILIES:
		if not groups.has(group):
			continue
		var keys: Array = groups[group]
		keys.sort_custom(func(a, b): return Data.CRAFT_RECIPES[a].min_tier < Data.CRAFT_RECIPES[b].min_tier)
		var tab := Look.button(group, _select.bind(drawer, keys[0]), &"TabLink")
		tab.toggle_mode = true
		tab.button_pressed = current == group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		drawer.tag(tab, "family:" + group)
		tabs.add_child(tab)
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	body.add_child(split)
	var recipes := VBoxContainer.new()
	recipes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipes.size_flags_stretch_ratio = 0.92
	recipes.add_theme_constant_override("separation", 5)
	split.add_child(recipes)
	for key: String in groups[current]:
		var rec: Dictionary = Data.CRAFT_RECIPES[key]
		var locked: bool = faction.tech_tier < rec.min_tier
		var status := "Locked" if locked else "Ready" if GameState.can_afford(0, rec.costs) else "Missing"
		var row := Look.button("", _select.bind(drawer, key))
		row.custom_minimum_size.y = 55
		row.tooltip_text = rec.name + "\n" + drawer._format_recipe_bonus(rec)
		row.accessibility_name = "%s, tier %d, %s" % [rec.name, rec.min_tier, status]
		drawer.tag(row, "recipe:" + key)
		recipes.add_child(row)
		var active := key == selected
		var face := Look.panel(Look.SOOT if active else Look.SLAB, Look.CARD_RULE, 0, 3)
		face.border_width_left = 5 if active else 1
		if active:
			face.border_color = Look.GOLD
		row.add_theme_stylebox_override("normal", face)
		row.add_theme_stylebox_override("hover", face if active else Look.panel(Look.LEDGER_HOVER, Look.GOLD_INK, 0, 3))
		row.add_theme_stylebox_override("pressed", face)
		var line := HBoxContainer.new()
		row.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation", 10)
		_label(line, "T%d" % rec.min_tier, 15, Look.GOLD if active else Look.GOLD_INK)
		var name := _label(line, rec.name, 16, Look.BONE_INK if active else Look.SLAB_INK)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var ink := Look.MOSS_INK if status == "Ready" else Look.OCHRE_RUST
		_label(line, status, 14, Look.BONE if active else ink)
	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 7)
	split.add_child(details)
	_details(drawer, details, selected, faction)


static func _details(drawer, parent: VBoxContainer, key: String, f: Dictionary) -> void:
	var rec: Dictionary = Data.CRAFT_RECIPES[key]
	var field: String = rec.get("gear_field", "equipped_weapon_id")
	var id: String = rec.get("weapon_id", rec.get("gear_id", ""))
	var item: Dictionary = Data.EQUIPMENT_SLOTS[field].defs[id]
	var leader: Node = GameState.get_faction_leader(0)
	var count := int(f.stockpile.get(key, 0))
	var available: bool = is_instance_valid(leader) and not leader.is_dead
	var equipped: bool = available and leader.get_equipment_id(field) == id
	var paired: bool = available and field == "equipped_offhand_id" and Data.WEAPON_DEFS.get(leader.get_equipped_weapon_id(), {}).get("uses_both_hands") == true
	var name := _label(parent, rec.name, 20, Look.HEADING_INK)
	name.add_theme_font_override("font", Look.body_bold_font())
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview(parent, item.glb_path)
	var stats: String = drawer._format_recipe_bonus(rec)
	if Geometry.PARTS.has(id):
		var spec := Geometry.spec_for(id)
		var grip := "Two hands" if spec.requires_two_hand else "One hand"
		if spec.frame == "FLINT_DIRK":
			grip = "Paired blades"
		stats = "%.2f m    /    %.2f kg    /    %s" % [spec.length_m, spec.mass_kg, grip]
	_label(parent, stats, 15, Look.UMBER_INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var costs := HBoxContainer.new()
	costs.add_theme_constant_override("separation", 6)
	parent.add_child(costs)
	var missing := PackedStringArray()
	for resource: String in rec.costs:
		var needed := int(rec.costs[resource])
		var have := int(f.resources.get(resource, 0))
		var title := Data.resource_label(resource)
		var icon := TextureRect.new()
		icon.texture = Icons.resource_icon(resource)
		if resource == "obsidian" and icon.texture == null:
			icon.texture = Icons.resource_icon("flint")
			icon.modulate = Color("78528d")
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(26, 26)
		icon.tooltip_text = title
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		costs.add_child(icon)
		var cost := _label(costs, "%d %s" % [needed, title], 15, Look.OCHRE_RUST if have < needed else Look.SLAB_INK)
		cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if have < needed:
			missing.append("%d %s" % [needed - have, title])
	var reason := ""
	if f.tech_tier < rec.min_tier:
		reason = "Locked · Requires gear tier %d" % rec.min_tier
	elif not missing.is_empty():
		reason = "Need " + ", ".join(missing)
	elif not is_instance_valid(drawer._weapon_bench) or GameState.nearby_weapon_bench(leader) != drawer._weapon_bench:
		reason = "Move closer to the Weapon Bench"
	var state := "%d in stock" % count
	if paired:
		state += "    /    Free your off-hand to equip"
	if not reason.is_empty():
		state += "    /    " + reason
	_label(parent, state, 15, Look.MOSS_INK if reason.is_empty() else Look.OCHRE_RUST).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var actions := HBoxContainer.new()
	parent.add_child(actions)
	var craft := Look.button("Craft", func():
		if is_instance_valid(drawer._weapon_bench):
			GameState.faction_controllers[0].queue_craft(key, drawer._weapon_bench)
		drawer.refresh()
	)
	craft.disabled = not reason.is_empty()
	drawer.tag(craft, "craft:" + key)
	var equip := Look.button("Equipped" if equipped else "Equip", func():
		if is_instance_valid(leader):
			GameState.equip_unit_item(leader, field, id)
		drawer.refresh()
	)
	equip.disabled = equipped or count == 0 or not available or paired or f.tech_tier < item.min_tier
	drawer.tag(equip, "equip:" + key)
	for button in [craft, equip]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)


## A single isolated render per selection. No per-frame preview update.
static func _preview(parent: Control, path: String) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Look.panel(Look.SOOT, Look.EDGE, 1, 4))
	parent.add_child(frame)
	var image := TextureRect.new()
	image.name = "BenchPreview"
	image.custom_minimum_size.y = 126
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(image)
	var view := SubViewport.new()
	view.size = Vector2i(960, 280)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	image.add_child(view)
	image.texture = view.get_texture()
	var scene := load(path) as PackedScene
	var model := scene.instantiate() as Node3D
	view.add_child(model)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var center := bounds.get_center()
	var turn := Basis(Vector3.BACK, deg_to_rad(-78)) if bounds.size.y > bounds.size.x * 1.4 else Basis.IDENTITY
	model.transform = Transform3D(turn, -(turn * center)) * model.transform
	var fitted := Transform3D(turn, Vector3.ZERO) * bounds
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(fitted.size.y, fitted.size.x * view.size.y / view.size.x) * 1.1
	camera.position.z = 4.0
	view.add_child(camera)
	for angle in [Vector3(-35, -30, 0), Vector3(20, 55, 0)]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = angle
		light.light_energy = 1.7 if angle.y < 0 else 0.8
		view.add_child(light)
