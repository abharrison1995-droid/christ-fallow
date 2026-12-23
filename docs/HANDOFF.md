# Christ Fallow engineering handoff

**Last updated 23 December 2026** · Local `overhaul` includes [Combat Polish](reviews/COMBAT_POLISH.md) at `d772605` and Wave 1 audio at `36f5fc8`. [Performance spikes](reviews/PERFORMANCE_SPIKES.md) is merged locally. Playtest Sign-Off is next.

[Agent guide](../AGENTS.md) · [Active V1 queue](V1_QUEUE.md) · [Playtests](PLAYTESTS.md) · [Verification](VERIFICATION.md) · [Refactor patterns](REFACTOR.md) · [Performance](PERFORMANCE.md)

---

## Current state of `overhaul`

Christ Fallow runs on **Godot 4.8 (`4.8.stable.official.6b1d9928d`)**, Forward+ Vulkan, Jolt Physics (`velocity_steps=30`), and GDScript (`1600×900` base viewport). All 37 numbered V1 queue jobs (Jobs 1–37, plus A1–A10) and the 22 Dec 2026 stabilisation, diagnostics, controls, UI, and active-ragdoll milestones are **merged on `overhaul`**:

| Commit | Milestone | Review |
| --- | --- | --- |
| `819c227` | Linux Forward+ baseline stabilisation (1,200 checks across 7 suites; desktop frame benchmarks) | [LINUX_BASELINE_2026_12_22.md](reviews/LINUX_BASELINE_2026_12_22.md) |
| `af99094` | Optional `--combat-debug` physical combat diagnostics via `.gdignore`-isolated, on-demand Debug Draw 3D 1.7.3 (default disabled, excluded from exports) | [DEBUG_DRAW_3D_DIAGNOSTICS_REVIEW.md](reviews/DEBUG_DRAW_3D_DIAGNOSTICS_REVIEW.md) |
| `28749c9` | Keyboard & mouse controls overhaul (`Space` jump, `Shift` sprint, `Ctrl` crouch, `C` roll, `B` Build, `Tab` unified Tribe Hub), consolidated HUD rail, `Preferences` v1→v2 migration, and universal menu stuck-state guards | [IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md](reviews/IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md) |
| `189c0df` | Iron & Oxblood Complete UI Pack rollout: native Godot Theme (`iron_oxblood_theme.gd`), 68 2× PNG slices, Option A title fresco, OFL Cinzel + Source Sans 3 typography, and all 22 screens adapted across `1280×720`, `1600×900`, and `1920×1080` (`100%`/`110%`) | [IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md](reviews/IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md) |
| `fddf480` | Native Active Ragdoll upgrades (60 Hz Chieftain + Spine motor, directional alive fall bracing, progressive fatal collapse, resting-heading get-up alignment, lateral-safe catch-up stepping), peak K1j elbow-lag fix, and Option B rig/fist shaping (182 rebuilt character GLBs) | [ACTIVE_RAGDOLL_INVESTIGATION_REVIEW.md](reviews/ACTIVE_RAGDOLL_INVESTIGATION_REVIEW.md) |

- **Binary budget:** `assets/` is **130.34 MB** (already below both the 300 MB overhaul cap and the 200 MB Solo V1 trim target; packed Git history is 125.63 MB of the 500 MB LFS trigger).
- **Controls (current defaults):** `WASD`/Arrows move, `Space` jump/double jump, `Shift` sprint/gallop (hold), `Ctrl` stealth crouch toggle, `C` dodge roll, `E` interact / grab right, `Q` grab left, `T` thrust, `X` kick, `F` quick throw, `Z` 1P/3P POV toggle, `J` mouse look / cursor toggle, `B` Build, `Tab` unified Tribe Hub (`Colony`, `Perks`, `Diplomacy`, `Warband`), `M` World Map, `P` Pause. See [README.md](../README.md).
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
3. **Lore & names:** Existing character/faction/place names remain placeholders pending the owner's human-written lore. Preserve internal IDs and Save v5 compatibility when updating display names.
4. **Audio (Job 38):** Music and sound overhaul stays **last** before Solo V1 release so cues are scored once against final combat, world, and UI.

---

## Active open work

See [V1_QUEUE.md](V1_QUEUE.md) for the live prioritized list and release checklist. In brief:

1. **Solo V1 feature tracks Q1–Q5 (owner approved, 22–23 Dec 2026):**
   - **Q1 — Battle Readability & Enemy Scaling:** Distinct tribe colors/nameplate styles + overhead battle pips; unified enemy `Lv. X` levels and scaling difficulty.
   - **Q2 — Ranged Debris/Animations & Smarter Combat AI:** Pooled ground projectile debris + smoother slinger/ranged animations; melee dodge-rolls, jump-strikes, and anti-clump flank spacing.
   - **Q3 — Grand Settlement Arena & Combat Test Sandbox:** [Q3A architecture](design/GRAND_ARENA.md) approved. [Q3B](reviews/Q3B_GRAND_ARENA.md) integrates the 32 m fighting floor, ten-stage Gauntlet and separate exhibitions. Modular arena (`≤ 1,300` tris main structure) with solid walls/locked gate, Arena Master NPC (`DialogueBox`), non-lethal settlement bouts (tribesmen/mounts/Chieftain; Participate or Spectate), and Combat Test Sandbox accessible from both the Arena Master NPC and the Title / Custom Battle menu.
   - **Q4 — Pre-Fight Arena Cinematic:** Team lineup pan across both sides with Iron & Oxblood announcements and Chieftain/lead `v2/Emote_WarCry` (reusing `festival_cutscene.gd` patterns).
   - **Q5A & Q5B — Resource Overhaul, Physical Gathering & Personal Inventory:** Finalised resource roster (`Food`, `Wood`, `Stone`, `Flint`, `Hide`, `Bone`, **`Fiber`** for clothing/roofs, **`Obsidian`**) and unified crafting quantities; physical break-down of trees/stone/flint into ground pieces with **tap `[E]` / hold `[E]` sweep pickup** and dedicated gathering animations; plus a **Chieftain Personal Inventory** (Iron & Oxblood UI) for stacked resources, weapons, armour, consumables, and loot with camp/Storage Mound deposit.
2. **Physical combat feel & playtest follow-ups:** Owner playtest of the unified `fddf480` build (Option B fists/rig + Active Ragdoll + Iron & Oxblood UI + Controls), weapon feel tuning as needed, and remaining Active Ragdoll polish (sideways folded-leg blend softening, optional asymmetric knee/elbow fall limits).
3. **Desktop single-frame spike investigation:** Occasional `58–105 ms` max frame spikes in Linux desktop benchmarks remain open.
4. **Art & lore tracks (as prioritized by owner):** Modular [Character Kit](design/CHARACTER_KIT.md) (C0–C5 proposed), remaining >1,300-triangle legacy buildings ([SETTLEMENT_ASSET_OVERHAUL.md](design/SETTLEMENT_ASSET_OVERHAUL.md)), held creature packs (Cinderjaw), and human-written lore/display names.
5. **End-of-queue owner playtests & provisional picks:** Confirm or adjust provisional picks in [PLAYTESTS.md](PLAYTESTS.md).
6. **Job 38 — Music & sound overhaul (last before Solo V1):** [AUDIO_PIPELINE.md](design/AUDIO_PIPELINE.md).
7. **Windows Forward+ parity & Solo V1 release packaging:** Windows execution pass on the Linux-verified changes + packaged smoke tests.

---

## Workflow & verification rules

1. Work on local `overhaul` (or a dedicated worktree branched off `overhaul`). Verify `git status --short --branch` and require `git merge-base --is-ancestor overhaul-o0 overhaul` to exit `0`. Keep commits local unless the owner explicitly asks to push.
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
