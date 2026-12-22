# Debug Draw 3D Integration & Physical Combat Diagnostics · 22 Dec 2026

Controlled developer-tool integration of **Debug Draw 3D 1.7.3** (MIT license) built on top of the verified [Linux baseline stabilisation](LINUX_BASELINE_2026_12_22.md) in the isolated `job/debug-draw-3d` worktree (`59175f9` + `stabilisation.patch`).

- **Environment:** Linux Mint 22.3, Ryzen 5 5600, RTX 3060 Ti, Godot 4.8 stable Forward+ Vulkan at 1600×900.
- **Scope:** Strictly read-only developer diagnostics. Zero changes to combat physics, weapon tuning, damage, momentum, AI, Jolt settings, or save format.
- **Combat north star:** Moves development toward the [Half Sword-style physical attacks north star](../design/PHYSICAL_COMBAT.md#combat-north-star-half-sword-style-physical-attacks-owner-19-dec) by making mouse target vs actual hand/grip lag, tip momentum after mouse stop (`FOLLOW-THROUGH`), arm reach stops, contact normals, penetration depth, and 12-bone Tier A physical body/joint alignment directly observable during live play and scripted checks.
- **Windows runtime note:** The official `template_release.enabled` Windows DLL is staged beside the Linux SO for optional local use and excluded from release exports, **but Windows runtime execution was not tested on this Linux workstation**. Do not assume Windows runtime compatibility until verified on Windows.

---

## 1. Root Cause of Experiment 01's Editor Import Failure

Experiment 01 observed exit code `134` (`SIGABRT`) and `_DebugDraw3DAssetLibraryUpdateChecker: Failed to connect. Error: Can't resolve` on cold `--headless --editor --import`.

Reproducing the import under `gdb` and isolating variants established **two separate issues**:

1. **Godot 4.8 cold-import crash (exit 134):** When `.godot/extension_list.cfg` does not yet exist, `EditorFileSystem::first_scan_filesystem` discovers `debug_draw_3d.gdextension` mid-scan, loads the GDExtension late, and then `--import` immediately tears down the editor — triggering a `SIGSEGV` inside Godot 4.8 teardown (`abort` -> exit 134). This reproduced identically with both `libdd3d.linux.editor.x86_64.so` and `libdd3d.linux.template_release.x86_64.enabled.so`, and with both `reloadable = false` and `reloadable = true`. Warm imports (once `.godot/extension_list.cfg` existed) exited `0`.
2. **Editor-library network calls & telemetry:** `libdd3d.linux.editor.x86_64.so` (2.75 MB) initiates outbound TLS connections during headless editor startup for `_DebugDraw3DAssetLibraryUpdateChecker` and editor usage telemetry (`telemetry.dmitriysalnikov.ru`).

### Resolution

- Ship the official, SHA-256-verified **telemetry-free** runtime-enabled binaries (`libdd3d.linux.template_release.x86_64.enabled.so`, 1.23 MB, and `libdd3d.windows.template_release.x86_64.enabled.dll`, 1.45 MB; total `addons/debug_draw_3d/` size **2.6 MB**, well inside repository limits and outside `assets/`). These builds contain no editor plugin, no update checker, and no telemetry.
- Place `.gdignore` in `addons/debug_draw_3d/` (and `addons/debug_draw_3d/libs/`) so `EditorFileSystem` never scans or auto-registers the extension during cold `--headless --editor --import` and never writes `.godot/extension_list.cfg`.
- Load the extension **strictly on demand** via `GDExtensionManager.load_extension()` inside `scripts/debug/debug_draw_adapter.gd` only when `--combat-debug` is passed.
- Exclude both `addons/*` and `scripts/debug/*` in `export_presets.cfg`.

Result: Cold `--headless --editor --import` exits **`0`** with **0 stderr lines** both with the addon installed and after removing it.

---

## 2. Architecture & Dependency Boundary

```
PlayerController._ready()
  └─ checks ("--combat-debug" in OS.get_cmdline_user_args())
     and ResourceLoader.exists("res://scripts/debug/combat_diagnostics.gd")
       └─ lazy load() ──► scripts/debug/combat_diagnostics.gd
                            ├─ reads live state from SolidWeaponMelee, PhysicalFist,
                            │  PhysicalHaft, PhysicalChieftain, PhysicalBody,
                            │  PhysicalTierManager, ChieftainCombat (read-only)
                            ├─ renders screen-space HUD/legend (CanvasLayer 50)
                            ├─ manages optional side-view observer Camera3D
                            └─ calls ──► scripts/debug/debug_draw_adapter.gd
                                           └─ sole boundary to DebugDraw3D via
                                              GDExtensionManager.load_extension() +
                                              dynamic Engine.get_singleton("DebugDraw3D")
```

- **Zero mandatory addon references:** No gameplay script mentions `DebugDraw3D`, `DebugDraw2D`, `GDExtensionManager`, or `addons/`.
- **Zero cost when disabled:** Without `--combat-debug`, neither `combat_diagnostics.gd`, `debug_draw_adapter.gd`, nor the native GDExtension is loaded (`Engine.has_singleton("DebugDraw3D") == false`).
- **Graceful fallback when addon is absent:** If `addons/debug_draw_3d/` is deleted and `--combat-debug` is still passed, the adapter reports `addon absent`, all 3D calls no-op safely, and the screen-space HUD telemetry, layer toggles, side-view camera, and `--combat-debug-trace` continue working with zero errors.
- **Minimal passive gameplay hooks:**
  - `scripts/entities/player_controller.gd`: lazy mount in `_ready()` behind `--combat-debug` + clean removal in `_exit_tree()`.
  - `scripts/entities/solid_weapon_melee.gd`: three passive telemetry scalars (`last_damage`, `last_contact_tick`, `last_drag_tick`) written alongside existing contact metrics; never read by physics, damage, or AI.
- **Swappable renderer:** Replacing Debug Draw 3D with a native Godot `ImmediateMesh` backend later only requires editing `scripts/debug/debug_draw_adapter.gd`.

---

## 3. Developer Controls & Launch Instructions

### Launch Flags

Diagnostics are **disabled by default**. Enable with `--combat-debug`:

- `--combat-debug` — Mounts combat diagnostics and dynamically loads `DebugDraw3D 1.7.3` if present.
- `--combat-debug-side=right|left` — Starts in right or left side-view inspection mode (third person).
- `--combat-debug-layers=weapon,trail,contact,limits,body` (or `all` / `none`) — Selects initial active layers.
- `--combat-debug-hud=full|compact|off` — Sets initial screen-space HUD/legend density.
- `--combat-debug-xray` — Starts with depth testing disabled (`no_depth_test = true`).
- `--combat-debug-trace` — Prints per-tick `DIAG_TRACE` JSON telemetry during active strokes.

Launcher shortcuts (disabled by default):

```powershell
# K1j sparring range with diagnostics and right side-view
pwsh -NoProfile -File ./tools/play_k1j.ps1 -Weapon STONE_SPEAR -CombatDebug -SideView right
pwsh -NoProfile -File ./tools/play_k1j.ps1 -Weapon WAR_CLUB -CombatDebug

# Owner combat tour with diagnostics
pwsh -NoProfile -File ./tools/play_combat.ps1 -CombatDebug
```

### Runtime Hotkeys (active only when `--combat-debug` is enabled)

Selected from verified unused keys (`F1`–`F10`, `1`–`8`, `Q/E/T/X/Z/J/U/O/Space/Alt/Shift/Ctrl` remain untouched):

| Hotkey | Action |
|---|---|
| `F11` or `\` | Toggle diagnostic overlay & HUD visibility on/off |
| `Shift+F11` | Cycle screen-space telemetry/legend panel: `Full` → `Compact` → `Hidden` |
| `F12` | Cycle side-view inspection camera: `Off` → `Right Side` → `Left Side` → `Off` |
| `Shift+F12` | Toggle 3D depth behavior: `Depth-Tested` vs `X-Ray` (`no_depth_test`) |
| `Ctrl+F1` | Toggle Layer 1 — **Weapon & Target** (mouse target, hand/grip, shaft/CoM, intended vs achieved) |
| `Ctrl+F2` | Toggle Layer 2 — **Trajectory & Velocity** (phase-coloured tip trail, head & hand velocity arrows) |
| `Ctrl+F3` | Toggle Layer 3 — **Contact & Blocks** (contact points, surface normals, wall/shield/guard blocks) |
| `Ctrl+F4` | Toggle Layer 4 — **Limits & Errors** (arm reach ring/limit flash, haft pin gap, shaft lag arc, body joint stretch) |
| `Ctrl+F5` | Toggle Layer 5 — **Body Diagnostics** (12-bone collision capsules, skeleton-to-body alignment, joints, limb/CoM velocity, ConeTwist limits, muscle slack, grabs/kicks) |
| `Ctrl+F6` | Toggle all 5 layers on/off |

### Improvements Over Experiment 01

- Replaced overlapping 3D floating text labels with a right-anchored screen-space panel (`CanvasLayer` layer 50, `MOUSE_FILTER_IGNORE`) that dynamically clears `_top_bar` at every UI scale and never intersects `_objective_panel`, `_minimap_panel`, `_squad_bar`, or the combat tour legend.
- Added an embedded colour-swatched legend directly inside the panel.
- Added phase-coloured trajectories (`INPUT` cyan, `FOLLOW-THROUGH` amber-gold, `GUARD` cool blue, `CONTACT` crimson, `BLOCKED` bright orange) and fading contact markers instead of permanently latched labels.
- Added a read-only side-view observer camera (`F12`) framed so both adult fighters sit clearly left of the telemetry panel without altering `cam_yaw` or combat aim.
- Quantized Debug Draw 3D scoped thickness into two shared buckets (`0.0` wireframe and `0.010` bold) and synced HUD text refreshes to the 60 Hz physics tick.

---

## 4. Verification Results (Configs A, B, C, D & Baseline Gates)

All runs executed sequentially (one Forward+ Vulkan process at a time) through `/tmp/cfo10w30/run-case.ps1` with `source ~/Godot/4.8-stable/cf-qa-env.sh`, `-QuitFrames 60000`, isolated user data, exit `0`, explicit pass markers, and zero `FAIL `, `SCRIPT ERROR`, or `Parse Error` lines across both `console.log` and `stderr.log`.

### Cold Headless Editor Imports

| Configuration | Exit | Stderr lines | Notes |
|---|---:|---:|---|
| With addon installed (`import-with-addon`) | 0 | 0 | No `.godot/extension_list.cfg` created; zero network calls |
| Addon removed (`import-removed`, Config A/D) | 0 | 0 | Clean full reimport |
| Addon restored (`import-restored`) | 0 | 0 | Reproducible clean import |

### Baseline & Combat Verification Matrix

| Suite & flags | Config | Result | Case ID |
|---|---|---|---|
| `verify_physical_combat.gd --k1j-only` | B (disabled) | PASSED (26 checks) | `dd3d-cfgb-k1j-fists-7485f8cf-9f37-42cf-9c9e-19dd4e3c90a9` |
| `verify_physical_combat.gd --k1j-only --combat-debug` | C (enabled) | PASSED (26 checks) | `dd3d-cfgc-k1j-fists-fb25dfba-aa98-4ecc-84a9-87c7752edece` |
| `verify_physical_combat.gd --k1j-only` | A/D (removed) | PASSED (26 checks) | `dd3d-cfgd-k1j-fists-9e10aa33-6cdf-4109-9ef8-2476213c0e1b` |
| `verify_physical_combat.gd --k1j-weapons-only` | B (disabled) | PASSED (87 checks) | `dd3d-cfgb-k1j-hafts-bce45566-6877-4ff2-9023-4172c4168d24` |
| `verify_physical_combat.gd --k1j-weapons-only --combat-debug` | C (enabled) | PASSED (87 checks) | `dd3d-cfgc-k1j-hafts-2b8fda32-1ae0-4293-b46d-c424a2bf0a11` |
| `verify_physical_combat.gd --k1j-blades-only` | B (disabled) | PASSED (114 checks) | `dd3d-cfgb-k1j-blades-d9136275-e68b-4866-8b1b-83933962bf36` |
| `verify_physical_combat.gd --k1j-blades-only --combat-debug` | C (enabled) | PASSED (114 checks) | `dd3d-cfgc-k1j-blades-d062f6b3-8871-4567-a336-62b1ddf37842` |
| `combat_playtest.gd --play --k1j --tour-check` | B (disabled) | PASSED (71 checks) | `dd3d-cfgb-tour-0d0255f5-eff3-4e5b-ae41-e98ec298cb83` |
| `combat_playtest.gd --play --k1j --tour-check --combat-debug` | C (enabled) | PASSED (71 checks) | `dd3d-cfgc-tour-e16cd3f0-f122-43de-a798-2aeae5c43720` |
| `verify_audio_system.gd --combat-cues` | B (disabled) | PASSED (25 checks) | `dd3d-cfgb-cues-0babb299-b4e1-4430-9400-2d1e457ed406` |
| `verify_audio_system.gd --combat-cues --combat-debug` | C (enabled) | PASSED (25 checks) | `dd3d-cfgc-cues-44c33f1b-0b3f-4ab7-87ae-0ea6499432fb` |
| `verify_first_person_pov.gd --skinned-tribesman-trial` | B (disabled) | PASSED | `dd3d-cfgb-fp-pov-a9b5f3aa-8ac4-4909-aaa7-8633fd19502c` |
| `verify_first_person_pov.gd --skinned-tribesman-trial --combat-debug` | C (enabled) | PASSED | `dd3d-cfgc-fp-pov-ec30583b-c569-46d0-a557-dc4dc84d39d5` |
| `verify_campaign_ui.gd --large-ui` | B (disabled) | PASSED (175 checks) | `dd3d-cfgb-ui-2587f3bd-49da-4ecc-9f12-79eacb998288` |
| `verify_campaign_ui.gd --large-ui --combat-debug` | C (enabled) | PASSED (175 checks) | `dd3d-cfgc-ui-92f5ce5d-9215-4312-ae11-e6d87e83422c` |
| `verify_campaign_save.gd` | B (disabled) | PASSED (417 checks) | `dd3d-cfgb-save-441eb585-1920-444a-98bc-ccdeb46ca7c0` |
| `verify_campaign_save.gd --combat-debug` | C (enabled) | PASSED (417 checks) | `dd3d-cfgc-save-aaf17a1a-0146-414a-9cb1-2efa03a24819` |
| `verify_audio_system.gd` | B (disabled) | PASSED (300 checks) | `dd3d-cfgb-audio-75a410c5-7ba4-4e3f-977c-eb77930250b1` |
| `verify_valley_assets.gd` | B (disabled) | PASSED (186 checks) | `dd3d-cfgb-assets-d1b58527-7c9a-4b11-a07d-d0f3c928af3b` |
| `verify_diag_determinism.gd` (disabled guard + 120-tick trace) | B (disabled) | PASSED (2 checks) | `dd3d-final-det-b-8e2cabcc-c7a6-4420-9191-cc00f770ce70` |
| `verify_diag_determinism.gd --combat-debug --expect-addon` | C (enabled) | PASSED (23 checks) | `dd3d-final-det-c-be6ce3f3-f520-4795-a5b4-3cef1760f77e` |
| `verify_diag_determinism.gd` (addon removed) | A/D (removed) | PASSED (2 checks) | `dd3d-cfgd-det-off-98f6ac92-9610-4dd4-b111-08433f486b61` |
| `verify_diag_determinism.gd --combat-debug` (addon absent fallback) | A/D (removed) | PASSED (23 checks) | `dd3d-cfgd-det-on-9f330d2a-98cd-4e04-815b-eb2348326b63` |

- **Separate baseline defect noted (not caused by diagnostics):** One cold (no `--height-dir`) Config B run of `verify_campaign_save.gd` (`dd3d-cfgb-save-451156de-24d4-4b69-ba6d-6ca02e62057d`, diagnostics disabled/unloaded) reproduced the pre-existing intermittent Slice 0B Guard vs Wolf miss recorded in [LINUX_BASELINE_2026_12_22.md](LINUX_BASELINE_2026_12_22.md) (`Guard probe seed 48119, guard (130.2234, 140.6027, -87.99822), wolf (132.0, 140.6027, -88.0), weapon STONE_SPEAR, target is wolf true`). Both matched `--height-dir` Config B and Config C runs passed all 417 checks cleanly.

### Deterministic Trace Parity & Export Exclusion

- **Deterministic physics parity:** Comparing 120 per-tick samples across six K1j scenarios (fist chest hit, fist slow guard, Stone Spear sweep, War Club 2H smash, first-person Obsidian Cleaver cut, and Wood Shield block) yielded **0 mismatches** across Config A/D (absent), Config B (disabled), Config C (`--combat-debug` enabled), and Config A/D (`--combat-debug` graceful fallback) in tip position, grip position, head speed, contact tick, contact kind, hit part, penetration depth, inflicted damage, and stamina.
- **Release export exclusion:** Exporting `"Windows Desktop"` PCKs via `--export-pack` produced **2,699 identical entries**, exit `0`, **0 stderr lines**, and **0 matches** for `addons/`, `scripts/debug/`, `.so`, `.dll`, or `.gdextension`, both with the addon installed (`export-check/with-addon`) and after removing it (`export-check/without-addon`).

---

## 5. Performance Measurements (Disabled vs Enabled)

Matched interleaved `-Realtime` runs (`--warmup=45 --samples=180`, 1600×900 Forward+ Vulkan, MSAA 1, sun shadows) on the final code:

| Scenario | Config B Disabled (median wall / p95 / draws) | Config C `--combat-debug` All 5 Layers (median wall / p95 / draws) | Measured Overhead | Baseline Reference (`LINUX_BASELINE_2026_12_22.md`) |
|---|---|---|---|---|
| 600-point battle (`bench2-caps` r1, r2) | 3.093, 3.205 ms / 6.925, 6.670 ms / 645, 642 | 4.608, 4.796 ms / 9.331, 9.289 ms / 721, 727 | +1.55 ms, +80 draws | 3.187 ms |
| 1,500-point battle (`bench2-caps` r1, r2) | 4.918, 4.735 ms / 11.813, 12.237 ms / 1156, 1158 | 11.186, 9.660 ms / 16.784, 13.079 ms / 1238, 1238 | +5.60 ms, +81 draws | 4.279 ms |
| 3,000-point battle (`bench2-caps` r1, r2) | 4.516, 3.802 ms / 10.450, 9.525 ms / 1382, 1356 | 7.129, 6.902 ms / 12.148, 12.055 ms / 1444, 1452 | +2.86 ms, +79 draws | 3.868 ms |
| First-person K1j melee (`bench2-fp` r1, r2) | 8.328, 5.796 ms / 13.444, 12.154 ms / 1196, 1187 | 11.173, 11.181 ms / 15.252, 14.155 ms / 1270, 1270 | +4.12 ms, +78 draws | 5.479 ms |

Benchmark Case IDs:
- Disabled FP: `dd3d-bench2-fp-off-r1-c4a95e9f-734b-4c08-a830-4e6fcd140de6`, `dd3d-bench2-fp-off-r2-a02e1bfc-27da-484e-8acd-64d885d8824a` (plus pre-opt r1–r3: `7da09347`, `1765326e`, `f8ea6cfd`)
- Enabled FP: `dd3d-bench2-fp-on-r1-3058a8b7-9ee8-4be4-9cad-60fb33e9c30f`, `dd3d-bench2-fp-on-r2-a89bf734-112c-4bf4-b6b3-f6f93c4c56c0`
- Disabled Custom Caps: `dd3d-bench2-caps-off-r1-e0d20918-e63d-433b-963e-45203fbce35c`, `dd3d-bench2-caps-off-r2-27c9d3c2-a040-499e-a171-4da9de3c8553`
- Enabled Custom Caps: `dd3d-bench2-caps-on-r1-8efeea1d-1b4e-46ae-b4e3-38cf2458b4b7`, `dd3d-bench2-caps-on-r2-49b512dd-e430-460e-bc08-cb618cc6efaa`

**Interpretation:**
- **Disabled overhead is zero** (neither diagnostic scripts nor the GDExtension load).
- **Enabled overhead** (~1.5–5.6 ms depending on active Tier A body count and ~78–81 draw calls from the 2D screen-space legend widgets plus Debug Draw 3D's primitive MultiMeshes) keeps all tested scenarios comfortably below the 16.7 ms (60 fps) desktop budget even with all 5 layers and the full legend active. Turning off Layer 5 (`Ctrl+F5`) or hiding the legend (`Shift+F11`) reduces enabled overhead further during dense battles.
- Occasional single-frame spikes (up to ~56–106 ms in `600`-point and first-person runs) occur identically in both disabled and enabled runs and match the pre-existing baseline spikes under separate investigation.

---

## 6. Visual Evidence (Stored Outside Repository)

All captures live under `/home/alex/Desktop/cf-lab-59175f992d/debug-draw-3d/media/` (Case IDs `dd3d-media-ordinary-a5002fe0-65ec-4e50-80fb-2485aa116672` and `dd3d-media-enabled-v2-1dd4c196-684d-42fd-97ec-19a34fb254f0`):

- **Before / After ordinary HUD:** `01_ordinary_gameplay.png` vs `02_overlay_enabled.png`
- **Side-view weapon movement:** `03_side_view_spear.png`, `clip_side_spear.mp4`
- **First-person movement:** `04_first_person_fists.png`, `04b_first_person_spear.png`, `clip_fp_combat.mp4`
- **Slow placement vs fast strikes:** `05_slow_placement.png`, `06_fast_strike_club.png`, `clip_fast_club.mp4`
- **Momentum after mouse stops:** `07_momentum_follow_through.png`, `clip_follow_through.mp4`
- **Target contact & collision response:** `08_target_contact.png`, `09a_collision_shield.png`, `09b_collision_wall.png`
- **Individual diagnostic layers:** `10_layer_1_weapon.png`, `10_layer_2_trail.png`, `10_layer_3_contact.png`, `10_layer_4_limits.png`, `10_layer_5_body.png`

---

## 7. Removal & Rollback Instructions

### Option A — Remove only the Debug Draw 3D addon (keep telemetry HUD, side-view, and trace tools)

1. Delete `addons/debug_draw_3d/`.
2. Remove `.godot/` and run `"$GODOT_EXE" --headless --editor --path . --import` (exits `0`).
3. Everything compiles and passes with zero errors; `--combat-debug` degrades safely to HUD/side-view/trace mode (`addon absent`).

### Option B — Full rollback of all diagnostics

1. Delete `addons/debug_draw_3d/` and `scripts/debug/`.
2. Revert the 6-line lazy mount in `scripts/entities/player_controller.gd`, the 3 passive telemetry scalars in `scripts/entities/solid_weapon_melee.gd`, the `-CombatDebug` switch in `tools/play_k1j.ps1` and `tools/play_combat.ps1`, and `addons/*,scripts/debug/*` in `export_presets.cfg`.
3. Re-run `--headless --editor --path . --import`.

---

## 8. Recommendation on Retaining Debug Draw 3D

**Recommend RETAINING Debug Draw 3D 1.7.3 as an optional developer-only dependency** under the exact boundary implemented here:

- The Experiment 01 import crash and telemetry concerns are completely eliminated by using the official `template_release.enabled` binaries behind `.gdignore` with on-demand `GDExtensionManager.load_extension()`.
- Production gameplay, default launches, and release exports incur **zero** runtime, memory, or package footprint.
- All 3D primitives (thick lines, arrows, spheres, capsules, boxes, depth/X-ray toggles) render cleanly in Forward+ Vulkan without writing or maintaining custom immediate-mode geometry shaders.
- Because `scripts/debug/debug_draw_adapter.gd` is the sole boundary, migrating to a native Godot `ImmediateMesh` backend later remains a single-file swap if upstream Godot/GDExtension compatibility ever breaks.

---

## 9. How These Diagnostics Support the Upcoming Active Ragdoll Phase

The next development phase (active ragdoll investigation and tuning) directly benefits from the diagnostic layers now in place:

1. **Joint stability & blowup auditing (Layers 4 & 5):** Live per-joint anchor separation (`gap`, `max_stretch`, red highlights past 20 mm) and `ConeTwistJoint3D` swing-axis/limit rings immediately reveal which joint is saturating or over-torquing during fast weapon swings, grabs, or knockdowns.
2. **Skeleton vs physical body fidelity (Layer 5):** Per-bone yellow alignment vectors (`align_mm`) quantify and expose any lag or mismatch between the Jolt rigid bodies and the rendered `Skeleton3D` pose (critical when transitioning between animated pose targets, live active-ragdoll drives, and A10 get-up clips).
3. **Whole-body balance & gait diagnostics (Layer 5):** Visualizing the core Centre of Mass (`_last_com_pos`), CoM velocity (`_last_com_vel`), and catch-up foot target (`_step_pos`) alongside limb linear velocities lets developers see stumble recovery, stance push, and out-of-stamina balance failures in real time from the `F12` side-view camera.
4. **Muscle slack & impact transfer (Layers 3 & 5):** Colour-blending struck physical capsules by `slack[i]` alongside crimson impact normals and exact damage/momentum readouts makes hit-stagger propagation and knockdown thresholds visually verifiable frame by frame.
5. **Deterministic regression guarding (`--combat-debug-trace`):** The read-only trace pattern allows future active-ragdoll solver changes to be verified against matched scripted inputs without perturbing Jolt state.
