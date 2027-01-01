extends Node

signal changed

enum Gore { OFF, REDUCED, FULL }

const Data = preload("res://scripts/core/game_data.gd")
const PATH := "user://ui_preferences.cfg"
const DEFAULTS := {
	"coop_token": "",
	"fullscreen": false, "brightness": 1.25, "psx": true,
	"fp_fov": 84.0, "ui_scale": 1.0, "reduced_motion": false, "master": 0.85, "ambience": 0.65,
	"weather": 0.65, "music": 0.70, "sfx": 0.80, "music_on": true, "weather_on": true,
	"new_campaign_map_fog": true, "gore": Gore.REDUCED,
	"map_legend_collapsed": false, "radar_range_m": 150.0, "auto_daily_report": true,
	"combat_aim_reticle": false,
	"opening_full_help": false,
}

const KEYBINDS_SCHEMA_VERSION := 2
const RETIRED_KEYBINDS := ["colony_drawer", "perks_drawer", "faith_drawer", "diplomacy_drawer"]

const DEFAULT_KEYBINDS := {
	"sprint_gallop": KEY_SHIFT,
	"jump": KEY_SPACE,
	"roll": KEY_C,
	"interact": KEY_E,
	"torch": KEY_L,
	"crouch": KEY_CTRL,
	"pov_toggle": KEY_Z,
	"combat_look": KEY_J,
	"target_lock": KEY_V,
	"javelin": KEY_F,
	"held_shot": KEY_Y,
	"blessing": KEY_Q,
	"physical_blessing": KEY_N,
	"guard": KEY_X,
	"thrust": KEY_T,
	"arm_left": KEY_U,
	"arm_right": KEY_O,
	"inspect": KEY_I,
	"warhorn": KEY_H,
	"orders": KEY_G,
	"build_drawer": KEY_B,
	"command_drawer": KEY_TAB,
	"pack": KEY_K,
	"world_map": KEY_M,
	"pause": KEY_P,
	"quicksave": KEY_F9,
	"quickload": KEY_F10,
	"squad_all": KEY_1,
	"squad_spearman": KEY_2,
	"squad_knife": KEY_3,
	"squad_archer": KEY_4,
	"squad_brute": KEY_5,
	"squad_javelin": KEY_6,
	"squad_riders": KEY_7,
	"squad_slinger": KEY_8,
}

## The rebindable actions Settings lists. Faith actions drop out while Faith is deferred (Job 29).
static func keybind_order() -> Array:
	var rows := []
	for item: Array in KEYBIND_ORDER:
		if item[0] == "physical_blessing" and not Data.FAITH_ENABLED:
			continue
		rows.append(item)
	return rows


const KEYBIND_ORDER := [
	["sprint_gallop", "Sprint / Gallop (Hold)"],
	["jump", "Jump / Double Jump"],
	["roll", "Dodge Roll"],
	["crouch", "Stealth Crouch Toggle"],
	["interact", "Interact / Grab Right (Hold)"],
	["torch", "Toggle Cave Torch"],
	["pov_toggle", "First-Person POV Toggle"],
	["target_lock", "Target lock / release"],
	["combat_look", "Mouse Look / Cursor Toggle"],
	["javelin", "Throw Rock / Javelin"],
	["held_shot", "Draw / Wind / Throw (MMB)"],
	["blessing", "Grab Left (Hold)"],
	["physical_blessing", "Cast Patron Blessing"],
	["arm_left", "Left Arm (LMB / Hold)"],
	["arm_right", "Right Arm (RMB / Hold)"],
	["guard", "Kick"],
	["thrust", "Melee Thrust Line (Hold)"],
	["inspect", "Inspect Unit"],
	["orders", "Toggle Warband Orders Strip"],
	["warhorn", "Sound Tribal Warhorn"],
	["build_drawer", "Build Menu"],
	["command_drawer", "Tribe Menu"],
	["pack", "Chieftain Pack"],
	["world_map", "World Map Overlay"],
	["pause", "Pause Campaign"],
	["quicksave", "Quick Save"],
	["quickload", "Quick Load"],
	["squad_all", "Select Squad: All Warriors"],
	["squad_spearman", "Select Squad: Spearmen"],
	["squad_knife", "Select Squad: Knife-Raiders"],
	["squad_archer", "Select Squad: Archers"],
	["squad_brute", "Select Squad: Club Brutes"],
	["squad_javelin", "Select Squad: Javelineers"],
	["squad_riders", "Select Squad: Mounted Riders"],
	["squad_slinger", "Select Squad: Slingers"],
]

var _values: Dictionary = DEFAULTS.duplicate()
var _keybinds: Dictionary = DEFAULT_KEYBINDS.duplicate()


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		for key in DEFAULTS:
			var value: Variant = config.get_value("interface", key, DEFAULTS[key])
			if typeof(value) == typeof(DEFAULTS[key]):
				_values[key] = _normalize(key, value)
		var schema: int = int(config.get_value("keybinds", "_schema", 1))
		for action in DEFAULT_KEYBINDS:
			var kc: Variant = config.get_value("keybinds", action, DEFAULT_KEYBINDS[action])
			if typeof(kc) == TYPE_INT and int(kc) > 0:
				_keybinds[action] = int(kc)
		if schema < KEYBINDS_SCHEMA_VERSION:
			# Migrate v1 defaults (Space=Roll, Alt=Jump, C=Colony) to v2 (Space=Jump, C=Roll, Tab=Tribe).
			if int(_keybinds.get("jump", 0)) == KEY_ALT:
				_keybinds["jump"] = KEY_SPACE
			if int(_keybinds.get("roll", 0)) == KEY_SPACE:
				_keybinds["roll"] = KEY_C
	# Existing remaps take priority over fallback resolution.
	_resolve_binding("target_lock", [KEY_V, KEY_R, KEY_F8, KEY_SLASH])
	_resolve_binding("pack", [KEY_K, KEY_SEMICOLON, KEY_F6])
	_resolve_binding("held_shot", [KEY_Y, KEY_BRACKETRIGHT, KEY_PERIOD, KEY_F7])
	_resolve_binding("arm_left", [KEY_U, KEY_BRACKETLEFT, KEY_COMMA, KEY_F6])
	_resolve_binding("arm_right", [KEY_O, KEY_BRACKETRIGHT, KEY_PERIOD, KEY_F7])
	_resolve_binding("combat_look", [KEY_J, KEY_O, KEY_U, KEY_Y])
	_resolve_binding("torch", [KEY_L, KEY_J, KEY_O, KEY_U, KEY_Y])
	_resolve_binding("jump", [KEY_SPACE, KEY_ALT, KEY_O, KEY_U, KEY_Y])
	_resolve_binding("roll", [KEY_C, KEY_ALT, KEY_O, KEY_U, KEY_Y])
	_resolve_binding("physical_blessing", [KEY_N, KEY_O, KEY_U, KEY_Y])
	_resolve_binding("thrust", [KEY_T, KEY_O, KEY_U, KEY_Y])
	_apply.call_deferred()


func _resolve_binding(action_id: String, candidates: Array[int]) -> void:
	var occupied: Dictionary = {}
	for action: String in _keybinds:
		if action != action_id:
			occupied[int(_keybinds[action])] = true
	var current := get_keybind(action_id)
	if not occupied.has(current):
		return
	for candidate: int in candidates:
		if not occupied.has(candidate):
			_keybinds[action_id] = candidate
			return


func get_value(key: String) -> Variant:
	return _values[key]


func set_value(key: String, value: Variant) -> void:
	_values[key] = _normalize(key, value)
	_apply()


func get_keybind(action: String) -> int:
	return int(_keybinds.get(action, DEFAULT_KEYBINDS.get(action, 0)))


func keybind_text(action: String) -> String:
	var kc := get_keybind(action)
	if kc == KEY_CTRL:
		return "Ctrl"
	if kc == KEY_SHIFT:
		return "Shift"
	if kc == KEY_ALT:
		return "Alt"
	if kc == KEY_TAB:
		return "Tab"
	return OS.get_keycode_string(kc)


## Rebinds action to keycode; if another action already uses keycode, swaps them and returns the swapped action name.
func set_keybind(action: String, keycode: int) -> String:
	if not DEFAULT_KEYBINDS.has(action) or keycode <= 0 or keycode == KEY_ESCAPE:
		return ""
	var prev := get_keybind(action)
	var conflict := ""
	for other in _keybinds:
		if other != action and int(_keybinds[other]) == keycode:
			conflict = str(other)
			_keybinds[other] = prev
			break
	_keybinds[action] = keycode
	changed.emit()
	return conflict


func reset_keybinds() -> void:
	_keybinds = DEFAULT_KEYBINDS.duplicate()
	changed.emit()


## Called only by the joining client. Campaign state receives the digest.
func client_token() -> String:
	if GameState.is_custom_battle():
		return ""
	if _values.coop_token.is_empty():
		_values.coop_token = Crypto.new().generate_random_bytes(32).hex_encode()
		if not save():
			_values.coop_token = ""
	return _values.coop_token


func save() -> bool:
	var config := ConfigFile.new()
	for key in _values:
		config.set_value("interface", key, _values[key])
	config.set_value("keybinds", "_schema", KEYBINDS_SCHEMA_VERSION)
	for action in _keybinds:
		config.set_value("keybinds", action, int(_keybinds[action]))
	return config.save(PATH) == OK


func _normalize(key: String, value: Variant) -> Variant:
	match key:
		"brightness": return clampf(value, 1.0, 1.5)
		"fp_fov": return clampf(value, 70.0, 100.0) if is_finite(float(value)) else 84.0
		"ui_scale": return clampf(value, 0.9, 1.1)
		"gore": return clampi(value, Gore.OFF, Gore.FULL)
		"master", "ambience", "weather", "music", "sfx": return clampf(value, 0.0, 1.0)
		"music_on", "weather_on", "opening_full_help": return bool(value)
		"radar_range_m": return 80.0 if float(value) < 115.0 else 150.0
	return value


func _apply() -> void:
	var window := get_tree().root
	window.content_scale_factor = float(_values["ui_scale"])
	var mode := Window.MODE_FULLSCREEN if _values["fullscreen"] else Window.MODE_WINDOWED
	if DisplayServer.get_name() != "headless" and window.mode != mode:
		# Leave the user's maximized window alone when applying unrelated settings.
		if mode == Window.MODE_FULLSCREEN or window.mode == Window.MODE_FULLSCREEN:
			window.mode = mode
	_apply_bus_volume(0, float(_values["master"]))
	_apply_named_bus(&"Music", float(_values["music"]), bool(_values["music_on"]))
	_apply_named_bus(&"SFX", float(_values["sfx"]), true)
	_apply_named_bus(&"Ambience", float(_values["ambience"]), true)
	_apply_named_bus(&"Weather", float(_values["weather"]), bool(_values["weather_on"]))
	get_tree().call_group(&"combat_blood", &"set_visible", int(_values["gore"]) != Gore.OFF)
	changed.emit()


func _apply_named_bus(bus_name: StringName, linear_val: float, enabled: bool = true) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx >= 0:
		_apply_bus_volume(idx, linear_val, enabled)


func _apply_bus_volume(bus_idx: int, linear_val: float, enabled: bool = true) -> void:
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(linear_val, 0.001)))
	AudioServer.set_bus_mute(bus_idx, (not enabled) or linear_val <= 0.0)
