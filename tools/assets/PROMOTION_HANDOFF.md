# Christ Fallow — Overhaul Asset Promotion & Cross-Agent Handoff

This document tells **gameplay agents on `overhaul`** exactly which O0-validated assets are already built, verified, and staged under `captures/galleries/`, how they map to each overhaul phase (`VS`, `O4a–O11`), and how to promote them safely into tracked `assets/` under the O0 Step 6 plain-Git binary budget.

> **Branch separation rule:** All asset generators, contract validators, and documentation live on branch `overhaul-assets` (`tools/assets/`, `tools/audio/`), while `0 B` of new unintegrated binaries sit in tracked `assets/`. Runtime code on `overhaul` only sees files after promotion into `assets/` + `godot --headless --editor --import`.

---

## 1. Complete Staged Inventory (Waves 6–10)

| Batch & Gallery | Status | O0 Contract & Godot 4.3 `--import` | Staged Location | Summary Contents |
| --- | --- | --- | --- | --- |
| **O13 Step 1 — `GA-V`** | **Integrated (`overhaul` `32ab6c1`)** | `13/13` imported (`0` errors) | Tracked in `assets/audio/sfx/` | `13` original `< 1 s` mono WAV takes (`4` uga, `4` booga, `5` pain grunts) + `variant_groups.json` |
| **Waves 6–7C — `GA-Wave6`** | **Owner Approved (24 Nov 2026)** | `88/88 PASS` (`13.31 MB`), Godot `88/88` (`0` errors) | `captures/galleries/ga-wave6-o0-contracts/glbs/` | `28` A2 shrines/ritual/caves/landmarks/anchors · `14` A1 volcano/world/rocks/harvestables · `25` A3 skinned creatures w/ `HitZone_*` · `21` O9 buildings (`16` live families w/ 6-lineage `Dress_*`) + `5` dry-stone plinths |
| **Wave 8A–8D — `GA-Wave8`** | **Owner Approved (25 Nov 2026)** | `57/57 PASS` (`0.69 MB`), Godot `77/77` (`0` errors) | `captures/galleries/ga-wave8/` | `5` signature resources · `16` biome flora · `18` modular tribesman/role/O4b kits · `18` totems/POIs/clutter · `10` extra voice WAVs + `10` `.ogg` regional/hazard loops (`1.66 MB`) |
| **Wave 9A–9D — `GA-Wave9`** | **Owner Approved (25 Nov 2026)** | `39/39 PASS` (`1.09 MB`), Godot `81/81` (`0` errors) | `captures/galleries/ga-wave9/` | `36` skinned per-zone armour GLBs · `2` snapped projectiles · `moves_o5_combat.glb` (`9` clips) · `10` A8 PNGs (`<= 512 KB`, `1 px` border) + `3` JSON indices · `32` combat SFX WAVs + `variant_groups_o5_preview.json` |
| **Wave 10A–10D — `GA-Wave10`** | **Staged — Pending Owner Review** | `1/1 PASS` (`362.5 KB`), Godot `36/36` (`0` errors) | `captures/galleries/ga-wave10/` | `outpost_stages.glb` (O9 + `Stock_Empty/Half/Full`) · `7` A4 Map Art PNGs + `2` JSON indices · `24` Shrine/Wildlife WAVs + `4` `.ogg` music beds + `variant_groups_full_preview.json` · `8` Pre-Dressing G3 Mood Boards |

**Total staged binaries ready on disk (outside Git `assets/`):** `185` O0-validated GLBs (`15.44 MB`), `17` sRGB PNG atlases/tiles (`<= 512 KB`), `5` JSON atlas indices, `76` mono SFX WAVs, and `14` stereo 128 kbps `.ogg` ambience/music loops (~`19 MB` total — well below the `200 MB` O0 Step 6 `assets/` cap once promoted).

---

## 2. Phase-to-Asset Promotion Map

When implementing a phase on `overhaul`, promote **only the assets consumed by that phase** (so tracked `assets/` never accumulates unused binaries):

| Target Phase | Consumed Batches | Source Folders in `captures/galleries/` | Target Paths in `assets/` | Notes & Runtime Contracts |
| --- | --- | --- | --- | --- |
| **VS (Vertical Slice)** | Valley + Forest subset (Sleeping Hut 1.35×, Forest flora, `moves_o5_combat.glb`, A4 subset, Valley/Forest audio) | `ga-wave6.../glbs/`, `ga-wave8/`, `ga-wave9/`, `ga-wave10/` | `assets/models/`, `assets/textures/ui/`, `assets/audio/` | Canopy Giant splits `Base_Trunk` + `Canopy_Crown` for command-zoom cutaway |
| **O4a (Progression)** | `level_up_horn`, `voice_cheer`, `voice_tired`, Rank II–V socket props, Elder Beard, Arena Laurel | `ga-wave8/{glbs,audio}/`, `ga-wave10/audio/` | `assets/models/gear/`, `assets/audio/sfx/` | Rank III/V & Banner carry `FactionTrim` |
| **O4b (World Economy)** | `outpost_stages.glb`, `gear_porter_pack_{wood,stone,food}.glb`, `gear_scout_cloak.glb`, `gear_warband_banner.glb`, `outpost_built_{a,b}.wav` | `ga-wave10/glbs/`, `ga-wave8/glbs/`, `ga-wave10/audio/` | `assets/models/buildings/`, `assets/models/gear/`, `assets/audio/sfx/` | Outpost uses root `Stock_Empty`, `Stock_Half`, `Stock_Full`; porters attach `Chest` |
| **O5 (Combat Overhaul)** | All **Wave 9** (`36` armour GLBs, `2` snapped projectiles, `moves_o5_combat.glb`, A8 wound/icon/VFX PNGs, `32` combat SFX) + **Wave 6/7A** `HitZone_*` creatures + `gear_var_wound_sling.glb` | `ga-wave9/`, `ga-wave6.../glbs/`, `ga-wave8/glbs/` | `assets/models/gear/armor/`, `assets/models/gear/projectiles/`, `assets/models/characters/animations/`, `assets/textures/combat/`, `assets/audio/sfx/` | Skinning transfers by bone name onto 17-bone `TribesmanArmature`; `stuck_*_snapped` points buried flint `-Z`, shaft `+Z`; merge `variant_groups_o5_preview.json` |
| **O6 (Map UI)** | **Wave 10B** (`barkcloth_tile_{512,256}`, `map_pictograms_{32,24,16}px_atlas`, `map_pictograms_index.json`, `map_compass_rose_128`, `radar_bezel_256`) + **Wave 9C** `fx_waypoint_smoke_*` | `ga-wave10/map_art/`, `ga-wave9/ui_vfx/` | `assets/textures/map/` | Non-premultiplied RGBA with `1 px` clear cell borders |
| **O7 (World Content)** | All **A2** Shrines/Ritual Sites/Caves/Landmarks/Anchors + **A3** `7` Apex + `8` Wildlife + **W8C** POIs & Totems + **W10C** Shrine/Landmark/Wildlife SFX | `ga-wave6.../glbs/`, `ga-wave8/glbs/`, `ga-wave10/audio/` | `assets/models/world/`, `assets/models/wildlife/`, `assets/audio/sfx/` | Shrines have `State_{Armed,Dormant,Spent}`, cumulative `TierMark_1..3`, `Interact`, `FX_Activate`; caves have `CavePortalAnchor`, `InnerVoidOccluder`, split colliders |
| **O9 (Building Overhaul)** | All `16` `building_*_o9_stages.glb` + `outpost_stages.glb` + `5` `plinth_*.glb` + `clutter_*` | `ga-wave6.../glbs/`, `ga-wave10/glbs/`, `ga-wave8/glbs/` | `assets/models/buildings/`, `assets/models/props/` | Keep `Base_*` + matching `Dress_<Lineage>_*`, free unused 5 kits, map `Mat_Frame/Cover/Stone` + `FactionTrim` |
| **O10 (World Dressing)** | All **A1** `8` biome flora sets (`16` GLBs), `8` region rock outcrops, `5` signature resources, `world_*`, `clutter_*`, `14` `.ogg` ambience/music loops + **W10D** G3 Mood Boards | `ga-wave6.../glbs/`, `ga-wave8/`, `ga-wave10/` | `assets/models/environment/`, `assets/audio/ambience/`, `assets/audio/music/` | Owner reviews **W10D** 8 mood boards (`ga-wave10/wave10d.html`) for G3 pre-approval |

---

## 3. Promotion & Commit Checklist (Per Phase)

1. Copy only the phase's approved `.glb` / `.png` / `.json` / `.wav` / `.ogg` files into the target `assets/` folders.
2. Run Godot headless import before running any scene checks:
   ```powershell
   & $godot --headless --editor --path . --import --quit
   ```
3. Merge promoted SFX entries into [variant_groups.json](../../assets/audio/sfx/variant_groups.json) (keeping `gain_db` clamped `[-12.0, +6.0]`).
4. Run the binary budget gate before committing:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\tools\check_binary_budget.ps1 -Staged
   ```
5. Record the promoted files and commit hashes in `docs/OVERHAUL_PLAN.md`, `tools/assets/OVERHAUL.md`, and `tools/assets/CATALOG.md`.
