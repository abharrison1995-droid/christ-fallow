extends RefCounted
## Shared eligibility for the Chieftain's harvest action and Awakening Guide targets.

const Seasonal = preload("res://scripts/systems/seasonal_surface.gd")
const HARVESTABLE_NODE_TYPES := ["BERRY_BUSH", "TREE", "STONE", "FLINT"]


static func can_harvest(node: Node, state, include_signature_deposits: bool = true) -> bool:
	if state == null or not is_instance_valid(node) or node.is_queued_for_deletion():
		return false
	if not node is Node3D or not (node as Node3D).is_visible_in_tree():
		return false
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
			return HARVESTABLE_NODE_TYPES.has(str(node.get_meta("node_type", "")))
