extends RefCounted
## Shared HUD options and loadout text.

const SQUAD_CLASS_SPECS := [
	{"id": -1, "short": "All", "full": "All Warriors"},
	{"id": GameData.WarriorClass.SPEARMAN, "short": "Spears", "full": "Spearmen"},
	{"id": GameData.WarriorClass.KNIFE_RAIDER, "short": "Knives", "full": "Knife Raiders"},
	{"id": GameData.WarriorClass.ARCHER, "short": "Archers", "full": "Archers"},
	{"id": GameData.WarriorClass.BRUTE, "short": "Brutes", "full": "Club Brutes"},
	{"id": GameData.WarriorClass.JAVELINEER, "short": "Javelins", "full": "Javelineers"},
	{"id": GameData.RIDERS_SQUAD, "short": "Riders", "full": "Riders"},
	{"id": GameData.WarriorClass.SLINGER, "short": "Slingers", "full": "Slingers"},
]

const TACTICAL_ORDER_SPECS := [
	{"id": GameData.SquadOrder.FOLLOW, "short": "Follow", "full": "Follow Leader", "direct": "F1"},
	{"id": GameData.SquadOrder.HOLD, "short": "Hold", "full": "Hold Position", "direct": "F2"},
	{"id": GameData.SquadOrder.CHARGE, "short": "Charge", "full": "Charge Enemies", "direct": "F3"},
	{"id": GameData.SquadOrder.RETREAT, "short": "Retreat", "full": "Retreat Camp", "direct": "F4"},
	{"id": GameData.SquadOrder.GUARD_BASE, "short": "Guard", "full": "Guard Base", "direct": "F6"},
]


static func fill_role_options(opt: OptionButton) -> void:
	for r_id in GameData.ROLE_NAMES.keys():
		opt.add_item(GameData.ROLE_NAMES[r_id], r_id)


static func fill_class_options(opt: OptionButton) -> void:
	for c_id in GameData.WARRIOR_CLASS_NAMES.keys():
		opt.add_item(GameData.WARRIOR_CLASS_NAMES[c_id], c_id)


static func format_weapon_knockback(weapon: Dictionary) -> String:
	return "Knockback %d%%" % roundi(float(weapon.get("knockback_chance", 0.0)) * 100.0)
