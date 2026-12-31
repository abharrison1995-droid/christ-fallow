extends "res://scripts/tools/verify_b4.gd"
## Identical procedural streams for before/after viewport evidence only.

func _new_game(label: String) -> bool:
	state._placement_seed_rng.seed = 3012
	seed(3012)
	var launched := await super._new_game(label)
	if launched:
		print("B4 capture campaign seed=", state.campaign_seed)
	return launched
