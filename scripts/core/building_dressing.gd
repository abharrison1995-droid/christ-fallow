extends RefCounted
## O9 visual contract. Gameplay collision and navigation are owned by BuildingEntity.

const Data = preload("res://scripts/core/game_data.gd")
const LINEAGES := {
	Data.Lineage.GOLIATH: "Goliath", Data.Lineage.SWIFT_KIN: "SwiftKin",
	Data.Lineage.STALKER: "Stalker", Data.Lineage.CRAG_BORN: "CragBorn",
	Data.Lineage.ASH_WALKER: "AshWalker", Data.Lineage.FEN_TIDAL: "FenTidal",
}
const FRAME := "Mat_Frame"
const COVER := "Mat_Cover"
const STONE := "Mat_Stone"
const PALETTES := {
	"forest": {FRAME: Color("59402c"), COVER: Color("645638"), STONE: Color("676757")},
	"shore": {FRAME: Color("85765c"), COVER: Color("b39a65"), STONE: Color("717d7a")},
	"ridge": {FRAME: Color("5b503c"), COVER: Color("7c6a53"), STONE: Color("777e80")},
	"badlands": {FRAME: Color("54433d"), COVER: Color("805c48"), STONE: Color("4e4749")},
	"canyon": {FRAME: Color("866345"), COVER: Color("aa7c56"), STONE: Color("b18669")},
	"peaks": {FRAME: Color("695a4c"), COVER: Color("aaa08f"), STONE: Color("838a90")},
	"marsh": {FRAME: Color("625641"), COVER: Color("858658"), STONE: Color("646961")},
}


static func region_at(layout: RefCounted, point: Vector3) -> String:
	return layout.source.region_at(Vector2(point.x, point.z)) if layout != null else "home"


static func lineage_key(lineage: int) -> String:
	return LINEAGES.get(lineage, "CragBorn")


static func material_color(region: String, role: String, default_color: Color) -> Color:
	var palette: Dictionary = PALETTES.get(region, {})
	return palette.get(role, default_color)


static func has_kit(stage: Node3D) -> bool:
	return stage.get_children().any(func(child: Node) -> bool: return child.name.begins_with("Dress_"))


static func select_kit(stage: Node3D, lineage: int) -> void:
	var selected := "Dress_%s_" % lineage_key(lineage)
	var parts := stage.get_children()
	if not parts.any(func(child: Node) -> bool: return child.name.begins_with(selected)):
		selected = "Dress_CragBorn_"
	for child in parts:
		if child.name.begins_with("Dress_") and not child.name.begins_with(selected):
			stage.remove_child(child)
			child.free()
