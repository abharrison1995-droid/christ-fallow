extends RefCounted
## Track C1 WorldHistory Chronicle & Daily Tribal Report summary section for ColonyDrawer.

const Look = preload("res://scripts/ui/fallow_theme.gd")

const FILTERS := [
	["ALL", "All"],
	["CONQUEST", "Conquest"],
	["DIPLOMACY", "Diplomacy"],
	["GENERATIONS", "Generations"],
	["TRIBE", "Tribe"],
	["FESTIVALS", "Festivals"],
]


static func populate(drawer: VBoxContainer) -> void:
	var filter_key: String = str(drawer.get_meta("chronicle_filter", "ALL"))

	var top_card: PanelContainer = drawer._card(drawer, Look.GOLD)
	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 6)
	top_card.add_child(tvb)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	tvb.add_child(hdr_row)

	var title_lbl := Look.label("Valley Chronicle & Daily Ledger", &"SectionTitle", 18)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(title_lbl)

	var report_btn := Look.button("Open Morning Report", func():
		var hud: Node = GameState.hud_controller
		if is_instance_valid(hud) and is_instance_valid(hud._overlays) and hud._overlays.has_method("open_daily_report"):
			hud.close_drawer()
			hud._overlays.open_daily_report()
	, &"PrimaryButton")
	report_btn.add_theme_font_size_override("font_size", 13)
	hdr_row.add_child(report_btn)

	var season_weather := "Day %d  ·  %s  ·  %s" % [GameState.day_count, GameState.get_season_name(), GameState.get_weather_name()]
	var sw_lbl := Look.label(season_weather, &"QuietLabel", 13)
	sw_lbl.add_theme_color_override("font_color", Look.ink(Look.GOLD))
	tvb.add_child(sw_lbl)

	var summary_lbl := Look.label(GameState.daily_report.format_summary(), &"QuietLabel", 13)
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tvb.add_child(summary_lbl)

	# Filter chips
	var f_row := HBoxContainer.new()
	f_row.add_theme_constant_override("separation", 6)
	drawer.add_child(f_row)
	for fspec: Array in FILTERS:
		var fk: String = str(fspec[0])
		var flbl: String = str(fspec[1])
		var chip := Look.button(flbl, func():
			drawer.set_meta("chronicle_filter", fk)
			drawer.refresh()
		)
		chip.toggle_mode = true
		chip.theme_type_variation = &"ChipButton"
		chip.button_pressed = (filter_key == fk)
		chip.add_theme_font_size_override("font_size", 12)
		f_row.add_child(chip)

	var entries: Array[Dictionary] = GameState.world_history.entries if GameState.world_history != null else []
	var filtered: Array[Dictionary] = []
	for i in range(entries.size() - 1, -1, -1):
		var e: Dictionary = entries[i]
		if _matches_filter(str(e.get("kind", "")), filter_key):
			filtered.append(e)

	var ledger_card: PanelContainer = drawer._card(drawer, Look.EDGE)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 6)
	ledger_card.add_child(lvb)
	lvb.add_child(Look.label("Recorded Events (%d)" % filtered.size(), &"SectionTitle", 16))

	if filtered.is_empty():
		var empty_lbl := Look.label("No valley chronicle entries match this filter yet. Events record automatically as tribes rise, fall, age, and trade.", &"QuietLabel", 13)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lvb.add_child(empty_lbl)
		return

	for e in filtered:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		lvb.add_child(row)

		var day_lbl := Look.label("Day %d" % int(e.get("day", 1)), &"QuietLabel", 12)
		day_lbl.custom_minimum_size.x = 58
		day_lbl.add_theme_color_override("font_color", Look.ink(Look.GOLD))
		row.add_child(day_lbl)

		var kind_str: String = str(e.get("kind", "event")).to_upper()
		var kind_lbl := Look.label("[%s]" % kind_str, &"QuietLabel", 12)
		kind_lbl.custom_minimum_size.x = 104
		kind_lbl.add_theme_color_override("font_color", Look.ink(_kind_color(str(e.get("kind", "")))))
		row.add_child(kind_lbl)

		var text_lbl := Look.label(str(e.get("summary", "")), &"QuietLabel", 13)
		text_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(text_lbl)


static func _matches_filter(kind: String, filter_key: String) -> bool:
	if filter_key == "ALL":
		return true
	var k := kind.to_lower()
	match filter_key:
		"CONQUEST":
			return k in ["disband", "conquest", "rebellion", "victory", "raze", "assimilate"]
		"DIPLOMACY":
			return k in ["vassal", "tribute", "alliance", "truce", "founding", "migration"]
		"GENERATIONS":
			return k in ["birth", "elder", "graduation", "marriage", "generation", "consecration"]
		"FESTIVALS":
			return k in ["festival", "consecration"]
		"TRIBE":
			return not (k in ["disband", "conquest", "rebellion", "victory", "vassal", "tribute", "founding"])
	return true


static func _kind_color(kind: String) -> Color:
	match kind.to_lower():
		"victory", "elder", "birth", "festival", "consecration":
			return Look.GOLD
		"rebellion", "disband", "conquest":
			return Look.DANGER
		"founding", "vassal", "migration":
			return Color(0.55, 0.86, 0.62)
		_:
			return Look.MUTED
