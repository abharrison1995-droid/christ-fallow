extends "res://scripts/ui/drawers/feature_drawer.gd"

const Data = preload("res://scripts/core/game_data.gd")
const Preview = preload("res://scripts/ui/mesh_preview.gd")
const AwakeningGuide = preload("res://scripts/core/awakening_guide.gd")
const PerkSystem = preload("res://scripts/core/perk_system.gd")
const Dressing = preload("res://scripts/core/building_dressing.gd")

const RING = preload("res://assets/ui/ochre_build/accent_ritual_ring_dotted.png")
## Light enough to read on the drawer's dark card at both UI scales.
const DESCRIPTION_COLOR := Color("e6d8bf")

const BUILD_GROUPS := {
	"Settlement": ["CAMPFIRE", "SLEEPING_HUT", "FORAGER_LODGE", "STORAGE_PIT", "CROP_FIELD", "ANIMAL_PEN", "SKY_ROOST", "RIVER_FISH_WEIR", "OUTPOST"],
	"Craft & faith": ["WEAPON_BENCH", "CRAFTING_PIT", "WEAPON_RACK", "SACRED_TOTEM", "SHAMAN_SHACK"],
	"Defences": ["PALISADE_WALL", "STANDING_STONE_GATE", "WATCHTOWER", "BARRACKS", "ARENA_PIT"],
}

var _selected_building := "CAMPFIRE"
var _user_picked_step: int = -1
var _recommended_building := ""
var _recommended_badge: Label = null
var _place_button: Button = null
var _place_highlighted: bool = false
var _place_highlight_style: StyleBoxFlat = null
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
	row.add_theme_constant_override("separation", 20)
	self.add_child(row)

	var catalogue := ScrollContainer.new()
	catalogue.custom_minimum_size = Vector2(282, 270)
	catalogue.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	catalogue.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	catalogue.follow_focus = true
	row.add_child(catalogue)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	catalogue.add_child(list)
	var target: Dictionary = AwakeningGuide.get_objective_target(GameState)
	var active_step: int = int(target.get("step", 0))
	var rec_key: String = str(target.get("highlight_building", "")) if bool(target.get("active", false)) else ""
	_recommended_building = rec_key
	if not rec_key.is_empty() and GameData.BUILDINGS.has(rec_key) and _user_picked_step != active_step:
		_selected_building = rec_key

	var detail := VBoxContainer.new()
	detail.add_theme_constant_override("separation", 6)
	var card := _card(row)
	card.add_child(detail)
	# End the scrolling list on a whole row at the card's height, so no heading or button is cut in half.
	card.resized.connect(_fit_catalogue.bind(catalogue, list, card))
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	detail.add_child(title_row)
	var name_label := Look.label("", &"SectionTitle")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(name_label)
	_recommended_badge = Look.label("RECOMMENDED", &"QuietLabel", 13)
	_recommended_badge.add_theme_color_override("font_color", Look.GOLD)
	_recommended_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_recommended_badge)

	var preview_panel := PanelContainer.new()
	preview_panel.add_theme_stylebox_override("panel", Look.panel(Color("181f1a"), Look.EDGE, 0))
	detail.add_child(preview_panel)
	var stage := Control.new()
	stage.custom_minimum_size.y = 214
	preview_panel.add_child(stage)
	var ring := TextureRect.new()
	ring.texture = RING
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(ring)
	ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ring.anchor_top = 0.53
	var preview := Preview.new()
	preview.name = "BuildingPreview"
	stage.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Raid alerts can briefly resize the viewport as the drawer scrollbar changes.
	# Redraw the static model once after layout invalidates its render target.
	preview.resized.connect(func():
		preview._viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	)

	var description := Look.label("", &"", 17)
	description.add_theme_color_override("font_color", DESCRIPTION_COLOR)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(description)
	var price := Look.label("", &"", 17)
	price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_child(price)
	var place := Look.button("", func():
		close_requested.emit()
		if is_instance_valid(GameState.player_controller):
			GameState.player_controller.enter_build_mode(_selected_building)
	, &"PrimaryButton")
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	detail.add_child(actions)
	var shortage := Look.label("", &"QuietLabel", 16)
	shortage.name = "Shortage"
	shortage.add_theme_color_override("font_color", Color("ffae88"))
	shortage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shortage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(shortage)
	# The shared ochre PrimaryButton, like every other primary action in the theme.
	place.custom_minimum_size = Vector2(238, 44)
	place.add_theme_font_size_override("font_size", 17)
	_place_button = place
	tag(place, "place")
	actions.add_child(place)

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
		var costs: Dictionary = info["costs"]
		for resource in costs:
			var amt: float = float(costs[resource])
			if resource == "wood" or resource == "stone":
				amt = ceilf(amt * discount)
			materials.append("%d %s" % [int(amt), GameData.resource_label(resource)])
			var have := floori(float(f0["resources"].get(resource, 0)))
			if have < amt:
				missing.append("%d %s (%d/%d)" % [ceili(amt - have), GameData.resource_label(resource), have, int(amt)])
		shortage.visible = not missing.is_empty()
		shortage.text = "Short: " + "  ·  ".join(missing) if shortage.visible else ""
		place.size_flags_horizontal = Control.SIZE_SHRINK_END if shortage.visible else Control.SIZE_EXPAND_FILL
		var hp_mult: float = (1.25 if Data.patron_of(f0) == GameData.PatronGod.KRAG_UL else 1.0) * PerkSystem.get_building_hp_mult(f0)
		var effective_hp: int = roundi(float(info["max_hp"]) * hp_mult)
		price.text = "   ·   ".join(materials) + "     /     %d HP" % effective_hp
		price.add_theme_color_override("font_color", Look.BONE if can_buy else Look.DANGER)
		place.disabled = not lock_reason.is_empty() or locked or not can_buy
		if not lock_reason.is_empty():
			place.text = lock_reason
		elif locked:
			place.text = "Requires a Campfire"
		elif not founded and key == "CAMPFIRE":
			place.text = "Place Campfire"
		else:
			place.text = "Place Blueprint"
		var should_highlight_place: bool = (not _recommended_building.is_empty() and key == _recommended_building and not place.disabled)
		_place_highlighted = should_highlight_place
		if should_highlight_place:
			if _place_highlight_style == null:
				_place_highlight_style = Look.panel(Color("e0994f"), Look.BONE, 6, 4)
				_place_highlight_style.set_border_width_all(2)
				_place_highlight_style.content_margin_left = 11
				_place_highlight_style.content_margin_right = 11
			place.add_theme_stylebox_override("normal", _place_highlight_style)
		else:
			place.remove_theme_stylebox_override("normal")

	var options: Dictionary = {}
	var select_building := func(key: String, by_user: bool = false):
		_selected_building = key
		if by_user and active_step > 0:
			_user_picked_step = active_step
		for id in options:
			(options[id] as Button).set_pressed_no_signal(key == id)
		var info: Dictionary = GameData.BUILDINGS[key]
		name_label.text = info["name"]
		if _recommended_badge != null:
			_recommended_badge.visible = (not _recommended_building.is_empty() and key == _recommended_building)
		description.text = Data.building_desc(key)
		var model := _build_preview_model(key)
		preview.show_model(model, Vector3(4.2, 3.6, 5.5), 0.98)
		_refresh_requirements.call()

	var rec_style: StyleBoxFlat = null
	if not rec_key.is_empty():
		rec_style = Look.panel(Color("2e2a1e"), Look.GOLD, 6, 4)
		rec_style.set_border_width_all(2)
		rec_style.content_margin_left = 11
		rec_style.content_margin_right = 11

	for group in BUILD_GROUPS:
		list.add_child(Look.label(Data.craft_group_label() if group == "Craft & faith" else group, &"SectionTitle", 18))
		for key in BUILD_GROUPS[group]:
			var is_rec: bool = (not rec_key.is_empty() and key == rec_key)
			var caption: String = "%s  [RECOMMENDED]" % GameData.BUILDINGS[key]["name"] if is_rec else str(GameData.BUILDINGS[key]["name"])
			var button := Look.button(caption, select_building.bind(key, true))
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.toggle_mode = true
			if is_rec and rec_style != null:
				button.add_theme_stylebox_override("normal", rec_style)
				button.add_theme_color_override("font_color", Look.GOLD)
			tag(button, key)
			options[key] = button
			list.add_child(button)
	select_building.call(_selected_building, false)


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


func _fit_catalogue(catalogue: ScrollContainer, list: VBoxContainer, card: Control) -> void:
	var limit := maxf(card.size.y, 160.0)
	var fit := 0.0
	var before_heading := 0.0
	for child in list.get_children():
		var item := child as Control
		if item == null or not item.visible:
			continue
		var end := item.position.y + item.size.y
		if end > limit:
			break
		# Never end on a group heading with none of its buildings under it.
		before_heading = fit if item is Label else end
		fit = end
	fit = before_heading
	if fit > 0.0 and not is_equal_approx(catalogue.custom_minimum_size.y, fit):
		catalogue.custom_minimum_size.y = fit
