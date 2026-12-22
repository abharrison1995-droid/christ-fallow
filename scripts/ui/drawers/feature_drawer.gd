extends VBoxContainer

signal focus_lost
signal close_requested
signal navigate_requested(tab: String)
signal inspect_requested(unit: Node)
signal pause_requested

const Look = preload("res://scripts/ui/fallow_theme.gd")

var title: String
var scroll_host: ScrollContainer


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)


func refresh() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var restore := is_instance_valid(focus) and is_ancestor_of(focus)
	var key: String = focus.get_meta("drawer_focus", "") if restore else ""
	var scroll_position := scroll_host.scroll_vertical if scroll_host != null else 0
	for child in get_children():
		remove_child(child)
		child.queue_free()
	build_content()
	if get_meta("iron_oxblood", false) != true:
		ink_flat_buttons(self)
	if scroll_host != null:
		scroll_host.set_deferred("scroll_vertical", scroll_position)
	if not restore:
		return
	for control in find_children("*", "BaseButton", true, false):
		if not key.is_empty() and control.get_meta("drawer_focus", "") == key and not control.disabled:
			control.grab_focus()
			return
	focus_lost.emit()


func build_content() -> void:
	pass


func reset_campaign_state() -> void:
	pass


func tag(button: BaseButton, key: String) -> void:
	button.set_meta("drawer_focus", key)


func _card(parent: Control, edge: Color = Look.EDGE) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", Look.card_style(edge.is_equal_approx(Look.GOLD), 15))
	parent.add_child(card)
	return card


## Flat buttons draw no face, so on the obsidian slab they take bone text and antique-gold hover.
static func ink_flat_buttons(root: Node) -> void:
	for button: Button in root.find_children("*", "Button", true, false):
		if not button.flat:
			continue
		for slot in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			if not button.has_theme_color_override(slot):
				button.add_theme_color_override(slot, Look.BONE if slot == "font_color" else Look.GOLD_INK)
