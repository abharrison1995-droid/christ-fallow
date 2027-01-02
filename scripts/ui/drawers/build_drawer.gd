extends "res://scripts/ui/drawers/feature_drawer.gd"

const Data = preload("res://scripts/core/game_data.gd")
const Preview = preload("res://scripts/ui/mesh_preview.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Dressing = preload("res://scripts/core/building_dressing.gd")
const BuildSkin = preload("res://scripts/ui/drawers/build_skin.gd")

const RING = preload("res://assets/ui/iron_oxblood/icons_and_motifs/accent_preview_ring_brass.png")

const BUILD_GROUPS := {
	"Settlement": ["CAMPFIRE", "SLEEPING_HUT", "FORAGER_LODGE", "STORAGE_PIT", "CROP_FIELD", "ANIMAL_PEN", "SKY_ROOST", "RIVER_FISH_WEIR", "OUTPOST"],
	"Craft & faith": ["WEAPON_BENCH", "CRAFTING_PIT", "WEAPON_RACK", "SACRED_TOTEM", "SHAMAN_SHACK"],
	"Defences": ["PALISADE_WALL", "STANDING_STONE_GATE", "WATCHTOWER", "BARRACKS", "GRAND_ARENA"],
}

var _selected_building := "CAMPFIRE"
var _user_picked_step: int = -1
var _recommended_building := ""
var _recommended_badge: Label = null
var _place_button: Button = null
var _place_highlighted: bool = false
var _refresh_requirements: Callable


func get_selected_building() -> String:
	return _selected_building


func get_recommended_building() -> String:
	return _recommended_building


func is_place_action_highlighted() -> bool:
	return _place_highlighted and is_instance_valid(_place_button)


func _init() -> void:
	title = "Build"


func reset_campaign_state() -> void:
	_selected_building = "CAMPFIRE"
	_user_picked_step = -1
	_recommended_building = ""
	_place_highlighted = false


func build_content() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	self.add_child(row)

	var catalogue := ScrollContainer.new()
	catalogue.custom_minimum_size = Vector2(266, 270)
	catalogue.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	catalogue.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	catalogue.follow_focus = true
	BuildSkin.style_scrollbar(catalogue.get_v_scroll_bar())
	row.add_child(catalogue)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	catalogue.add_child(list)
	var target: Dictionary = AwakeningGuide.get_objective_target(GameState)
	var active_step: int = int(target.get("step", 0))
	var rec_key: String = str(target.get("highlight_building", "")) if bool(target.get("active", false)) else ""
	_recommended_building = rec_key
	if not rec_key.is_empty() and GameData.BUILDINGS.has(rec_key) and _user_picked_step != active_step:
		_selected_building = rec_key

	# The mockup's pale stone rule between the catalogue and the chosen building.
	var gutter := MarginContainer.new()
	gutter.add_theme_constant_override("margin_left", 16)
	gutter.add_theme_constant_override("margin_right", 32)
	row.add_child(gutter)
	var rule := ColorRect.new()
	rule.color = BuildSkin.RULE
	rule.custom_minimum_size.x = 2
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gutter.add_child(rule)

	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	row.add_child(detail)
	# End the scrolling list on a whole row at the detail column's height, so no heading or row is cut in half.
	detail.resized.connect(_fit_catalogue.bind(catalogue, list, detail))
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	detail.add_child(title_row)
	var name_label := Look.label("", &"SectionTitle")
	name_label.uppercase = true
	BuildSkin.style_text(name_label, BuildSkin.display_font(), 29, BuildSkin.INK)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(name_label)
	_recommended_badge = Look.label("RECOMMENDED", &"QuietLabel", 15)
	BuildSkin.style_text(_recommended_badge, BuildSkin.display_font(false), 15, Look.GOLD_INK)
	_recommended_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_recommended_badge)

	var description := Look.label("", &"", 19)
	BuildSkin.style_text(description, Look.body_font(), 19, BuildSkin.INK)
	description.add_theme_constant_override("line_spacing", 0)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(description)

	# The model stands unboxed on the slab over the ritual ring.
	var stage := Control.new()
	stage.name = "PreviewStage"
	var hud: Node = GameState.hud_controller
	stage.custom_minimum_size.y = float(hud.get("_build_stage_height")) if hud != null else BuildSkin.STAGE_HEIGHT
	detail.add_child(stage)
	var ring := TextureRect.new()
	ring.texture = RING
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(ring)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.anchor_top = 0.40
	ring.anchor_bottom = 1.0
	var preview := Preview.new()
	preview.name = "BuildingPreview"
	stage.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Raid alerts can briefly resize the viewport as the drawer scrollbar changes.
	# Redraw the static model once after layout invalidates its render target.
	preview.resized.connect(func():
		preview._viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	)

	# COSTS: 8 Wood, 6 Stone  |  500 HP
	var costs := HBoxContainer.new()
	costs.add_theme_constant_override("separation", 6)
	detail.add_child(costs)
	var costs_caption := Look.label("Costs:", &"", 19)
	costs_caption.uppercase = true
	BuildSkin.style_text(costs_caption, Look.body_bold_font(), 19, BuildSkin.INK)
	costs.add_child(costs_caption)
	var price := Look.label("", &"", 19)
	price.name = "Price"
	BuildSkin.style_text(price, Look.body_font(), 19, BuildSkin.INK)
	costs.add_child(price)
	var bar := Look.label("|", &"", 19)
	BuildSkin.style_text(bar, Look.body_font(), 19, Look.DISABLED_INK)
	costs.add_child(bar)
	var hp_label := Look.label("", &"", 19)
	BuildSkin.style_text(hp_label, Look.body_font(), 19, BuildSkin.INK)
	costs.add_child(hp_label)

	var place := Look.button("", func():
		close_requested.emit()
		if is_instance_valid(GameState.player_controller):
			GameState.player_controller.enter_build_mode(_selected_building)
	, &"PrimaryButton")
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 20)
	detail.add_child(actions)
	# The pack's red ochre button. Its caption is drawn by an upper-case label so the button keeps its plain text
	# ("Place Campfire") for focus, tests and screen readers.
	for slot in ["normal", "focus"]:
		place.add_theme_stylebox_override(slot, BuildSkin.button_style(BuildSkin.OCHRE_BUTTON) if slot == "normal" else BuildSkin.focus_style())
	place.add_theme_stylebox_override("hover", BuildSkin.button_style(BuildSkin.OCHRE_BUTTON_HOVER))
	place.add_theme_stylebox_override("pressed", BuildSkin.button_style(BuildSkin.OCHRE_BUTTON_PRESSED))
	place.add_theme_stylebox_override("disabled", BuildSkin.disabled_style())
	for slot in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		place.add_theme_color_override(slot, Color.TRANSPARENT)
	place.custom_minimum_size = Vector2(208, 47)
	place.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_place_button = place
	tag(place, "place")
	actions.add_child(place)
	var place_caption := Look.label("", &"", 21)
	place_caption.uppercase = true
	place_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	place_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place.add_child(place_caption)
	place_caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shortage := Look.label("", &"QuietLabel", 19)
	shortage.name = "Shortage"
	BuildSkin.style_text(shortage, Look.body_bold_font(), 19, Look.OCHRE_RED)
	shortage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shortage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shortage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions.add_child(shortage)

	_refresh_requirements = func():
		var key: String = _selected_building
		var info: Dictionary = GameData.BUILDINGS[key]
		var f0: Dictionary = GameState.factions[0]
		var founded: bool = f0["is_founded"]
		var can_buy := GameState.can_afford(0, info["costs"], true)
		var lock_reason: String = GameState.get_building_lock_reason(0, key)
		var locked := not founded and key != "CAMPFIRE"
		var discount: float = (0.8 if GameState.has_tenet(0, "ANCESTRAL_STONE") else 1.0) * PerkSystem.get_building_cost_mult(f0)
		var materials := PackedStringArray()
		var missing := PackedStringArray()
		var costs_needed: Dictionary = info["costs"]
		for resource in costs_needed:
			var amt: float = float(costs_needed[resource])
			if resource == "wood" or resource == "stone":
				amt = ceilf(amt * discount)
			materials.append("%d %s" % [int(amt), GameData.resource_label(resource)])
			var have := floori(float(f0["resources"].get(resource, 0)))
			if have < amt:
				missing.append("%d %s (%d/%d)" % [ceili(amt - have), GameData.resource_label(resource), have, int(amt)])
		shortage.visible = not missing.is_empty()
		shortage.text = "Short: " + "  ·  ".join(missing) if shortage.visible else ""
		var hp_mult: float = (1.25 if Data.patron_of(f0) == GameData.PatronGod.KRAG_UL else 1.0) * PerkSystem.get_building_hp_mult(f0)
		var effective_hp: int = roundi(float(info["max_hp"]) * hp_mult)
		price.text = ", ".join(materials)
		hp_label.text = "%d HP" % effective_hp
		place.disabled = not lock_reason.is_empty() or locked or not can_buy
		if not lock_reason.is_empty():
			place.text = lock_reason
		elif locked:
			place.text = "Requires a Campfire"
		elif not founded and key == "CAMPFIRE":
			place.text = "Place Campfire"
		else:
			place.text = "Place Blueprint"
		place_caption.text = place.text
		var on_disabled := place.disabled
		BuildSkin.style_text(place_caption, BuildSkin.display_font(not on_disabled), 21 if not on_disabled else 19,
			Look.DISABLED_INK if on_disabled else Look.BONE_INK)
		place.custom_minimum_size.x = maxf(208.0, place_caption.get_minimum_size().x + 44.0)
		var should_highlight_place: bool = (not _recommended_building.is_empty() and key == _recommended_building and not place.disabled)
		_place_highlighted = should_highlight_place
		# The recommended action shows the pack's brighter hover daub until it is used.
		place.add_theme_stylebox_override("normal", BuildSkin.button_style(BuildSkin.OCHRE_BUTTON_HOVER if should_highlight_place else BuildSkin.OCHRE_BUTTON))

	var options: Dictionary = {}
	var chevrons: Dictionary = {}
	var select_building := func(key: String, by_user: bool = false):
		_selected_building = key
		if by_user and active_step > 0:
			_user_picked_step = active_step
		for id in options:
			(options[id] as Button).set_pressed_no_signal(key == id)
			(chevrons[id] as Control).visible = key == id
		var info: Dictionary = GameData.BUILDINGS[key]
		name_label.text = info["name"]
		if _recommended_badge != null:
			_recommended_badge.visible = (not _recommended_building.is_empty() and key == _recommended_building)
		description.text = Data.building_desc(key)
		var model := _build_preview_model(key)
		preview.show_model(model, Vector3(4.2, 3.6, 5.5), 0.66)
		_refresh_requirements.call()

	var plain := BuildSkin.row_style(Color.TRANSPARENT)
	var hover := BuildSkin.row_style(Look.SAND_HOVER)
	var chosen := BuildSkin.row_style(Look.SAND_WASH)
	var focus := BuildSkin.focus_style()
	focus.content_margin_left = plain.content_margin_left
	for group in BUILD_GROUPS:
		var heading := Look.label(Data.craft_group_label() if group == "Craft & faith" else group, &"SectionTitle", 18)
		heading.uppercase = true
		BuildSkin.style_text(heading, BuildSkin.display_font(false), 19, BuildSkin.HEADING_INK)
		if list.get_child_count() > 0:
			var space := Control.new()
			space.custom_minimum_size.y = 6
			list.add_child(space)
		list.add_child(heading)
		for key in BUILD_GROUPS[group]:
			var is_rec: bool = (not rec_key.is_empty() and key == rec_key)
			var button := Look.button(str(GameData.BUILDINGS[key]["name"]), select_building.bind(key, true))
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.toggle_mode = true
			button.custom_minimum_size.y = 36
			button.add_theme_stylebox_override("normal", plain)
			button.add_theme_stylebox_override("hover", hover)
			button.add_theme_stylebox_override("pressed", chosen)
			button.add_theme_stylebox_override("hover_pressed", chosen)
			button.add_theme_stylebox_override("focus", focus)
			# The tutorial's recommendation reads in red ochre rather than a boxed border.
			BuildSkin.style_text(button, Look.body_font(), 20, Look.OCHRE_RED if is_rec else BuildSkin.INK)
			var chevron := TextureRect.new()
			chevron.texture = BuildSkin.CHEVRON
			chevron.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			chevron.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chevron.anchor_top = 0.5
			chevron.anchor_bottom = 0.5
			chevron.offset_left = 2
			chevron.offset_right = 16
			chevron.offset_top = -11
			chevron.offset_bottom = 11
			chevron.hide()
			button.add_child(chevron)
			chevrons[key] = chevron
			tag(button, key)
			options[key] = button
			list.add_child(button)
	select_building.call(_selected_building, false)
	var upkeep=preload("res://scripts/core/army_upkeep_review.gd")
	if upkeep.enabled():
		var damaged:Node3D=upkeep.nearby_repair(GameState)
		if damaged!=null:
			var quote:Dictionary=upkeep.building_quote(GameState,damaged,GameState.commander(1))
			var cost_parts:=PackedStringArray()
			for k in quote.costs:
				cost_parts.append("%d %s"%[quote.costs[k],Data.resource_label(k)])
			var repair_btn:=Look.button("Repair %s (+%d HP) • %s"%[str(quote.get("label",Data.BUILDINGS[damaged.building_type].name)),quote.amount,", ".join(cost_parts)],func():
				upkeep.repair_building(GameState,damaged)
				refresh())
			repair_btn.disabled=not quote.can_pay
			tag(repair_btn,"army:repair")
			detail.add_child(repair_btn)


func update_live_values() -> void:
	var target: Dictionary = AwakeningGuide.get_objective_target(GameState)
	var next_rec: String = str(target.get("highlight_building", "")) if bool(target.get("active", false)) else ""
	if next_rec != _recommended_building:
		refresh()
		return
	if _refresh_requirements.is_valid():
		_refresh_requirements.call()


func _build_preview_model(key: String) -> Node3D:
	var faction: Dictionary = GameState.factions.get(0, {})
	var lineage: int = faction.get("primary_lineage", GameData.Lineage.CRAG_BORN)
	var leader := GameState.get_faction_leader(0) as Node3D
	var region := Dressing.region_at(GameState.valley_layout, leader.global_position) if leader != null else "home"
	var model: Node3D = MeshFactory.build_building_stages(key, Look.GOLD, false, lineage, region)
	if model != null:
		var intact: Node3D = model.get_node_or_null("Stage_Intact") as Node3D
		if intact != null:
			intact.visible = true
			for stage_name in ["Stage_Damaged", "Stage_Critical", "Stage_Rubble"]:
				var stage: Node3D = model.get_node_or_null(stage_name) as Node3D
				if stage != null:
					stage.visible = false
			return model
		model.free()
	return MeshFactory.build_building_mesh(key, Look.GOLD, false, 0, lineage, region)


func _fit_catalogue(catalogue: ScrollContainer, list: VBoxContainer, column: Control) -> void:
	# The column's own height, not the row's: the row grows with this list, so its height would only ratchet up.
	var limit := maxf(column.get_combined_minimum_size().y, 160.0)
	# Stop on the last whole building row: never on a group heading or the space above one.
	var fit := 0.0
	for child in list.get_children():
		var item := child as Control
		if item == null or not item.visible:
			continue
		var end := item.position.y + item.size.y
		if end > limit:
			break
		if item is Button:
			fit = end
	if fit > 0.0 and not is_equal_approx(catalogue.custom_minimum_size.y, fit):
		catalogue.custom_minimum_size.y = fit
