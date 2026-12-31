# Christ Fallow engineering handoff

> **Current Solo V1 work (31 December 2026):** Start with [the current roadmap and integration gates](V1_CURRENT.md). The dated material below is a historical handoff/queue and must not be replayed as current work. Confirm the exact isolated candidate HEAD and owner approval before promotion.

**24 December 2026 · Owner playtests paused at `0a50da3`.** Use [the queue](V1_QUEUE.md) for scope and [the delivery record](archive/v1-completed/SOLO_TRACKS.md) for Q1–Q5B, Combat Polish, Wave 1 audio and Performance Spikes. The gameplay baseline is local `overhaul` at `487d5f5`. Check Git for subsequent merges and remote status.

[Agent guide](../AGENTS.md) · [Active V1 queue](V1_QUEUE.md) · [Playtests](PLAYTESTS.md) · [Verification](VERIFICATION.md) · [Refactor patterns](REFACTOR.md) · [Performance](PERFORMANCE.md)

---

## Engine and 22 December milestones

Christ Fallow runs on **Godot 4.8 (`4.8.stable.official.6b1d9928d`)**, Forward+ Vulkan, Jolt Physics (`velocity_steps=30`), and GDScript (`1600×900` base viewport). All 37 numbered V1 queue jobs (Jobs 1–37, plus A1–A10) and the 22 Dec 2026 stabilisation, diagnostics, controls, UI, and active-ragdoll milestones are **merged on `overhaul`**:

| Commit | Milestone | Review |
| --- | --- | --- |
| `819c227` | Linux Forward+ baseline stabilisation (1,200 checks across 7 suites; desktop frame benchmarks) | [LINUX_BASELINE_2026_12_22.md](reviews/LINUX_BASELINE_2026_12_22.md) |
| `af99094` | Optional `--combat-debug` physical combat diagnostics via `.gdignore`-isolated, on-demand Debug Draw 3D 1.7.3 (default disabled, excluded from exports) | [DEBUG_DRAW_3D_DIAGNOSTICS_REVIEW.md](reviews/DEBUG_DRAW_3D_DIAGNOSTICS_REVIEW.md) |
| `28749c9` | Keyboard & mouse controls overhaul (`Space` jump, `Shift` sprint, `Ctrl` crouch, `C` roll, `B` Build, `Tab` unified Tribe Hub), consolidated HUD rail, `Preferences` v1→v2 migration, and universal menu stuck-state guards | [IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md](reviews/IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md) |
| `189c0df` | Iron & Oxblood Complete UI Pack rollout: native Godot Theme (`iron_oxblood_theme.gd`), 68 2× PNG slices, Option A title fresco, OFL Cinzel + Source Sans 3 typography, and all 22 screens adapted across `1280×720`, `1600×900`, and `1920×1080` (`100%`/`110%`) | [IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md](reviews/IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md) |
| `fddf480` | Native Active Ragdoll upgrades (60 Hz Chieftain + Spine motor, directional alive fall bracing, progressive fatal collapse, resting-heading get-up alignment, lateral-safe catch-up stepping), peak K1j elbow-lag fix, and Option B rig/fist shaping (182 rebuilt character GLBs) | [ACTIVE_RAGDOLL_INVESTIGATION_REVIEW.md](reviews/ACTIVE_RAGDOLL_INVESTIGATION_REVIEW.md) |

- The binary check measured 146.02 MB of tracked assets at `487d5f5`, under the 200 MB release target. Recheck the candidate with `tools/check_binary_budget.ps1 -Ref HEAD`.
- **Controls (current defaults):** `WASD`/Arrows move, `Space` jump/double jump, `Shift` sprint/gallop (hold), `Ctrl` stealth crouch toggle, `C` dodge roll, `E` interact / grab right, `Q` grab left, `T` thrust, `X` kick, `F` quick throw, `Z` 1P/3P POV toggle, `J` mouse look / cursor toggle, `B` Build, `Tab` unified Tribe Hub (including Pack and Armory & Crafting), `K` Pack, `M` World Map, `P` Pause. See [README.md](../README.md).
- **Combat direction:** Half Sword-style mouse-driven physical attacks (`--k1j` drive, momentum, follow-through, whole-body Spine+Chest co-rotation). Read the [Combat north star](design/PHYSICAL_COMBAT.md#combat-north-star-half-sword-style-physical-attacks-owner-19-dec) before any combat change.

---

## Locked architecture & scope decisions

1. **Plugin evaluation (7 experiments closed, 22 Dec 2026):**
   - **Debug Draw 3D 1.7.3** — retained strictly as an optional, `.gdignore`-isolated, export-excluded developer tool (`--combat-debug`).
   - **Active Ragdoll** — rejected external `godot-active-ragdoll` addon; implemented native upgrades inside Christ Fallow's 12-bone Jolt rig (`physical_body.gd`, `physical_recovery.gd`, `physical_chieftain.gd`).
   - **Dialogue Manager** — deferred until narrative complexity warrants it.
   - **ThemeGen, Spatial Audio Player 3D, LimboAI, ProtonScatter** — left outside production.
   - **GodotSteam & Co-op (Jobs 22, 25, 26)** — frozen until after Solo V1 is complete.
2. **Faith deferral (Job 29):** `GameData.FAITH_ENABLED` stays `false` for Solo V1 (`--faith-enabled` restores it for QA). Always read patrons and tenets through `GameData.patron_of()` and `GameData.tenets_of()`.
3. **Lore & names:** The first companion is **Barrius of Ugh**. Other unconfirmed names remain placeholders pending the owner's human-written lore. Preserve internal IDs and Save v5 compatibility when updating display names.
4. **Audio (Job 38):** Wave 1 is integrated at `36f5fc8`. The [remaining audio work](design/AUDIO_PIPELINE.md) is the final content pass.

---

## Active open work

The owner approved the [P1 movement mix](reviews/P1_MOVEMENT_AUDIO.md), merged in `0893809`. P2 combat handling remains separate on `job/p2-combat`. [P3 engagement](reviews/P3_ENGAGEMENT.md) is committed locally at `c197ac3`. [P4 ammunition](reviews/P4_AMMUNITION.md) is local at `8f233bb`. [P5 Waking Hollow](reviews/P5_WAKING_HOLLOW.md) is provisionally approved and local at `81a76ef`. [P6](reviews/P6_ASH_HORN.md) is approved and committed locally at `d1b7457`. The shrine releases Ash Horn. His second defeat opens the way to Barrius of Ugh. [P7](reviews/P7_INFESTATION.md) is in review on `job/p7-infestation` with a two-region campaign example. [P7A](reviews/P7A_PREPLAY.md) combines the P2 gameplay scripts and P7 working changes in an isolated review tree on `job/p7a-preplay`. P8 still needs the approved integration and owner playtesting. The P7A tree already includes both sets of code. Avoid applying either again. The owner will playtest the combined changes at the end of the pass. The remaining owner sessions stay paused. Start with the [demonic infestation plan](design/DEMONIC_INFESTATION.md) and [first feedback](reviews/OWNER_PLAYTEST_01.md). Address combat, the opening and the shrine campaign before resuming owner sessions. Keep hands-on decisions open until the owner records feedback. The [live queue and release checklist](V1_QUEUE.md) cover the fix pass, optional art and lore, remaining audio, Windows verification and packaging.

- The Grand Arena replaced the small arena. Exercise both practice routes, Gauntlet bosses and squad introductions on the current venue.
- Watch for pauses during the first strike, wound, blood pool or rival construction. Use [hitch tracing](PERFORMANCE.md#diagnosing-combat-spikes) to reproduce reports. The Linux measurements provide a baseline. Later frames may exceed those peaks.
- Keep the [Crown Ridges atlas](design/worldbuilding/WORLDBUILDING_PLAN.md) separate from implemented map mechanics.

---

## Workflow & verification rules

1. Start a dedicated job branch and worktree from local `overhaul`. Verify `git status --short --branch` and require `git merge-base --is-ancestor overhaul-o0 overhaul` to exit `0`. Commit, merge or push only as authorised by the owner.
2. Preserve each file's LF or CRLF line endings (`.gitattributes`). Before committing, run:
   ```shell
   git diff --check
   pwsh -NoProfile -ExecutionPolicy Bypass -File ./tools/check_binary_budget.ps1 -Staged
   ```
3. **Linux QA environment:** `source ~/Godot/4.8-stable/cf-qa-env.sh` and run `/tmp/cfo10w30/run-case.ps1` with `-NonInteractive`, `-Project <path>`, unique `-Id`, and `-QuitFrames 60000`. Run **one Forward+ Vulkan Godot process at a time**. Require exit `0`, the explicit pass marker, and zero `FAIL `, `SCRIPT ERROR`, or `Parse Error` lines in both `console.log` and `stderr.log`.
4. **Fresh clone / new assets:** Install hooks with `.\tools\install_git_hooks.ps1` and run `$GODOT_EXE --headless --editor --path . --import` (with isolated `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`) before any Forward+ run. Commit `.import` sidecars with their assets; keep logs, captures, and test saves outside the repository.
5. **Platform claims:** Do not claim Windows runtime compatibility without Windows execution evidence (and keep Linux desktop timings separate from Windows/laptop baselines in [PERFORMANCE.md](PERFORMANCE.md)).

---

## Release candidates & historical archives

- **Latest packaged Windows build:** `TrackD-rc1` (`bff4682`, 3/3 packaged Forward+ smoke tests passed; see [archived O11–O18 handoff](archive/pre-v1/HANDOFF_O11_O18.md)).
- **Completed V1 plans & ledgers:** [docs/archive/v1-completed/](archive/v1-completed/) (`V1_QUEUE_JOBS_1_37.md`, `SOLO_V1_ROADMAP.md`, `COMBAT_K1_31A_PLAN.md`, `THIRD_PARTY_EVALUATION_PLAN.md`, `THIRD_PARTY_EVALUATION_ASSESSMENT.md`).
- **Pre-V1 & older archives:** [docs/archive/pre-v1/](archive/pre-v1/) and [docs/archive/](archive/).
