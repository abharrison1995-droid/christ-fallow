# Iron & Oxblood UI Rollout & Controls Overhaul Review

**22 December 2026 · Linux Forward+ Vulkan (`28749c9` & `189c0df`, merged onto `overhaul`)** · Godot 4.8 (`4.8.stable.official.6b1d9928d`), Ryzen 5 5600 + RTX 3060 Ti.

---

## 1. Summary

Two separately reviewable commits replace the legacy Ochre & Bone UI and fragmented drawer/movement hotkeys with the **Iron & Oxblood Complete UI Pack** and an intuitive keyboard/mouse control scheme with a unified Tribe Hub:

1. **`28749c9` — Controls overhaul, unified Tribe Hub, and menu stuck-state guards (17 files):**
   - Updated default bindings with `Preferences` v1 → v2 migration preserving custom overrides on untouched actions:
     - `Space` — Jump / Double Jump
     - `Shift` — Sprint / Gallop (Hold)
     - `Ctrl` — Stealth Crouch Toggle
     - `C` — Dodge Roll
     - `B` — Build Menu
     - `Tab` — Unified Tribe Hub (pressing `Tab` while open immediately closes it; `Shift+Tab` unconsumed)
     - Retired standalone `C`/`K`/`V`/`R` drawer hotkeys; zero Faith UI while `GameData.FAITH_ENABLED == false` (`--faith-enabled` preserved for QA).
   - Consolidated bottom-right HUD rail to `[Build B]` + `[Tribe Tab]`. The unified Tribe Hub hosts `Colony`, `Perks (+N)`, `Diplomacy`, and `Warband` top-level tabs and hides cleanly when interacting directly with a physical Weapon Bench.
   - Universal menu open/close stuck-state guards prevent held melee, thrust latch, grabs, gamepad attack triggers, horizontal velocity, or mouse capture from sticking across 1P mouse-look, 3P combat-look, and 3P settlement cursor modes without altering physical combat mechanics.
   - Added automated verifier `scripts/tools/verify_controls_and_menu_safety.gd` (125 checks) and synchronized tutorials, prompts, Settings, and [README.md](../../README.md).

2. **`189c0df` — Iron & Oxblood UI theme, slices, and full screen rollout (168 files):**
   - Native Godot `Theme` (`scripts/ui/iron_oxblood_theme.gd`), zero third-party UI addons.
   - Imported all **68** 2× PNG slices (`mipmaps/generate=true`, Lossless) + Option A title fresco (`title_fresco_option_a_1024.jpg`) + OFL **Cinzel Variable** (`Cinzel-Variable.ttf` + `CINZEL-OFL.txt`, paired with `SourceSans3-Variable.ttf` tabular numerals) from [christ_fallow_iron_and_oxblood_complete_pack.zip](../design/ui/christ_fallow_iron_and_oxblood_complete_pack.zip), with 70/70 matching `.import` sidecars.
   - Unified `fallow_theme.gd`, `build_skin.gd`, `menu_overlay.gd`, `ochre_hud.gd`, `bone_clock.gd`, `vitals_bar.gd`, `ability_tick.gd`, `boss_health_bar.gd`, and `world_prompts_overlay.gd` onto Obsidian Double-Brass slabs, top brass diamond finials, brass diamond dividers, oxblood primary buttons, iron secondary buttons, and borderless hover/selected list rows.
   - Adapted all 22 screens individually: Title Screen (Option A fresco + notched frame), Create Your Chieftain (unboxed 3D model on brass preview ring), Custom Battle Builder, In-Game HUD (Bone Clock V4, Vitals, Compass Bezel, Raid Strip, Stockpile Popover), Build, Weapon Bench (owner-approved pilot), Tribe Hub (`Colony`, `Armory/Crafting`, `Perks` with `motif_lock_ash`, `Diplomacy`, `Warband`), World Map (obsidian chrome), Unit Inspector (brass `PortraitFrame` + Command Slab clearance), Dialogue Box, Morning Tribal Report, Pause, Settings (`KeycapBadge` bindings), Load / Incompatible Save, Conquest, and Victory/Defeat.

---

## 2. Verification Matrix (Linux Forward+ Vulkan, Godot 4.8)

All suites ran sequentially via `/tmp/cfo10w30/run-case.ps1` (`-QuitFrames 60000`, isolated user data) with exit `0`, explicit pass markers, and zero `FAIL `, `SCRIPT ERROR`, or `Parse Error` lines in `console.log` and `stderr.log`:

| Suite | Case ID | Result |
| --- | --- | --- |
| `verify_controls_and_menu_safety.gd` | `sliceC-controls-1797970912` / `comb-controls-1797977037` | **PASS — 125 checks** |
| `verify_campaign_ui.gd` (Default & `--large-ui`) | `sliceC-campui-def-1797971144` / `sliceC-campui-lg-1797971144` / `sliceC-pol-camp-1600-s100-1797973254` | **PASS** |
| `verify_build_focus.gd` (`1280×720` & `1920×810` @ 1.0/1.1) | `sliceC-buildfocus-1797971144` | **PASS** |
| `verify_world_prompts.gd` | `sliceC-prompts-1797971144` | **PASS — 63 checks** |
| `verify_custom_battles.gd` | `sliceC-custombattle-1797971144` | **PASS** |
| `verify_equipment_system.gd` | `sliceC-equip-1797971854` | **PASS — 473 checks** |
| `verify_first_person_pov.gd` | `sliceC-fppov-1797971854` | **PASS** |
| `verify_combat_mobility.gd` | `sliceC-mobility-1797971854` | **PASS — 111 checks** |
| `verify_physical_combat.gd --phase5` (Default & `--large-ui`) | `sliceC-phase5-def-1797972098` / `sliceC-phase5-lg-1797972098` / `sliceC-pol-phase5-1797973254` | **PASS — 105 checks** |
| `verify_physical_combat.gd --k1j-only` | `sliceC-k1j-1797972098` | **PASS — 26 checks** *(bit-identical combat metrics)* |
| `verify_campaign_save.gd` | `sliceC-save-1797972098` | **PASS — 417 checks** |
| Multi-resolution visual captures (`1280×720`, `1600×900`, `1920×1080` @ 100%/110%) | `sliceC-cap-*-1797972352`, `sliceC-cap-ext-*-1797972995`, `sliceC-pol-ext-*-1797973254` | **85/85 PNGs verified exact pixel dimensions** |

---

## 3. Performance & Binary Budget

Matched `benchmark_campaign_frames.gd --scenario=chieftain-melee --k1j -Realtime` (`1600×900`, 180 frames, Forward+ Vulkan):

| Metric | Baseline (`ui-base-perf-1797968707-2`) | After Full Rollout (`sliceC-perf-1797972995`) | Delta |
| --- | ---: | ---: | ---: |
| Wall Frame Median | 11.116 ms | **9.049 ms** | -2.067 ms |
| Wall Frame p95 | 15.282 ms | **14.197 ms** | -1.085 ms |
| Viewport GPU Median | 1.316 ms | **1.326 ms** | +0.010 ms |
| Render CPU Median | 1.631 ms | **1.373 ms** | -0.258 ms |
| Draw Calls Median | 1,187.5 | **1,188.5** | +1.0 |
| Frames Over 16.7 ms | 5 / 180 | **5 / 180** | 0 |

- **Binary budget:** `check_binary_budget.ps1 -Staged` passed (`BINARY BUDGET OK`; `assets/` at HEAD is `130.34 MB` of the 300 MB overhaul cap and well under the 200 MB V1 trim target).
- **Platform note:** Verified on Linux Mint 22.3 Forward+ Vulkan; Windows runtime parity awaits Windows execution evidence.
