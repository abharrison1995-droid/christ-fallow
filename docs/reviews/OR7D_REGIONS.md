# OR7D | Regional liberation

Local branch `little-steve/or7d` starts at approved OR7C `626c6a936075ac9a1ecb523749e47712cf631a5e`. The cumulative branch keeps OR1–7C and the separate LS work untouched.

## Play and presentation

After the first story Campfire and nearby camp report, open the world map. The regional line shows the current region, remaining sites, regions freed and the next lock. The task line distinguishes camp liberation, demon shrine encounters, ordinary trials and Hollow Jaw. Track camp keeps its original pin. Track objective or T selects a reachable regional objective. A waypoint in unexplored terrain gives a destination while keeping fog intact. Explored region names show free, active or locked. After the first camp, the HUD shows the remaining count and current map binding.

A locked shrine refuses Interact and direct activation. Hollow Jaw checks its entrance and shows the reason when locked. Regional travel, exploration, existing settlement systems and incidental wildlife remain available. Locked infestation fronts retain their pressure without growing or draining food. Patrols only spend nights against accessible threats. Neither patrols nor reducing pressure to zero clear a demon shrine.

## Provisional campaign rules

- The first reported tainted camp determines the starting region by its world location, with the first authored region as a fallback. The opening counts toward that first chapter. Then use Crown Ridges' existing region order, skipping regions with no playable objectives in this campaign. No new names, arbitrary influence score, physical borders or realm-wide victory condition.
- Ash Horn's saved final defeat, Ascendant phase and cave exit count together. The first tainted camp counts when liberated. Its survivor scene, casualty rules and independent rebuilding continue unchanged. Finishing construction is optional for regional progress.
- Use the campaign's actual selected shrine IDs. One clear completes a regular shrine. Repeating a trial for higher ranks is optional. A demon front requires the existing secured state. Defeating a willing worshipper alone cannot free the possessed villager. Existing demon defeat and protected rescue rules remain authoritative.
- Hollow Jaw is the additional playable cave. Its shrine guardian and Painted Shrine claim must both be complete. A claimed shrine without the boss record does not count. Decorative cave mouths, unused candidate sites, ambient wildlife and optional encounters have no required clear state. The first camp is the only existing tainted village with a saved outcome.
- Liberation is a projection of the saved v5 world, opening, infestation and expedition outcomes. No second saved progress counter, duplicate rewards or magic threshold. Completion advances the route and adds a Chronicle and daily report entry. Loading rebuilds the route silently, including pre-cleared sites. Legacy valley, skip, custom battle and saves without a story camp keep the prior open route.

## Verification method

Use the Godot 4.8 title, New Game and creator. `res://scripts/tools/verify_regional_liberation.gd` extends the full OR7C route. The default roster exercises authored site order and `--normal-roster` reverses the outstanding objectives within each region. The world generator rolls the actual site set independently on each launch. The checks include real Interact and confirmation UI, blocked activation, map tracking by button and T, partial progress, duplicate calls, v5 F10 across boundaries and cold Continue after clearance. The scratch handoff contains exact commands, seed-dependent site lists, logs and rendered evidence.

For reproducibility the verifier teleports between sites, injects lethal damage for selected encounters, forces ordinary trial success through ShrineRules and signals the Hollow Jaw guardian defeat before claiming the offering. The rendered excerpt stages earlier regional objectives, approaches the working camp, omits the already reviewed confrontation, injects damage into three workers and the chieftain and skips ahead in the survivor scene. The camp victory itself performs the unlock. The recording then shows the HUD, newly available region and tracking. No complete unassisted regional campaign, hardware controller, large-scale benchmark or OR8 qualification is claimed.
