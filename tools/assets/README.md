# Christ Fallow asset pipeline

The generators use Blender 4.5 LTS and the game imports their GLBs with Godot 4.3 Forward+. The pipeline was tested with Blender 4.5.16.

Use the [asset catalog](CATALOG.md) to find lineage bodies, kits, and other asset types. The [asset overhaul](OVERHAUL.md) covers rollout and combat design. The [pipeline plan](PLAN.md) records the completed tooling and leader trial.

## Build and review

Run from PowerShell in the project root with the Godot console executable available. This wrapper builds the base tribesman and stores its weights and UVs at 16 bits. Use the separate Crag-Born and valley commands below for those batches.

```powershell
# Generate, import, and review the gameplay rig in isolation.
.\tools\assets\build_assets.ps1 -VerifyOnly -RequireGameplayRig

# Verify the gameplay rig and publish validated GLBs to assets/models.
.\tools\assets\build_assets.ps1 -RequireGameplayRig
```

Set `BLENDER_EXE` for a specific Blender executable. Set `GODOT_EXE` or pass `-GodotExe` to override the local Godot 4.3 console path. Verification needs a Forward+ display. The command prints its staging directory and writes the import log, verification log, and four review PNGs there.

The low-level generators accept an explicit output directory. Run them through `run_blender.ps1` for a nonzero exit code on a Python error.

```powershell
$out = Join-Path ([System.IO.Path]::GetTempPath()) 'christ-fallow-individual-assets'
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_tribesman_rig.py -ScriptArgs @('--out-dir', $out)
```

### 16-bit weights and UVs

Every GLB in `assets/models` stores its skin weights and its 0–1 UVs as normalized 16-bit values, the precision Godot already imports them at. Blender exports them as 32-bit floats, so run the quantizer on each new or re-exported GLB before committing it. Positions, normals, indices, animation and materials stay byte for byte. The pre-commit budget check lists staged GLBs that still hold float weights or UVs. [Space reduction plan](../../docs/design/ASSET_SPACE_REDUCTION.md)

```powershell
python -I .\tools\assets\space_reduction\quantize_glb.py <file-or-folder>...
```

### Retired building files

The game loads each building from `building_<type>_o9_stages.glb`. Job 11 removed the sixteen older `<type>_stages.glb` files it never loaded; only `outpost_stages.glb` remains. `generate_village_building.py`, `generate_settlement_assets.py`, `generate_arena_pit.py` and `generate_wildcard_models.py --weir-stages` still write those older files into the folder you pass. Run them into a staged copy only, as the sections below do, and don't commit their building output.

### Stage a source copy

Run this block before an individual production batch. Define `Invoke-FallowCheck` using the roadmap launcher in the same session. Each verification call sets isolated data and reports its log and capture directory. The generation and import steps point at `$staged`. [Verification launcher](../../docs/archive/pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

```powershell
$godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:LOCALAPPDATA 'Godot/Godot_v4.3-stable_win64_console.exe' }
$scratch = Join-Path ([IO.Path]::GetTempPath()) ('cf-assets-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$staged = Join-Path $scratch 'project'
New-Item -ItemType Directory -Path $staged -ErrorAction Stop | Out-Null
foreach ($entry in 'project.godot', 'icon.svg', 'icon.svg.import', 'assets', 'scenes', 'scripts') {
    Copy-Item -LiteralPath $entry -Destination $staged -Recurse -ErrorAction Stop
}
```

### Rebuild the starter buildings

Use the approved starter generator for the Sleeping Hut, Storage Mound and Tribal Campfire. Give it the directory containing the existing four-stage GLBs and a separate output directory. The generator carries the stage hierarchy, dressing kits and runtime anchors into the rebuilt files.

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_starter_buildings.py -ScriptArgs @('--source', $stagedBuildings, '--output', $out)
```

### Rebuild the Waking Hollow dressing

`tools/assets/generate_waking_hollow_dressing.py` builds the opening cavern's twelve props into `assets/models/cave/waking_hollow/` (or `--out-dir`). Pass slugs to rebuild only some. Run the 16-bit quantizer, the headless import and `verify_settlement_triangles.py --prop` on each before committing. [Catalog](CATALOG.md#waking-hollow-dressing-job-14)

```powershell
& $blender --background --factory-startup --python tools/assets/generate_waking_hollow_dressing.py -- --out-dir assets/models/cave/waking_hollow
```

### Fit a ground-mount saddle (6R R3)

`tools/assets/generate_mount_saddle_r3.py` builds a saddle from the mount's own rest-pose mesh (Job 17). It slices the body to drape a felt pad and skirts, lays a leather seat with a wooden pommel and cantle on top, and rings the barrel with a girth. It keeps `Mat_Leather`, `Mat_Wood` and `Mat_SaddleFelt`. The origin is the live seat anchor, which `capture_r3_sample.gd` prints as `R3 SADDLE ... origin=` in skeleton space. Run the headless import and `verify_settlement_triangles.py --prop` before committing. [Review](../../docs/reviews/JOB_17_6R_SETTLEMENT_MOUNT_SAMPLE_REVIEW.md#the-r4-recipe)

```powershell
& $blender --background --factory-startup --python tools/assets/generate_mount_saddle_r3.py -- assets/models/wildlife/deer.glb DeerMesh assets/models/gear/mounts/saddle_deer.glb 0 1.44 0.12 --name saddle_deer
```

## Settlement triangle cap

The owner set a hard maximum of **1,300 triangles**, inclusive, for new and reworked settlement and building assets. Measure the highest-detail mesh as follows.

- For a settlement prop or independently spawned festival module, count all renderable triangles in one instance.
- For a building, count the active damage stage and any shared geometry, plus the heaviest lineage dressing kit and the largest stock state that can appear at the same time. Include geometry the game adds to the building, such as crops, smoke, terrain skirts and status bars. Check Intact, Damaged, Critical and Rubble independently.
- Count renderable meshes that also supply collision. Exclude collision-only shapes and empty marker nodes. Record the full-file triangle count and file size alongside the visible count for load planning.

Before promoting staged exports, run the strict checker with the appropriate option. Pass an option once per file when checking a batch.

```powershell
python tools/assets/verify_settlement_triangles.py --building $stagedBuilding --prop $stagedProp
python tools/assets/verify_settlement_triangles.py --pack $stagedFestivalPack
```

Run `python tools/assets/verify_settlement_triangles.py --audit` to report the full current library while existing overages are being worked down. Run it without options for the strict full-library gate. The [settlement asset overhaul](../../docs/design/SETTLEMENT_ASSET_OVERHAUL.md) records the starting inventory, phases and naming reviews.

## Building contract

- Put `Stage_Intact`, `Stage_Damaged`, `Stage_Critical`, and `Stage_Rubble` directly under the imported scene root. Each stage needs renderable mesh geometry.
- Use `FactionTrim` for surfaces that take the owning faction's color. Use Godot local `+Z` as the front of the Sleeping Hut so it matches the placement preview.
- Preserve special node names expected by `building_entity.gd`: `CampfireLight` (`OmniLight3D`) and `FlameMesh` (`MeshInstance3D`) on `CAMPFIRE` stages, and `ShamanLight` (`OmniLight3D`) on `SHAMAN_SHACK` stages, so critical dimming, flicker, and destruction shutoff work identically to procedural fallback.
- The exported `Collider-convcolonly` documents the authored footprint. The building entity supplies the active collider, including the palisade's `3.2 × 2.2 × 0.5` m box. Rubble disables collision.
- Under each of the Arena's three standing stages, include `ArenaBrazierMount<corner>_<stage>` nodes for corners `0`–`3` and stage indices `0`–`2`. Mounts position the flame meshes and lights supplied by the game. The Arena's floor disk documents its footprint, and the terrain supports actors through the ring and its entrances.
- Construction uses the intact hologram and feedback through the build bar. Completed buildings switch at 66% and 33% HP.

## Character contract

The GLB uses 17 named bones, connected low-poly limbs, vertex weights, and UVs. It exports looping `Idle`, `Walk`, `Work`, and `Wounded` clips (plus `GuardIdle` and `GuardWalk` for Crag-Born), along with one-shot `Attack`, `Hit`, and `Death` clips. The verifier draws the gameplay shader alongside the imported material and checks that the shader colors the `FactionTrim` surface. Supported skinned units remain on the imported rig across all states with zero procedural swap, and `--procedural-roster` opts out back to procedural meshes.

Use `-RequireGameplayRig` before publishing an updated character. The stricter check requires the full clip set, active bone tracks, UVs, and faction trim.

## Overhaul asset contracts

**Status: published on `overhaul` and `overhaul-assets` (24 November 2026).** The asset agent drafted these contracts for Phase O0 step 5 of the [overhaul plan](../../docs/archive/pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes). The owner confirmed the triangle budgets and the Plain-Git binary size budget (step 6). The gameplay agent reviewed every proposed name and recorded its decisions in `docs/OVERHAUL_PLAN.md`, section "O0 step 5 — gameplay review of the draft asset contracts". Final overhaul exports must pass `tools/assets/overhaul/verify_o0_contracts.py` before promotion to `assets/`. Each rule is marked by where it comes from:

- **Live** rules are already read by game code or checked by a verifier. They don't change.
- **Decided** rules follow from an owner decision in [CURRENT_FEATURES.md](../../docs/archive/pre-v1/CURRENT_FEATURES.md#overhaul-discovery) or an approved gallery.
- **Confirmed** rules were proposed by the asset agent and confirmed or renamed by the gameplay agent on 24 November 2026. Game code will read them, so they change only through the gameplay agent.
- **Proposed** rules are asset-side conventions that the gameplay review didn't cover. They stay open until the game first reads those files.

The budgets come from the published GLBs in `assets/models/` and the approved blockouts, measured on 24 November 2026. The S1 terrain and S4 combat physics spikes may tighten them.

### Rules for every contract node

- **Confirmed.** A contract node is a direct child of the node its rule names. `BuildingEntity` looks for `ArrowOrigin*` and the other special nodes one level down only, so a node nested deeper is not found.
- **Confirmed.** The game matches names by prefix. Suffixes that Blender or the importer add, such as `_001`, are harmless.
- **Live.** The game paints any node or material whose name contains `trim`, `faction` or `banner` entirely in faction colour (`WorldMeshBuilder._apply_glb_materials_and_tint()`). Only parts that should be faction colour may use those words. Name a plain trim part something like `Edging`. O9 narrows the match to the exact `FactionTrim` slot, but exports made before then must already follow this rule.

### Units, axes and scale

- **Live.** 1 Blender unit is 1 m. Blender's +Z up exports as Godot's +Y up. A building's front faces Godot local +Z, so it matches the placement preview.
- **Live.** Adult characters share one 17-bone rest skeleton (`TribesmanArmature`). The hips sit at 0.97 m and the top of the `Head` bone at 1.80 m. Lineage bodies differ in mesh, never in rest skeleton.
- **Decided.** The Outpost footprint radius is 3.2 m. The Sleeping Hut grows to 1.35 × its current size, which gives a footprint radius of about 3.2 m. Changing a footprint changes collision and navigation, so the gameplay agent applies it with the O9 building contract.
- **Decided.** Every building keeps one silhouette and footprint across lineage dressing and regional materials (decision P24).

### Triangle budgets

**Historical O0 budgets confirmed on 24 November 2026**, including the 6,000-triangle ceiling for signature landmarks. For settlement and building production exports, apply the [current 1,300-triangle cap](#settlement-triangle-cap). Counts are for the whole GLB unless the row says otherwise. Godot generates distance LODs on import. Hand-made LODs are only added if the S1 spike shows they are needed.

| Asset | Budget | Measured today |
| --- | --- | --- |
| Lineage body | ≤ 2,200 | 986–2,002 |
| Armour, one material and tier, all four zones | ≤ 1,800 | Blockout 468–1,556 |
| Hand-held weapon or offhand | ≤ 250 | 32–188 |
| Stuck projectile | ≤ 40 each | — |
| Regular wildlife | ≤ 1,600 | 824–1,546 |
| Apex creature | ≤ 3,000 | Sandjaw 1,876, Embercrest 2,156 |
| Building, intact stage alone | ≤ 1,600 | Outpost blockout 1,446 |
| Building, all four stages together | ≤ 4,500 | 432–4,288 |
| Dressing kit, added to one stage | ≤ 400 | — |
| Flora or rock kit piece | ≤ 250 | Blockout 16–188 |
| Minor landmark, shrine or ritual site | ≤ 3,000 | Environment props 212–2,056 |
| Regional signature landmark | ≤ 6,000 | — |
| Wildlife hit-zone marker | ≤ 32 vertices each | — |

### Textures and 2D art

- **Live.** Published GLBs embed no textures. Surfaces use flat material colours, and the game adds the gritty PSX texture and shader at runtime. Overhaul GLBs keep this rule.
- **Decided.** The map's bark-cloth ground ships as a seamless 512 px tile and a 256 px copy.
- **Proposed.** 2D atlases are transparent sRGB PNGs, without premultiplied alpha, imported with nearest filtering. Each cell has a 1 px clear border, so a cell is its size plus 2 px. Every atlas has an index JSON that maps each key to its cell.
- **Decided.** The game uses these sizes:

| Art | Sizes |
| --- | --- |
| Map pictograms | 32 px at Valley zoom, 24 px at District zoom, 16 px on the radar |
| Combat icons | 64, 32 and 20 px |
| Wound overlays | One 64 × 64 cell for each wound and gore level, with colour and alpha |
| Effect sprite sheets | Frames of at most 128 px, plus a `<name>_reduced_motion.png` still |

- **Proposed.** Pictogram and icon keys match the keys in `tools/assets/concepts/glyphs.py`. A landmark's pictogram key is its game landmark ID (see [landmarks](#shrines-ritual-sites-and-landmarks)).

### Buildings

- **Live.** The [building contract](#building-contract) above still applies: the four `Stage_*` nodes, `FactionTrim`, `Collider-convcolonly` and the special light and flame names.
- **Live.** The loader reads `buildings/<type>_stages.glb`, so the Outpost ships as `assets/models/buildings/outpost_stages.glb`.
- **Confirmed.** The Outpost has `Stock_Empty`, `Stock_Half` and `Stock_Full` directly under the root, beside the stages. In the standing stages the game shows the one that matches the stored resources. It hides all three on blueprints, placement ghosts and rubble.
- **Confirmed.** `Stage_Damaged` and `Stage_Critical` may hold empty nodes named `FX_Smoke*` and `FX_Ember*` as direct children, several per stage if needed. They place the runtime smoke and ember effects and are prefix-matched like `ArrowOrigin*`, so they need no stage suffix. A stage without them keeps today's single smoke source at its centre.
- **Confirmed, for O9 dressing.** Shared geometry is named `Base_<Part>` and lineage dressing `Dress_<Lineage>_<Part>`, as direct children of each `Stage_*`. For example, `Dress_CragBorn_Roof`.
  - `<Lineage>` is the `GameData.Lineage` name in PascalCase, for one of the six playable lineages: `Goliath`, `SwiftKin`, `Stalker`, `CragBorn`, `AshWalker` or `FenTidal`.
  - `<Part>` is PascalCase with no underscores, because the second `_` token is read as the lineage.
  - `Base_` parts plus any one lineage set must read as a complete building, because dressing never hides a `Base_` part.
  - The game keeps the owning faction's set and frees the other five. Factions without a set, such as Cave-Kin, use `CragBorn`.
- **Confirmed, for O9 materials.** Regional surfaces use three shared materials: `Mat_Frame`, `Mat_Cover` and `Mat_Stone`. Each is coloured as the home-region default, so a building looks right before O9 remaps the role to the region's timber, stone, hide, reed or volcanic rock. Flame, ember and crop materials keep their own names, and `FactionTrim` stays separate.

### Characters, hit zones and armour

- **Live.** The [character contract](#character-contract) above still applies: 17 bones, the clip names, UVs and `FactionTrim`. Weapons mount on `Hand.R` and offhands on `Hand.L`.
- **Confirmed.** Human hit zones are head, torso, arms and legs (decision C3). The game builds each bone's zone shape at runtime, scaled with the rig root, so bodies carry no markers. Weapons and shields need no markers either, because their contact shapes come from the gear mesh. This is revisited only if the S4 spike shows otherwise.

| Zone | Bones |
| --- | --- |
| Head | `Head`, `Neck` |
| Torso | `Hips`, `Spine`, `Chest` |
| Arms | `UpperArm`, `LowerArm` and `Hand`, left and right |
| Legs | `UpperLeg`, `LowerLeg` and `Foot`, left and right |

- **Decided.** Final armour is skinned to the shared 17-bone rig, so it bends with the body. The owner picked this over rigid pieces on 24 November 2026. Higher tiers add coverage, and silhouettes are bold.
- **Confirmed, renamed.** File and node names use the code's spelling, "armor". Prose can stay British.
  - One GLB per material, tier and zone, in `assets/models/gear/armor/`, named `armor_<material>_t<tier>_<zone>.glb`. For example, `armor_plate_t3_torso.glb`.
  - Materials are `padded`, `layered` and `plate`, tiers run from 1 to 3, and zones are `head`, `torso`, `arms` and `legs`.
  - Each GLB holds one mesh, `Armor_<Zone>`, skinned to the full 17-bone `TribesmanArmature` at the shared rest pose. It has no animations and no bone-parented objects.
  - The mesh is weighted only to its zone's bones, plus the next bone across a joint where a seam needs smoothing.
  - Tier 3 carries a `FactionTrim` slot.
  - The game moves the mesh under the body's `Skeleton3D`, binds it by bone name and discards the GLB's own skeleton. One `ARMOR_DEFS` item shows the zone GLBs it covers (C10, O5a).
  - If one mesh clips on the broadest or leanest bodies, an optional fit variant `armor_<material>_t<tier>_<zone>_<lineage>.glb` takes precedence for that lineage. `<lineage>` is the lowercase snake_case lineage name, such as `goliath` or `stalker` (the case is the asset agent's choice). The armour gallery shows every set on the Goliath and Stalker bodies.
  - Arm armour won't show in first person until O5 replaces the procedural forearms in the viewmodel.
- **Confirmed.** Stuck projectiles use the snapped style (A6-P3). They stay until the target dies or is healed (decision C14).
  - Files are `assets/models/gear/projectiles/stuck_arrow_snapped.glb` and `stuck_javelin_snapped.glb`.
  - The origin sits at the entry point. The buried tip points along local −Z, the flight direction, which matches `Projectile3D`'s `look_at`. The snapped shaft stands out of the body along +Z.
  - The models are rigid and carry no collider.
  - The game parents each one at the contact point: to the hit bone's attachment on humans, to the parent bone of the hit `HitZone_*` on wildlife, or to the `Offhand` slot on shields.

### Creatures

- **Live.** Wildlife GLBs are skinned and use `Idle-loop` and `Walk-loop`, plus `Run-loop` and one-shot attack clips where the species needs them, as in `deer.glb` and `tyrannosaurus_sandjaw.glb`.
- **Confirmed.** Wildlife uses three zones: head, body and legs (decision C15).
  - Each zone is a rigid, unskinned mesh named `HitZone_Head`, `HitZone_Body` or `HitZone_Legs`, parented to a bone, with at most 32 vertices.
  - A zone that needs several shapes adds a suffix, such as `HitZone_Legs_FL`. Every species has at least one shape for each zone.
  - Names must not end in `-col`, `-colonly` or `-convcolonly`. Those suffixes import as static bodies that block movement.
  - The game hides the meshes and builds bone-attached shapes from them. `HitZone_Body` replaces `projectile_hit_center()` for projectiles, cleave targeting and Watchtower aim. The zones replace the hand-tuned `projectile_head_offset` and `projectile_hit_radius` values in `GameData`.
- **Confirmed.** Ragdolls are generated in Godot and are not authored in the GLB, which can't carry Godot physical bones anyway. `PhysicalBoneSimulator3D` bodies come from a capsule and joint table per skeleton in code, and one human template covers every body.
  - Published wildlife bone names stay stable, because those tables refer to them.
  - If the S4 spike finds poor shapes for a species, the game reuses its `HitZone_*` shapes before asking for authored ragdoll nodes.
- **Proposed.** Apex creatures also export one-shot `Hit` and `Death` clips.

### Shrines, ritual sites and landmarks

- **Confirmed.** A shrine is armed, dormant or spent, and re-arms up to three times at a higher tier (decision W38).
  - `State_Armed`, `State_Dormant` and `State_Spent` are direct children of the root, and the game shows one of them.
  - `TierMark_1` to `TierMark_3` are direct children of `State_Armed`. They are cumulative, so tier 2 shows marks 1 and 2.
  - An empty `Interact` node places the `[E]` prompt. An empty `FX_Activate` node places the activation effect. Both are direct children of the root.
  - One collider set under the root serves all three states. It may have several pieces, such as `Collider_1-convcolonly` and `Collider_2-convcolonly`, so an arch or a gap stays walkable.
  - Files are named `bone_shrine_<variant>.glb` and `ritual_site_<variant>.glb`. Shrines get their own loader, so `State_` is never confused with the building `Stage_` check.
- **Confirmed.** Landmarks are named `landmark_<key>.glb`, where `<key>` is the game's landmark ID. They have colliders where they block movement, plus optional `Interact` and `FX_<Name>` nodes, all direct children of the root.
- **Confirmed.** `<variant>` and `<key>` are lowercase snake_case.

### Audio

- **Live.** Mono, 16-bit, 44,100 Hz WAV, as in `tools/audio/generate_stone_age_audio.py`.
- **Decided.** Every A7 cue ships as two variants, `<cue>_a.wav` and `<cue>_b.wav`, and the game picks one at random each time the cue plays. Loops must wrap seamlessly. Cue names themselves never end in `_a` or `_b`.
- **Confirmed, changed.** Per-cue gain lives in the manifest, not in `SoundManager`, so a loudness pass never needs a script change.
  - `assets/audio/sfx/variant_groups.json` maps each cue to `{"variants": [...], "gain_db": x}`, with paths relative to the JSON. JSON files export under `all_resources`.
  - `SoundManager` builds one `AudioStreamRandomizer` per cue in random mode, without its own pitch randomisation. A cue without an entry falls back to `<cue>.wav`.
  - The game clamps `gain_db` to −12…+6 dB, and O5 adds a limiter to the SFX bus.
- **Proposed.** Asset-side levels:
  - Peaks stay at or below −1 dBFS.
  - Loudness targets per family: ambience and exhaustion breathing −24 dBFS RMS, lava and waterfalls −22, swings and stingers −18, impacts, guards and parries −16.
  - Short transients that reach the peak ceiling first stay quieter, and their `gain_db` makes up the difference to the family target.

### Delivery and verification

- **Live.** Generators stay in `tools/assets/` and `tools/audio/`. Each batch is recorded with its commands, verifier results, gallery links and the owner's verdict in [CATALOG.md](CATALOG.md) and [OVERHAUL.md](OVERHAUL.md).
- **Decided (O0 Step 6 Binary Storage Policy — Plain Git + Strict Size Budget).** No Git LFS is used. Tracked binaries under `assets/` commit directly to plain Git within these hard ceilings (current baseline is `27.00 MB` across `264` files):
  - Total tracked `assets/` tree: `≤ 100 MB`
  - Individual `.glb` model: `≤ 1.5 MB`
  - Individual `.png` texture / sprite atlas: `≤ 512 KB`
  - Heightmap / terrain data image: `≤ 10 MB`
  - Individual `.wav` audio file: `≤ 1.5 MB` (`.ogg` permitted where a long loop would otherwise exceed budget)
- **Decided (Batch Ownership Split).** `tools/assets/overhaul/` owns **A1** (world features, terrain kits, rocks), **A2** (monumental shrines, Bone Caves, Signature & Category landmarks), **A3** (wildlife & apex rigs + bone-parented `HitZone_*` markers), and **O9** (6-lineage `Dress_*` kits, `Mat_{Frame,Cover,Stone}`, & dry-stone plinths). `tools/assets/concepts/` and `tools/assets/blockouts/` own **A4** (2D map art), **A5** (Outpost & Sleeping Hut), **A6** (per-zone armour & stuck projectiles), **A7** (audio SFX variants), and **A8** (UI badges/wound overlays/VFX sprite sheets).
- **Confirmed.** Before a batch is promoted into `assets/`, it passes the O0 contract validator (`tools/assets/overhaul/verify_o0_contracts.py`) plus the existing Forward+ verifiers (`verify_glb_assets.gd`, `verify_crag_born.gd`, `verify_skinned_lineages.gd`, or `verify_valley_assets.gd`) and `--headless --editor --import`.

### Review record

| Item | Gameplay decision |
| --- | --- |
| `Stock_*` and `FX_*` | Confirmed. Outpost file is `outpost_stages.glb`. `FX_*` is prefix-matched. |
| `Base_*`, `Dress_*` and `Mat_*` | Confirmed. Unused sets are freed. Cave-Kin uses `CragBorn`. |
| Human hit zones | Confirmed. Built from bones at runtime, no markers. |
| Wildlife `HitZone_*` | Confirmed. Rigid, at most 32 vertices, no `-col` suffixes. |
| Skinned armour per zone | Confirmed and renamed to `armor_*` / `Armor_<Zone>`, with optional lineage fit variants. |
| Stuck projectiles | Confirmed. Tip along −Z, no collider, in `gear/projectiles/`. |
| Shrine and landmark nodes | Confirmed. Cumulative tier marks, multi-piece colliders, own loader. |
| Audio variants and gain | Changed. Gain moves into `variant_groups.json`. |
| Ragdolls | Confirmed. Generated in Godot. Wildlife bone names stay stable. |

Automated name-and-budget validation is live in `tools/assets/overhaul/verify_o0_contracts.py` (`88/88 PASS`), and the Step 6 **Plain-Git `≤ 100 MB` size budget** is confirmed under [Delivery and verification](#delivery-and-verification). Remaining open items for the concept/blockout lane (`A4`/`A7`/`A8`, not blocking `A1–A3`/`O9` exports): the 2D atlas format, the pictogram key source, and final asset-side audio levels.

## Play the leader trial

After importing the source project, launch from PowerShell in the project root:

```powershell
$godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:LOCALAPPDATA 'Godot/Godot_v4.3-stable_win64_console.exe' }
& $godot --path . -- --skinned-tribesman-trial
```

The launch flag selects the imported `tribesman_base.glb` model for the active player leader's idle, movement, work, combat, hit, wounded, and death animations. The great-spear follows `Hand.R`. The flag applies to the process, so loading a save follows the launch mode.

## Crag-Born pilot

Crag-Born Foragers and adult Spearmen were the first roster units promoted to the shared rig. All seven lineages now use it by default, including adult leaders. The two Crag-Born men have broad or cropped silhouettes, and the two women wear braids or twin knots. The girl wears a short braid, and the boy has swept hair and a hide tunic. The runtime uses age, gender, and the saved unit ID to select the body, and role and class to select the kit. Use `--procedural-roster` to review the procedural models. [Roster inventory](CATALOG.md#skinned-lineage-bodies-and-gear)

Both kits fit the shared bone names and rest transforms. The rigid weapon and offhand GLBs use grip origins and mount on `Hand.R` and `Hand.L`. The spear and sickle point up in the source model. The chestwear and the basket follow `Chest`. Offsets and carry angles use model rest axes, with `-Z` forward in Godot. `FactionTrim` marks the shared belt and cloth, the buckler ring and chest guard trim, and the basket rim and workwear. The Spearman uses `GuardIdle` and `GuardWalk`, based on the original breathing and stride with raised arms. [Shared loader](../../scripts/entities/crag_born_trial.gd)

### Reproduce the review

Stage a source copy first. The generator writes six Crag-Born body GLBs and six rigid kit GLBs under its `assets/models` tree. `--lineage crag_born` generates just the bodies. [Staging setup](#stage-a-source-copy)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_crag_born.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'))
if ($LASTEXITCODE -ne 0) { throw 'Crag-Born generation failed' }
& $godot --headless --editor --path $staged --import --log-file (Join-Path $scratch 'import.log')
Invoke-FallowCheck verify_crag_born.gd -Source $staged -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture
Invoke-FallowCheck verify_crag_born.gd -Source $staged -QuitAfter 1800 -FixedFps 0 -GameArgs @('--check-default-roster')
Invoke-FallowCheck verify_crag_born.gd -Source $staged -QuitAfter 1800 -FixedFps 0 -GameArgs @('--check-default-roster', '--procedural-roster')
```

Check for `CRAG-BORN PILOT PASSED` and `DEFAULT ROSTER CHECK PASSED` and for clean logs. The verifier writes `crag-born-six-variants.png` at the default 12 m camera distance and 58° FOV with the PSX post-process enabled. Its first row shows both men and the boy, and its second row shows both women and the girl. It also writes the original format of the [kit comparison sheet](previews/crag-born-comparison.png), including a rear view for basket fit and a child Spearman attachment study.

### Review results and gaps

- The six-body pilot reproduced the three original body GLBs byte for byte in Blender 4.5.16 and staged three new imports. In Forward+, `verify_crag_born.gd` confirmed all six live spawns, gear attachment motion, appearance through role changes and reload, and both children growing up. The default and procedural roster modes, `verify_skinned_lineages.gd`, and `verify_campaign_save.gd` also passed with clean logs. Use short scratch paths for `APPDATA` so Forward+ can write its shader cache on Windows.
- During the original three-body trial, Blender 4.5.16 produced matching hashes for all nine body and gear GLBs on repeat export. A fresh Godot 4.3 Forward+ project checked bones and rest transforms, skin binds, vertex weights, UVs, and looping clips.
- Both kits kept their hand, offhand, and back offsets through the sampled gait. Both weapons cleared the floor. At some side-on angles the spear shaft overlaps the shin in the image, and the rear braid can overlap the basket rim. Sun Gold and Moss Green trim remained visible with PSX enabled. The in-game filter toggle also toggled pilot vertex snapping.
- The probe uses the shared campaign-start path, then approaches berries, harvests and deposits food, switches to Spearman in the unit inspector, walks in guard, performs a thrust, takes a directional hit with flash, and returns to Forager with the Colony roster opened via `C`. Starter equipment, human armor mitigation, the Awakening role flag, and the serialized unit ID follow the existing rules. The default roster and the original opt-in leader trial also passed separate launch checks.
- All action states (`Work`, `Attack`, `Hit`, `Death`, and `Wounded`) now play natively on the skinned rig with shader hit-flash and zero procedural fallback swap; the shared walk remains in-place.

## Goliath and Swift-Kin

Goliath and Swift-Kin each have two men, two women, a boy, and a girl. The new Goliath bodies use a broad crest and short beard, paired high knots, and an upright forelock. The new Swift-Kin bodies keep the pointed ears and use a rear sweep, paired low knots, and forward tufts. The loader applies the existing lineage height, width relative to Crag-Born, and the shared child scale to the entire rig, including gear. Run the commands below after staging the project as in the Crag-Born review. Give each Godot run a fresh, short `APPDATA` path and set `CHRIST_FALLOW_QA_APPDATA` to match.

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_crag_born.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'), '--lineage', 'goliath', '--lineage', 'swift_kin')
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_skinned_lineages.gd -Source $staged -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture
Invoke-FallowCheck verify_skinned_lineages.gd -Source $staged -QuitAfter 1800 -FixedFps 0 -GameArgs @('--procedural-roster')
```

Look for `SKINNED LINEAGES VERIFICATION PASSED`. The live campaign probe exercises six-body spawning, role changes, child growth, save/load, guard walk, thrust, gathering, hit flash, wounded and death playback, and corpse scaling. The verifier checks all body and kit combinations and writes `goliath-six-variants.png`, `crag-born-six-variants.png`, and `swift-kin-six-variants.png` at a shared camera distance. The first row of each sheet shows both men and the boy. The second shows both women and the girl. `skinned-lineages.png` compares the lineages side by side. [Verifier](../../scripts/tools/verify_skinned_lineages.gd)

Batch 2 reproduced the six original body GLBs byte for byte in Blender 4.5.16 and added six new bodies. Godot 4.3 imported the stage cleanly. The default and procedural multi-lineage runs, Crag-Born default roster check, and campaign save regression passed in Forward+. Both new comparison sheets were reviewed at the same camera distance.

## Stalker and Ash-Walker

Stalkers have lean limbs, swept ears, green cheek paint, and crests with different heights and angles. Ash-Walkers use ash-grey skin, angular jaws, pale locks, obsidian beads, and emissive ember markings. Each lineage uses six bodies on the same skeleton and shared attachment points as the Crag-Born pilot. Ash-Walker appears as Ash-Born in the game. [Lineage reference](CATALOG.md#lineage-bodies)

Generate all twelve models into the staged project, then import and run the same Forward+ lineage commands used in the Goliath and Swift-Kin review. [Import and test commands](#goliath-and-swift-kin)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_crag_born.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'), '--lineage', 'stalker', '--lineage', 'ash_walker')
```

The verifier adds `stalker-six-variants.png` and `ash-walker-six-variants.png`. It checks that the Stalker remains tall and narrow relative to Crag-Born and that the Ash-Walker markings retain emission in the gameplay shader. [Lineage verifier](../../scripts/tools/verify_skinned_lineages.gd)

Batch 3 generated twelve new bodies with Blender 4.5.16. Godot 4.3 imported all twelve cleanly. The default and procedural five-lineage runs, Crag-Born default roster check, and campaign save regression passed in Forward+. Both new lineups were reviewed at the same gameplay camera distance.

## Fen-Tidal and Cave-Kin

Fen-Tidal bodies use moss-teal skin, gold eyes, ear fins, and variant-specific dorsal crests. Cave-Kin use a heavy jaw, tusks, shaggy hair, and a hunched spine baked into the shared clips. Nomads mount a bone club and trophy pelt. Enlightened captives retain Cave-Kin ancestry and use the Forager kit. [Shared rig loader](../../scripts/entities/crag_born_trial.gd) · [Enlightenment command](../../scripts/systems/combat_command_system.gd)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_crag_born.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'), '--lineage', 'fen_tidal', '--lineage', 'caveman', '--kit', 'caveman')
```

Use the same isolated import and Forward+ commands as for Goliath and Swift-Kin. The lineage verifier adds `fen-tidal-six-variants.png`, `caveman-six-variants.png`, and `cave-kin-kit.png`. It exercises both adult genders in a live nomadic pack, then capture, enlightenment, and reload of the convert and surviving nomads. [Import and test commands](#goliath-and-swift-kin) · [Lineage verifier](../../scripts/tools/verify_skinned_lineages.gd)

## Peaksmen (Job 12)

The Peaksmen are the Crown Peaks natives and the eighth playable lineage. [`generate_peaksmen.py`](generate_peaksmen.py) builds six bodies on the shared 17-joint rig and torso, so the Job 10 tunic fits unchanged. It imports the Crag-Born and rig helpers and does not modify `generate_crag_born.py` or `generate_tribesman_rig.py`. The bodies read differently from the Cave-Kin foes in three ways:

- **Stature:** upright with no spine hunch, a long narrow face and high cheekbones.
- **Hair:** slate hair with frost streaks, white fur headbands, braids and fur-bound knots, and fur caps for the children.
- **Palette:** ruddy grey-brown skin with frost cheek marks, ice-grey eyes, a snow-pelt ruff and boots.

```powershell
$blender = "$env:LOCALAPPDATA/Blender/blender-4.5.16-windows-x64/blender.exe"
& $blender --background --factory-startup --python tools/assets/generate_peaksmen.py -- --bodies --fringe
& $blender --background --factory-startup --python tools/assets/generate_peaksmen.py -- --portraits assets/ui/portraits/09-peaksmen
& $blender --background --factory-startup --python tools/assets/generate_peaksmen.py -- --clips <scratch>/village_clips.glb
python -I tools/assets/space_reduction/quantize_glb.py assets/models/characters/lineages/peaksmen assets/models/gear/curated/peaksmen_fringe.glb
& $godot --headless --editor --path . --import
& $godot --headless --path . --script res://scripts/tools/extract_village_clips.gd -- --source=<scratch>/village_clips.glb
```

- `--bodies` writes `characters/lineages/peaksmen/peaksmen_*.glb` (1,518 to 2,074 triangles; the Cave-Kin set is 1,380 to 1,670). Quantized, the six total 2.2 MiB.
- `--fringe` recolours `crag_born_fringe.glb` into `gear/curated/peaksmen_fringe.glb`.
- `--clips` bakes `emote_gesticulate`, `lounge_recline`, `forage_squat` and `scan_horizon` into one container GLB. The extract script keeps only the skeleton tracks and saves looping `.res` clips under `moves/village/`.
- `--preview <dir>` writes Workbench stills of the bodies, heads and clips.

`verify_skinned_lineages` writes `peaksmen-six-variants.png`, and `verify_tribal_uniform` dresses a Peaksman, a Peakswoman and a Peaksmen child under both uniform approaches. [Review](../../docs/reviews/JOB_12_PEAKSMEN_LOOK_REVIEW.md)

## Tribal uniform

Faction-0 members wear one tribal uniform over their lineage body (Job 10, approach B). The generator lofts a tunic, belt and knee-length kilt from the shared torso rings, skins it to the 17-joint rig and exports one GLB per adult gender. At runtime the `TribalUniform` mesh moves under the body's skeleton, and its slots take the colours from `GameData.TRIBAL_ATTIRES`. [Generator](generate_tribal_uniform.py) · [Runtime mount](../../scripts/entities/crag_born_trial.gd) · [Review](../../docs/reviews/JOB_10_UNIFORM_SPIKE_REVIEW.md)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_tribal_uniform.py -ScriptArgs @('--out', (Join-Path $staged 'assets/models/characters/uniform'))
& $godot --headless --editor --path $staged --import
```

`verify_tribal_uniform` with `--out-dir` checks both approaches and writes the A/B sheets. [Uniform verifier](../../scripts/tools/verify_tribal_uniform.gd)

## Combat kits

The Knife-Raider carries twin dirks and sheaths, the Archer carries a bow and quiver, the Brute carries a flint maul and trophy rack, and the Javelineer carries a barbed javelin, back bundle, and shared buckler. Their attack clips start at the combat event and animate follow-through. Armor visibility and weapon finishes follow equipped armor and weapon tier. [Gear and motion generator](generate_role_kits.py) · [Runtime mounts](../../scripts/entities/crag_born_trial.gd)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_role_kits.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'))
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_role_kits.gd -Source $staged -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture
```

Use isolated `APPDATA` for each run. `ROLE KIT VERIFICATION PASSED` confirms live class changes, both hands and back attachments, animation binding, equipment changes, and melee contact or ranged release. `combat-kits.png` shows Knife-Raider, Archer, Club Brute, and Javelineer from left to right. [Role kit probe](../../scripts/tools/verify_role_kits.gd)

## Workforce kits

Hunter mounts a pelt capelet and the shared bow set. Woodcutter carries an axe and timber pack, Stoneknapper carries a flint pick and satchel, Builder/Crafter carries a mallet and adze, Shaman carries a spirit staff and charm, and Trainee uses a blunted spear and shared buckler. Farmer shares the Forager kit. [Workforce generator](generate_workforce_kits.py)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_workforce_kits.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'))
```

Run the combat-kit import and role probe again. `workforce-kits.png` shows the six new roles in the order above. The role probe checks attachments, skinned work, Hunter bow release, and Shaman casting. The farming verifier confirms that a live Farmer can still work crops and haul a harvest. [Import and test commands](#combat-kits) · [Farming verifier](../../scripts/tools/verify_farming_taming.gd)

## Leader kit

The lineage rig is the default for adult player and rival leaders. A faction-tinted bone crown and split mantle distinguish the leader. The kit mounts a great-spear and reuses the javelin bundle. The nameplate and campaign leadership rules still follow the live unit. `--skinned-tribesman-trial` selects the original trial model for the player. [Leader generator](generate_leader_kit.py) · [Leader unit setup](../../scripts/entities/human_unit.gd)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_leader_kit.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'))
```

The isolated Forward+ role, diplomacy, and farming probes passed, including procedural roster mode and riding with both the default and original trial leaders. The role probe writes `leader-kit.png`. The farming probe writes `mounted-leader.png`. [Role kit commands](#combat-kits) · [Mounted review](#farm-structures-and-rider-review)

## Valley scenery and wildlife

The wind-bent pine, moss limestone, and berry thicket use the existing tree, stone, and berry resource slots. The reed beds follow both riverbanks in each layout. Tusked Boar and Sabertooth keep their wildlife IDs, roaming, and immediate attack damage. Their GLBs face Godot local `-Z` and export a one-shot `Bite`. The asset verifier runs on the classic layout to compare imported assets against the original terrain. [Layout definitions](../../scripts/core/world_layout.gd)

To regenerate the original four scenery GLBs and two wildlife GLBs, stage a source copy from the project root. [Staging setup](#stage-a-source-copy) · [Original Forward+ comparison](previews/valley-assets.png)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_valley_assets.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'))
if ($LASTEXITCODE -ne 0) { throw 'Valley asset generation failed' }
& $godot --headless --editor --path $staged --import --log-file (Join-Path $scratch 'import.log')
Invoke-FallowCheck verify_valley_assets.gd -Source $staged -Resolution 1280x720 -QuitAfter 1100 -Capture
```

Check for `VALLEY ASSETS PASSED` and clean logs. The campaign probe covers imported resources, `E` harvesting, roaming, prey detection, jaw motion, attack replay, and pause. The comparison sheet shows four attack poses with PSX enabled. Missing imports fall back to procedural meshes.

## Reed Granary, Ridge Signal Tower, and new wildlife

The Storage Mound (`STORAGE_PIT`) and Watchtower (`WATCHTOWER`) use the promoted four-stage GLBs. The tower’s standing stages include a brazier light, flame mesh, and an arrow marker above the remaining deck. The wildlife batch adds Slateback Boar’s plates and Reedjaw’s low profile and timed bite. Standing-Stone Gate was promoted in a later batch after its opening passed traversal checks. [Gate review](#standing-stone-gate)

After staging the project as above, use fresh isolated `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` for each Godot launch.

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\examples\generate_examples.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'), '--production')
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_valley_assets.gd -Source $staged -Resolution 1600x900 -QuitAfter 900 -FixedFps 0 -Capture
```

Check `VALLEY ASSETS PASSED` and inspect `valley-assets.png` and `valley-buildings.png`. The verifier exercises blueprint completion, damage stages, arrow origin and rubble clearance, plus Slateback armor, Reedjaw’s dodge window and projectile hit volume. [Valley verifier](../../scripts/tools/verify_valley_assets.gd) · [Damage and save fixtures](../../scripts/tools/verify_campaign_save.gd)

## Standing-Stone Gate

The gate appears in Build → Defences. It uses the four-stage prototype with faction carvings. The building entity has two physical pier boxes. Valley navigation checks those pier bounds precisely so the 4 m grid keeps the opening usable. [Gate dimensions](../../scripts/core/standing_stone_gate.gd) · [Route checks](../../scripts/core/valley_navigation.gd)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_standing_gate.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'))
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_standing_gate.gd -Source $staged -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture
```

Use isolated app data. The Forward+ probe places a blueprint, checks leader and AI routes at all eight rotations, walks a colonist through the opening, and reloads the critical gate before testing rubble. It writes `standing-stone-gate.png`. [Gate verifier](../../scripts/tools/verify_standing_gate.gd)

## Flintmask Scout

Each new nomadic pack includes one Flintmask Scout. The carved mask and hooked club distinguish the light skirmisher. Campaign snapshots store its optional archetype so saves created before the rollout still load. [Scout generator](generate_flintmask_scout.py) · [Nomad spawning](../../scripts/systems/faction_controller.gd)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_flintmask_scout.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'))
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_flintmask_scout.gd -Source $staged -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture
```

The Forward+ probe covers actual cave spawning, attack contact, the full skin lifecycle, reload, invalid archetypes, and `--procedural-roster`. It writes `flintmask-scout.png`. [Scout verifier](../../scripts/tools/verify_flintmask_scout.gd)

## Settlement building batches

The economy batch imports the Campfire, Forager Lodge, and Crafting Pit at the existing footprints. The Campfire retains its flame, light, and dusk healing. Each building has four damage stages. [Settlement generator](generate_settlement_assets.py) · [Building contract](#building-contract)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_settlement_assets.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'), '--batch', 'settlement')
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_settlement_assets.gd -Source $staged -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture -GameArgs @('--batch=settlement')
```

With isolated app data, `SETTLEMENT ASSET VERIFICATION PASSED` covers rotated placement, building behavior, hostile damage stages, reload, and rubble. `settlement-buildings.png` shows Campfire, Lodge, and Pit across all four stages. The opening tutorial and campaign save suites also passed. [Settlement verifier](../../scripts/tools/verify_settlement_assets.gd)

Use `--batch warband` in the Blender command and `--batch=warband` in the verifier for Sacred Totem, Healing Shack, Weapon Rack, and Barracks. `warband-buildings.png` shows those models in that order. The Forward+ probe verified the Totem’s Faith bonus and captive enlightenment, lit Healing Shack rescue and recovery, stockpile equipment, and Barracks training. The diplomacy regression also passed.

## Wildlife lineup

The woodland batch adds a bounding Deer with antlers and a Dire Wolf with a dark shoulder ruff. Both use idle, walk, and run clips, and the wolf plays a one-shot `Bite`. The megafauna batch adds Woolly Mammoth and Giant Cave Bear with idle and walk loops and one-shot `Stomp` and `Swipe` clips. The bosses use their existing damage and rewards, with projectile heights matched to their new torsos. [Wildlife generator](generate_wildlife_lineup.py) · [Wildlife runtime](../../scripts/entities/wildlife_entity.gd)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_wildlife_lineup.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'), '--batch', 'woodland')
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_wildlife_lineup.gd -Source $staged -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture -GameArgs @('--batch=woodland')
```

Use isolated app data. `WILDLIFE LINEUP VERIFICATION PASSED` covers both layouts, wild flight, deer taming and ownership, wolf pursuit and bite, torso projectile contact, hunting yields, and save/load. `woodland-wildlife.png` compares both animals. The valley asset and farming regressions also passed. [Wildlife verifier](../../scripts/tools/verify_wildlife_lineup.gd)

For Mammoth and Cave Bear, use `megafauna` for both batch arguments. The same success marker covers mammoth retaliation, bear pursuit, animated area attacks and cooldowns, projectile contact, boss markers, loot, and save/load in both layouts. Review `megafauna-wildlife.png` for the idle and attack silhouettes. The woodland and expanded-valley checks also passed after importing both bosses.

## Farm structures and rider review

The Crop Field and Animal Pen use four imported damage stages. Field rows and pen fencing stay walkable so Farmers, animals, and the rider can pass through. The `Crops` child in the active stage follows growing, ripe, and fallow states. The mount reuses the Tusked Boar GLB. [Building stage loader](../../scripts/core/world_mesh_builder.gd) · [Saddle height](../../scripts/core/farming_rules.gd)

Use `--batch farm` in the Blender settlement command and `--batch=farm` in the settlement verifier. It writes `farm-buildings.png`. The farming verifier checks the same models during planting, harvest, husbandry, riding, and reload. [Settlement commands](#settlement-building-batches)

Run the farming verifier with `--out-dir` to capture `mounted-leader.png`. Run it again with `--skinned-tribesman-trial` in a fresh scratch directory to inspect the skinned rider. [Commands](../../docs/archive/pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell) · [Farming verifier](../../scripts/tools/verify_farming_taming.gd)

## River Fish Weir

The production weir carries the prototype's woven funnel and basket through four damage stages. Its authored `4 × 1 × 4 m` collider matches the runtime box. The active valley layout checks the rotated footprint against the shoreline and ford approach cells. Start with a fresh staged copy. [Staging setup](#stage-a-source-copy) · [Building contract](#building-contract) · [Prototype review](examples/WILDCARD.md) · [Bank geometry](../../scripts/core/world_layout.gd)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_wildcard_models.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'), '--weir-stages')
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_river_fish_weir.gd -Source $staged -Resolution 1280x720 -QuitAfter 2350 -Capture
Invoke-FallowCheck verify_valley_assets.gd -Source $staged -Resolution 1280x720 -QuitAfter 1100 -Capture
```

The command exports `buildings/river_fish_weir_stages.glb` under the supplied model directory. Two Blender 4.5.16 exports matched byte for byte. The weir verifier saves `weir-blueprint.png` and `weir-fishing.png`. The valley asset verifier shows all four silhouettes in the last row of `valley-buildings.png`. [Verification commands](../../docs/archive/pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

## Trial Arena

The Arena uses a 10.5 m rammed-sand floor with entrances on local `+Z` and `−Z`, faction-colored hide bindings, and four corner braziers. Damage lowers posts and removes rails. The critical stage keeps smouldering embers. Rubble shows fallen wood and cold stone. [Production model](../../assets/models/buildings/building_arena_pit_o9_stages.glb) · [Fallback model](../../assets/models/buildings/arena_pit_stages.glb) · [10C-3 result](../../docs/archive/pre-v1/ROADMAP.md#10c-3-blood-pit-arena)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_arena_pit.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'))
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_glb_assets.gd -Source $staged -Resolution 1600x900 -QuitAfter 950 -Capture -GameArgs @('--require-gameplay-rig')
Invoke-FallowCheck verify_arena_trials.gd -Source $staged -Resolution 1280x720 -QuitAfter 1800
```

The commands above reproduce the original export and review. The approved Prehistoric V2 revision peaks at 1,260 triangles with all four flames. The Batch 5 fixture checks Build placement, both Arena entrances, bout start and end, brazier pulses and warm reload. [Batch 5 review](../../docs/design/SETTLEMENT_ASSET_OVERHAUL.md#batch-5-ritual-arena-and-flight-review) · [Original generator](generate_arena_pit.py) · [Arena verifier](../../scripts/tools/verify_arena_trials.gd)
