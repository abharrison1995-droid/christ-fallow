# Job 24 · Leader reference audit

Source tree `e4cc69559b2dfba3e93a96d992496b90dcbd6e55`. The design estimated 71 references. This inventory classifies all 86 production lines matching `get_faction_leader(0)` in scripts, excluding tools. Numbers refer to that base.

“Chieftain” includes succession, opening story, solo battle, tribe-wide roles, and the host's own UI and camera. “Either actor” includes spatial queries, interaction eligibility, combat detail, proximity, materialisation and cave occupancy. Mixed rows retain the host as one source and add the second where necessary.

| Script | Chieftain or host view | Either actor |
|---|---|---|
| `scripts/core/animal_raid_director.gd` | 24, 33 | — |
| `scripts/core/arena_rules.gd` | 182, 286 | — |
| `scripts/core/awakening_guide.gd` | 61, 150, 156 | — |
| `scripts/core/colony_simulation.gd` | — | 1341 |
| `scripts/core/diplomacy_conquest_rules.gd` | 306 | — |
| `scripts/core/feral_recruitment.gd` | 202 | 208 |
| `scripts/core/festival_system.gd` | 196 | — |
| `scripts/core/game_state.gd` | 594, 598, 1201 | 1367, 1435 |
| `scripts/core/map_route_planner.gd` | 177, 182, 194 | — |
| `scripts/core/nomadic_raid_director.gd` | 34, 61 | — |
| `scripts/core/progression_rules.gd` | — | 28 |
| `scripts/core/shrine_rules.gd` | 97, 225 | — |
| `scripts/core/travelling_groups.gd` | — | 792 |
| `scripts/core/wild_bands.gd` | — | 133 |
| `scripts/entities/human_unit.gd` | — | 1487 |
| `scripts/entities/human_unit_visuals.gd` | 294 | — |
| `scripts/entities/mounted_combat.gd` | — | 224 |
| `scripts/entities/npc_melee_swing.gd` | — | 77 |
| `scripts/entities/tactical_combat.gd` | — | 56, 73 |
| `scripts/entities/unit_combat_ai.gd` | 159 | 51, 104 |
| `scripts/entities/wildlife_entity.gd` | — | 243, 914, 1009 |
| `scripts/entities/wildlife_husbandry.gd` | 214 | — |
| `scripts/systems/battle_field.gd` | 30 | — |
| `scripts/systems/blessing_effects.gd` | 47 | — |
| `scripts/systems/cave_expedition.gd` | — | 107, 153, 154, 579, 604, 1101, 1128, 1339, 1495 |
| `scripts/systems/custom_battle_session.gd` | 111 | — |
| `scripts/systems/faction_controller.gd` | 151 | — |
| `scripts/systems/opening_cavern.gd` | 161, 275, 323, 350, 419, 433, 662, 1002, 1043, 1224, 1229 | — |
| `scripts/systems/opening_cavern_boss.gd` | 165, 314 | — |
| `scripts/systems/raid_parley_cutscene.gd` | 42 | — |
| `scripts/systems/world_generator.gd` | 1327 | 322 |
| `scripts/systems/world_sites.gd` | — | 239 |
| `scripts/ui/drawers/build_drawer.gd` | 204 | — |
| `scripts/ui/drawers/colony_drawer.gd` | 184, 831 | — |
| `scripts/ui/drawers/colony_drawer_arena.gd` | 258, 432, 454 | — |
| `scripts/ui/drawers/diplomacy_drawer.gd` | 186 | — |
| `scripts/ui/hud_panels.gd` | 185, 682, 1156, 1387 | — |
| `scripts/ui/minimap_widget.gd` | 82 | — |
| `scripts/ui/world_map_overlay.gd` | 614, 924, 1430 | — |
| `scripts/ui/world_prompts_overlay.gd` | 141 | — |

## Decisions

- Raid launch checks test for an existing Chieftain. They do not compute player distance. Arena, shrine, festival, diplomatic, blessing and story rules still refer to the Chieftain. The remaining fallback in shrine raider AI targets the tribal leader when no founded settlement exists.
- Host-side map travel, trade, bench UI, negotiation labels, player prompts and the Waking Hollow story stay local. Actor-specific work uses a slot, unit position or controller. The host controls terrain rendering, while physics cells cover both exterior positions.
- Hollow Jaw uses the entering slot for its existing single occupant, including traversal, torch, encounters, flood response and exit. An exterior actor does not inherit the other actor’s active interior. The Waking Hollow clock check is separate from the Chieftain's story progression.
