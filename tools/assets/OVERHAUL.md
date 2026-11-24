# Asset overhaul and combat design

The goal is recognizable silhouettes at normal gameplay zoom, reusable rigs and kits, and consistent rules for how units and structures take damage. [The catalog](CATALOG.md) maps the current assets and sources. The [development notes](../../docs/FUTURE.md) cover the expanded valley, World Map, and farm structures.

**Updated 23 November 2026.** The Blood-Pit Arena is the sixteenth imported building. Phase 10C also promoted two dinosaur rigs and two wildcard landmarks. The Windows release export is next. [Asset integration queue](../../docs/ROADMAP.md#slice-10c--staged-3d-assets--release-packaging)

## Asset rollout

| Pass | Status | Work and review gate |
| --- | --- | --- |
| 1. Inventory and organize | Complete | The catalog and example generator use the grouped paths. The six samples imported with valid stages, colliders, and clips. |
| 2. Establish the body and gear contract | Promoted (20 Nov 2026) | Two Crag-Born adult silhouettes and a child share the 17-bone rig and modular Spearman and Forager kits with full skeletal clips (`Idle`, `Walk`, `GuardIdle`, `GuardWalk`, `Work`, `Attack`, `Hit`, `Death`, `Wounded`) and shader hit-flash. Supported Crag-Born Foragers and adult Spearmen run on the skinned rig by default with zero procedural fallback swap (`--procedural-roster` opts out). |
| 3. Build out the lineages and roles | Seven lineages and fourteen kits in production | All seven lineages have six bodies. Forward+ checks cover body scale, gear, actions, capture, enlightenment, and save/load. |
| 4. Refresh buildings and world props | Sixteen imported buildings in production | Four-stage models include Standing-Stone Gate, River Fish Weir, and Blood-Pit Arena. Crop Field, Animal Pen, and the Arena have walkable interiors. |
| 5. Refresh wildlife and trial the enemies | Eight wildlife rigs and one enemy in production | All eight wildlife species use imported rigs, including Mammoth and Cave Bear. Flintmask Scout joins nomadic packs. |

## Production batches

All seven lineages now have two women, two men, one boy, and one girl. Adult pairs differ in silhouette, hair, face shape, or clothing at gameplay zoom. Children use their own proportions and fitted gear. Preserve each lineage's established body cues when revising a model. [Lineage art reference](CATALOG.md#lineage-bodies)

Batch 4 completed all **42 lineage body GLBs**, up from nine before the rollout. Gear kit counts below refer to shared kits, which can contain multiple GLBs. Gate and Scout are separate prototype promotions. [Current body and gear inventory](CATALOG.md#skinned-lineage-bodies-and-gear)

| Order | Batch | Output and promotion gate |
| --- | --- | --- |
| 1 | Crag-Born pilot · Verified | Added the cropped-hair man, twin-knot woman, and boy. Verified all six bodies through spawn, role changes, gear fit, reload, and child growth. [Crag-Born review](README.md#crag-born-pilot) |
| 2 | Goliath and Swift-Kin · Verified | Added one man, one woman, and one boy to each lineage. Verified gear fit, gait clearance, live spawning, role changes, and reload for both six-body lineups. [Batch review](README.md#goliath-and-swift-kin) |
| 3 | Stalker and Ash-Walker · Verified | Added twelve bodies. Verified Stalker’s tall, narrow silhouette, Ash-Walker’s emissive markings, both shared kits, and the live roster and reload paths. [Batch review](README.md#stalker-and-ash-walker) |
| 4 | Fen-Tidal and Cave-Kin · Verified | Added twelve bodies and the Cave-Kin club and trophy pelt. Verified the full roster, nomadic spawn, captive conversion, and save paths. [Batch review](README.md#fen-tidal-and-cave-kin) |
| 5 | Combat kits · Verified | Knife-Raider, Archer, Club Brute, and Javelineer have shared gear and class-specific one-shot clips. Forward+ checked attachment, weapon tiers, armor, melee contact, and projectile release. [Batch review](README.md#combat-kits) |
| 6 | Work and specialist kits · Verified | Added six shared kits and a Shaman cast clip. Verified role changes, mounted tools, work and bow playback, and Farmer reuse of the Forager kit. [Batch review](README.md#workforce-kits) |
| 7 | Leader kit · Verified | Adult player and rival leaders use a bone crown, split mantle, great-spear, back javelins, and cleave clip. Verified succession, naming, mounted pose and camera, and the original trial rig. [Batch review](README.md#leader-kit) |
| 8 | Standing-Stone Gate · Verified | Promoted the four-stage gate after capsule traversal and AI route checks at all eight rotations. Both piers block movement and release when the gate collapses. [Batch review](README.md#standing-stone-gate) |
| 9 | Flintmask Scout · Verified | Nomadic packs include a masked scout with a hooked club and complete skin animation. Verified contact, hit and death playback, and save validation. [Batch review](README.md#flintmask-scout) |
| 10 | Settlement economy · Verified | Promoted the Campfire, Forager Lodge, and Crafting Pit. Verified founding, healing, hauling, the Lodge yield bonus, crafting and tier upgrades, damage, and reload. [Batch review](README.md#settlement-building-batches) |
| 11 | Faith and warband · Verified | Promoted Sacred Totem, Healing Shack, Weapon Rack, and Barracks. Verified Faith, enlightenment, rescue, equipment, training, damage, and reload. [Batch review](README.md#settlement-building-batches) |
| 12 | Farming and husbandry · Verified | Promoted Crop Field and Animal Pen. Verified walkable placement, dynamic crop appearance, damage and reload, and the live crop, taming, breeding, and riding cycle. [Batch review](README.md#farm-structures-and-rider-review) |
| 13 | Deer and Dire Wolf · Verified | Promoted the two skinned rigs. Verified wildlife spawning and persistence in both layouts, deer flight and taming, and wolf pursuit, bite, projectile contact, and yields. [Batch review](README.md#wildlife-lineup) |
| 14 | Megafauna · Verified | Promoted Woolly Mammoth and Giant Cave Bear. Verified territorial behavior, projectile contact, animated area attacks, rewards, and persistence in both layouts. [Batch review](README.md#wildlife-lineup) |
| 15 | Wildcard model round · Three models in production | Exported six original GLBs and verified two PSX comparison sheets. Slice 10A-4 promoted the River Fish Weir. Slice 10C-2 added the Antler Beacon and Obsidian Cache. [Models and gameplay uses](examples/WILDCARD.md) |
| 16 | Dinosaur lineup · Two models in production | Eighteen skinned GLBs across six types with looping idle and walk and a signature action per type. Slice 10C-1 promoted Embercrest Velociraptor and Sandjaw Tyrannosaurus. [Lineup and verifier](examples/DINOSAURS.md) |
| 17 | Blood-Pit Arena · Verified | Phase 10C-3 added four imported stages with a walkable floor, faction bindings, mounted flames and lighting, and damage-state reload. [Arena export](README.md#blood-pit-arena) |

For Batches 1–4, use the shared 17-bone skeleton, compatible rest transforms, nine clips, and `FactionTrim`. Select the child body from age and gender and use a stable choice based on the saved unit ID for adults. Check that reload and role changes keep the same body, that growing up picks the expected adult body, and that older saves still load. Exercise the normal roster and `--procedural-roster`. Capture each lineup at a shared camera distance with the PSX filter enabled. [Generator](generate_crag_born.py) · [Runtime selection](../../scripts/entities/human_unit.gd) · [Lineage verifier](../../scripts/tools/verify_skinned_lineages.gd)

For every batch, stage the exports with Blender 4.5 LTS, import them into Godot 4.3, run the relevant Forward+ probes with isolated saves, and inspect captures before promoting the batch. Make one verified checkpoint per batch and update the catalog with the production paths. [Generation and review workflow](README.md) · [Verification commands](../../docs/ROADMAP.md#verification-gate-commands-windows-powershell)

### Building batches

Batches 10–12 added nine models and 36 damage stages, bringing production coverage to fourteen buildings including the Batch 8 gate. The River Fish Weir and Blood-Pit Arena brought the total to sixteen. Export one `<building_id>_stages.glb` per type with four root stages, `FactionTrim` where appropriate, and the authored footprint reference. Preserve existing placement and navigation dimensions. [Building contract](README.md#building-contract) · [Building data](../../scripts/core/game_data.gd) · [Asset loader](../../scripts/core/world_mesh_builder.gd)

| Batch | Asset and visual direction | Gameplay check |
| --- | --- | --- |
| 10 | **Tribal Campfire** (`CAMPFIRE`). Ring of scorched stone, stacked fuel, and a low flame. | Preserve `CampfireLight` and `FlameMesh` in standing stages. Found a tribe through the opening guide, drop off resources, check dusk healing, and verify dimming and extinguishing through damage. |
| 10 | **Forager & Hunter Lodge** (`FORAGER_LODGE`). Drying hides, woven packs, and a low shelter. | Compare the existing gathering and hunting yield bonuses before and after construction. |
| 10 | **Flint-Knapping & Crafting Pit** (`CRAFTING_PIT`). Low stone work surface with flint chips, blanks, and tools. | Queue a recipe and complete a gear-tier upgrade in the Colony drawer. |
| 11 | **Sacred Totem** (`SACRED_TOTEM`). Tall carved pole with stone footing and a distinct faction marker. | Verify Faith access, shaman Faith generation, and captive enlightenment after construction. |
| 11 | **Shaman’s Healing Shack** (`SHAMAN_SHACK`). Hide canopy, medicinal bundles, and a shaded lantern. | Preserve `ShamanLight` in standing stages. Follow a wounded unit through rescue, treatment, and recovery. Check light dimming and shutoff. |
| 11 | **Weapon & Armor Rack** (`WEAPON_RACK`). Open-backed timber rack with spear shafts and hide shields visible from the command camera. | Confirm a warrior can approach the rack and equip the expected gear from stock. |
| 11 | **Tribal Barracks** (`BARRACKS`). Training frame, hide targets, and a worn practice yard. | Verify a trainee and an idle guard can approach and accrue training XP. |
| 12 | **Crop Field** (`CROP_FIELD`). Low furrows and grain rows. Flatten or scatter crops as damage advances. | Keep `Crops` under the standing stages so growth and visibility follow the crop state. Place and rotate a blueprint, then verify sowing, tending, harvesting, hauling, and a growing-field reload. |
| 12 | **Animal Pen** (`ANIMAL_PEN`). Low wattle rails and a visible trough. | Keep the pen and field walkable. Verify arrivals, feeding, breeding, and movement through the pen on foot and mounted. Reload with an owned herd in the pen. |

For each building, review the Build drawer preview, rotated placement ghost, completed model, all four damage stages, and reload of a damaged building. Check blueprint progress, hostile damage feedback, and collision and navigation through destruction. Compare the damage silhouettes under the PSX filter at normal gameplay zoom. [Building entity](../../scripts/entities/building_entity.gd) · [Opening verifier](../../scripts/tools/verify_opening_tutorial.gd) · [Valley assets verifier](../../scripts/tools/verify_valley_assets.gd) · [Farming verifier](../../scripts/tools/verify_farming_taming.gd)

### Wildlife batches

Batches 13–14 add **four wildlife GLBs**, completing imported coverage for all eight existing species. Author in-place idle and walk loops for all four and a run cycle for deer and wolf. Export facing local `-Z`. Preserve the existing species IDs, territories, taming and aggro rules, damage, and yields. Reuse the imported `Bite` path for the wolf and verify the boss attack visuals against the existing area-damage event. Check that the larger models fit the active collision and projectile hit volumes before promotion. [Wildlife data](../../scripts/core/game_data.gd) · [Wildlife entity](../../scripts/entities/wildlife_entity.gd) · [Valley territories](../../scripts/core/world_layout.gd)

| Batch | Asset and visual direction | Gameplay check |
| --- | --- | --- |
| 13 | **Deer** (`DEER`). Slender body, a clear antler silhouette, and a bounding flee gait. | Check wild flight after damage, taming with `E`, travel to the pen, scaling for offspring, and ownership after reload. |
| 13 | **Dire Wolf** (`WOLF`). Long muzzle, raised shoulders, and an articulated lunge and bite. | Check pursuit, bite playback, reach and cooldown, projectile hits, and hunting yield. |
| 14 | **Woolly Mammoth** (`MAMMOTH`). Shaggy shoulder hump, curved tusks, and a heavy stomp. | Check roaming and retaliation, the existing stomp damage radius, boss markers, and rewards. |
| 14 | **Giant Cave Bear** (`CAVE_BEAR`). Broad upper body, heavy paw stride, and a swipe readable at tactical zoom. | Check hostile pursuit, the existing swipe damage radius, boss markers, and rewards. |

Capture all four at the same gameplay camera distance. Check species spawning and save/load in both valley layouts, then record the live animation and hit-volume probes. [Valley assets verifier](../../scripts/tools/verify_valley_assets.gd) · [Farming verifier](../../scripts/tools/verify_farming_taming.gd) · [Campaign save verifier](../../scripts/tools/verify_campaign_save.gd)

Phase 10C-1 placed one standard Embercrest in the expanded valley and used the compact Sandjaw for Tier V. The compact rig fits the opening lineup when placed 1.55 m from the centre. Both use the original GLBs and their signature clips with species-specific capsules and frontal attack windows. Sandjaw adds a head volume for swept projectiles. [Live wildlife catalog](CATALOG.md#valley-scenery-and-wildlife) · [10C-1 decision](../../docs/ROADMAP.md#10c-1-dinosaur-encounters)

### Wildcard model round

The numbered PSX sheets show the six prototypes at gameplay scale and close range. Phase 10A-4 shipped the four-stage Fish Weir and shoreline harvest loop. Phase 10C-2 promoted the original Antler Beacon and Obsidian Cache GLBs as permanent waymarks and a one-use reward in the expanded valley. Mossback Ibex, Shell Courier Kit, and Mammoth-Bone Sled remain staged for future work on animal rigs, diplomatic attachments, and towing. [Wildcard review](examples/WILDCARD.md) · [Weir export](README.md#river-fish-weir) · [10C-2 decision](../../docs/ROADMAP.md#10c-2-wildcard-landmarks)

Author assets against scale and attachment contracts, and stage changes through Blender generation, clean Godot import, Forward+ captures, and a live test scene. Keep appearance choices out of balance calculations. When a visual needs different gameplay bounds, tune the collider and hit volume deliberately.

Classic and expanded layouts share the imported scenery, building, and wildlife models. Both place reed beds and ford art through their active layout geometry. [Terrain definitions](../../scripts/core/world_layout.gd)

Crop Fields and Animal Pens have four imported damage stages and walkable footprints. Adult Tusked Boar reuses its imported model when trained. The player leader has a seated riding pose. [Farm structures and rider review](README.md#farm-structures-and-rider-review)

Blender 4.5.16 regenerated all six samples with matching file hashes. A fresh Godot 4.3 Forward+ import verified the stages, colliders, and clips and rendered both comparison sheets.

The [Crag-Born review](README.md#crag-born-pilot) records the attachment and procedural handoff checks. The [gameplay-zoom comparison](previews/crag-born-comparison.png) shows the silhouettes and attachment fit.

The [valley review](README.md#valley-scenery-and-wildlife) records interaction with imported resources, wildlife behavior, and bite timing.

## Lineage balance reference

These are the reference multipliers before unit rolls, class, equipment, rank, patron effects, or buffs. Attack rate divides the base cooldown. Armor is additive. `GameData.LINEAGE_DATA` is the source of truth for live values.

| Lineage | HP | Melee | Ranged | Move | Attack rate | Gather | Birth rate | Armor |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Goliath | 1.50× | 1.35× | 0.90× | 0.82× | 0.88× | 1.10× | 0.65× | +4 |
| Swift-Kin | 0.75× | 0.92× | 1.05× | 1.30× | 1.25× | 1.00× | 1.60× | 0 |
| Stalker | 0.92× | 0.95× | 1.30× | 1.15× | 1.10× | 1.05× | 1.00× | 0 |
| Crag-Born | 1.15× | 1.05× | 1.00× | 0.96× | 1.00× | 1.25× | 1.05× | +6 |
| Ash-Walker | 1.05× | 1.12× | 1.15× | 1.05× | 1.06× | 1.15× | 0.90× | +2 |
| Fen-Tidal | 0.95× | 1.02× | 1.08× | 1.14× | 1.12× | 1.18× | 1.20× | +1 |
| Cave-Kin | 1.18× | 1.18× | 0.70× | 0.95× | 0.96× | 0.85× | 0.80× | +4 |

[`LINEAGE_DATA`](../../scripts/core/game_data.gd) · [`HumanUnit.recalculate_stats()`](../../scripts/entities/human_unit.gd)

*Naming note:* Asset docs use enum-derived names (`Ash-Walker`, `Fen-Tidal`, `Cave-Kin`); live UI display names in `GameData.LINEAGE_DATA` are `Ash-Born (Ember-Kin)`, `Fen-Tidal (Mire-Folk)`, and `Feral Caveman (Cave-Kin)`.

Start by checking whether each role reads at tactical zoom. Goliath and Crag-Born already trade speed for different kinds of durability. Swift-Kin emphasizes speed and sharp cooldowns. Stalker emphasizes ranged effectiveness. Ash-Walker and Fen-Tidal need clear art cues because their current combat multipliers are closer together. Compare classes using fixed adult base rolls and equal gear tiers before tuning lineages.

## Combat and damage

### Live calculation

Units roll base HP of 88–114, base melee of 9.5–14.5, and base ranged of 8.5–13.5. Max HP applies lineage and role multipliers and adds 10 HP per melee rank before the child modifier. Base movement is 5.8 m/s before lineage, class, and leader bonuses. Melee and ranged damage use the appropriate lineage and rank multipliers. Weapon tier scales base damage by `1 + 0.28 × (tier − 1)`. Equipment, class, blessings, and doctrines apply at their respective call sites.

| Default warrior loadout | Raw damage before situational bonuses | Base reach | Base cooldown |
| --- | --- | ---: | ---: |
| Spearman | 1.12 × melee | 2.75 m | 1.02 s |
| Knife-Raider | 0.92 × melee | 1.9 m | 0.65 s |
| Archer | Ranged | 17.5 m | 1.25 s |
| Club Brute | 1.38 × melee. Building attacks multiply this by a further 1.35. | 2.45 m | 1.32 s |
| Javelineer | 0.72 × ranged + 0.42 × melee | 11.5 m | 1.30 s |

The Stalker gets additional reach with bows and javelins. Custom weapons can override reach, cooldown, projectile type, and stat multipliers. Humans receive `max(2, raw_damage − 0.45 × total_armor)`. A 12-point hit against 10 armor deals 7.5 HP. Worn armor uses the equipped item's bonus. Bone Guard and legacy armor start at 8 points and gain 4 per additional tier. Warrior Spearmen gain another 3 points. Slateback Boar uses the same mitigation with eight armor. Other wildlife and buildings subtract incoming damage directly. Completed buildings switch stages at 66%, 33%, and 0% HP. An unfinished blueprint retains its construction hologram.

[Stat derivation and mitigation](../../scripts/entities/unit_stats.gd) · [Weapon and armor tables](../../scripts/core/game_data.gd) · [Combat and building attacks](../../scripts/entities/unit_combat_ai.gd) · [Wildlife damage](../../scripts/entities/wildlife_entity.gd) · [Building damage](../../scripts/entities/building_entity.gd)

### Proposed damage review

1. **Verified.** Golden cases lock down leader cleave, ranged damage and projectile attribution, unarmed self-defense, Brutes against buildings, and blessing damage. The ordinary boar retains full incoming damage. [Campaign save and combat verifier](../../scripts/tools/verify_campaign_save.gd)
2. **Delivered foundations.** Refactor passes moved stat derivation and attack execution into `UnitStats` and `UnitCombatAI`. Phase 7 added weapon reach, cooldown, projectile, and damage settings. Attack contact and animation timing remain candidates for a later review. [Refactor](../../docs/REFACTOR.md) · [Gear and combat audit](../../docs/ROADMAP.md#first-person-and-phases-79-audit)
3. Check animation contact and projectile impact against actual hit volumes. Leader javelin now scales off `ranged_attack_damage * 1.25` (with `VALK_TOR` `+25%` or daytime `SOL_KAR` `+20%`), and projectile collision uses swept segment checks against target hit radii. Test small and large bodies, long walls, and attacks through the gate opening before changing hit volumes.
4. **Slateback armor verified.** Its plates reduce a 12-point hit to 8.4 HP. Reedjaw’s 0.16 s wind-up gives the target time to leave reach, and arrows above its low body can miss. Equal-gear duels, focus fire, and structure break times remain future balance work. [Valley asset verifier](../../scripts/tools/verify_valley_assets.gd)

[Leader abilities](../../scripts/entities/player_controller.gd) · [Projectile impact](../../scripts/entities/projectile_3d.gd)

## Encounter and building playtests

These assets are live in campaigns and retain their reviewed behavior.

| Asset | Base campaign values | What should read in play |
| --- | --- | --- |
| Flintmask Scout | 100 HP, four armor, 7.4 m/s, 13 raw melee, 0.85 s between attacks | The mask and hooked club mark a light skirmisher. |
| Slateback Boar | 130 HP, eight armor, 5.8 m/s, 16 raw damage, 1.6 s between attacks | The plates signal a tougher boar. |
| Reedjaw | 135 HP, 6.6 m/s, 18 raw damage, 1.45 s between attacks | A low silhouette and clear crouch signal its short lunge. |
| Reed Granary | Storage Mound behavior, 320 HP, 12 wood and 10 stone | Damage reads through a missing lid, spilled grain, and a collapsed deck. |
| Ridge Signal Tower | Watchtower behavior, 380 HP, 20 wood, 10 stone, and 6 flint | The brazier and raised deck read at range. The arrow origin follows the active platform. |
| Standing-Stone Gate | 430 HP, 18 stone and 4 wood | Two piers block movement. The gap stays open for the leader and AI through all standing stages. |

## Overhaul asset batches (proposed — waiting on owner approval)

Work on branch `overhaul-assets` produces concept, blockout, and final galleries under `captures/galleries/` before any binaries are exported into `assets/`. Final exports into `assets/` wait for Phase O0 contracts and repository binary policy confirmation. [Overhaul brief](OVERHAUL_ASSET_BRIEF.md) · [Overhaul plan](../../docs/OVERHAUL_PLAN.md#o8--asset-addition-and-overhaul-gallery-ga)

| Batch | Stage & Gallery | Generator Command | Binary Status (`assets/`) | Owner Verdict |
| --- | --- | --- | --- | --- |
| **A4** Map art (2D) | Wave 1 & Wave 2 Blockouts **Owner Approved (24 Nov 2026)** (`Alt A` Map Hide + `Alt B` Radar Vellum + `Hatch A` + `Water A`, `64×64` atlases) | `python tools/assets/overhaul/gen_w2_a4_a8_blockouts.py` | 0 B added (`256×256` bases + `64×64` sprite atlases staged in `captures/`) | Wave 2 Approved (Queued for O0/O6) |
| **A5** Outpost building | Wave 1 & Wave 2 Blockout **Owner Approved (24 Nov 2026)** (`Alt A` Timber Supply Stockade) | `powershell -ExecutionPolicy Bypass -File .\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\overhaul\gen_w2_a5_a6_blockouts.py` + `compose_w2_galleries.py` | 0 B added (`outpost_stockade_w2_stages.glb` `166.4 KB` in `captures/`) | Wave 2 Approved (Queued for O0/O4b) |
| **A6** Combat gear & stuck projectiles | Wave 1 & Wave 2 Cross-Lineage Fit **Owner Approved (24 Nov 2026)** | `powershell -ExecutionPolicy Bypass -File .\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\overhaul\gen_w2_a5_a6_blockouts.py` + `compose_w2_galleries.py` | 0 B added (38 W1 + 3 W2 GLBs in `captures/`) | Wave 2 Approved (Queued for O0/O5) |
| **A7** Audio previews | Wave 1 & Wave 2 Approved (`a7.html`, 18 WAVs); Wave 3 **Owner Approved (24 Nov 2026)** (`ga-wave3-world-and-gb/a7.html`, 6 regional loops) | `python tools/audio/generate_overhaul_audio_concepts.py` · `generate_w3_regional_ambience.py` | 0 B added (18 W1 + 6 W3 WAVs in `captures/`) | Wave 3 Approved (Queued for O0/O5–O10) |
| **A8** UI & VFX | Wave 1 & Wave 2 Blockout **Owner Approved (24 Nov 2026)** (`Style A` Flint & Bone + `Stamina A` Notched Strap) | `python tools/assets/overhaul/gen_w2_a4_a8_blockouts.py` | 0 B added (`64/32 px` atlases, 12 wound masks & VFX strips in `captures/`) | Wave 2 Approved (Queued for O0/S5) |
| **A1–A3** Regions, landmarks & creatures | Pre-G1, VS, Wave 3, Wave 4, Wave 4b Caves & **Wave 4c Shrines Owner Approved (24 Nov 2026)** (`48` region PNGs, `8` world/water/lava/horizon GLBs, `16` landmark/archetype GLBs, `4` monumental Bone Caves [`1,160.7 KB`], `6` eerie multi-rock Shrines [`ga-wave4c-shrines-rev/index.html`, `2,687.8 KB`], `7` full 7-clip Apex GLBs + `8` wildlife GLBs) | `gen_w4_a1_textures_and_world.py` · `gen_w4_a1_world_features.py` · `gen_w4_a2_landmarks_and_caves.py` · `gen_w4_a3_apex_clips_and_wildlife.py` · `gen_w4b_eerie_caves.py` · `gen_w4c_eerie_shrines.py` | 0 B added (14 VS + 35 W3 + 43 W4 + 4 W4b + 6 W4c GLBs & 48 W4 PNGs in `captures/`) | Wave 4 / 4b / 4c All Approved (Finalised after G1/GV & O0) |
| **O9 (Full Gallery GB)** Lineage kits, materials & plinths | Wave 3 GB Pilot & Wave 4 Full GB **Owner Approved (24 Nov 2026)** (`ga-wave4-expansion/o9.html`): 6 modular kit GLBs, 5 plinth GLBs, 6 4-stage dressed samples, all 17 live families & 5 regional materials × 4 stages | `powershell -ExecutionPolicy Bypass -File .\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\overhaul\gen_w4_o9_full_gb.py` + `compose_w4_galleries.py` | 0 B added (11 W3 + 17 W4 O9 GLBs in `captures/`) | Wave 4 Approved (Queued for O0/O4) |

- **Isolated Godot 4.3 Import Check (24 Nov 2026 — Waves 2–3):** Staged all `18` Wave 2 GLBs and `46` Wave 3 GLBs (`64` total) in an isolated temp project and ran `--headless --editor --import`. Result: `exit 0`, `.import` created for all `64` GLBs (`W2=18`, `W3=46`), `0` errors.
- **Isolated Godot 4.3 Import Check (24 Nov 2026 — Wave 4, 4b & 4c):** Staged all `60` Wave 4 GLBs (`3,688,772 B`), `4` Wave 4b monumental eerie Bone Cave GLBs (`1,188,528 B` / `1,160.7 KB`), and `6` Wave 4c Eerie Multi-Rock Shrine GLBs (`2,752,268 B` / `2,687.8 KB`) in isolated temp projects and ran `--headless --editor --import`. Result: `exit 0`, `.import` created for `60/60`, `4/4`, and `6/6` GLBs respectively, `0` error lines.

### Gameplay integration requests (for gameplay agent on `overhaul`)

- **A4 / O6:** Locked picks: `Alt A` Sun-Cured Elk Hide (World Map), `Alt B` Smoked Hearth Vellum (Valley Radar), `Hatch A` Classic Contour Hachures, `Water A` Dry-Brush Indigo (`256×256` bases + `64×64` atlases). Ready for O0/O6 texture/UI contract confirmation before exporting into `assets/ui/map/`.
- **A5 / O4b:** Locked pick: `Alt A` Timber Supply Stockade (`4` stages + `Collider-convcolonly` + brazier anchors). Ready for O0 building contracts before publishing `outpost_stages.glb` to `assets/models/buildings/`.
- **A6 / O5:** Locked cross-lineage zone armour (Tiers I–III) + stuck arrow/javelin props. Confirm zone armour attachment bones and stuck-projectile socket convention in Phase O0 contracts before publishing modular gear GLBs to `assets/models/gear/`.
- **A8 / O5–O6:** Locked picks: `Style A` Flint & Bone badges + `Stamina A` Notched Leather Strap + `64×64` PSX wound masks & VFX strips. Confirm shader mask UV/channel contract from Spike S5 before publishing to `assets/`.
- **A7 / O5–O10:** Locked 24 audio cues (`swing_whoosh_*`, `impact_*`, `guard_*`, `exhausted_breathing`, `shrine_*`, `lava_hiss_loop`, `waterfall_loop`, all 8 regional ambience loops) before exporting final WAVs into `assets/audio/`.
