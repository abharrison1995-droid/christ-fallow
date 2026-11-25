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

## Overhaul asset batches (Waves 1–7C — Owner Approved, O0 aligned)

Work on branch `overhaul-assets` produces concept, blockout, and O0-aligned preview galleries under `captures/galleries/` before final binaries are promoted into `assets/`. Final commits into `assets/` follow the owner-confirmed **O0 Step 6 Plain-Git Size Budget Policy** (`assets/ ≤ 200 MB` hook ceiling / `≤ 100 MB` asset target; no file `> 25 MB`; `.glb ≤ 1.5 MB`; `.png ≤ 512 KB`; 1.5 km heightmap tiles under `assets/terrain/` at `≤ 1.5 MB` each; new music/ambience as `.ogg`; SFX `.wav ≤ 2 MB` ceiling / `≤ 1.5 MB` target). [Overhaul brief](OVERHAUL_ASSET_BRIEF.md) · [Binary & ownership policy](README.md#delivery-and-verification)

### Batch ownership split (Phase O0+)

- **`tools/assets/overhaul/` (`overhaul-assets` session):** owns **A1** (regional flora/rock/world features & landmarks), **A2** (monumental Bone Caves, eerie shrines/ritual sites, Signature & Category landmarks), **A3** (17-bone & wildlife/apex rigs + bone-parented `HitZone_*` markers), and **O9** (6-lineage `Dress_<Lineage>_*` building kits, shared `Mat_{Frame,Cover,Stone}`, & dry-stone plinths).
- **`tools/assets/concepts/` & `tools/assets/blockouts/` (concept/blockout session merged via `overhaul`):** owns **A4** (2D map cloth/pictograms), **A5** (Outpost & Sleeping Hut blockouts), **A6** (skinned per-zone armour & snapped projectiles), **A7** (SFX variants & audio manifest), and **A8** (UI badges/wound overlays/VFX sprite sheets).

| Batch | Stage & Gallery | Generator Command | Binary Status (`assets/`) | Owner Verdict |
| --- | --- | --- | --- | --- |
| **A4** Map art (2D) | Wave 1 & Wave 2 Blockouts **Owner Approved (24 Nov 2026)** (`Alt A` Map Hide + `Alt B` Radar Vellum + `Hatch A` + `Water A`, `64×64` atlases) | `python tools/assets/overhaul/gen_w2_a4_a8_blockouts.py` | 0 B added (`256×256` bases + `64×64` sprite atlases staged in `captures/`) | Wave 2 Approved (Concept/Blockout lane owns O6) |
| **A5** Outpost building | Wave 1 & Wave 2 Blockout **Owner Approved (24 Nov 2026)** (`Alt A` Timber Supply Stockade) | `powershell -ExecutionPolicy Bypass -File .\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\overhaul\gen_w2_a5_a6_blockouts.py` + `compose_w2_galleries.py` | 0 B added (`outpost_stockade_w2_stages.glb` `166.4 KB` in `captures/`) | Wave 2 Approved (Concept/Blockout lane owns O4b) |
| **A6** Combat gear & stuck projectiles | Wave 1 & Wave 2 Cross-Lineage Fit **Owner Approved (24 Nov 2026)** | `powershell -ExecutionPolicy Bypass -File .\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\overhaul\gen_w2_a5_a6_blockouts.py` + `compose_w2_galleries.py` | 0 B added (38 W1 + 3 W2 GLBs in `captures/`) | Wave 2 Approved (Concept/Blockout lane owns O5) |
| **A7** Audio previews | Wave 1 & Wave 2 Approved (`a7.html`, 18 WAVs); Wave 3 **Owner Approved (24 Nov 2026)** (`ga-wave3-world-and-gb/a7.html`, 6 regional loops) | `python tools/audio/generate_overhaul_audio_concepts.py` · `generate_w3_regional_ambience.py` | 0 B added (18 W1 + 6 W3 WAVs in `captures/`) | Wave 3 Approved (Concept/Blockout lane owns O5–O10) |
| **A8** UI & VFX | Wave 1 & Wave 2 Blockout **Owner Approved (24 Nov 2026)** (`Style A` Flint & Bone + `Stamina A` Notched Strap) | `python tools/assets/overhaul/gen_w2_a4_a8_blockouts.py` | 0 B added (`64/32 px` atlases, 12 wound masks & VFX strips in `captures/`) | Wave 2 Approved (Concept/Blockout lane owns O5/S5) |
| **A1–A3** Regions, landmarks & creatures | Pre-G1, VS, Waves 3–5 & **Wave 5b Volcano Owner Approved (24 Nov 2026)** (`8` regions, `48` PNGs, `16` Signature/Category Landmarks, `2` Anchors, Ford/Waterfall/Lava Pool, PSX-textured `volcano_landmark_w5b.glb` [`395.6 KB`], `4` monumental Caves [`1,160.7 KB`], `6` eerie Shrines [`2,687.8 KB`], `8` Rock Outcrops, `7` full 7-clip Apex GLBs + `8` wildlife GLBs) | `gen_w5_tier1_landmarks_and_anchors.py` · `gen_w5_tier1_world_features.py` · `gen_w5_tier2_categories_rocks_plinths.py` · `gen_w5b_textured_volcano.py` | 0 B added (14 VS + 35 W3 + 43 W4 + 4 W4b + 6 W4c + 29 W5 + 1 W5b GLBs in `captures/`) | Waves 1–5b All Approved (O0 contract alignment in Wave 6) |
| **O9 (Full Gallery GB)** Lineage kits, materials & plinths | Wave 3 GB Pilot, Wave 4 Full GB & **Wave 5 Tier 2 Dry-Stone Plinths Owner Approved (24 Nov 2026)** (`5` multi-rock retaining-skirt plinths) | `gen_w4_o9_full_gb.py` · `gen_w5_tier2_categories_rocks_plinths.py` | 0 B added (11 W3 + 17 W4 + 5 W5 plinth GLBs in `captures/`) | Wave 5 Plinths Approved (O0 contract alignment in Wave 6) |
| **Wave 6 O0 Alignment (`A1, A2, A3, O9`)** | **Owner Approved (24 Nov 2026)** — **66 GLBs aligned to O0 Step 5 & Step 6 contracts** (`28` A2 shrines/caves/landmarks, `12` A1 volcano/world/rocks, `15` A3 skinned+bone `HitZone_*`, `11` O9 buildings `Dress_*`+plinths) | `gen_w6_o0_a2_shrines_caves_landmarks.py` · `gen_w6_o0_a1_world_and_rocks.py` · `gen_w6_o0_a3_creatures_hitzones.py` · `gen_w6_o0_o9_dressing_and_plinths.py` · `verify_o0_contracts.py` · `compose_w6_o0_verification.py` | 0 B added (`66` GLBs = `7.08 MB` in `captures/galleries/ga-wave6-o0-contracts/glbs/`) | **Owner Approved (24 Nov 2026)** (`66/66 PASS`, `0` Godot import errors; ready for O1–O9 promotion) |
| **Wave 6b O9 Completion (Remaining 10 Buildings)** | **Owner Approved (24 Nov 2026)** — **Remaining 10 of 16 live building families upgraded to O0 Step 5 & Step 6 contracts** (`palisade_wall`, `storage_pit`, `standing_stone_gate`, `campfire`, `forager_lodge`, `crafting_pit`, `sacred_totem`, `weapon_rack`, `crop_field`, `arena_pit` -> `16/16` O9 buildings excluding A5 Outpost) | `gen_w6b_o0_o9_remaining_buildings.py` · `verify_o0_contracts.py` · `compose_w6b_o9_completion.py` | 0 B added (`76` total staged GLBs = `9.57 MB` in `captures/galleries/ga-wave6-o0-contracts/glbs/`) | **Owner Approved (24 Nov 2026)** (`76/76 PASS`, `0` Godot import errors; ready for O9 promotion) |
| **Wave 7A Live Wildlife O0 Upgrade (`A3`, `10/10`)** | **Owner Approved (24 Nov 2026)** — **All `10` existing live wildlife/apex GLBs upgraded to O0 Step 5** (`cave_bear`, `deer`, `dire_wolf`, `mammoth`, `reedjaw`, `sabertooth`, `slateback_boar`, `tusked_boar`, `tyrannosaurus_sandjaw`, `velociraptor_embercrest` -> `25/25` total creatures O0-ready; published bones & existing attack clips preserved) | `gen_w7a_o0_live_wildlife.py` · `verify_o0_contracts.py` · `compose_w7_review_sheets.py` | 0 B added (`10` live wildlife staged in `captures/galleries/ga-wave6-o0-contracts/glbs/`) | **Owner Approved (24 Nov 2026)** (`10/10 PASS`, `86/86` total, `0` Godot import errors; ready for O5 promotion) |
| **Wave 7B Handcrafted O9 Polish (`14/16` Buildings)** | **Owner Approved (24 Nov 2026)** — **Handcrafted 6-lineage PSX kits across `14` headroom-rich O9 buildings** (conical eave-hugging `1.35×` Sleeping Hut mantles, curved Goliath tusks, SwiftKin feather standards, Stalker antlers, CragBorn dry-stone cairns, AshWalker basalt braziers, FenTidal whalebone ribs; `crop_field` & `arena_pit` preserved tight) | `o9_lineage_kits.py` · `gen_w7b_o9_handcrafted_polish.py` · `compose_w7_review_sheets.py` | 0 B added (`86` total staged GLBs = `13.27 MB` in `captures/galleries/ga-wave6-o0-contracts/glbs/`) | **Owner Approved (24 Nov 2026)** (`16/16` O9 PASS, `86/86` total, `0` Godot import errors; ready for O9 promotion) |
| **Wave 7C Compact Harvestables (`windbent_pine` + `flint_outcrop`)** | **Owner Approved (24 Nov 2026)** — **`windbent_pine.glb` (`204` tris vs `816` live) & new `flint_outcrop.glb` (`192` tris)** (`berry_thicket`, `moss_limestone`, and `riverbank_reeds` retained unmodified in `assets/models/environment/` per owner verdict) | `gen_w7c_o0_harvestables.py` · `verify_o0_contracts.py` · `compose_w7c_harvestables_sheet.py` | 0 B added (`88` total staged GLBs = `13.31 MB` in `captures/galleries/ga-wave6-o0-contracts/glbs/`) | **Owner Approved (24 Nov 2026)** (`88/88 PASS`, `0` Godot import errors) |
| **O13 Step 1 — Caveman Voices (Gallery GA-V)** | **Owner Approved (24 Nov 2026) — 13 original 44,100 Hz 16-bit mono WAV takes** (`4` Uga + `4` Booga for `voice_interact`, `5` pain grunts for `voice_hit`; `0.26–0.64 s`, RMS `-16.0 dBFS`, peak `≤ -1.59 dBFS`) + Contract Row 8 `variant_groups.json` (`gain_db = 0.0`) | `python tools/audio/generate_caveman_voices.py` | `500.1 KB` (`512,118 B` across `13` WAVs + `variant_groups.json` in `assets/audio/sfx/`) | **Owner Approved (all 13 takes kept; integrated in `overhaul` `32ab6c1`, [GA-V](../../captures/galleries/ga-v/index.html))** |
| **Wave 8A — Flora & 5 Signature Resources** | **Owner Approved (25 Nov 2026) — `5` Crown Ridges signature resources (`river_clay`, `heartwood`, `red_ochre`, `chert`, `bog_iron`) + `16` biome flora (`2` per region, split `Canopy_Crown` on Canopy Giant)** (`21` GLBs, `0.30 MB` staged) | `gen_w8a_flora_and_resources.py` · `verify_o0_contracts.py` | 0 B added (`21` GLBs staged in `captures/galleries/ga-wave8/glbs/`) | **Owner Approved (25 Nov 2026)** (`21/21 PASS`, `0` Godot import errors; ready for O7/O10 promotion, [GA-Wave8](../../captures/galleries/ga-wave8/wave8a.html)) |
| **Wave 8B — Tribesman Variations & Role Kits** | **Owner Approved (25 Nov 2026) — `9` modular Head/Chest props (elder beard, shaman antlers, war mask, Rank II–V insignia, arena laurel, wound sling) + `9` Farmer/Herder/Porter/Scout/Banner kits** (`18` GLBs, `0.13 MB` staged) | `gen_w8b_tribesman_kits.py` · `verify_o0_contracts.py` | 0 B added (`18` GLBs staged in `captures/galleries/ga-wave8/glbs/`) | **Owner Approved (25 Nov 2026)** (`18/18 PASS`, `0` Godot import errors; ready for O4b/O5 promotion, [GA-Wave8](../../captures/galleries/ga-wave8/wave8b.html)) |
| **Wave 8C — Totems, Micro-POIs & Clutter** | **Owner Approved (25 Nov 2026) — `6` lineage border totems + `6` roadside micro-POIs (`Collider-convcolonly`, `Interact` on petroglyph slab) + `6` settlement clutter props (`FX_Ember` on camp brazier)** (`18` GLBs, `0.26 MB` staged) | `gen_w8c_pois_and_clutter.py` · `verify_o0_contracts.py` | 0 B added (`18` GLBs staged in `captures/galleries/ga-wave8/glbs/`) | **Owner Approved (25 Nov 2026)** (`18/18 PASS`, `0` Godot import errors; ready for O7/O10 promotion, [GA-Wave8](../../captures/galleries/ga-wave8/wave8c.html)) |
| **Wave 8D — Extra Voices & OGG Ambience** | **Owner Approved (25 Nov 2026) — `10` new voice WAVs (`voice_rally_a..c`, `voice_cheer_a..d`, `voice_tired_a..c`, `< 1 s`) + `10` O0-compliant stereo `.ogg` loops (`8` regions + `lava` + `waterfall`, `1.66 MB` total)** | `python tools/audio/generate_w8_audio.py` | 0 B added (`20` audio files staged in `captures/galleries/ga-wave8/audio/`) | **Owner Approved (25 Nov 2026)** (`20/20` Godot import OK; ready for O4a/O10 promotion, [GA-Wave8](../../captures/galleries/ga-wave8/wave8d.html)) |
| **Wave 9A — Skinned Zone Armour & Snapped Projectiles** | `36` skinned zone armour GLBs (`armor_{padded,layered,plate}_t{1..3}_{head,torso,arms,legs}.glb`, 17-bone `TribesmanArmature`, 0 animations, Tier 3 `FactionTrim`) + `2` rigid snapped projectiles (`stuck_arrow_snapped.glb`, `stuck_javelin_snapped.glb`, `-Z` tip / `+Z` shaft) (`38` GLBs, `0.86 MB` staged) | `gen_w9a_a6_skinned_armor.py` · `verify_o0_contracts.py` | 0 B added (`38` GLBs staged in `captures/galleries/ga-wave9/glbs/`) | **Owner Approved (25 Nov 2026)** (`38/38 PASS`, `0` Godot import errors; ready for O5 promotion, [GA-Wave9](../../captures/galleries/ga-wave9/wave9a.html)) |
| **Wave 9B — O5 Combat & Carry Clips** | `moves_o5_combat.glb` (`986` tris, `232.1 KB`) carrying `9` calibrated NLA tracks on `TribesmanArmature` (`SlashLeft`, `SlashRight`, `OverheadChop`, `ForwardThrust`, `GuardHold-loop`, `ParryRecoil`, `Stagger`, `ExhaustedIdle-loop`, `CarryHeavyWalk-loop`) | `gen_w9b_o5_combat_clips.py` · `verify_o0_contracts.py` | 0 B added (`1` GLB staged in `captures/galleries/ga-wave9/glbs/`) | **Owner Approved (25 Nov 2026)** (`1/1 PASS`, `0` Godot import errors; ready for O5 promotion, [GA-Wave9](../../captures/galleries/ga-wave9/wave9b.html)) |
| **Wave 9C — A8 Wounds, Combat UI Icons & VFX** | `10` transparent sRGB PNGs (`<= 512 KB`, `1 px` clear border per cell) + `3` JSON indices (`wound_overlays_64px_atlas.png` for 24 surface/gore variants, `combat_icons_{64,32,20}px_atlas.png` in ochre stamp, `fx_waypoint_smoke`, `fx_shrine_activate`, `fx_lava_embers` sheets + `*_reduced_motion.png` stills) | `gen_w9c_a8_wounds_ui_vfx.py` | 0 B added (`10` PNGs staged in `captures/galleries/ga-wave9/ui_vfx/`) | **Owner Approved (25 Nov 2026)** (`10/10` Godot import OK; ready for O5 promotion, [GA-Wave9](../../captures/galleries/ga-wave9/wave9c.html)) |
| **Wave 9D — A7 Combat Sound Effects** | `32` mono 16-bit 44,100 Hz WAVs (`16` cues × `_a`/`_b`, peak `<= -1.0 dBFS`, seamless loop seam `-55.9/-75.1 dB` on `breath_exhausted_{a,b}`) + combined `variant_groups_o5_preview.json` | `python tools/audio/generate_w9d_a7_combat_sfx.py` | 0 B added (`32` WAVs staged in `captures/galleries/ga-wave9/audio/`) | **Owner Approved (25 Nov 2026)** (`32/32` Godot import OK; ready for O5 promotion, [GA-Wave9](../../captures/galleries/ga-wave9/wave9d.html)) |
| **Wave 10A — O0/O9 Outpost (`outpost_stages.glb`)** | Final `17`th building family (`362.5 KB`, `528/1484` tris): 4 damage stages + 6 handcrafted `Dress_<Lineage>_Kit` + `FX_Smoke_1`/`FX_Ember_1` + root `Stock_Empty`, `Stock_Half`, `Stock_Full` | `gen_w10a_a5_outpost_o9.py` · `verify_o0_contracts.py` | 0 B added (`1` GLB staged in `captures/galleries/ga-wave10/glbs/`) | **Pending Owner Review** (`1/1 PASS`, `0` Godot import errors; ready for O4b/O9, [GA-Wave10](../../captures/galleries/ga-wave10/wave10a.html)) |
| **Wave 10B — A4 Map & Radar Art Pack** | `7` transparent/sRGB PNGs (`<= 512 KB`, `1 px` border) + `2` JSON indices: seamless H4 `barkcloth_tile_{512,256}.png`, framed `map_pictograms_{32,24,16}px_atlas.png`, `map_compass_rose_128.png`, `radar_bezel_256.png` | `gen_w10b_a4_map_pack.py` | 0 B added (`7` PNGs staged in `captures/galleries/ga-wave10/map_art/`) | **Pending Owner Review** (`7/7` Godot import OK; ready for O6/VS, [GA-Wave10](../../captures/galleries/ga-wave10/wave10b.html)) |
| **Wave 10C — World SFX & OGG Music Beds** | `24` mono 16-bit 44,100 Hz WAVs (`6` Shrine/Prog + `6` Wildlife/Apex cues × `_a`/`_b`) + `4` stereo 128 kbps 16.0 s `.ogg` music beds (`awakening_valley`, `sunbough_forest`, `embercrest_badlands`, `shrine_ritual`) + `variant_groups_full_preview.json` | `python tools/audio/generate_w10c_world_audio.py` | 0 B added (`28` audio files staged in `captures/galleries/ga-wave10/audio/`) | **Pending Owner Review** (`28/28` Godot import OK; ready for O4a/O7/O10, [GA-Wave10](../../captures/galleries/ga-wave10/wave10c.html)) |
| **Wave 10D — Pre-Dressing G3 Mood Boards** | `8` in-engine-style 3D diorama mood boards (`1` per Crown Ridges region) assembled from approved Waves 6–8 GLBs + O9 lineage-dressed buildings + region lighting/haze | `gen_w10d_g3_mood_boards.py` | 0 B added (`8` PNGs + `2` sheets staged in `captures/galleries/ga-wave10/`) | **Pending Owner Review** (O10 Step 1 G3 pre-approval boards, [GA-Wave10](../../captures/galleries/ga-wave10/wave10d.html)) |

- **Isolated Godot 4.3 Import Check (24 Nov 2026 — Waves 2–3):** Staged all `18` Wave 2 GLBs and `46` Wave 3 GLBs (`64` total) in an isolated temp project and ran `--headless --editor --import`. Result: `exit 0`, `.import` created for all `64` GLBs (`W2=18`, `W3=46`), `0` errors.
- **Isolated Godot 4.3 Import Check (24 Nov 2026 — Waves 4, 4b, 4c, 5 & 5b):** Staged `60` Wave 4 GLBs (`3,688,772 B`), `4` Wave 4b Bone Cave GLBs (`1,188,528 B` / `1,160.7 KB`), `6` Wave 4c Eerie Shrine GLBs (`2,752,268 B` / `2,687.8 KB`), `35` Wave 5 Tier 1–2 GLBs (`5,140,692 B` / `5,020.2 KB`), and `volcano_landmark_w5b.glb` (`405,104 B` / `395.6 KB`) in isolated temp projects and ran `--headless --editor --import`. Result: `exit 0`, `.import` created for `60/60`, `4/4`, `6/6`, `35/35`, and `1/1` GLBs respectively, `0` error lines.
- **O0 Contract & Isolated Godot 4.3 Import Check (24 Nov 2026 — Waves 6, 6b, 7A, 7B & 7C):** Validated all `88` O0-aligned GLBs (`13.31 MB`) via `verify_o0_contracts.py` (`88/88 PASS`, `0` failures, `0` embedded images, `0` `LOD_Far`, clean `FactionTrim` hygiene, all `25/25` creatures carrying rigid bone-parented `HitZone_*` + full clips, `16/16` O9 buildings passing all live anchor checks, and `windbent_pine` + `flint_outcrop` `<= 250` tris) and imported all `88` GLBs in an isolated Godot 4.3 temp copy via `--headless --editor --import` (`exit=0`, `imported=88/88`, `error_lines=0`).
- **O13 Step 1 Caveman Voices Check (24 Nov 2026 — Gallery GA-V):** `python tools/audio/generate_caveman_voices.py` generated `13` WAVs (`4` Uga `0.42–0.58 s`, `4` Booga `0.45–0.64 s`, `5` pain grunts `0.26–0.42 s`; `500.1 KB` total), registered `voice_interact` and `voice_hit` in `assets/audio/sfx/variant_groups.json` (`gain_db = 0.0`), rendered `captures/galleries/ga-v/ga_v_waveforms.png`, and published `captures/galleries/ga-v/index.html`. Godot 4.3 `--headless --editor --import` exited `0` and generated all `13` `.wav.import` files. **Owner Approved (all 13 takes kept; integrated in `overhaul` `32ab6c1`).**
- **Wave 8A–8D Contract & Isolated Godot 4.3 Import Check (25 Nov 2026 — Gallery GA-Wave8):** Validated all `57` staged Wave 8 GLBs (`0.69 MB`) via `verify_o0_contracts.py` (`57/57 PASS`, `0` failures, `0` embedded images, clean `FactionTrim` hygiene) and imported all `77` staged files (`57` GLBs + `10` voice WAVs + `10` stereo `.ogg` loops) in an isolated Godot 4.3 temp project via `--headless --editor --import` (`exit=0`, `imported=77/77`, `error_lines=0`). **Owner Approved on 25 Nov 2026 in [GA-Wave8](../../captures/galleries/ga-wave8/index.html)** (staged for phased promotion as O4b/O5/O7/O10 consume them; `0 B` added to tracked `assets/`).
- **Wave 9A–9D Contract & Isolated Godot 4.3 Import Check (25 Nov 2026 — Gallery GA-Wave9):** Validated all `39` staged Wave 9 GLBs (`1.09 MB`: `36` skinned armour GLBs + `2` rigid snapped projectiles + `moves_o5_combat.glb`) via `verify_o0_contracts.py` (`39/39 PASS`, `0` failures, `0` embedded images, clean `FactionTrim` hygiene), verified all `10` transparent 2D PNGs (`<= 512 KB`, `1 px` border) and `32` mono combat WAVs (`<= -1.0 dBFS` peak, `-55.9/-75.1 dB` loop seam on `breath_exhausted_{a,b}`), and imported all `81` staged files (`39` GLBs + `10` PNGs + `32` WAVs) in an isolated Godot 4.3 temp project via `--headless --editor --import` (`exit=0`, `imported_sidecars=81/81`, `errors=0`; `0 B` added to tracked `assets/`). **Owner Approved on 25 Nov 2026 in [GA-Wave9](../../captures/galleries/ga-wave9/index.html)** (staged for O5 promotion; `0 B` added to tracked `assets/`).
- **Wave 10A–10D Contract & Isolated Godot 4.3 Import Check (25 Nov 2026 — Gallery GA-Wave10):** Validated `outpost_stages.glb` (`362.5 KB`, `528/1484` tris, including root `Stock_Empty/Half/Full` & all 6 lineage kits) via `verify_o0_contracts.py` (`1/1 PASS`, `0` failures), verified `7` A4 Map PNGs (`<= 512 KB`, `1 px` border), `24` SFX WAVs, and `4` `.ogg` 16.0 s music beds (`-47.64` to `-60.83 dB` seam), and imported all `36` staged files (`1` GLB + `7` PNGs + `24` WAVs + `4` OGGs) in an isolated Godot 4.3 temp project (`exit=0`, `imported_sidecars=36/36`, `errors=0`; `0 B` added to tracked `assets/`). Pending owner review in [GA-Wave10](../../captures/galleries/ga-wave10/index.html).

### Promotion & handoff status (Phase O0+)

- **Cross-agent promotion guide:** See [PROMOTION_HANDOFF.md](PROMOTION_HANDOFF.md) for the exact phase-by-phase asset mapping (`VS`, `O4a`, `O4b`, `O5`, `O6`, `O7`, `O9`, `O10`) and tracked `assets/` paths.
- **Total Staged Across Waves 6–10 (`185` O0-aligned GLBs + `17` 2D PNGs + `108` audio files + `8` G3 mood boards; `0 B` added to tracked `assets/`):** `88/88` Waves 6–7C GLBs (`13.31 MB`), `57/57` Wave 8A–8C GLBs (`0.69 MB`) + `20` Wave 8D WAV/OGG files (`1.66 MB`), `39/39` Wave 9A–9B GLBs (`1.09 MB`) + `10` Wave 9C PNGs + `32` Wave 9D combat WAVs (all Owner Approved), plus `1/1` Wave 10A Outpost GLB (`362.5 KB`) + `7` Wave 10B A4 PNGs + `28` Wave 10C WAV/OGG files + `8` Wave 10D G3 mood boards (pending owner review in `GA-Wave10`). Live `berry_thicket.glb`, `moss_limestone.glb`, and `riverbank_reeds.glb` stay unmodified in `assets/models/environment/` per owner verdict.
- **Concept/blockout lane (`A4–A8`):** Locked picks from Waves 1–3 (`A4` Alt A/Alt B/Hatch A/Water A, `A5` Timber Supply Stockade Outpost, `A6` cross-lineage zone armour Tiers I–III & stuck projectiles, `A7` 24 audio cues, `A8` Flint & Bone HUD/wounds/VFX) belong to `tools/assets/concepts/` & `tools/assets/blockouts/` per the [batch ownership split](README.md#delivery-and-verification).

## Overhaul concept round 1

**Status: concepts approved by the owner on 24 November 2026. Blockouts approved the same day; see [blockout round 1](#overhaul-blockout-round-1).** This round covers the layout-independent batches A4, A5, A6, A7 and A8, plus A1 style tests for the two vertical-slice regions. It follows the [asset brief](OVERHAUL_ASSET_BRIEF.md). No blockouts or final exports have been made. Blockouts start only after the owner approves these concepts. The work runs in the `christ-fallow-assets` worktree on local branch `overhaul-assets-concepts`, made from `d30743d`. The owner chose this branch because another session holds `overhaul-assets` in the main folder.

### Galleries

| Batch | Concept gallery | Blockout | Final | Owner verdict |
| --- | --- | --- | --- | --- |
| A4 Map art | [Map Art Concepts](https://claude.ai/artifact/SmETiZk3Cf7UTpVJ4FBnv7) | Not started | Not started | Approved: H4, S2 with place-type frames, W2 |
| A5 Outpost | [Outpost Concepts](https://claude.ai/artifact/ALzQQ2PdJFZFZXCQkX56zj) | Not started | Not started | Approved: A5-1 and A5-4 combined, stock levels |
| A6 Combat gear | [Combat Gear Concepts](https://claude.ai/artifact/L2qMYkHrHXz8XRdxDWY6p2) | Not started | Not started | Approved: A6-B, tiers add coverage, A6-P3 |
| A7 Audio | [Audio Style Samples](https://claude.ai/artifact/NbVzJjzJfncpPAVHRBNGvV) | Not started | Not started | Approved: keep all; A and B play at random |
| A8 Interface and effects | [Interface and Effects Concepts](https://claude.ai/artifact/2KuJDZm5jRTj2S87ymGz8L) | Not started | Not started | Approved: A8-I2, A8-C1, A8-M1, A8-W2, A8-R3 |
| A1 Valley and forest style tests | [Region Style Tests](https://claude.ai/artifact/TBp9ND9g5JypM4kKD7yEpH) | Not started | Not started | Approved: A1-VB, A1-FB, atmosphere, canopy cut-away |

### Owner verdicts (24 November 2026)

- **A4 Map art.**
  - Surface: H4, ochre-washed bark cloth.
  - Pictograms: S2, ochre stamp.
  - Frames: stamps sit in frames whose shape gives the place type. This borrows the frame rule from S3.
  - S1 charcoal: the owner also named it. It is assumed to apply to the terrain linework (hachures, ridges, river edges) under the stamps, as on the stamp maps. This assumption is not confirmed.
  - Waypoint: W2, the puff smoke column.
- **A6 Combat gear.**
  - Silhouettes: A6-B, bold.
  - Tiers: higher tiers add coverage as well as thickness and trim.
  - Stuck projectiles: A6-P3, snapped shafts.
- **A8 Interface and effects.**
  - Icons: A8-I2, ochre stamp, matching A4.
  - Chieftain readout: A8-C1, twin bars.
  - Wound masks: A8-M1, painted.
  - Waypoint effect: A8-W2, the animated puff column.
  - Shrine activation: A8-R3, smoke and embers.
  - Lava embers: not picked. The blockout assumes A8-L1, sparse, because it uses fewer particles.
- **A7 Audio.**
  - Every sample is kept. When a family has both styles, each trigger picks A or B at random.
  - For example, a swing that hits plate can play either variant.
  - Each shrine picks one of its two stingers at random.
  - Asset follow-up: hide and plate impacts exist only in style A. They need style B versions so every impact has two variants.
- **A5 Outpost.**
  - Directions: A5-1, the stake-ring waystation, and A5-4, the hide-tent trading post.
  - Combined into one building: the hide tent, antler standard and goods rack sit inside the stake ring, with its flag.
  - Stock: the goods pile changes with stock level.
  - Scale: the owner asked for a slightly larger Sleeping Hut next to the Outpost, instead of a smaller Outpost.
- **A1 Regional sets.**
  - Valley palette: A1-VB, late-summer gold.
  - Atmosphere: the effect strength is approved.
  - Canopy: the forest cut-away at command zoom is approved.
  - Forest palette: A1-FB, amber understorey.

Each gallery labels every alternative with an option ID, such as `A5-3` or `A1-FB`, so the owner can comment a pick. The questions for the owner are at the top of each page.

### Commands

Run these from the worktree root. `$blender` is the portable Blender 4.5 LTS executable, `blender-4.5.16-windows-x64\blender.exe` under `$env:LOCALAPPDATA\Blender`.

```powershell
& $blender -b --factory-startup --python tools/assets/concepts/blender_a5_outpost.py
& $blender -b --factory-startup --python tools/assets/concepts/blender_a6_gear.py
& $blender -b --factory-startup --python tools/assets/concepts/blender_a1_regions.py
python tools/assets/concepts/a4_map_art.py
python tools/assets/concepts/a8_ui_effects.py
python tools/audio/concepts/generate_a7_style_samples.py
python tools/assets/concepts/build_galleries.py --site <scratch folder outside the project>
```

The Blender scripts share `concept_scene.py`, which builds the scene, adds distance haze and imports GLBs. `psx_post.py` applies the 32-level, 4×4 Bayer-dither PSX filter to gallery images. `glyphs.py` holds the one glyph library that the A4 pictograms and A8 icons share.

### Verified results (24 November 2026)

- **A5:** 36 renders, no tracebacks.
- **A6:** 31 renders, no tracebacks.
- **A1:** 17 renders, no tracebacks. The second run moved the eye cameras back from the scale figure and added the forest canopy cut-away, which hid 39 crown and trunk objects per command view.
- **A4:** printed `A4 MAP ART OK` with 23 PNGs.
- **A8:** printed `A8 UI EFFECTS OK` with 22 files.
- **A7:** the worker's check printed `VERIFY OK` for 36 WAVs and the manifest. A second numeric check found every file mono 16-bit 22,050 Hz, peak-normalised to 0.89 and the listed length. Nobody has listened to the samples yet.
- **Galleries:** `build_galleries.py` printed `GALLERIES OK`. All six pages published as private pages.
- **Not run:** the Godot import and the Forward+ verifiers. Concept work exports nothing into `assets/`, so no GLB contract check applies yet. Run `& $godot --headless --editor --path . --import` in the worktree before the first blockout check.
- **Binary policy:** nothing has been committed under `assets/`. The capture sizes are in the [catalog](CATALOG.md#overhaul-concept-galleries) and total about 30 MB, all ignored by Git.

### Proposed gameplay requests

These requests follow from the owner's picks. They need code outside the asset folders, so the gameplay agent decides how to schedule them.

- **A7 random variants (O5–O10).** `SoundManager` should pick a random variant each time a cue plays. Exports will use `<cue>_a` and `<cue>_b` file names, and the shrine stingers use the same pattern.
- **A5 larger Sleeping Hut (O9).** The owner picked 1.35 scale for the Sleeping Hut, which gives a footprint radius of about 3.2 m. A larger hut changes its collider and navigation footprint, so the scale belongs in the O9 building contract.
- **A1 canopy cut-away (O8/O9), approved by the owner.** At command zoom the dense-forest crowns hide the ground completely. The style test hides crowns near the camera's line of sight and around the focus point, plus trunks on the camera half of that line. In the game this would need a shader fade or per-instance visibility driven by the camera.
- **A5 stock display (O4b), confirmed.** `BuildingEntity` shows the `Stock_Empty`, `Stock_Half`, and `Stock_Full` child nodes according to stored resources. Confirmed in O0 Step 5 contracts (directly under `outpost_stages.glb` root).
- **A6 per-zone armour (O5).** Tiers grow coverage, as the owner approved. The mixed sets assume armour is equipped per zone: head, torso, arms and legs. The current `ARMOR_DEFS` treat armour as one item. Stuck projectiles need a socket convention and a lifetime rule.
- **A4 zoom detail (O6).** The map concepts show more pictograms at closer zoom, in three levels. The World Map overlay would need per-category zoom thresholds.

## Overhaul blockout round 1

**Status: blockouts approved by the owner on 24 November 2026.** These blockouts follow the owner's concept picks in [round 1](#owner-verdicts-24-november-2026). Both the Phase O0 Step 5 contracts and the confirmed Step 6 Plain-Git binary size budget (`≤ 200 MB` hook ceiling / `≤ 100 MB` asset target, `≤ 1.5 MB` per 1.5 km heightmap tile) are now published in [README.md](README.md#overhaul-asset-contracts). The earlier blockout captures remain under `captures/galleries/`, which Git ignores; the work originated on local branch `overhaul-assets-concepts` in the `christ-fallow-assets` worktree.

### Galleries

| Batch | Gallery (private) | What it shows | Verdict |
| --- | --- | --- | --- |
| A5 Outpost | [Outpost Blockout](https://claude.ai/artifact/XwAdKwEdBA8EwUmDbL7CLy) | The stake ring and hide-tent post combined, collider, 4 damage stages, 3 stock levels, Sleeping Hut at 1.00, 1.20 and 1.35 scale, concept-to-blockout revision | Approved |
| A6 Combat gear | [Combat Gear Blockout](https://claude.ai/artifact/D7tNngRvsxw3QDnvVATENq) | Bold tier-3 sets on all 7 lineages in Attack and Walk, tier steps per material, snapped projectiles in Hit, Walk and Attack, rest-pose-to-rig revision | Approved |
| A1 Regional sets | [Region Kit Blockout](https://claude.ai/artifact/9UiMvpGupTgET9VsXwTnfT) | Valley kit (VB) and forest kit (FB), 3 variants per piece, both palettes in place, canopy cut-away before and after | Approved |
| A4 Map art | [Map Art Blockout](https://claude.ai/artifact/8edQXS8JdeVfghP5R1N2n1) | 1600 × 900 map, framed ochre stamps at 32, 24 and 16 px, seamless bark-cloth tile before and after, puff waypoint sprite sheet | Approved |
| A8 Interface and effects | [Interface Blockout](https://claude.ai/artifact/8AcU9Lf6FtQ1hZ9cX9g6LR) | Twin-bar readout in a 1600 × 900 HUD, stamp icon atlases at 64, 32 and 20 px, painted wound overlay atlas, puff smoke, R3 shrine and sparse lava sprite sheets | Approved |
| A7 Audio | [Audio Blockout](https://claude.ai/artifact/YBJX1258HRgF6aP69YQoJV) | 21 cues × variants A and B at 44.1 kHz, a random-variant player per cue, loudness table | Approved |

### Owner verdict (24 November 2026)

The owner reviewed all six blockout galleries and approved them as shown: "it all looks good". That approval covers the assumptions below, as they appear in the galleries. Two choices were not settled by it. The owner has since settled both:

- **Sleeping Hut size: 1.35 scale (A5-H3), picked by the owner on 24 November 2026.** That puts the hut's footprint radius at about 3.2 m, level with the Outpost.
- **A6 armour: skinned to the rig, picked by the owner on 24 November 2026.** Final armour bends with the body instead of staying as rigid pieces on each bone, which removes the gaps seen in the Hit clip.

### Assumptions shown in the galleries

- **A4 styles.** The owner picked both S1 and S2. The blockout uses charcoal (S1) for terrain linework and ochre stamps (S2) for pictograms. The frame shape stands for the place type.
- **A8 lava embers.** No density was picked. The blockout uses the sparse option (A8-L1).
- **A5 Sleeping Hut size.** The owner asked for "a bit bigger". The gallery offered 1.20 and 1.35 scale beside the current hut, and the owner picked 1.35.

### Commands

Run from the worktree root. Blender is the portable 4.5.16 build.

```powershell
$blender = Join-Path $env:LOCALAPPDATA 'Blender\blender-4.5.16-windows-x64\blender.exe'
& $blender -b --factory-startup --python tools/assets/blockouts/blender_a5_outpost_blockout.py
& $blender -b --factory-startup --python tools/assets/blockouts/blender_a6_gear_blockout.py
& $blender -b --factory-startup --python tools/assets/blockouts/blender_a1_kits_blockout.py
python tools/assets/blockouts/game_size_sheets.py
python tools/audio/concepts/generate_a7_blockout.py
python tools/assets/blockouts/build_blockout_galleries.py --site <scratch folder>
```

### Verified results (24 November 2026)

- **A5.** The script printed `A5 BLOCKOUT OK` after about 23 s. `outpost_blockout.glb` is 434,688 bytes. Its nodes are `Stage_Intact` (1,446 triangles), `Stage_Damaged` (1,270), `Stage_Critical` (870), `Stage_Rubble` (758), `Stock_Empty` (0), `Stock_Half` (84), `Stock_Full` (176) and `Collider-convcolonly` (44), with a `FactionTrim` material. The GLB has not been loaded in Godot.
- **A6.** The script printed `A6 BLOCKOUT OK` and wrote 16 renders. Every piece is joined per bone and parented to the shared 17-bone rig, and each lineage plays its own imported clip. Per-zone triangle counts are in `a6_gear_blockout_stats.json`; for example, plate tier 3 has 76 head, 376 torso, 336 arm and 296 leg triangles on the Crag-Born broad body. **Found:** in the Hit clip, the rigid torso pieces separate where the spine bends. Skinned finals would remove the gap.
- **A1.** The script printed `A1 BLOCKOUT OK`. The valley kit has 21 pieces and 1,728 triangles in a 149,752-byte GLB. The forest kit has 21 pieces and 1,878 triangles in a 146,352-byte GLB. Variants of one piece share its topology.
- **A4 and A8.** `game_size_sheets.py` printed `GAME SIZE SHEETS OK pictograms=57 icons=15 files=15`. File sizes and pixel sizes are in each folder's `sheet_stats.json`.
- **A7.** An OpenCode worker wrote `generate_a7_blockout.py`, which printed `A7 BLOCKOUT OK 42`. An independent check confirmed 42 mono, 16-bit, 44,100 Hz WAVs (14.0 MB) and 21 two-file cue groups. Every peak is at or below −1 dBFS, and the loops wrap seamlessly. 28 files meet their family loudness target within 0.6 dB. **Found:** 14 short transients (every slash and stab impact, `parry_a` and `stinger_bone_shrine_a`) reach the peak ceiling first. They sit 0.7–11.8 dB below the target and are scaled, not clipped. The manifest records their true levels. Nobody has listened to every file yet.
- **Galleries.** `build_blockout_galleries.py` printed `BLOCKOUT GALLERIES OK`. A local server check found no missing images on the A5 page, and the A7 random button played one variant. The published pages have not been checked in a signed-in browser.

### Capture sizes

| Folder | Size | Files |
| --- | --- | --- |
| `a5_outpost_blockout` | 2.2 MB | 1 GLB, 13 PNG, 1 JSON |
| `a6_gear_blockout` | 3.1 MB | 16 PNG, 1 JSON |
| `a1_region_blockout` | 1.9 MB | 2 GLB, 9 PNG, 1 JSON |
| `a4_map_blockout` | 2.7 MB | 12 PNG, 1 GIF, 2 JSON |
| `a8_ui_blockout` | 1.0 MB | 14 PNG, 3 GIF, 1 JSON |
| `a7_audio_blockout` | 14.0 MB | 42 WAV, 2 JSON |

### Proposed gameplay requests (new this round)

- **A6 skinned armour (O5), approved by the owner.** Rigid bone-attached pieces open gaps on deep bends, so final armour will be skinned to the 17-bone rig. That keeps the current character contract, but `CragBornTrial` would need to show or hide whole armour meshes per zone.
- **A7 per-cue gain (O5–O10).** Short transients can't reach their loudness target under the −1 dBFS ceiling. `SoundManager` could apply a per-cue gain from a table instead of relying on file loudness. **Superseded:** the gameplay agent moved the gain into `variant_groups.json` instead; see [Asset contracts](#asset-contracts).
- **A4 radar frames (O6).** At 16 px the framed stamps lose detail. The radar may need unframed stamps or frames alone.

### Asset contracts

**Status: published on `overhaul` and `overhaul-assets` (24 November 2026).** Phase O0 step 5 established the overhaul asset contracts (`docs/OVERHAUL_PLAN.md`, section "O0 step 5 — gameplay review of the draft asset contracts", merged into both `overhaul` and `overhaul-assets`), and O0 step 6 confirmed the Plain-Git binary size budget (`≤ 200 MB` hook ceiling / `≤ 100 MB` asset target, `≤ 1.5 MB` per 1.5 km heightmap tile). Automated validation is live in [verify_o0_contracts.py](overhaul/verify_o0_contracts.py) (`88/88 PASS` on Waves 6–7C). See the published specification in [Overhaul asset contracts](README.md#overhaul-asset-contracts).

- **Renamed.** Armour files and meshes use the code's spelling: `assets/models/gear/armor/armor_<material>_t<tier>_<zone>.glb`, mesh `Armor_<Zone>`. Each GLB carries the full 17-bone rest skeleton, which the game discards after binding. Optional `_<lineage>` fit variants cover bodies that clip, so the armour gallery must show every set on Goliath and Stalker.
- **Changed.** The proposed A7 per-cue gain request is withdrawn. Gain moves into `assets/audio/sfx/variant_groups.json` as `gain_db` per cue, clamped by the game to −12…+6 dB. The asset agent sets it during each loudness pass.
- **Added rules.** Contract nodes are direct children of the node named. Names are prefix-matched. Only faction-coloured parts may contain `trim`, `faction` or `banner`. Wildlife hit-zone markers are rigid, have at most 32 vertices and must not end in a `-col` suffix.

Final exports follow the published O0 Step 5 contracts and the confirmed Step 6 Plain-Git size budget (`assets/ ≤ 200 MB` hook ceiling, `≤ 100 MB` asset target, `≤ 1.5 MB` per 1.5 km heightmap tile).
