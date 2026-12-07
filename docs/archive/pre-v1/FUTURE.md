# Future development

This file records the gameplay design delivered through Phase 10A and the Crown Ridges overhaul (`O0`–`O11`, `O13`). Active campaigns run on the 6 km Crown Ridges world with `v5` saves (older `v1`–`v4` and retired valley layouts are rejected as incompatible). [Overhaul plan](OVERHAUL_PLAN.md) · [O11 Mounted Units](O11_DESIGN.md) · [Resume handoff](../../HANDOFF.md#resume-development)

## Playable opening tutorial

> **Status: Delivered (20 November 2026; polished 22 November 2026)** — Implemented in [Phase 2A](ROADMAP.md#slice-2a--playable-opening-tutorial), polished in [Phase 6](ROADMAP.md#phase-6-tribal-level-perks--skills-system--opening-tutorial-polish-completed-22-nov-2026), and verified by [verify_opening_tutorial.gd](../../../scripts/tools/verify_opening_tutorial.gd).

The Awakening Guide teaches one action at a time in **New Game**. The tribe and buildings carry into normal play.

- [x] **Recruit the first tribesfolk.** Point out a nearby wanderer, show the `E` recruit prompt as the leader approaches, then guide the player through recruiting three wanderers.
- [x] **Found the village.** Highlight **Build** (`B`), guide the player to the Tribal Campfire, and demonstrate how to place it on clear ground.
- [x] **Get the village working.** Show the player how to gather nearby resources, assign a worker in **Colony** (`C`), and place and finish a Sleeping Hut. Show how to help with construction using `E`.
- [x] **Hand over to normal play.** Make progress visible, resume at the current step after loading, and keep **Skip** available without cancelling the opening Peace Buffer.

**Delivered and verified:** First-time players are guided by the 3D [TutorialBeacon](../../../scripts/core/tutorial_beacon.gd) (including the 3D directional ground pointer `_leader_pointer` beyond `3.2 m` and `[E]` / `[LMB] Place Here` proximity prompts), Valley Radar rings, HUD checklists and button highlights, `BuildDrawer` recommendations and gold `Place` action highlight, and `ColonyDrawer` Step 3 `Builder / Crafter` role dropdown / Workforce `+` highlights through recruiting three tribesfolk, lighting the Campfire, harvesting, assigning a role, placing and finishing a Sleeping Hut with `E`, and testing combat.

**Verification probe:** [verify_opening_tutorial.gd](../../../scripts/tools/verify_opening_tutorial.gd) steps from New Game through `E` recruitment, `B` Campfire founding, `E` harvest + `C` role assignment, Sleeping Hut placement + `E` construction assist, Step 4 save/load resumption, Step 5 combat handover, directional pointer & in-drawer highlight checks, and `Skip` + Peace Buffer preservation.

[Awakening Guide rules](../../../scripts/core/awakening_guide.gd) · [Tutorial beacon](../../../scripts/core/tutorial_beacon.gd) · [HUD prompts](../../../scripts/ui/hud_controller.gd) · [Leader interactions](../../../scripts/entities/player_controller.gd) · [Opening tutorial verifier](../../../scripts/tools/verify_opening_tutorial.gd) · [Campaign UI verifier](../../../scripts/tools/verify_campaign_ui.gd)

## Skinned roster expansion

All seven live lineages have six skinned bodies. Adult warriors, workers, nomads, and leaders use the shared equipment kits, and Farmers reuse the Forager kit. The asset catalog records production coverage. [Asset rollout](../../../tools/assets/OVERHAUL.md#asset-rollout)

## Larger valley and accessible world map

Both valleys include the Slateback Boar and Reedjaw in layout-specific territories. Standing-Stone Gate shipped after traversal checks at all eight placement rotations. [Gate review](../../../tools/assets/README.md#standing-stone-gate)

- [x] **Give tribes more room.** The 760 m layout gives the settled starting sites at least 170 m of separation and a 62 m growth radius. The nearest rival is about 197 m away.
- [x] **Extend the shared world layout.** Each layout defines its own camps, caves, wildlife territories, fords, and movement, building, camera, and radar bounds. Starting camps keep nearby trees, stone, flint, and berries.
- [x] **Keep distant tribes active.** The expanded valley checks cover civilian hauling, distant construction, raid travel and ford routing. The opening Peace Buffer remains 210 seconds. Extended raid recovery and large-colony throughput are follow-up work.
- [x] **Add a full-screen World Map.** `M` or a Valley Radar click opens a pannable map with zoom, camps, caves, fords, the player, and the current objective. Left-click places a waypoint on the map and radar. `Tab` opens Tribal Command. [Optional Fog of War](#10a-5-optional-world-map-fog-of-war)
- [x] **Version the layout in saves.** `v4` records the layout ID. `v1` through `v3` load in `valley_classic_380` with their saved coordinates. Switching layouts regenerates the appropriate terrain and caves.

O0 recorded camp spacing, cross-bank routes, distant colony construction, map projection, waypoints, and layout restore in the expanded valley. O3 ports the live map, route and restore checks to Crown Ridges. [O0 comparison](../PERFORMANCE_PRE_O11.md#o0-legacy-baseline) · [Crown Ridges verifier](../../../scripts/tools/verify_crown_ridges.gd) · [Campaign UI verifier](../../../scripts/tools/verify_campaign_ui.gd)

[Terrain and spawning](../../../scripts/systems/world_generator.gd) · [Camp presets](../../../scripts/core/game_data.gd) · [Radar](../../../scripts/ui/minimap_widget.gd) · [HUD keyboard routing](../../../scripts/ui/hud_controller.gd) · [Save handling](../../../scripts/core/campaign_save.gd)

## Tribal leaders and diplomacy

Each settled tribe and independent village has a named leader who serves as its fighter and diplomatic representative.

- [x] **Make leaders easy to recognise.** Settled leaders have faction-specific crests and titles alongside their names and lineage silhouettes.
- [x] **Negotiate with the leader.** Press `E` nearby for gifts, peace, and alliance actions. Diplomacy lists the live representative’s name and location.
- [x] **Handle succession and conquest together.** A living settlement facing a third-party leader kill can promote an adult successor. Player and qualifying allied victories preserve their conquest decisions across save and load. Tributaries appoint a representative and deliver available stock on day changes. Peace blocks new hostilities through two day changes.

The Forward+ probe covers `E` negotiation, gifts, alliance, truce expiry, stock-backed tribute, succession, and conquest reload. [Diplomacy verifier](../../../scripts/tools/verify_diplomacy_leaders.gd)

[Leader spawning](../../../scripts/systems/world_generator.gd) · [Succession](../../../scripts/systems/faction_controller.gd) · [Diplomacy actions](../../../scripts/systems/combat_command_system.gd) · [Conquest and faction state](../../../scripts/core/game_state.gd)

## Taming, farming, and mounts

Delivered 21 November 2026. Build both structures from `B` → Settlement and check their status in `C` → Fields & Herds.

- [x] **Animal taming.** With a completed Animal Pen, the leader can approach a Deer, Tusked Boar, or Woolly Mammoth and spend eight Food with `E`. A successful tame walks to its pen. Deer flee after refusing food, while boars and mammoths retaliate.
- [x] **Crop farming.** Assign a Farmer from the Colony drawer. Farmers plant, tend, and harvest crops, then haul the food to storage. Tended fields ripen sooner and yield 24 Food. Untended fields yield 18.
- [x] **Animal husbandry.** Each pen holds up to six animals. Feeding and breeding draw from tribal Food. Surplus adults can be harvested through the Colony drawer while leaving a breeding pair of each species.
- [x] **Mounts.** Two pen feedings train an adult. The Woolly Mammoth moves at `1.15×` the leader's walk, the Tusked Boar at `1.32×`, and the Deer at `1.58×`. Use `E` to mount and to dismount into clear space. Each mount uses its own collision capsule, animated seat, and camera height. Leader combat actions resume on foot.

The Forward+ probe covers crop work and hauling, taming success and failure, travel to the pen, feeding and breeding, and movement speed, dismounting, and save recovery for each mount. [Farming and taming verifier](../../../scripts/tools/verify_farming_taming.gd)

[Wildlife behavior](../../../scripts/entities/wildlife_entity.gd) · [Worker routines](../../../scripts/entities/unit_ai_routines.gd) · [Leader controls](../../../scripts/entities/player_controller.gd) · [Save handling](../../../scripts/core/campaign_save.gd)

## Tribal leveling, perks, and skills

> **Status: Delivered (22 November 2026)** — Implemented in [Phase 6](ROADMAP.md#phase-6-tribal-level-perks--skills-system--opening-tutorial-polish-completed-22-nov-2026) and verified by [verify_perks_leveling.gd](../../../scripts/tools/verify_perks_leveling.gd).

- [x] **Tribal XP and levels (`1..12`).** Tribes earn XP from recruiting, constructing buildings, resource drop-offs, crafting, hunting, taming, advancing tech tiers, and forging alliances (`xp_for_next_level = 80 + (lvl - 1) * 55`). Level-ups grant `+1` Skill Point and heal the faction leader `+30 HP`.
- [x] **Three-branch perk tree (`K`).** [PerksDrawer](../../../scripts/ui/drawers/perks_drawer.gd) presents 12 multi-rank perks across *Masonry & Settlement*, *Chieftain & Lineage Might*, and *Kinship & Warband Mastery*, backed by [PerkSystem](../../../scripts/core/perk_system.gd).
- [x] **Unlock gating and colony scaling.** Advanced buildings (`STORAGE_PIT`, `CROP_FIELD`, `BARRACKS`, `SHAMAN_SHACK`, `STANDING_STONE_GATE`, `ANIMAL_PEN`, `WATCHTOWER`) unlock via Masonry and Kinship perks in `BuildDrawer` and rival AI, while *Call of the Hearth* unlocks Nomad Villager hiring in `ColonyDrawer`, *Barracks Drillmasters* raises training past Rank V up to Rank VIII, and *Battle-Hardened Veterans* awards live combat Training XP and stockpile auto-equip.
- [x] **Rival scaling and baseline invariance.** Settled rival tribes earn XP and automatically spend Skill Points via personality priority tables. At Lv.1 with 0 perks, all multipliers remain `1.0`, preserving legacy saves and baseline tests.

[Perk rules](../../../scripts/core/perk_system.gd) · [Perks drawer](../../../scripts/ui/drawers/perks_drawer.gd) · [Perks verifier](../../../scripts/tools/verify_perks_leveling.gd) · [Campaign state](../../../scripts/core/game_state.gd)

## Sequential Milestone Queue (Phases 7–9)

> **Delivered 22 November 2026.** These phases landed on `main` with a Forward+ gate between phases. [Roadmap](ROADMAP.md#phases-79-and-verification-gates)

### Phase 7 (Plan 1): Custom weapons & armor for Leader and tribesfolk
- [x] **Catalog, crafting & loadouts.** Structured weapon (`GREAT_SPEAR`, `STONE_SPEAR`, `FLINT_DIRK`, `HUNTING_BOW`, `WAR_CLUB`, `BARBED_JAVELIN`, `OBSIDIAN_CLEAVER`) and armor (`HIDE_TUNIC`, `BONE_GUARD`, `PELT_MANTLE`, `OBSIDIAN_PLATE`) definitions in [GameData](../../../scripts/core/game_data.gd), reflected in [UnitStats](../../../scripts/entities/unit_stats.gd), [CampaignSave](../../../scripts/core/campaign_save.gd), 3D rigs/meshes ([CragBornTrial](../../../scripts/entities/crag_born_trial.gd), [HumanMeshBuilder](../../../scripts/core/human_mesh_builder.gd), [FirstPersonViewmodel](../../../scripts/entities/first_person_viewmodel.gd)), [PlayerController](../../../scripts/entities/player_controller.gd) attacks, and `ColonyDrawer` + `UnitInspector` loadout assignment ([Equipment verifier](../../../scripts/tools/verify_equipment_system.gd)).

### Phase 8 (Plan 2): Stone Age SFX & dynamic background music
- [x] **Audio pipeline & adaptive music.** Offline synthesized Stone Age foley and music loops under `assets/audio/` ([generator](../../../tools/audio/generate_stone_age_audio.py)), pooled [SoundManager](../../../scripts/core/sound_manager.gd) autoload (`Master` / `Music` / `SFX` buses, 2D & 3D cooldown-throttled cues, `TITLE`/`PEACE_DAY`/`NIGHT`/`COMBAT`/`ARENA` crossfading), `SettingsScreen` Audio volume sliders, and gameplay audio hooks ([Audio verifier](../../../scripts/tools/verify_audio_system.gd)).

### Phase 9 (Plan 3): Blood-Pit Trial Arena
- [x] **Trial arena, isolation & convalescence.** Unlockable `ARENA_PIT` building (`Lv.3` + `BARRACKS_DRILLMASTERS` Rank 1) with `Chieftain's Trial` (1st/3rd-person playable bouts) and spectated `Warband Exhibition` bouts (1–4 trained warriors vs 5 beast/caveman/champion tiers) in [ArenaRules](../../../scripts/core/arena_rules.gd) for resources, XP, `is_arena_champion` (`+15` Max HP, `1.10x` DMG), and Plan 1 gear rewards, featuring isolated ring combat and non-lethal injury convalescence (`arena_recovery_remaining`) at `SHAMAN_SHACK` / `CAMPFIRE` ([Arena verifier](../../../scripts/tools/verify_arena_trials.gd)).

## Phase 10A: Gameplay & World-Map Follow-ups

> **Completed.** Gameplay slices 10A-1 through 10A-5 are implemented. See the roadmap for the [Phase 10B trial decisions](ROADMAP.md#slice-10b--performance-optimization-trials) and [Phase 10C asset promotions](ROADMAP.md#slice-10c--staged-3d-assets--release-packaging).

### 10A-1: Warband Rally Marker
- Select a squad with `1`–`7`, open the World Map, choose **Rally Squad**, and click walkable ground. The [command system](../../../scripts/systems/combat_command_system.gd) shows one marker and plays a warhorn cue.
- Warriors route to Hold positions near the marker for up to 45 seconds of unpaused play. They can settle in nearby clear space if another warrior blocks a spot. A replacement order ends regrouping for its recipients. Saving during a rally preserves Hold positions and reload clears the temporary marker.
- The [rally verifier](../../../scripts/tools/verify_warband_rally.gd) checks the map controls, ford and rotated gate traversal, truces, replacement orders, pause, expiry and reload.

### 10A-2: Colony Job Visibility & Crop Reservations
- In **Colony → Fields & Herds**, each Crop Field shows its stage, job, and assigned Farmer or blocked approach. **Workforce → Current jobs** shows worker activities, waiting reasons, and loads in transit. [Colony drawer](../../../scripts/ui/drawers/colony_drawer.gd)
- A Crop Field holds one Farmer claim at a time. Movement toward work and time spent working renew the two-second lease. A stalled worker tries another field or forages, then retries the blocked field after five seconds. [Farmer routines](../../../scripts/entities/unit_ai_routines.gd) · [Field leases](../../../scripts/entities/building_entity.gd)
- Crop progress and hauled Food survive reload. Reservations and retry timers start fresh. [Crop job verifier](../../../scripts/tools/verify_farming_taming.gd)

### 10A-3: Large-Battle Command-Zoom Readability
- Bow shots show a single mint streak. Javelins show a double gold streak. A Club Brute or Obsidian Cleaver hit marks the target with an orange ground ring. The sounds travel far enough to hear from command zoom. [Projectile releases](../../../scripts/entities/projectile_3d.gd) · [Combat effects](../../../scripts/core/combat_vfx.gd) · [Positional audio](../../../scripts/core/sound_manager.gd)
- Both zooms passed the four-faction review with Archers, Javelineers, and Club Brutes. The cue verifier also exercises the leader's inputs, Reduced Motion, and reload. [Verification commands](ROADMAP.md#verification-gate-commands-windows-powershell) · [Battle frame comparison](../PERFORMANCE_PRE_O11.md#command-zoom-combat-cues)

### 10A-4: River Fish Weir Promotion
- Open **Build → Settlement → River Fish Weir**. Rotate with `T` and place the woven funnel across either bank, clear of the ford approaches. The build banner explains a rejected site. [Placement rules](../../../scripts/core/world_layout.gd)
- A Builder approaches from dry land. A completed weir has one daytime Forager slot. The worker uses the harvest pose and hauls a base catch of 8 Food to the existing drop-off. Colony Workforce shows the approach, fishing, and hauling. [Worker jobs](../../../scripts/entities/unit_ai_routines.gd)
- The weir has four imported damage stages. Campaign `v4` restores the building, rotation, damage, and Food in transit. The short worker reservation starts fresh after reload. [Live model and verification](../../../tools/assets/README.md#river-fish-weir)

### 10A-5: Optional World Map Fog of War
- Choose **World Map Fog of War** in Awakening. **Title → Settings → Display → Fog of War for new campaigns** sets the default. **Pause → Settings → Display → World Map Fog of War** controls the active campaign.
- The leader, tribespeople, and completed Watchtowers reveal 20 m sectors. Explored camps, caves, and fords stay on both maps. Moving contacts appear within current sight. Place waypoints in either revealed or unexplored ground. [Sight and discovery rules](../../../scripts/core/map_exploration.gd)
- Turning fog off shows the full valley and pauses exploration. Turning it on resumes from earlier discoveries and reveals current sight. Campaign `v4` saves the mode and discoveries. Older saves open with fog off. [Verification commands](ROADMAP.md#verification-gate-commands-windows-powershell)

## Ranked gameplay and asset proposals

All five proposals shipped in Phase 10A. The table preserves their original ranking and links to the delivered flows. [Resume development](../../HANDOFF.md#resume-development)

| Rank | Delivered feature | Player benefit |
| --- | --- | --- |
| 1 | [Warband Rally](#10a-1-warband-rally-marker) | A selected squad separated by terrain or combat can regroup at one visible destination. |
| 2 | [Colony jobs and crop claims](#10a-2-colony-job-visibility--crop-reservations) | Players see what workers are doing or waiting for, and Farmers distribute across fields. |
| 3 | [Command-zoom combat cues](#10a-3-large-battle-command-zoom-readability) | Players can distinguish bow shots, javelin throws, and heavy impacts at command zoom. |
| 4 | [River Fish Weir](#10a-4-river-fish-weir-promotion) | A river settlement gains a daytime source of Food. |
| 5 | [Optional map fog](#10a-5-optional-world-map-fog-of-war) | Players can uncover the valley through scouting. |

---

## Post-Overhaul Expansion Queue *(Proposed — O17–O18, then O14–O16)*

> **Status: Proposed** — Prioritized immediately after Phase O12 (`O17`–`O18` first, then `O14`–`O16`):

- **Phase O17 — Opening & Feral Recruitment Overhaul:** Solo exploration, manual gathering, base founding, and Lv. 1–2 progression before encountering non-fleeing roaming feral tribesmen recruitable via Food offering (% join chance) or combat subdue → Healing Tent recovery → RimWorld-style captive feeding & recruitment. [Detailed design](OPENING_OVERHAUL.md)
- **Phase O18 — Tactical Combat Overhaul:** Active NPC blocking/parrying & guard breaks, engagement-slot footwork & spacing, small stun/daze chances with anti-stunlock protection, and smarter ranged troop firing lanes/skirmishing within the 25 m fidelity radius. [Detailed design](COMBAT_OVERHAUL.md)
- **Phase O14 — The Living Tribe:** Player-paced daily schedule & exhaustion checkpoint, Medieval Dynasty-style physical occupations with unified slot reservations & convincing worker/relaxation animations, autonomous NPC needs/personality utility AI, evening village recreation & sparse social relationships, explicit housing bed slots, rival settlement life, and households/generations. [Detailed design](LIVING_TRIBE.md)
- **Phase O15 — The Living Valley:** Dynamic faction and settlement registries (`O15A-0`), Disband vs. Vassal conquest reformation with selective recruitment and persistent ruins, production-based percentage tribute, loyalty-driven rebellions, nomadic resettlement, rival politics, and Endless Civilization continue mode. [Detailed design](LIVING_VALLEY.md)
- **Phase O16 — The Living Wilderness *(Deferred)*:** Skittish stealth-hunted wildlife, passive grazing/retaliatory herds, ecological migration, predator territories, and seasonal resources.
- **Architectural & Verification Plans:** Cross-system dependency graph, 3-tier simulation fidelity, `v5 -> v6` save migration, measurable acceptance gates, and starter slice `O14A-1`. [Simulation Architecture](SIMULATION_ARCHITECTURE.md) · [Verification Plan](VERIFICATION_PLAN.md)
