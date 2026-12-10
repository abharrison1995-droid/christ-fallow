extends RefCounted
## Shared gathering eligibility for the Chieftain's Interact, swing harvesting and Awakening Guide targets.
## Interact collects by hand: berries, loose player pickups, and the signature and seasonal deposits. Swinging fells the
## player trees and rocks. The seeded TREE, STONE and FLINT nodes are NPC-only: the player can do neither to them.

const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const PlayerGathering = preload("res://scripts/core/player_gathering.gd")
## Seeded node types the Chieftain collects by hand. Loose pickups and deposits are checked below.
const HAND_COLLECT_NODE_TYPES := ["BERRY_BUSH"]
## Kept for older callers: the seeded types Interact still harvests.
const HARVESTABLE_NODE_TYPES := HAND_COLLECT_NODE_TYPES


static func _usable(node: Node, state) -> bool:
	if state == null or not is_instance_valid(node) or node.is_queued_for_deletion():
		return false
	return node is Node3D and (node as Node3D).is_visible_in_tree()


## True when Interact can collect this node by hand: a berry bush, a standing loose pickup, an unclaimed signature
## sample (unless excluded) or a seasonal deposit in season.
static func can_hand_collect(node: Node, state, include_signature_deposits: bool = true) -> bool:
	if not _usable(node, state) or node.get_meta("npc_only", false) == true:
		return false
	if PlayerGathering.is_player_node(node):
		return PlayerGathering.is_hand_node(node) \
			and not PlayerGathering.is_felled(state, str(node.get_meta("player_node_id", "")))
	match str(node.get_meta("node_type", "")):
		"SEASONAL_DEPOSIT":
			return Seasonal.active(node.get_meta("deposit_id", ""), state.get_season_index(),
				state.seasonal_deposits_collected)
		"SIGNATURE_DEPOSIT":
			if not include_signature_deposits:
				return false
			var resource: String = str(node.get_meta("signature_resource", ""))
			return not resource.is_empty() and not state.signature_samples.has(resource)
		_:
			return HAND_COLLECT_NODE_TYPES.has(str(node.get_meta("node_type", "")))


## True when a swing can harvest this node: a standing player tree or rock.
static func can_swing_harvest(node: Node, state) -> bool:
	if not _usable(node, state) or not PlayerGathering.is_swing_node(node):
		return false
	return not PlayerGathering.is_felled(state, str(node.get_meta("player_node_id", "")))


## Compatibility wrapper: Interact eligibility, which is hand collection since Job 5.
static func can_harvest(node: Node, state, include_signature_deposits: bool = true) -> bool:
	return can_hand_collect(node, state, include_signature_deposits)
