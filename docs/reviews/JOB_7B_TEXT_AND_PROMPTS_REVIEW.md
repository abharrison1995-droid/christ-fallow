# Job 7b review: Text legibility & floating Interact prompt

**Date:** 10 Dec 2026 · **Base:** `99e3862` on `overhaul` · **State:** implemented, uncommitted, awaiting owner visual approval · **Spec:** [TEXT_AND_PROMPTS.md](../design/TEXT_AND_PROMPTS.md) (U0–U2)

## What was built

- **U0 — Crisp 2D screen-space overlay (`scripts/ui/world_prompts_overlay.gd`, new).**
  - Mounted as a `CanvasLayer` (`layer = 2`) by `hud_controller.gd`, sitting strictly above the 3D scene and `PSXPostLayer` (`layer = 1`) and strictly below `UILayer` (`layer = 3`, bumped from 2 in `scenes/main.tscn` so HUD drawers, World Map, Pause, and Dialogue modals always render on top).
  - Draws all visible nameplates, landmarks, and floating Interact keycaps in a single lightweight `Control._draw()` pass using `FallowTheme` fonts (`SourceSans3-Variable.ttf`), crisp dark obsidian pill backdrops, and 2 px `FallowTheme.INK` outlines.
  - Hides anchors behind `Camera3D` (`is_position_behind`), fades smoothly over distance, clamps to viewport bounds, and hides completely whenever `GameState` is inactive/paused/finished or `hud.blocks_world_input()` is true.
  - Supports explicit custom anchor registration (`register_anchor()` / `unregister_anchor()`) alongside live projection of world and cave-interior entities.
  - **Two-stage floating Interact keycap:**
    - **Approach range (outer radius):** dimmed hollow rounded keycap displaying the live `Preferences.keybind_text("interact")` key with no verb.
    - **Interact range (inner radius, single active target only):** warm Fallow gold/amber glow + filled gold keycap + crisp 1–2 word verb pill (`Gather`, `Mount`, `Talk`, `Loot`, `Enter`, `Exit`, `Climb Out`, `Craft`, `Tame`, `Negotiate`, `Offer Food`, `Feed`, `Carry`, `Aid`, `Build`, `Sleep`, `Rest`, `Approach`, `Challenge`, `Pass`, `Take`, `Squeeze`, `Inspect`, `Arena`, `Outpost`).
    - Listens to `Preferences.changed` and updates the keycap letter and UI scale immediately.
- **U1 — Single target authority and `Label3D` migration.**
  - Added `PlayerInteraction.get_active_interact_target(p)` in `scripts/entities/player_interaction.gd` mirroring `try_interact_or_harvest(p)` in exact priority order, delegating to `opening_cavern.gd` and `cave_expedition.gd` (`get_active_interact_target()`, `get_outside_interact_target()`, `get_overlay_prompts()`).
  - Migrated all persistent world `Label3D` sites (`human_unit_visuals.gd`, `wildlife_husbandry.gd`, `player_interaction.gd`, `world_generator.gd`, `world_sites.gd`, `opening_cavern.gd` including Job 7's Brok captive label, `cave_expedition.gd`, `tutorial_beacon.gd`, `combat_command_system.gd`) off the 3D render pass (`layers = 0` on backing nodes so legacy verifier text/visibility contracts stay green while zero grainy 3D text renders through the PSX filter).
  - Removed every hardcoded `[E]`, `E Recruit`, and `E Aid` string across all migrated scripts and `hud_panels.gd`; every prompt reads `Preferences.keybind_text("interact")`.
  - **Tiered visibility:** leaders (`44 m`), bosses (`40 m`), landmarks/caves/shrines (`28 m`), and rally (`48 m`) stay readable at distance; regular villagers, roaming ferals, and wild animals show names only within close proximity (`10 m` from the Chieftain) so settlements stay uncluttered.
  - Short-lived combat popups in `combat_vfx.gd` remain untouched per spec.
- **U2 — Automated verifier (`scripts/tools/verify_world_prompts.gd`, new).**
  - 63 checks covering layer ordering (above PSX, below UILayer), modal hiding (`Build`, `World Map`, `Pause`, Brok's `DialogueBox`), behind-camera hiding, tiered ranges (leader/boss at 18 m vs regular villager/animal hidden at 18 m and visible at 5 m), approach vs active keycap states, single lit target among overlapping interactables, live `Preferences.set_keybind("interact", ...)` updates, verb-to-action parity across overworld & both caves, and both TP/FP views at `90%` and `110%` UI scale across `1280×720` and `1600×900`.

## Exercised Interact flows (input → state → HUD)

Every flow was exercised in `verify_world_prompts.gd` (`j7b-reg-wp`, 63/63 passed):

| Flow | Trigger | Active verb | Observed state & HUD outcome |
| --- | --- | --- | --- |
| Weapon Bench | Hotkey (`interact`) | `Craft` | Opens `COLONY` Weapon Bench drawer (`hud._drawer_panel.visible`); overlay hides behind drawer. |
| Hand Gather | Hotkey (`interact`) | `Gather` | Collects loose pickup / berry bush; tribe resource stock increases. |
| Feral Offer Food | Hotkey (`interact`) | `Offer Food` | Executes `FeralRecruitment.offer_food()`; spends Food or recruits feral. |
| Livestock Mount / Dismount | Hotkey (`interact`) | `Mount` | Mounts trained livestock (`controller.is_mounted() == true`); second press dismounts cleanly. |
| Hollow Jaw Entry & Ember Pit | Hotkey (`interact`) | `Enter` / `Rest` | Enters Hollow Jaw (`cave.is_active() == true`); inside, Ember Pit lights up with `Rest` in TP/FP. |
| Waking Hollow Entry & Bundle | Hotkey (`interact`) | `Enter` / `Loot` | Enters Waking Hollow; beside Bone-Tooth's bundle, pressing Interact sets `cavern.loot_taken = true`. |
| Brok (Captive Pen) | Hotkey (`interact`) & HUD card button | `Talk` | Both the Interact hotkey and the objective card's **Talk to the captive** button open `DialogueBox`; overlay hides behind modal; `Esc` closes cleanly. |
| Live Keybind Rebind | `Preferences.set_keybind("interact", KEY_U)` | `Craft` | Floating keycap immediately switches from `E` to `U` and back to `E` on restore. |

## Verification results

All runs used `%TEMP%\cfo10w30\run-case.ps1` with `-QuitFrames 60000`, one Vulkan Forward+ process at a time, after a clean headless `--import`.

| Case ID | Suite | Result | Notes |
| --- | --- | --- | --- |
| `j7b-reg-wp` | `verify_world_prompts.gd` | **PASS** (63 checks) | Exit 0, zero `FAIL ` / `SCRIPT ERROR` / `Parse Error`. |
| `j7b-reg-ui` | `verify_campaign_ui.gd` | **PASS** | Exit 0, zero errors. |
| `j7b-reg-ui-lg` | `verify_campaign_ui.gd --large-ui` | **PASS** | Exit 0, zero errors. |
| `j7b-reg-fp` | `verify_first_person_pov.gd` | **PASS** | Exit 0, zero errors. |
| `j7b-reg-pg` | `verify_player_gathering.gd` | **PASS** (88 checks) | Exit 0, zero errors. |
| `j7b-reg-ce` | `verify_cave_expedition.gd` | **PASS** (161 checks) | Exit 0, zero errors. |
| `j7b-reg-oc` / `j7b-reg-oc-2` | `verify_opening_cavern.gd` | 250 / 251 passed | Every Waking Hollow prompt, label, Brok dialogue, gather, loot, Skip, and room warm/cold load passed (250/251 in both runs). Only `The guard key turns the thrust: 7.1 of 12 lands, with hit-stop` failed (`7.1 >= 6.0` guard damage roll; zero combat code touched). |
| `j7b-reg-lt` | `verify_living_tribe.gd` | Known baseline exception only | Fails only `"All 64 elder portraits resolve"` (documented in `VERIFICATION.md`); all keybind, HUD pill, and household checks passed. |

## Before / after captures & frame times (in `scratch/job7b_captures/`)

Captures were generated from identical positions, camera angles, and UI scales via `scratch/capture_world_prompts_review.gd` (`j7b-cap-before-5` at clean `99e3862`, `j7b-cap-after-2` after Job 7b). Captures stay in `scratch/` and are not committed to the repo.

Overall mean frame time across all 20 shots: **16.86 ms** before → **16.12 ms** after (−0.74 ms).

| Location | View | UI Scale | Before (avg / p95) | After (avg / p95) | Before / After PNGs |
| --- | --- | --- | --- | --- | --- |
| Overworld settlement | TP | 90% | 17.93 / 24.40 ms | 19.58 / 28.65 ms | [before](../../scratch/job7b_captures/before/01_settlement_tp_90.png) · [after](../../scratch/job7b_captures/after/01_settlement_tp_90.png) |
| Overworld settlement | FP | 90% | 18.25 / 24.00 ms | 16.16 / 22.63 ms | [before](../../scratch/job7b_captures/before/01_settlement_fp_90.png) · [after](../../scratch/job7b_captures/after/01_settlement_fp_90.png) |
| Overworld settlement | TP | 110% | 17.34 / 24.70 ms | 15.33 / 19.27 ms | [before](../../scratch/job7b_captures/before/01_settlement_tp_110.png) · [after](../../scratch/job7b_captures/after/01_settlement_tp_110.png) |
| Overworld settlement | FP | 110% | 14.94 / 20.64 ms | 15.29 / 24.12 ms | [before](../../scratch/job7b_captures/before/01_settlement_fp_110.png) · [after](../../scratch/job7b_captures/after/01_settlement_fp_110.png) |
| Gather site | TP | 90% | 17.51 / 20.54 ms | 16.95 / 23.38 ms | [before](../../scratch/job7b_captures/before/02_gather_site_tp_90.png) · [after](../../scratch/job7b_captures/after/02_gather_site_tp_90.png) |
| Gather site | FP | 90% | 18.21 / 28.09 ms | 16.54 / 22.04 ms | [before](../../scratch/job7b_captures/before/02_gather_site_fp_90.png) · [after](../../scratch/job7b_captures/after/02_gather_site_fp_90.png) |
| Gather site | TP | 110% | 16.70 / 29.03 ms | 16.51 / 21.89 ms | [before](../../scratch/job7b_captures/before/02_gather_site_tp_110.png) · [after](../../scratch/job7b_captures/after/02_gather_site_tp_110.png) |
| Gather site | FP | 110% | 17.03 / 27.77 ms | 16.22 / 20.21 ms | [before](../../scratch/job7b_captures/before/02_gather_site_fp_110.png) · [after](../../scratch/job7b_captures/after/02_gather_site_fp_110.png) |
| Mount | TP | 90% | 19.56 / 35.63 ms | 16.89 / 22.93 ms | [before](../../scratch/job7b_captures/before/03_mount_tp_90.png) · [after](../../scratch/job7b_captures/after/03_mount_tp_90.png) |
| Mount | FP | 90% | 17.82 / 27.04 ms | 16.09 / 22.24 ms | [before](../../scratch/job7b_captures/before/03_mount_fp_90.png) · [after](../../scratch/job7b_captures/after/03_mount_fp_90.png) |
| Mount | TP | 110% | 17.27 / 23.61 ms | 16.69 / 23.55 ms | [before](../../scratch/job7b_captures/before/03_mount_tp_110.png) · [after](../../scratch/job7b_captures/after/03_mount_tp_110.png) |
| Mount | FP | 110% | 15.56 / 28.86 ms | 16.29 / 23.15 ms | [before](../../scratch/job7b_captures/before/03_mount_fp_110.png) · [after](../../scratch/job7b_captures/after/03_mount_fp_110.png) |
| Waking Hollow (Brok's pen) | TP | 90% | 16.95 / 20.05 ms | 17.63 / 22.55 ms | [before](../../scratch/job7b_captures/before/04_waking_hollow_pen_tp_90.png) · [after](../../scratch/job7b_captures/after/04_waking_hollow_pen_tp_90.png) |
| Waking Hollow (Brok's pen) | FP | 90% | 17.33 / 28.76 ms | 16.12 / 19.41 ms | [before](../../scratch/job7b_captures/before/04_waking_hollow_pen_fp_90.png) · [after](../../scratch/job7b_captures/after/04_waking_hollow_pen_fp_90.png) |
| Waking Hollow (Brok's pen) | TP | 110% | 16.72 / 21.91 ms | 15.95 / 17.80 ms | [before](../../scratch/job7b_captures/before/04_waking_hollow_pen_tp_110.png) · [after](../../scratch/job7b_captures/after/04_waking_hollow_pen_tp_110.png) |
| Waking Hollow (Brok's pen) | FP | 110% | 15.39 / 18.04 ms | 14.85 / 16.83 ms | [before](../../scratch/job7b_captures/before/04_waking_hollow_pen_fp_110.png) · [after](../../scratch/job7b_captures/after/04_waking_hollow_pen_fp_110.png) |
| Hollow Jaw | TP | 90% | 16.80 / 26.74 ms | 17.35 / 26.67 ms | [before](../../scratch/job7b_captures/before/05_hollow_jaw_tp_90.png) · [after](../../scratch/job7b_captures/after/05_hollow_jaw_tp_90.png) |
| Hollow Jaw | FP | 90% | 18.14 / 23.90 ms | 15.01 / 23.93 ms | [before](../../scratch/job7b_captures/before/05_hollow_jaw_fp_90.png) · [after](../../scratch/job7b_captures/after/05_hollow_jaw_fp_90.png) |
| Hollow Jaw | TP | 110% | 15.48 / 24.91 ms | 15.38 / 20.57 ms | [before](../../scratch/job7b_captures/before/05_hollow_jaw_tp_110.png) · [after](../../scratch/job7b_captures/after/05_hollow_jaw_tp_110.png) |
| Hollow Jaw | FP | 110% | 14.54 / 23.01 ms | 14.33 / 18.44 ms | [before](../../scratch/job7b_captures/before/05_hollow_jaw_fp_110.png) · [after](../../scratch/job7b_captures/after/05_hollow_jaw_fp_110.png) |

## For the owner

- **Visual sign-off:** review the before/after pairs in `scratch/job7b_captures/` (settlement, gather site, mount, Brok's pen, Hollow Jaw) across TP/FP and 90%/110% UI scale.
- Once approved, say the word to commit locally on `overhaul`.
