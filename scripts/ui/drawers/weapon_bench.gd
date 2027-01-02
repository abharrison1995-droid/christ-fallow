extends RefCounted
## Iron & Oxblood Option 5A Weapon Bench & Chieftain Armory view.
## Matches mockups/06_chieftain_armory.jpg & tokens.json:
## 3 columns (Equipped Gear 6 Slots | Unboxed 3D Showcase over brass ring | Craftable Weapons + Oxblood Craft).
## Governed by IronOxbloodTheme type variations (zero scattered beige/ochre per-node StyleBox overrides).

const Data = preload("res://scripts/core/game_data.gd")
const Geometry = preload("res://scripts/entities/weapon_geometry.gd")
const IronTheme = preload("res://scripts/ui/iron_oxblood_theme.gd")
const GearControls = preload("res://scripts/ui/equipment_controls.gd")
const Options = preload("res://scripts/ui/hud_drawers.gd")
const Icons = preload("res://scripts/ui/ochre_hud.gd")

const FAMILIES := ["Spears", "Clubs", "Knives", "Cleavers", "Javelins", "Slings", "Gear"]


static func family(key: String) -> String:
	for group: String in FAMILIES:
		if key.ends_with(group.to_lower()):
			return group
	return "Gear"


static func _make_label(parent: Control, text: String, variation: StringName = &"") -> Label:
	var lbl := Label.new()
	lbl.text = text
	if not variation.is_empty():
		lbl.theme_type_variation = variation
	parent.add_child(lbl)
	return lbl


static func _select(drawer, key: String) -> void:
	drawer._bench_recipe = key
	drawer.refresh()


static func _header_subtitle(faction: Dictionary, leader: Node) -> String:
	var tier := int(faction.get("tech_tier", 1))
	if is_instance_valid(leader) and not bool(leader.get("is_dead")):
		var weapon: Dictionary = GameData.WEAPON_DEFS.get(leader.get_equipped_weapon_id(), {})
		return "%s  ·  GEAR TIER %d  ·  DMG %.0f  ·  REACH %.1fM  ·  ARM %.0f  ·  %s" % [
			str(leader.unit_name).to_upper(), tier, leader.attack_damage, leader.attack_range, leader.armor,
			Options.format_weapon_knockback(weapon).to_upper(),
		]
	return "GEAR TIER %d  ·  WEAPON BENCH" % tier


static func populate(drawer, faction: Dictionary) -> void:
	var leader: Node = GameState.get_faction_leader(0)
	IronTheme.skin_drawer_host(GameState.hud_controller, true, "WEAPON BENCH", _header_subtitle(faction, leader))

	var groups := {}
	for key: String in Data.CRAFT_RECIPES:
		if Data.CRAFT_RECIPES[key].get("weapon_bench") == true:
			var group := family(key)
			if not groups.has(group):
				groups[group] = []
			groups[group].append(key)

	var selected: String = drawer._bench_recipe
	if not Data.CRAFT_RECIPES.has(selected) or Data.CRAFT_RECIPES[selected].get("weapon_bench") != true:
		selected = "crude_spears"
		drawer._bench_recipe = selected
	var current := family(selected)

	# 3-Column Armory & Crafting Split (Option 5A, matching 06_chieftain_armory.jpg)
	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	drawer.add_child(columns)

	# --- COLUMN 1 (Left ~26%): Equipped Gear (6 Slots) ---
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.86
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	_build_equipped_column(drawer, left, leader, faction)

	var sep1 := VSeparator.new()
	columns.add_child(sep1)

	# --- COLUMN 2 (Centre ~36%): Unboxed 3D Showcase + Metrics + Costs ---
	var centre := VBoxContainer.new()
	centre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre.size_flags_stretch_ratio = 1.18
	centre.add_theme_constant_override("separation", 10)
	columns.add_child(centre)
	_build_showcase_column(drawer, centre, selected, faction)

	var sep2 := VSeparator.new()
	columns.add_child(sep2)

	# --- COLUMN 3 (Right ~38%): Family Filters + Borderless Craftable List + Craft/Equip ---
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.24
	right.add_theme_constant_override("separation", 10)
	columns.add_child(right)
	_build_craft_column(drawer, right, groups, current, selected, faction, leader)


static func _build_equipped_column(drawer, parent: VBoxContainer, leader: Node, faction: Dictionary) -> void:
	var hdr := _make_label(parent, "EQUIPPED GEAR (6 SLOTS)", &"SectionHeader")
	hdr.uppercase = true

	if is_instance_valid(leader) and not bool(leader.get("is_dead")):
		var on_select := func(field: String, item_id: String):
			if is_instance_valid(leader):
				GameState.equip_unit_item(leader, field, item_id)
			drawer.refresh()
		for field: String in GameData.EQUIPMENT_SLOTS:
			var slot_box := VBoxContainer.new()
			slot_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slot_box.add_theme_constant_override("separation", 3)
			parent.add_child(slot_box)

			var slot_label_text: String = str(GameData.EQUIPMENT_SLOTS[field]["label"])
			var slot_lbl := _make_label(slot_box, slot_label_text.to_upper(), &"MetricCaption")
			slot_lbl.uppercase = true

			var option := OptionButton.new()
			option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			option.fit_to_longest_item = false
			option.clip_text = true
			option.custom_minimum_size.y = 36
			option.add_theme_constant_override("icon_max_width", 16)
			slot_box.add_child(option)
			option.get_popup().popup_hide.connect(option.release_focus)
			option.item_selected.connect(func(index: int):
				option.release_focus()
				on_select.call(field, str(option.get_item_metadata(index)))
			)
			GearControls.sync_selector(option, leader, field, faction)
			drawer.tag(option, "leader-" + ("armor" if field == "equipped_armor_id" else slot_label_text.to_lower().replace(" ", "-")))

		var spacer := Control.new()
		spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		parent.add_child(spacer)

		var rule := HSeparator.new()
		parent.add_child(rule)
		var zones := _make_label(parent, GearControls.zone_summary(leader), &"QuietLabel")
		zones.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		_make_label(parent, "No active Tribal Leader.", &"QuietLabel")


static func _build_showcase_column(drawer, parent: VBoxContainer, key: String, faction: Dictionary) -> void:
	var rec: Dictionary = Data.CRAFT_RECIPES[key]
	var field: String = rec.get("gear_field", "equipped_weapon_id")
	var id: String = rec.get("weapon_id", rec.get("gear_id", ""))
	var item: Dictionary = Data.EQUIPMENT_SLOTS[field].defs[id]

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	parent.add_child(title_row)
	var name_lbl := _make_label(title_row, str(rec.name), &"ItemHeading")
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tier_lbl := _make_label(title_row, "TIER %d" % int(rec.min_tier), &"SectionHeader")
	tier_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# Unboxed 3D weapon preview hovering over the tarnished-brass elliptical floor ring.
	_build_unboxed_preview(parent, str(item.glb_path))

	# 3-Metric Callout Row (matching 06_chieftain_armory.jpg Damage / Defense / Weight rhythm)
	var metrics_row := HBoxContainer.new()
	metrics_row.alignment = BoxContainer.ALIGNMENT_CENTER
	metrics_row.add_theme_constant_override("separation", 20)
	parent.add_child(metrics_row)
	for metric: Array in _item_metrics(drawer, rec, field, id):
		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 1)
		var cap := _make_label(col, str(metric[0]), &"MetricCaption")
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var val := _make_label(col, str(metric[1]), &"MetricValue")
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		metrics_row.add_child(col)

	var divider := HSeparator.new()
	parent.add_child(divider)

	# Resource Requirements with custom Iron & Oxblood resource icons
	var req_hdr := _make_label(parent, "MATERIALS REQUIRED", &"SectionHeader")
	req_hdr.uppercase = true
	var costs_flow := HFlowContainer.new()
	costs_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	costs_flow.add_theme_constant_override("h_separation", 14)
	costs_flow.add_theme_constant_override("v_separation", 8)
	parent.add_child(costs_flow)

	for resource: String in rec.costs:
		var needed := int(rec.costs[resource])
		var have := int(faction.resources.get(resource, 0))
		var rtitle := Data.resource_label(resource)
		var pill := HBoxContainer.new()
		pill.add_theme_constant_override("separation", 6)
		var icon := TextureRect.new()
		var tex := IronTheme.resource_icon(resource)
		if tex == null:
			tex = Icons.resource_icon(resource)
		if tex == null and resource == "obsidian":
			tex = IronTheme.resource_icon("flint")
			icon.modulate = Color("#8f68b0")
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(22, 22)
		icon.tooltip_text = rtitle
		icon.mouse_filter = Control.MOUSE_FILTER_STOP
		pill.add_child(icon)
		var cost_lbl := _make_label(pill, "%d %s (%d)" % [needed, rtitle, have], &"ShortageLabel" if have < needed else &"")
		cost_lbl.tooltip_text = "%s: have %d, need %d" % [rtitle, have, needed]
		costs_flow.add_child(pill)

	var desc_text: String = str(item.get("desc", ""))
	if not desc_text.is_empty():
		var desc_lbl := _make_label(parent, desc_text, &"QuietLabel")
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


static func _item_metrics(drawer, rec: Dictionary, field: String, id: String) -> Array:
	if Geometry.PARTS.has(id):
		var spec := Geometry.spec_for(id)
		var grip := "2H" if spec.requires_two_hand else "1H"
		if spec.frame == "FLINT_DIRK":
			grip = "Paired"
		return [
			["Reach", "%.2f m" % spec.length_m],
			["Weight", "%.2f kg" % spec.mass_kg],
			["Grip", grip],
		]
	if rec.has("weapon_id"):
		var wdef: Dictionary = Data.WEAPON_DEFS.get(id, {})
		var rng := float(wdef.get("range_override", 0.0))
		return [
			["Damage", "x%.2f" % float(wdef.get("dmg_mult", 1.0))],
			["Range" if bool(wdef.get("is_ranged", false)) else "Reach", "%.1f m" % rng if rng > 0.0 else "Melee"],
			["Type", "Ranged" if bool(wdef.get("is_ranged", false)) else "Melee"],
		]
	var catalog: Dictionary = Data.EQUIPMENT_SLOTS[field]["defs"]
	var adef: Dictionary = catalog.get(id, {})
	return [
		["Armor", "+%.0f" % float(adef.get("armor_bonus", 0.0))],
		["HP", "+%.0f" % float(adef.get("hp_bonus", 0.0))],
		["Speed", "x%.2f" % float(adef.get("move_mult", 1.0))],
	]


static func _build_craft_column(drawer, parent: VBoxContainer, groups: Dictionary, current: String, selected: String, faction: Dictionary, leader: Node) -> void:
	var hdr := _make_label(parent, "CRAFTABLE WEAPONS", &"SectionHeader")
	hdr.uppercase = true

	# Family Filter Chips (wraps gracefully at 1280x720 @ 1.1x)
	var chips := HFlowContainer.new()
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	parent.add_child(chips)
	for group: String in FAMILIES:
		if not groups.has(group):
			continue
		var keys: Array = groups[group]
		keys.sort_custom(func(a, b): return Data.CRAFT_RECIPES[a].min_tier < Data.CRAFT_RECIPES[b].min_tier)
		var chip := Button.new()
		chip.text = group
		chip.toggle_mode = true
		chip.button_pressed = current == group
		chip.theme_type_variation = &"FilterChip"
		chip.pressed.connect(_select.bind(drawer, keys[0]))
		drawer.tag(chip, "family:" + group)
		chips.add_child(chip)

	# Borderless Recipe List (zero boxes around unselected rows; active row lifts with gold left bar + diamond pip)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	parent.add_child(list)

	var diamond_tex := IronTheme.texture("motif_diamond_brass")
	for key: String in groups[current]:
		var rec: Dictionary = Data.CRAFT_RECIPES[key]
		var locked: bool = faction.tech_tier < rec.min_tier
		var affordable: bool = GameState.can_afford(0, rec.costs)
		var status := "Locked" if locked else ("Ready" if affordable else "Short")
		var active := key == selected

		var row := Button.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.custom_minimum_size.y = 54
		row.theme_type_variation = &"ListRowSelected" if active else &"ListRow"
		row.tooltip_text = str(rec.name) + "\n" + drawer._format_recipe_bonus(rec)
		row.accessibility_name = "%s, tier %d, %s" % [rec.name, rec.min_tier, status]
		row.pressed.connect(_select.bind(drawer, key))
		drawer.tag(row, "recipe:" + key)
		list.add_child(row)

		var inner := HBoxContainer.new()
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_theme_constant_override("separation", 8)
		row.add_child(inner)

		var pip := TextureRect.new()
		pip.texture = diamond_tex
		pip.custom_minimum_size = Vector2(12, 12)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.modulate = Color.WHITE if active else Color(1, 1, 1, 0.0)
		inner.add_child(pip)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text_col.add_theme_constant_override("separation", 1)
		text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(text_col)

		var name_lbl := _make_label(text_col, "T%d  %s" % [int(rec.min_tier), str(rec.name)], &"SectionTitle" if active else &"")
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var cost_parts := PackedStringArray()
		for rkey: String in rec.costs:
			cost_parts.append("%d %s" % [int(rec.costs[rkey]), Data.resource_label(rkey)])
		var sub_lbl := _make_label(text_col, ", ".join(cost_parts), &"MetricCaption")
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var status_var: StringName = &"ReadyLabel" if status == "Ready" else (&"ShortageLabel" if status == "Short" else &"QuietLabel")
		var st_lbl := _make_label(inner, status, status_var)
		st_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Bottom Action Dock: Stock + Inline Shortage + Oxblood CRAFT WEAPON + Iron EQUIP
	var sep := HSeparator.new()
	parent.add_child(sep)

	var sel_rec: Dictionary = Data.CRAFT_RECIPES[selected]
	var field: String = sel_rec.get("gear_field", "equipped_weapon_id")
	var id: String = sel_rec.get("weapon_id", sel_rec.get("gear_id", ""))
	var item: Dictionary = Data.EQUIPMENT_SLOTS[field].defs[id]
	var count := int(faction.stockpile.get(selected, 0))
	var available: bool = is_instance_valid(leader) and not leader.is_dead
	var equipped: bool = available and leader.get_equipment_id(field) == id
	var paired: bool = available and field == "equipped_offhand_id" and Data.WEAPON_DEFS.get(leader.get_equipped_weapon_id(), {}).get("uses_both_hands") == true

	var missing := PackedStringArray()
	for resource: String in sel_rec.costs:
		var needed := int(sel_rec.costs[resource])
		var have := int(faction.resources.get(resource, 0))
		if have < needed:
			missing.append("%d %s (%d/%d)" % [needed - have, Data.resource_label(resource), have, needed])

	var reason := ""
	if faction.tech_tier < sel_rec.min_tier:
		reason = "Locked · Requires Gear Tier %d" % int(sel_rec.min_tier)
	elif not missing.is_empty():
		reason = "Short: " + ", ".join(missing)
	elif not is_instance_valid(drawer._weapon_bench) or GameState.nearby_weapon_bench(leader) != drawer._weapon_bench:
		reason = "Move closer to the Weapon Bench"

	var stock_line := "%d in stock" % count
	if equipped:
		stock_line += "  ·  Equipped"
	elif paired:
		stock_line += "  ·  Free your off-hand to equip"
	var stock_lbl := _make_label(parent, stock_line, &"ReadyLabel" if (count > 0 or equipped) else &"QuietLabel")
	stock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if not reason.is_empty():
		var short_lbl := _make_label(parent, reason, &"ShortageLabel")
		short_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var smith = preload("res://scripts/core/smith_order_review.gd")
	if smith.enabled():
		var order_line:=_make_label(parent,smith.status_text(GameState),&"QuietLabel")
		order_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var tool_quote:String=preload("res://scripts/core/worker_tool_review.gd").service_quote(GameState)
		if not tool_quote.is_empty():
			var tool_line:=_make_label(parent,tool_quote,&"QuietLabel")
			tool_line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		if smith.pending(GameState):
			if smith.needs_replacement(GameState):
				var redirect:=Button.new()
				redirect.text="Resume paid order here"
				var refusal:String=smith.replacement_refusal(GameState,drawer._weapon_bench)
				redirect.disabled=not refusal.is_empty()
				redirect.tooltip_text=refusal if not refusal.is_empty() else "Uses the paid materials and progress, not a new order."
				drawer.tag(redirect,"smith:redirect")
				redirect.pressed.connect(func():
					smith.rebind_station(GameState,drawer._weapon_bench)
					drawer.refresh())
				parent.add_child(redirect)
			reason="Order already reserved"
			if smith.order(GameState).phase=="fetching":
				var cancel_btn:=Button.new()
				cancel_btn.text="Cancel before pickup"
				drawer.tag(cancel_btn,"smith:cancel")
				cancel_btn.pressed.connect(func():
					smith.cancel(GameState)
					drawer.refresh())
				parent.add_child(cancel_btn)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	parent.add_child(actions)

	var craft := Button.new()
	craft.text = "CRAFT WEAPON" if sel_rec.has("weapon_id") else "CRAFT GEAR"
	if smith.enabled() and (smith.pending(GameState) or smith.can_commission(GameState,drawer._weapon_bench)):
		craft.text = "ORDER RESERVED" if smith.pending(GameState) else "COMMISSION SMITH"
	var fc:Node=GameState.faction_controllers.get(0)
	var quote_route:String=""
	if is_instance_valid(fc) and fc.craft_quote_review_enabled():
		quote_route=fc.craft_delivery_route(selected,drawer._weapon_bench)
		if quote_route=="hand":
			craft.text="HAND CRAFT NOW"
			craft.tooltip_text="Pay materials now; item immediately enters settlement equipment stock."
		elif quote_route=="smith":
			craft.text="COMMISSION SMITH"
			craft.tooltip_text="Pay materials now; a resident smith must physically deliver the result."
		elif quote_route=="reserved":craft.text="ORDER RESERVED"
		else:craft.text="CRAFT UNAVAILABLE"
	craft.theme_type_variation = &"PrimaryButton"
	craft.custom_minimum_size.y = 44
	craft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft.size_flags_stretch_ratio = 1.45
	craft.disabled = not reason.is_empty() or quote_route in ["reserved","unavailable"]
	craft.pressed.connect(func():
		if is_instance_valid(drawer._weapon_bench) and is_instance_valid(fc):
			fc.queue_craft(selected,drawer._weapon_bench,quote_route)
		drawer.refresh()
	)
	drawer.tag(craft, "craft:" + selected)
	actions.add_child(craft)

	var equip := Button.new()
	equip.text = "EQUIPPED" if equipped else "EQUIP"
	equip.theme_type_variation = &"SecondaryButton"
	equip.custom_minimum_size.y = 44
	equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equip.disabled = equipped or count == 0 or not available or paired or faction.tech_tier < item.min_tier
	equip.pressed.connect(func():
		if is_instance_valid(leader):
			GameState.equip_unit_item(leader, field, id)
		drawer.refresh()
	)
	drawer.tag(equip, "equip:" + selected)
	actions.add_child(equip)


## Unboxed isolated single-shot 3D weapon render hovering cleanly over accent_preview_ring_brass.png.
static func _build_unboxed_preview(parent: Control, path: String) -> void:
	var stage := Control.new()
	stage.name = "BenchPreviewStage"
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(220, 210)
	parent.add_child(stage)

	var ring := TextureRect.new()
	ring.texture = IronTheme.texture("accent_preview_ring_brass")
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ring.anchor_left = 0.08
	ring.anchor_right = 0.92
	ring.anchor_top = 0.62
	ring.anchor_bottom = 0.98
	ring.modulate = Color(1, 1, 1, 0.85)
	stage.add_child(ring)

	var image := TextureRect.new()
	image.name = "BenchPreview"
	image.anchor_left = 0.0
	image.anchor_right = 1.0
	image.anchor_top = 0.0
	image.anchor_bottom = 0.92
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stage.add_child(image)

	var view := SubViewport.new()
	view.size = Vector2i(960, 420)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	image.add_child(view)
	image.texture = view.get_texture()

	var scene := load(path) as PackedScene
	if scene == null:
		return
	var model := scene.instantiate() as Node3D
	view.add_child(model)
	var bounds := AABB()
	var first := true
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var center := bounds.get_center()
	var turn := Basis(Vector3.BACK, deg_to_rad(-76)) if bounds.size.y > bounds.size.x * 1.4 else Basis.IDENTITY
	model.transform = Transform3D(turn, -(turn * center)) * model.transform
	var fitted := Transform3D(turn, Vector3.ZERO) * bounds
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(fitted.size.y, fitted.size.x * view.size.y / view.size.x) * 1.15
	camera.position.z = 4.0
	view.add_child(camera)
	for spec in [[Vector3(-35, -30, 0), 1.9, Color("#fff3de")], [Vector3(20, 55, 0), 0.95, Color("#d8c29d")]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		light.light_color = spec[2]
		view.add_child(light)
