extends "res://docs/reviews/reedwater_visual_activation_31/search_reedwater_impact.gd"
## Repeated live impact measurements for the remaining intermittent beaver fit.

func visual_trial(key: String, enabled: bool) -> void:
	if key != "reedwater_shore/giant_beaver" or not enabled: return
	var offsets := [
		Vector3.ZERO, Vector3(0, 0.027, 0), Vector3(0, 0, -0.027),
		Vector3(0, 0.054, 0), Vector3(0, 0, -0.054),
		Vector3(-0.027, 0, 0), Vector3(0.027, 0, 0),
		Vector3(0, -0.027, 0), Vector3(0, 0, 0.027),
	]
	var ranked: Array = []
	for offset: Vector3 in offsets:
		var score := 0
		for repeat in 3:
			for pose in ["idle", "walk", "stop"]:
				var result: Dictionary = await measure_impact(key, "Legs_HL", pose, offset)
				if result.good: score += 1
		ranked.append({"offset": [offset.x, offset.y, offset.z], "score": score, "distance": offset.length()})
	ranked.sort_custom(func(a, b): return a.distance < b.distance if a.score == b.score else a.score > b.score)
	print("REPEATED IMPACT SEARCH ", key, " ", JSON.stringify(ranked))
	_check(ranked[0].score == 9, key + " repeated live impact calibration")
