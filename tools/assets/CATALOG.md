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

[Stone Gate](../../assets/models/buildings/building_standing_stone_gate_o9_stages.glb) is buildable under Defences and has separate pier collision and routing. [Gate review](README.md#standing-stone-gate)

[Flintmask Scout](../../assets/models/characters/archetypes/flintmask_scout.glb) spawns with nomadic packs and carries a [hooked club](../../assets/models/gear/flintmask_scout/hooked_club.glb). [Scout review](README.md#flintmask-scout)

[Campfire](../../assets/models/buildings/campfire_stages.glb), [Forager Lodge](../../assets/models/buildings/building_forager_lodge_o9_stages.glb), and [Crafting Pit](../../assets/models/buildings/building_crafting_pit_o9_stages.glb) use imported damage stages. [Settlement review](README.md#settlement-building-batches)

[Sacred Totem](../../assets/models/buildings/building_sacred_totem_o9_stages.glb), [Healing Shack](../../assets/models/buildings/building_shaman_shack_o9_stages.glb), [Gear Rack](../../assets/models/buildings/building_weapon_rack_o9_stages.glb), and [Training Hall](../../assets/models/buildings/building_barracks_o9_stages.glb) use imported damage stages. [Faith and warband review](README.md#settlement-building-batches)

[Crop Field](../../assets/models/buildings/building_crop_field_o9_stages.glb) and [Animal Pen](../../assets/models/buildings/building_animal_pen_o9_stages.glb) have imported stages and shared walkable ground. [Farm review](README.md#farm-structures-and-rider-review)

[River Fish Weir](../../assets/models/buildings/building_river_fish_weir_o9_stages.glb) uses four imported stages and a rotated box footprint. Builders and Foragers work from the dry bank. [Weir export and review](README.md#river-fish-weir)

[Trial Arena](../../assets/models/buildings/building_arena_pit_o9_stages.glb) has two open entrances, faction-painted bindings, and four brazier mounts in each standing stage. [Arena export and review](README.md#trial-arena)

[Sky Roost](../../assets/models/buildings/building_sky_roost_o9_stages.glb) is the eighteenth O9 building family, with four damage stages, six full-height lineage dressing kits, `Perch_0..3` markers, `FX_Smoke_1`/`FX_Ember_1`, and `Collider-convcolonly`. [O11 generator](overhaul/gen_o11_mounts_and_roost.py). The [Roost feed trough](../../assets/models/environment/settlement/feed_trough.glb) uses 132 triangles when filled. The [shared water bucket](../../assets/models/environment/settlement/pen_water_bucket.glb) uses 340 when filled.

| Type | Current coverage | Where to work |
| --- | --- | --- |
| Humanoid kits | Leader, Spearman, Knife-Raider, Archer, Club Brute, Javelineer, Forager, Hunter, Woodcutter, Stoneknapper, Builder/Crafter, Shaman, Trainee, and Cave-Kin. Farmers share the Forager kit. Settled leaders pair their lineage silhouette with a faction crest and titled nameplate. | [Class and leader definitions](../../scripts/core/game_data.gd) and [HumanMeshBuilder](../../scripts/core/human_mesh_builder.gd) |
| Gear and tools | Spears, knives, bows, clubs, javelins, armor, shields, work tools, clothing and packs. Three tech tiers for crafted gear. | [Craft recipes](../../scripts/core/game_data.gd) and [gear mounts](../../scripts/core/human_mesh_builder.gd) |
| Buildings | Nineteen use imported four-stage models, including the [Weapon Bench](../../assets/models/buildings/building_weapon_bench_o9_stages.glb), including the [Outpost](../../assets/models/buildings/outpost_stages.glb), River Fish Weir, Trial Arena, and 6-lineage Sky Roost. | [Sleeping Hut](../../assets/models/buildings/building_sleeping_hut_o9_stages.glb), [Palisade](../../assets/models/buildings/building_palisade_wall_o9_stages.glb), [Storage Mound](../../assets/models/buildings/building_storage_pit_o9_stages.glb), [Watchtower](../../assets/models/buildings/building_watchtower_o9_stages.glb), and [Sky Roost](../../assets/models/buildings/building_sky_roost_o9_stages.glb), plus the buildings above. [Building definitions](../../scripts/core/game_data.gd) · [Loader and procedural meshes](../../scripts/core/world_mesh_builder.gd) |
| Wildlife | Deer, Tusked Boar, Slateback Boar, Dire Wolf, Sabertooth, Reedjaw, Woolly Mammoth, Giant Cave Bear, Triceratops (Ochrefrill, Redshield, Ironfrill regional palettes), Azhdarchid Pterosaur, Teratorn, Embercrest Velociraptor, and Sandjaw Tyrannosaurus. | [Wildlife definitions](../../scripts/core/game_data.gd), [wildlife entity](../../scripts/entities/wildlife_entity.gd) and [WorldMeshBuilder](../../scripts/core/world_mesh_builder.gd) |
| Resources and landmarks | Trees, stone, flint, berry bushes, bone caves, valley terrain, river, Antler Beacons, and the Obsidian Cache. The World Map marks caves and fords from the same layout data as the terrain. | [WorldMeshBuilder](../../scripts/core/world_mesh_builder.gd), [world generation](../../scripts/systems/world_generator.gd), and [World Map](../../scripts/ui/world_map_overlay.gd) |
| Projectiles and effects | Arrow and javelin meshes, ranged release streaks, heavy-hit rings, hit flash, slash arcs, damage numbers, blood pools, smoke, and building debris. | [WorldMeshBuilder](../../scripts/core/world_mesh_builder.gd), [CombatVFX](../../scripts/core/combat_vfx.gd), [buildings](../../scripts/entities/building_entity.gd) |
| Presentation | Title backdrop and ambience, shared menu theme, HUD, optional World Map and radar shroud, launcher icon, and PSX shaders. | [Title art](../../assets/ui/title_mammoth.png), [ambience](../../assets/ui/title_ambience.wav), [theme](../../scripts/ui/fallow_theme.gd), [HUD](../../scripts/ui/hud_controller.gd), [map fog](../../scripts/core/map_exploration.gd), [radar](../../scripts/ui/minimap_widget.gd), [icon](../../icon.svg), and [shaders](../../scripts/shaders) |

Approved exports keep their existing model paths. New imports should follow the category directory, with a stable filename tied to the gameplay ID. The [asset pipeline](README.md) owns generation and preview. The [overhaul plan](OVERHAUL.md) owns sequencing and combat design.

[Building batches](OVERHAUL.md#building-batches) · [Wildlife batches](OVERHAUL.md#wildlife-batches) · [Pending integrations](../../docs/archive/pre-v1/ROADMAP.md#slice-10c--staged-3d-assets--release-packaging)

## Festival props

| Pack | Approved catalogue names |
| --- | --- |
| [Shared](../../assets/models/props/festivals/shared.glb) | Painted Banner, Shell Garland, Hearth Brazier |
| [Bones](../../assets/models/props/festivals/bones.glb) | Ancestor Post, Bone Cairn, Incense Bowl |
| [Harvest](../../assets/models/props/festivals/harvest.glb) | Feast Tray, Harvest Baskets, Grain Bundle |
| [Winter](../../assets/models/props/festivals/winter.glb) | Fir Boughs, Vigil Candles, Antler Chimes |

The generator's `--props-out` option writes the four packs to a review directory. The game loads the original module names as scene keys. [Festival generator](generate_festival_kits.py) · [Batch 6 review](../../docs/design/SETTLEMENT_ASSET_OVERHAUL.md#batch-6-festivals-and-camp-review)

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
| Shared-rig Peaksmen bodies (Job 12) | [Broad man](../../assets/models/characters/lineages/peaksmen/peaksmen_broad.glb), [crested man](../../assets/models/characters/lineages/peaksmen/peaksmen_cropped.glb), [braided woman](../../assets/models/characters/lineages/peaksmen/peaksmen_braided.glb), [fur-knot woman](../../assets/models/characters/lineages/peaksmen/peaksmen_twin_knots.glb), [boy](../../assets/models/characters/lineages/peaksmen/peaksmen_boy.glb), [girl](../../assets/models/characters/lineages/peaksmen/peaksmen_child.glb): tall and upright, slate hair with frost streaks, fur headbands and ruffs. [Fringe](../../assets/models/gear/curated/peaksmen_fringe.glb) recolours the Crag-Born fringe. [Generator](generate_peaksmen.py) · [Review](../../docs/reviews/JOB_12_PEAKSMEN_LOOK_REVIEW.md) |
| Tribal uniform (Job 10, approach B) | [Man](../../assets/models/characters/uniform/tribal_tunic_man.glb), [woman](../../assets/models/characters/uniform/tribal_tunic_woman.glb): a skinned tunic, belt and kilt overlay, 160 triangles each. [Generator](generate_tribal_uniform.py) · [Review](../../docs/reviews/JOB_10_UNIFORM_SPIKE_REVIEW.md) |
| Cave-Kin kit | [Bone club](../../assets/models/gear/caveman/bone_club.glb), [trophy pelt](../../assets/models/gear/caveman/trophy_pelt.glb) |
| Spearman kit | [Spear](../../assets/models/gear/spearman/spear.glb), [hide buckler](../../assets/models/gear/spearman/hide_buckler.glb), [bone guard](../../assets/models/gear/spearman/bone_guard.glb) |
| Forager kit | [Flint sickle](../../assets/models/gear/forager/flint_sickle.glb), [reed basket](../../assets/models/gear/forager/reed_basket.glb), [light workwear](../../assets/models/gear/forager/workwear.glb) |
| Combat kits | [Knife-Raider](../../assets/models/gear/knife_raider) · [Archer](../../assets/models/gear/archer) · [Club Brute](../../assets/models/gear/brute) · [Javelineer](../../assets/models/gear/javelineer) · [Shared attack clips](../../assets/models/characters/moves/combat.glb) |
| Workforce kits | [Hunter](../../assets/models/gear/hunter) · [Woodcutter](../../assets/models/gear/lumberjack) · [Stoneknapper](../../assets/models/gear/stoneknapper) · [Builder/Crafter](../../assets/models/gear/builder_crafter) · [Shaman](../../assets/models/gear/shaman) · [Trainee](../../assets/models/gear/trainee) · [Shaman cast](../../assets/models/characters/moves/specialist.glb) |
| Leader kit | [Bone crown and regalia](../../assets/models/gear/leader) · [Leader cleave](../../assets/models/characters/moves/leader.glb) |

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
| [Embercrest Velociraptor](../../assets/models/wildlife/velociraptor_embercrest.glb) | `EMBERCREST_RAPTOR` inhabits the Embercrest Badlands lair and uses a telegraphed frontal `Pounce` |
| [Sandjaw Tyrannosaurus](../../assets/models/wildlife/tyrannosaurus_sandjaw.glb) | `SANDJAW_TYRANNOSAURUS` is the Tier V Trial Arena opponent, with a directional `Bite` and separate head and body hit volumes |
| [Triceratops (Ochrefrill)](../../assets/models/wildlife/triceratops_ochrefrill.glb) | `TRICERATOPS` articulated quadruped mount (`home`/`forest`/`shore`/`marsh`/default) with 6 clips (`HeadCharge`), `Seat`, and 6 bone-parented hit zones |
| [Triceratops (Redshield)](../../assets/models/wildlife/triceratops_redshield.glb) | Regional `TRICERATOPS` terracotta-frill variant in `badlands` and `canyon` |
| [Triceratops (Ironfrill)](../../assets/models/wildlife/triceratops_ironfrill.glb) | Regional `TRICERATOPS` basalt-grey variant in `ridge` and `peaks` |
| [Azhdarchid Pterosaur](../../assets/models/wildlife/azhdarchid.glb) | Level 14 chieftain flyer (`AZHDARCHID`) with 5.6 m spread-wing soaring rig, 10 clips (`TakeOff`/`Flap`/`Glide`/`Bank`/`Land`), `Seat`, `FpEye`, and 4 rigid hit zones |
| [Teratorn](../../assets/models/wildlife/teratorn.glb) | Level 13 flyer and scout bird (`TERATORN`) with 3.9 m condor wings, 5 splayed primaries, 10 clips, `Seat`, head-visible `FpEye`, and 4 rigid hit zones |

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

## Round 1/2 regional ambience and village polish

- `assets/audio/ambience/` contains the eight Crown Ridges beds. Crown Peaks, Reedwater Shore and Siltfen Marsh use a 35 ms stereo overlap with short endpoint tapers. `assets/audio/sfx/variant_groups.json` mixes the shipped sounds with 72 agent-prefixed Round 1 one-shots.
- `assets/ui/portraits/` pairs regional kits with age-aware portrait suffixes. `09-peaksmen/` holds the five Peaksmen age portraits, rendered by `generate_peaksmen.py --portraits`. `elder_frame.png` is the UI projection of the carved Elder Portrait Frame.
- `assets/models/characters/regional/curated/` contains eight kit families in child, man and woman variants. The bodies use the shipped base motion library. `assets/models/gear/curated/` contains the seven Fringe overlays, elder accessories and the two play props.
- `assets/models/characters/moves/village/` contains 18 individually extracted animation resources. Job 12 added `emote_gesticulate`, `lounge_recline`, `forage_squat` and `scan_horizon` for wild band idles, baked by `generate_peaksmen.py --clips` and extracted by `scripts/tools/extract_village_clips.gd`. The two Child Play takes are matched to the hide ball and rag doll.
- `assets/models/gear/archer/bow_draw.glb` keeps the shipped grip and limbs. The world rig and first-person viewmodel animate the string and share the shipped arrow's nock and tip anchors.

## Round 1/2 seasons, terrain, settlement and equipment

- `assets/models/environment/seasonal/` contains 16 landscape picks and eight gathering landmarks. The visible foliage sits on the existing harvest roots. Winter uses the Round 2 snow thicket with the Muse Spark alternate. Both winter pine meshes have revised snow seating. Fly Agaric is scenery, and the other landmarks award existing resources.
- `assets/audio/ambience/seasonal/` holds seven calendar beds and one winter-storm blizzard loop. `assets/audio/sfx/` adds 20 surface one-shots through the variant manifest and imports two ice cues for the future crossing. The Chieftain retains the shipped grass fallback.
- `assets/models/wildlife/winter/` contains Winter Mammoth Alpha and Woolly Rhinoceros. Both reuse the wildlife snapshot and ecology paths.
- `assets/models/environment/settlement/` contains 39 non-colliding props. 31 are generated by [`generate_settlement_props_v2.py`](generate_settlement_props_v2.py) on the shared Prehistoric V2 library [`prehistoric_arch_v2.py`](prehistoric_arch_v2.py). Pass slugs after `--` to regenerate only those props. Existing completed buildings place the props beside or behind their approaches. The Storage Pit adds a grinding quern, the Crafting Pit a hide tanning frame, the Gear Rack a knapping station, and the River Fish Weir a fish drying rack. Pen and Sky Roost troughs show feed from the existing Food stock and use the same water bucket prop. `band_hearth` (672 triangles) is the wild band camp fire; `SettlementProps.mount_band_camp()` sets it beside a hide lean-to and the hide tanning frame at each streamed band home.
- The other 8 are the Reedwater Shore set (asset pack 08, integrated 14 Dec), copied unchanged from the pack and checked against its SHA-256 list. Each is one opaque, texture-free surface with baked COLOR_0, its working face on +Z, and no collision. `SettlementProps` turns each one's working face towards its building. The rush loom (1,010 triangles) dresses the Crafting Pit; the pounding block (996) and herb shelves (1,196) the Forager Lodge; the seed hampers (904) the Crop Field; the water sling (1,196) the Sleeping Hut; the dugout cradle (686) the River Fish Weir; and the coil bench (1,036) and fuel bay (1,252) the Storage Pit. The fuel bay was tried at the Campfire, but there it closed three of the hearth's 16 approach lanes and the Sacred Totem's usual spot. The rush loom and coil bench are spaced with 0.75 m extra radius to keep about 1.2 m clear in front.
- `assets/models/gear/mounts/` contains four saddles with the same live seat anchor as the rider. `saddle_deer` (472 triangles) was refitted in 6R R3 (Job 17) by [`generate_mount_saddle_r3.py`](generate_mount_saddle_r3.py): a felt pad, seat, pommel, cantle and girth cut from the Deer's own body. The Boar, Triceratops and flyer saddles are the older flat pads until R4. `assets/models/gear/seasonal/` contains five profession/training upgrades and six worn/repaired tool variants. The tribe's existing tech tier selects the presentation.
- The non-period churn, cage lantern, rejected snowcap rocks, Tier III Pelt Capelet and note-only reworks stay in the prototype library.

## Round 1/2 Cave Expedition pilot

- `assets/models/cave/cave_entry_and_light/` holds the approved ember pit, wall sconce, glow-fungus and glow-worm picks plus the bone-handle, hide-wrap and pine-resin parts assembled by [`scenes/gear/cave_torch.tscn`](../../scenes/gear/cave_torch.tscn). The cave torch is a zero-stock Hand.L loan that is restored on exit, fallback and leadership succession.
- `assets/models/cave/cave_sound_and_lore/` holds the selected cave-in debris, flint and ochre seams, stalagmite, mushroom and six lore-wall models. They dress the single terrain-fitted Hollow Jaw Bone Cave pilot; other entrances remain shelved until terrain fit is reviewed.
- `assets/audio/cave/` holds the approved deep-rumble, drips and underground-river beds and selected torch, stone-footstep, rockfall, skitter, bat and distant-growl cues. Cave mixing fades the regional and seasonal surface beds while leaving the campaign clock and alert systems active.
- `assets/icons/cave/torch_fuel.svg` is the in-world fuel readout. Imported audio, model and image sources keep their Godot `.import` sidecars; the rejected `Cover_Ears` take and unselected terrestrial creature clips are not promoted.
- `assets/models/cave/clips/` contains the nine approved player clips as individual compressed resources plus a two-track bat `FlightLoop` derived from the selected Swoop wings. `Cover_Ears` is omitted. Rebuild the extracted resources with `godot --headless --path . --script res://scripts/tools/extract_cave_clips.gd -- --source=<approved-cave-clips.glb>`; this explicit-source command was used for the Phase 7 import.
- `assets/models/cave/traversal/` contains the Dry, Damp, Puddled and Flooded meshes for both footprints plus Rockfall Scatter. The pilot binds them to one saved flood state, a physically blocked low slot and a continuous two-ramp high shelf.
- `assets/models/cave/wildlife/` contains the fitted cave lion, den hyena and bear plus the approved salamander and giant bat. Salamander Lunge and the bat's unselected terrestrial Walk/Run tracks are stripped from the playable GLBs; the hyena and bear scar strips are re-seated on their authored rigs.
- `assets/models/cave/deep_dwellers/`, `assets/models/gear/deep_dwellers/` and `assets/ui/portraits/round2_cave/` contain the Deeproot/Gloomcap adult and child kits, deep shiv, gloom club and matching age portraits. Recruited Cave-Kin retain their stable identity and outfit through save and load.

### Hollow Jaw Shrine Cavern

- [Shrine Cavern GLBs](../../assets/models/cave/shrine) contain the painted outcrop with its collectible flint, fractured ledges, and the return arch with a distinct stone seal. The [Splitstone cave material](../../scripts/shaders/splitstone_cave.gdshader) shades the walkable vault, rock seams, and localized damp stone.
- The [Hollow Jaw brown bear](../../assets/models/cave/wildlife/hollow_jaw_brown_bear.glb) reuses the Sunbough brown bear skin and adds a grounded walk, authored swipe, and bone-bound hit hulls. It uses the existing shrine encounter ID in v5 saves.
- Rebuild the GLBs with [gen_hollow_jaw_shrine.py](overhaul/gen_hollow_jaw_shrine.py) and [gen_hollow_jaw_bear.py](overhaul/gen_hollow_jaw_bear.py) using the Blender wrapper and an explicit output directory. The strike is keyed at frame 15 of 24 fps.

### Waking Hollow dressing (Job 14)

- [Waking Hollow GLBs](../../assets/models/cave/waking_hollow) dress the opening cavern: the Fallen Hunter's remains, the hide target, the lashed bone fence section, Bone-Tooth's gate tusks, the captive's stake and its separate bindings, his loot bundle, sleeping pelts, skull totems, bone piles and the room-one flint nodule and deadwood. Twelve props, 64 to 880 triangles each, 0.39 MiB in all. Vertex colours carry the baked AO; there are no textures.
- `scripts/systems/opening_cavern_dressing.gd` places them with reused cave, lore and settlement GLBs (ember pit, glow fungus, glow worms, wall sconces, stalagmites, veins, band hearth, roast spit, tanning frame, brazier). [Job 14 review](../../docs/reviews/JOB_14_CAVERN_PHASE_5_REVIEW.md)
- Rebuild with `blender --background --factory-startup --python tools/assets/generate_waking_hollow_dressing.py -- --out-dir <dir> [slugs]`, then quantize and check each with `verify_settlement_triangles.py --prop`.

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

**Blockouts approved by the owner on 24 November 2026; O0 Step 5 contracts and the Step 6 Plain-Git `≤ 100 MB` budget are now published in [README.md](README.md#overhaul-asset-contracts).** They follow the concept picks above. Nothing is in `assets/` yet. The blockout GLBs, sheets and WAVs sit under `captures/galleries/`, which Git ignores. Generators live in `tools/assets/blockouts/` and `tools/audio/concepts/generate_a7_blockout.py`. The commands, checks and findings are in [OVERHAUL.md](OVERHAUL.md#overhaul-blockout-round-1).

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

