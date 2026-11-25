# Christ Fallow asset catalog

Use this catalog to find the current asset or locate the right home for a replacement. The game uses **lineage** for inherited body traits, **faction** for allegiance and trim color, and **role or class** for outfits, gear, and animations. A Goliath archer and Goliath woodcutter can share a body and use different kits.

## Lineage bodies

Foragers and adult Spearmen from all seven lineages, plus Cave-Kin nomads, use the [shared skinned lineup](#skinned-lineage-bodies-and-gear). The [base tribesman](../../assets/models/characters/tribesman_base.glb) supplies the opt-in player leader trial. Each row identifies a silhouette and its export directory under `assets/models/characters/lineages/`.

All seven lineages have all six bodies in production. [Production batches](OVERHAUL.md#production-batches)

| Stable lineage ID | Body cues to carry forward | Export directory |
| --- | --- | --- |
| `GOLIATH` | Tall barrel chest, heavy brow, broad shoulders, fur mantle | `goliath/` |
| `SWIFT_KIN` | Compact build, large head silhouette, pointed ears, spiky hair | `swift_kin/` |
| `STALKER` | Long limbs, narrow torso, swept ears and a hunter crest | `stalker/` |
| `CRAG_BORN` | Stocky shoulders, thick forearms, braids or beard | `crag_born/` |
| `ASH_WALKER` | Angular face, ash-grey skin, pale locks and ember markings | `ash_walker/` |
| `FEN_TIDAL` | Finned ears, dorsal crest, reed and shell accents | `fen_tidal/` |
| `CAVEMAN` | Hunched body, heavy jaw, shaggy pelt and bone ornaments | `caveman/` |

Store shared weapon, offhand, head, back, and armor assets under `assets/models/gear/` as they are approved. Store distinct humanoid enemy kits under `assets/models/characters/archetypes/`. Keep child proportions, adult variation, and faction tint compatible with each lineage body. The current rules and stat multipliers live in [GameData](../../scripts/core/game_data.gd).

## Live assets by type

[Standing-Stone Gate](../../assets/models/buildings/standing_stone_gate_stages.glb) is buildable under Defences and has separate pier collision and routing. [Gate review](README.md#standing-stone-gate)

[Flintmask Scout](../../assets/models/characters/archetypes/flintmask_scout.glb) spawns with nomadic packs and carries a [hooked club](../../assets/models/gear/flintmask_scout/hooked_club.glb). [Scout review](README.md#flintmask-scout)

[Campfire](../../assets/models/buildings/campfire_stages.glb), [Forager Lodge](../../assets/models/buildings/forager_lodge_stages.glb), and [Crafting Pit](../../assets/models/buildings/crafting_pit_stages.glb) use imported damage stages. [Settlement review](README.md#settlement-building-batches)

[Sacred Totem](../../assets/models/buildings/sacred_totem_stages.glb), [Healing Shack](../../assets/models/buildings/shaman_shack_stages.glb), [Weapon Rack](../../assets/models/buildings/weapon_rack_stages.glb), and [Barracks](../../assets/models/buildings/barracks_stages.glb) use imported damage stages. [Faith and warband review](README.md#settlement-building-batches)

[Crop Field](../../assets/models/buildings/crop_field_stages.glb) and [Animal Pen](../../assets/models/buildings/animal_pen_stages.glb) have imported stages and shared walkable ground. [Farm review](README.md#farm-structures-and-rider-review)

[River Fish Weir](../../assets/models/buildings/river_fish_weir_stages.glb) uses four imported stages and a rotated box footprint. Builders and Foragers work from the dry bank. [Weir export and review](README.md#river-fish-weir)

[Blood-Pit Arena](../../assets/models/buildings/arena_pit_stages.glb) has two open entrances, faction-painted bindings, and four brazier mounts in each standing stage. [Arena export and review](README.md#blood-pit-arena)

| Type | Current coverage | Where to work |
| --- | --- | --- |
| Humanoid kits | Leader, Spearman, Knife-Raider, Archer, Club Brute, Javelineer, Forager, Hunter, Woodcutter, Stoneknapper, Builder/Crafter, Shaman, Trainee, and Cave-Kin. Farmers share the Forager kit. Settled leaders pair their lineage silhouette with a faction crest and titled nameplate. | [Class and leader definitions](../../scripts/core/game_data.gd) and [HumanMeshBuilder](../../scripts/core/human_mesh_builder.gd) |
| Gear and tools | Spears, knives, bows, clubs, javelins, armor, shields, work tools, clothing and packs. Three tech tiers for crafted gear. | [Craft recipes](../../scripts/core/game_data.gd) and [gear mounts](../../scripts/core/human_mesh_builder.gd) |
| Buildings | Sixteen use imported four-stage models, including the River Fish Weir and Blood-Pit Arena. | [Sleeping Hut](../../assets/models/buildings/sleeping_hut_stages.glb), [Palisade](../../assets/models/buildings/palisade_wall_stages.glb), [Reed Granary](../../assets/models/buildings/storage_pit_stages.glb), and [Ridge Signal Tower](../../assets/models/buildings/watchtower_stages.glb), plus the buildings above. [Building definitions](../../scripts/core/game_data.gd) · [Loader and procedural meshes](../../scripts/core/world_mesh_builder.gd) |
| Wildlife | Deer, Tusked Boar, Slateback Boar, Dire Wolf, Sabertooth, Reedjaw, Woolly Mammoth, Giant Cave Bear, Embercrest Velociraptor, and Sandjaw Tyrannosaurus. | [Wildlife definitions](../../scripts/core/game_data.gd), [wildlife entity](../../scripts/entities/wildlife_entity.gd) and [WorldMeshBuilder](../../scripts/core/world_mesh_builder.gd) |
| Resources and landmarks | Trees, stone, flint, berry bushes, bone caves, valley terrain, river, Antler Beacons, and the Obsidian Cache. The World Map marks caves and fords from the same layout data as the terrain. | [WorldMeshBuilder](../../scripts/core/world_mesh_builder.gd), [world generation](../../scripts/systems/world_generator.gd), and [World Map](../../scripts/ui/world_map_overlay.gd) |
| Projectiles and effects | Arrow and javelin meshes, ranged release streaks, heavy-hit rings, hit flash, slash arcs, damage numbers, blood pools, smoke, and building debris. | [WorldMeshBuilder](../../scripts/core/world_mesh_builder.gd), [CombatVFX](../../scripts/core/combat_vfx.gd), [buildings](../../scripts/entities/building_entity.gd) |
| Presentation | Title backdrop and ambience, shared menu theme, HUD, optional World Map and radar shroud, launcher icon, and PSX shaders. | [Title backdrop](../../assets/ui/valley_dawn.png), [ambience](../../assets/ui/title_ambience.wav), [theme](../../scripts/ui/fallow_theme.gd), [HUD](../../scripts/ui/hud_controller.gd), [map fog](../../scripts/core/map_exploration.gd), [radar](../../scripts/ui/minimap_widget.gd), [icon](../../icon.svg), and [shaders](../../scripts/shaders/) |

Approved exports keep their existing model paths. New imports should follow the category directory, with a stable filename tied to the gameplay ID. The [asset pipeline](README.md) owns generation and preview. The [overhaul plan](OVERHAUL.md) owns sequencing and combat design.

[Building batches](OVERHAUL.md#building-batches) · [Wildlife batches](OVERHAUL.md#wildlife-batches) · [Pending integrations](../../docs/ROADMAP.md#slice-10c--staged-3d-assets--release-packaging)

## Skinned lineage bodies and gear

| Asset | GLBs |
| --- | --- |
| Shared-rig Crag-Born bodies | [Broad man](../../assets/models/characters/lineages/crag_born/crag_born_broad.glb), [cropped-hair man](../../assets/models/characters/lineages/crag_born/crag_born_cropped.glb), [braided woman](../../assets/models/characters/lineages/crag_born/crag_born_braided.glb), [twin-knot woman](../../assets/models/characters/lineages/crag_born/crag_born_twin_knots.glb), [boy](../../assets/models/characters/lineages/crag_born/crag_born_boy.glb), [girl](../../assets/models/characters/lineages/crag_born/crag_born_child.glb) |
| Shared-rig Goliath bodies | [Broad man](../../assets/models/characters/lineages/goliath/goliath_broad.glb), [crested man](../../assets/models/characters/lineages/goliath/goliath_cropped.glb), [braided woman](../../assets/models/characters/lineages/goliath/goliath_braided.glb), [high-knot woman](../../assets/models/characters/lineages/goliath/goliath_twin_knots.glb), [boy](../../assets/models/characters/lineages/goliath/goliath_boy.glb), [girl](../../assets/models/characters/lineages/goliath/goliath_child.glb) |
| Shared-rig Swift-Kin bodies | [Broad man](../../assets/models/characters/lineages/swift_kin/swift_kin_broad.glb), [swept-hair man](../../assets/models/characters/lineages/swift_kin/swift_kin_cropped.glb), [braided woman](../../assets/models/characters/lineages/swift_kin/swift_kin_braided.glb), [twin-knot woman](../../assets/models/characters/lineages/swift_kin/swift_kin_twin_knots.glb), [boy](../../assets/models/characters/lineages/swift_kin/swift_kin_boy.glb), [girl](../../assets/models/characters/lineages/swift_kin/swift_kin_child.glb) |
| Shared-rig Stalker bodies | [High-crest man](../../assets/models/characters/lineages/stalker/stalker_broad.glb), [swept-crest man](../../assets/models/characters/lineages/stalker/stalker_cropped.glb), [braided woman](../../assets/models/characters/lineages/stalker/stalker_braided.glb), [twin-knot woman](../../assets/models/characters/lineages/stalker/stalker_twin_knots.glb), [boy](../../assets/models/characters/lineages/stalker/stalker_boy.glb), [girl](../../assets/models/characters/lineages/stalker/stalker_child.glb) |
| Shared-rig Ash-Walker bodies | [Crested man](../../assets/models/characters/lineages/ash_walker/ash_walker_broad.glb), [side-swept man](../../assets/models/characters/lineages/ash_walker/ash_walker_cropped.glb), [braided woman](../../assets/models/characters/lineages/ash_walker/ash_walker_braided.glb), [paired-lock woman](../../assets/models/characters/lineages/ash_walker/ash_walker_twin_knots.glb), [boy](../../assets/models/characters/lineages/ash_walker/ash_walker_boy.glb), [girl](../../assets/models/characters/lineages/ash_walker/ash_walker_child.glb) |
| Shared-rig Fen-Tidal bodies | [Broad man](../../assets/models/characters/lineages/fen_tidal/fen_tidal_broad.glb), [swept-fin man](../../assets/models/characters/lineages/fen_tidal/fen_tidal_cropped.glb), [braided woman](../../assets/models/characters/lineages/fen_tidal/fen_tidal_braided.glb), [twin-braid woman](../../assets/models/characters/lineages/fen_tidal/fen_tidal_twin_knots.glb), [boy](../../assets/models/characters/lineages/fen_tidal/fen_tidal_boy.glb), [girl](../../assets/models/characters/lineages/fen_tidal/fen_tidal_child.glb) |
| Shared-rig Cave-Kin bodies | [Broad man](../../assets/models/characters/lineages/caveman/caveman_broad.glb), [cropped-mane man](../../assets/models/characters/lineages/caveman/caveman_cropped.glb), [braided woman](../../assets/models/characters/lineages/caveman/caveman_braided.glb), [short-mane woman](../../assets/models/characters/lineages/caveman/caveman_twin_knots.glb), [boy](../../assets/models/characters/lineages/caveman/caveman_boy.glb), [girl](../../assets/models/characters/lineages/caveman/caveman_child.glb) |
| Cave-Kin kit | [Bone club](../../assets/models/gear/caveman/bone_club.glb), [trophy pelt](../../assets/models/gear/caveman/trophy_pelt.glb) |
| Spearman kit | [Spear](../../assets/models/gear/spearman/spear.glb), [hide buckler](../../assets/models/gear/spearman/hide_buckler.glb), [bone guard](../../assets/models/gear/spearman/bone_guard.glb) |
| Forager kit | [Flint sickle](../../assets/models/gear/forager/flint_sickle.glb), [reed basket](../../assets/models/gear/forager/reed_basket.glb), [light workwear](../../assets/models/gear/forager/workwear.glb) |
| Combat kits | [Knife-Raider](../../assets/models/gear/knife_raider/) · [Archer](../../assets/models/gear/archer/) · [Club Brute](../../assets/models/gear/brute/) · [Javelineer](../../assets/models/gear/javelineer/) · [Shared attack clips](../../assets/models/characters/moves/combat.glb) |
| Workforce kits | [Hunter](../../assets/models/gear/hunter/) · [Woodcutter](../../assets/models/gear/lumberjack/) · [Stoneknapper](../../assets/models/gear/stoneknapper/) · [Builder/Crafter](../../assets/models/gear/builder_crafter/) · [Shaman](../../assets/models/gear/shaman/) · [Trainee](../../assets/models/gear/trainee/) · [Shaman cast](../../assets/models/characters/moves/specialist.glb) |
| Leader kit | [Bone crown and regalia](../../assets/models/gear/leader/) · [Leader cleave](../../assets/models/characters/moves/leader.glb) |

[Gameplay-zoom comparison](previews/crag-born-comparison.png) · [Launch, regenerate, and verify](README.md#crag-born-pilot)

## Valley scenery and wildlife

| Asset | Use |
| --- | --- |
| [Wind-bent pine](../../assets/models/environment/windbent_pine.glb) | Harvestable `TREE` |
| [Moss limestone](../../assets/models/environment/moss_limestone.glb) | Harvestable `STONE` |
| [Berry thicket](../../assets/models/environment/berry_thicket.glb) | Harvestable `BERRY_BUSH` |
| [Riverbank reeds](../../assets/models/environment/riverbank_reeds.glb) | Decorative beds along both riverbanks |
| [Antler Beacon](../../assets/models/environment/antler_beacon.glb) | Two solid waymarks on dry ground by a northern ford in the expanded valley |
| [Obsidian Cache](../../assets/models/environment/obsidian_cache.glb) | One-use 16 Flint reward on the northwestern bone-cave approach |
| [Tusked Boar](../../assets/models/wildlife/tusked_boar.glb) | Existing `BOAR` population with an articulated chomp and tusk lift |
| [Sabertooth](../../assets/models/wildlife/sabertooth.glb) | Existing `SABERTOOTH` population with an articulated jaw snap |
| [Slateback Boar](../../assets/models/wildlife/slateback_boar.glb) | `SLATEBACK_BOAR` uses an armored hide and retaliates when struck |
| [Reedjaw](../../assets/models/wildlife/reedjaw.glb) | `REEDJAW` hunts near the river and telegraphs a short-range bite |
| [Deer](../../assets/models/wildlife/deer.glb) | `DEER` has antlers, bounding flight, and taming and herd support |
| [Dire Wolf](../../assets/models/wildlife/dire_wolf.glb) | `WOLF` uses a pursuit gait and a skinned bite |
| [Woolly Mammoth](../../assets/models/wildlife/mammoth.glb) | `MAMMOTH` roams until provoked and uses an animated area stomp |
| [Giant Cave Bear](../../assets/models/wildlife/cave_bear.glb) | `CAVE_BEAR` pursues intruders and uses an animated area swipe |
| [Embercrest Velociraptor](../../assets/models/wildlife/velociraptor_embercrest.glb) | `EMBERCREST_RAPTOR` inhabits the northeast of the expanded valley and uses a telegraphed frontal `Pounce` |
| [Sandjaw Tyrannosaurus](../../assets/models/wildlife/tyrannosaurus_sandjaw.glb) | `SANDJAW_TYRANNOSAURUS` is the Tier V Blood-Pit Arena opponent, with a directional `Bite` and separate head and body hit volumes |

[Scenery and bite poses](previews/valley-assets.png) · [Regenerate and verify](README.md#valley-scenery-and-wildlife)

## Reviewed samples

These models live under [the examples directory](examples/README.md) and can be regenerated by [the example generator](examples/generate_examples.py).

| Category | GLBs | Review |
| --- | --- | --- |
| `buildings/` | [Ridge Signal Tower](examples/models/buildings/ridge_signal_tower.glb), [Standing-Stone Gate](examples/models/buildings/standing_stone_gate.glb), [Reed Granary](examples/models/buildings/reed_granary.glb) | [Four-stage sheet](examples/previews/destruction-stages.png) |
| `characters/archetypes/` | [Flintmask Scout](examples/models/characters/archetypes/flintmask_scout.glb) | [Idle and Walk sheet](examples/previews/enemy-concepts.png) |
| `wildlife/` | [Slateback Boar](examples/models/wildlife/slateback_boar.glb), [Reedjaw](examples/models/wildlife/reedjaw.glb) | [Idle and Walk sheet](examples/previews/enemy-concepts.png) |
| `wildcard/` | [Six GLBs and proposed uses](examples/WILDCARD.md) | [Gameplay-scale sheet](examples/previews/wildcard-gameplay.png) · [Close views](examples/previews/wildcard-close.png) |
| `dinosaurs/` | [Eighteen rigged GLBs and animation list](examples/DINOSAURS.md) | [Shared-scale comparison](examples/previews/dinosaurs-scale.png) · [First nine variants](examples/previews/dinosaurs-variants-1.png) · [Second nine variants](examples/previews/dinosaurs-variants-2.png) |

## Overhaul concept galleries

**Concepts reviewed on 24 November 2026; the picks are in [OVERHAUL.md](OVERHAUL.md#owner-verdicts-24-november-2026).** These are concept images and style sketches for the overhaul batches in the [asset brief](OVERHAUL_ASSET_BRIEF.md). Nothing here is in `assets/`, and no GLB, texture or WAV has been exported. Source captures sit under `captures/galleries/` (Git ignores this folder). Generators live in `tools/assets/concepts/` and `tools/audio/concepts/`. The commands and checks are in [OVERHAUL.md](OVERHAUL.md#overhaul-concept-round-1).

| Batch | Gallery (private) | Alternatives | Capture size |
| --- | --- | --- | --- |
| A4 Map art | [Map Art Concepts](https://claude.ai/artifact/SmETiZk3Cf7UTpVJ4FBnv7) | 4 hide surfaces, 3 pictogram styles, 57 pictograms (53 map marks including state variants, and 4 tribe marks), 3 zoom levels, fog states, 3 smoke columns | 9.8 MB, 23 PNG |
| A5 Outpost | [Outpost Concepts](https://claude.ai/artifact/ALzQQ2PdJFZFZXCQkX56zj) | 4 directions × 4 damage stages × 3 stock levels | 4.3 MB, 36 PNG |
| A6 Combat gear | [Combat Gear Concepts](https://claude.ai/artifact/L2qMYkHrHXz8XRdxDWY6p2) | Wrapped or bold × 3 materials × 3 tiers, 2 mixed sets, 3 stuck-projectile treatments | 4.1 MB, 31 PNG |
| A7 Audio | [Audio Style Samples](https://claude.ai/artifact/NbVzJjzJfncpPAVHRBNGvV) | Styles A and B across 9 families | 6.9 MB, 36 WAV |
| A8 Interface and effects | [Interface and Effects Concepts](https://claude.ai/artifact/2KuJDZm5jRTj2S87ymGz8L) | 3 icon styles, 3 chieftain readouts, 2 wound-mask treatments, 3 smoke columns, 3 shrine effects, 2 lava densities | 1.8 MB, 22 files |
| A1 Regional sets (style test) | [Region Style Tests](https://claude.ai/artifact/TBp9ND9g5JypM4kKD7yEpH) | Valley and dense forest, 3 palettes each, atmosphere on and off, kit lineups, canopy cut-away | 3.0 MB, 17 PNG |

## Overhaul blockout galleries

**Blockouts approved by the owner on 24 November 2026; O0 Step 5 contracts and the Step 6 Plain-Git size budget (`≤ 200 MB` hook ceiling / `≤ 100 MB` asset target, `≤ 1.5 MB` per 1.5 km heightmap tile) are now published in [README.md](README.md#overhaul-asset-contracts).** They follow the concept picks above. Nothing is in `assets/` yet. The blockout GLBs, sheets and WAVs sit under `captures/galleries/`, which Git ignores. Generators live in `tools/assets/blockouts/` and `tools/audio/concepts/generate_a7_blockout.py`. The commands, checks and findings are in [OVERHAUL.md](OVERHAUL.md#overhaul-blockout-round-1).

| Batch | Gallery (private) | Blockout output | Capture size |
| --- | --- | --- | --- |
| A5 Outpost | [Outpost Blockout](https://claude.ai/artifact/XwAdKwEdBA8EwUmDbL7CLy) | `outpost_blockout.glb` (434,688 bytes) with 4 stages, 3 stock nodes and a collider | 2.2 MB |
| A6 Combat gear | [Combat Gear Blockout](https://claude.ai/artifact/D7tNngRvsxw3QDnvVATENq) | Bone-bound armour on 7 lineages, renders only | 3.1 MB |
| A1 Regional sets | [Region Kit Blockout](https://claude.ai/artifact/9UiMvpGupTgET9VsXwTnfT) | `valley_kit_blockout.glb` and `forest_kit_blockout.glb`, 21 pieces each | 1.9 MB |
| A4 Map art | [Map Art Blockout](https://claude.ai/artifact/8edQXS8JdeVfghP5R1N2n1) | Bark-cloth tile at 512 and 256 px, pictogram atlases at 32, 24 and 16 px, waypoint sheet | 2.7 MB |
| A8 Interface and effects | [Interface Blockout](https://claude.ai/artifact/8AcU9Lf6FtQ1hZ9cX9g6LR) | Icon atlases at 64, 32 and 20 px, wound overlay atlas, 3 effect sheets | 1.0 MB |
| A7 Audio | [Audio Blockout](https://claude.ai/artifact/YBJX1258HRgF6aP69YQoJV) | 42 WAVs at 44.1 kHz, 21 cues × 2 variants | 14.0 MB |

## Overhaul O0-aligned staged catalog (Waves 6–7C)

**Status: 88/88 Owner Approved on 24 November 2026 (`13.31 MB` in `captures/galleries/ga-wave6-o0-contracts/glbs/`, `0 B` added to tracked `assets/`).** Validated by [verify_o0_contracts.py](overhaul/verify_o0_contracts.py) (`88/88 PASS`, `0` failures) and imported in isolated Godot 4.3 (`exit=0`, `88/88`, `0` error lines). See [OVERHAUL.md](OVERHAUL.md#overhaul-asset-batches-waves-17c--owner-approved-o0-aligned) for generator commands.

| Owned Batch | Count | Staged Scope & Contract Verification |
| --- | ---: | --- |
| **A2 Landmarks & Shrines** | 28 | `6` shrines/ritual sites (`State_*`, cumulative `TierMark_1..3`, `Interact`, `FX_Activate`, split colliders), `4` monumental Bone Caves (`Stage_Main`, `CavePortalAnchor`, `InnerVoidOccluder`, `Interact`, 4 split colliders), `8` Signature Landmarks, `2` Anchors (`Antler Beacon`, `Obsidian Cache`), `8` Category Landmarks |
| **A1 World, Rocks & Harvestables** | 14 | Flat 5-band volcanic strata `landmark_volcano_massif.glb` (`0` embedded textures), `3` World Features (`world_shallows_ford`, `world_waterfall_cascade`, `world_lava_caldera`), `8` Regional Rock Outcrops (`220` tris), compact `windbent_pine.glb` (`204` tris), new `flint_outcrop.glb` (`192` tris). Existing live `berry_thicket.glb`, `moss_limestone.glb`, and `riverbank_reeds.glb` remain untouched in `assets/models/environment/` per owner verdict |
| **A3 Skinned Creatures (`25/25` O0 Ready)** | 25 | `15` new (`7` Apex + `8` Wildlife) + `10` upgraded existing live wildlife/apex GLBs (`cave_bear`, `deer`, `dire_wolf`, `mammoth`, `reedjaw`, `sabertooth`, `slateback_boar`, `tusked_boar`, `tyrannosaurus_sandjaw`, `velociraptor_embercrest`), all keeping published bone names/attack clips while adding rigid bone-parented `HitZone_*` (`8` verts, no `-col`) and full clip coverage |
| **O9 Buildings (`16/16`) & Plinths (`5`)** | 21 | All `16` live non-Outpost building families (`14` handcrafted 6-lineage PSX kits including `1.35×` Sleeping Hut + `2` tight-budget `arena_pit`/`crop_field`) + `5` dry-stone plinths, preserving live anchors (`CampfireLight`/`FlameMesh`, `ArenaBrazierMount`, `ShamanLight`, `ArrowOrigin`, split gate piers) |

## O13 Step 1 — Caveman Voices (Gallery GA-V — Owner Approved)

**Status: Owner Approved (24 Nov 2026, all 13 takes kept; `500.1 KB`, integrated in `overhaul` `32ab6c1` and [variant_groups.json](../../assets/audio/sfx/variant_groups.json) · [Gallery GA-V](../../captures/galleries/ga-v/index.html)).** Generated deterministically by [generate_caveman_voices.py](../audio/generate_caveman_voices.py) (mono, 16-bit, 44,100 Hz WAV; all `< 1.0 s`, peak `≤ -1.59 dBFS`, RMS `-16.0 dBFS`, `gain_db = 0.0`).

| Cue | Variants | Duration Range | Files |
| --- | --- | --- | --- |
| `voice_interact` | 4 "uga" + 4 "booga" takes | `0.42–0.64 s` | [voice_uga_a.wav](../../assets/audio/sfx/voice_uga_a.wav) · [b](../../assets/audio/sfx/voice_uga_b.wav) · [c](../../assets/audio/sfx/voice_uga_c.wav) · [d](../../assets/audio/sfx/voice_uga_d.wav) · [voice_booga_a.wav](../../assets/audio/sfx/voice_booga_a.wav) · [b](../../assets/audio/sfx/voice_booga_b.wav) · [c](../../assets/audio/sfx/voice_booga_c.wav) · [d](../../assets/audio/sfx/voice_booga_d.wav) |
| `voice_hit` | 5 pain grunts | `0.26–0.42 s` | [voice_grunt_a.wav](../../assets/audio/sfx/voice_grunt_a.wav) · [b](../../assets/audio/sfx/voice_grunt_b.wav) · [c](../../assets/audio/sfx/voice_grunt_c.wav) · [d](../../assets/audio/sfx/voice_grunt_d.wav) · [e](../../assets/audio/sfx/voice_grunt_e.wav) |

## Wave 8A–8D Staged Additions (Gallery GA-Wave8 — Owner Approved 25 Nov 2026)

**Status: Owner Approved (25 Nov 2026) — `57/57` O0-validated GLBs (`0.69 MB`) + `20` audio files (`1.66 MB`) staged in [Gallery GA-Wave8](../../captures/galleries/ga-wave8/index.html); `0 B` added to tracked `assets/` pending phased O4b/O5/O7/O10 promotion.** Isolated Godot 4.3 `--import` passed `77/77` with `0` errors.

| Sub-Wave | Count | Staged Scope & Contract Verification |
| --- | ---: | --- |
| **8A Flora & Signature Resources** | 21 | `5` Crown Ridges resources (`resource_river_clay`, `resource_heartwood`, `resource_red_ochre`, `resource_chert`, `resource_bog_iron`, `≤ 250` tris) + `16` biome flora (`2` per region; `flora_forest_canopy_giant` splits `Base_Trunk` + `Canopy_Crown`) |
| **8B Tribesman Variations & Kits** | 18 | `9` modular `Head`/`Chest` props (`elder_beard`, `shaman_antlers`, `war_mask`, `rank2..5`, `arena_laurel`, `wound_sling`) + `9` role/O4b kits (`farmer_*`, `herder_*`, `porter_pack_{wood,stone,food}`, `scout_cloak`, `warband_banner`) |
| **8C Totems, Micro-POIs & Clutter** | 18 | `6` lineage border totems (`FactionTrim` + `Collider-convcolonly`) + `6` roadside micro-POIs (`Interact` on `poi_petroglyph_slab`) + `6` camp clutter props (`FX_Ember` + `CampfireLight` on `clutter_camp_brazier`) |
| **8D Extra Voices & OGG Loops** | 20 | `10` new voice WAVs (`voice_rally_a..c`, `voice_cheer_a..d`, `voice_tired_a..c`, `< 1 s`) + `10` seamless 44.1 kHz stereo 128 kbps `.ogg` loops (`8` Crown Ridges regions + `lava` + `waterfall`) |

## Wave 9A–9D Staged Combat Pack (Gallery GA-Wave9 — Owner Approved 25 Nov 2026)

**Status: Owner Approved (25 Nov 2026) — `39/39` O0-validated GLBs (`1.09 MB`) + `10` 2D sRGB PNGs + `32` mono combat WAVs staged in [Gallery GA-Wave9](../../captures/galleries/ga-wave9/index.html); `0 B` added to tracked `assets/` pending O5 promotion.** Isolated Godot 4.3 `--import` passed `81/81` with `0` errors.

| Sub-Wave | Count | Staged Scope & Contract Verification |
| --- | ---: | --- |
| **9A Skinned Armour & Projectiles** | 38 | `36` skinned zone armour GLBs (`armor_{padded,layered,plate}_t{1..3}_{head,torso,arms,legs}.glb`, 17-bone `TribesmanArmature`, 0 animations, Tier 3 `FactionTrim`) + `2` rigid snapped projectiles (`stuck_arrow_snapped.glb`, `stuck_javelin_snapped.glb`, buried `-Z` tip / protruding `+Z` shaft) |
| **9B O5 Combat & Carry Clips** | 1 | `moves_o5_combat.glb` (`986` tris, `232.1 KB`) with `9` calibrated NLA clips (`SlashLeft`, `SlashRight`, `OverheadChop`, `ForwardThrust`, `GuardHold-loop`, `ParryRecoil`, `Stagger`, `ExhaustedIdle-loop`, `CarryHeavyWalk-loop`) |
| **9C A8 Wounds, UI Icons & VFX** | 10 | `wound_overlays_64px_atlas.png` + index (`24` decals across `skin`/`fur`/`scale`/`hide` × `reduced`/`full`), `combat_icons_{64,32,20}px_atlas.png` + index (ochre stamp), `3` VFX sheets (`fx_waypoint_smoke`, `fx_shrine_activate`, `fx_lava_embers`) + `3` `*_reduced_motion.png` stills |
| **9D A7 Combat Sound Effects** | 32 | `32` mono 16-bit 44,100 Hz WAVs (`16` cues × `_a`/`_b`, peak `<= -1.0 dBFS`, `-55.9/-75.1 dB` loop seam on `breath_exhausted_{a,b}`) + combined `variant_groups_o5_preview.json` |

## Wave 10A–10D Staged Final Completion Pack (Gallery GA-Wave10 — Pending Owner Review)

**Status: Pending Owner Review — `outpost_stages.glb` (`1/1` PASS, `362.5 KB`) + `7` A4 Map Art PNGs + `28` World/Creature WAV & OGG files + `8` Pre-Dressing G3 Mood Boards staged in [Gallery GA-Wave10](../../captures/galleries/ga-wave10/index.html); `0 B` added to tracked `assets/`.** Isolated Godot 4.3 `--import` passed `36/36` with `0` errors. See [PROMOTION_HANDOFF.md](PROMOTION_HANDOFF.md) for phased integration mapping across `VS`, `O4–O10`.

| Sub-Wave | Count | Staged Scope & Contract Verification |
| --- | ---: | --- |
| **10A O0/O9 Outpost (`A5`)** | 1 | `outpost_stages.glb` (`528/1484` tris): 4 stages + 6 handcrafted `Dress_<Lineage>_Kit` + `FX_Smoke_1`/`FX_Ember_1` + root `Stock_Empty`, `Stock_Half`, `Stock_Full` |
| **10B A4 Map & Radar Art Pack** | 7 | `barkcloth_tile_{512,256}.png`, `map_pictograms_{32,24,16}px_atlas.png` + `map_pictograms_index.json`, `map_compass_rose_128.png`, `radar_bezel_256.png` |
| **10C A7 World Audio & Music** | 28 | `24` mono 16-bit 44,100 Hz WAVs (`6` Shrine/Prog + `6` Wildlife/Apex cues × `_a`/`_b`) + `4` stereo 16.0 s `.ogg` music loops + `variant_groups_full_preview.json` |
| **10D G3 Region Mood Boards** | 8 | `8` pre-dressing 3D diorama reference renders (`1` per Crown Ridges biome) using approved Waves 6–8 GLBs + O9 lineage buildings |

