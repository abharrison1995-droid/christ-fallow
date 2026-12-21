# Independent assessment of the third-party evaluation plan

**Historical review of Revision 1.** The reviewer inspected the game at `80f9859`. Commit `625441a` added the plan. The [Revision 2 plan](THIRD_PARTY_EVALUATION_PLAN.md) governs the experiments. Treat the following as reviewer observations and proposals, including machine-specific results that need checking on the desktop.

The supplied assessment follows with local links made repository-relative and the Windows profile path generalised. The activity log and connection diagnostics are omitted. Revision 2 uses pinned local clones, retains the shared runner and requires evidence before changing any production system.

---

This is a read-only assessment of [THIRD_PARTY_EVALUATION_PLAN.md](../../docs/reviews/THIRD_PARTY_EVALUATION_PLAN.md) against the current checkout (`80f9859`), runner scripts, and engine setup.

### Overall Verdict
The plan’s **discipline is strong**: isolated lab copies outside the checkout, Combat North Star guardrails, no stacking candidates, interleaved A/B pairs, mandatory no-plugin baselines, rollback checks, and parking GodotSteam until post-V1 are all solid.

However, there are **several concrete tooling/command faults** and **significant architectural mismatches** between a few of the add-ons and how Christ Fallow is actually built (most notably Experiments 3, 4, 5, and 7). Addressing these before running Experiment 1 will prevent wasted trials and false negatives.

---

### 1. Concrete Faults & Tooling Blockers (Fix Before Starting)

1. **Wrong script implied for `--tour-check` (Experiment 1)**
   - The plan says: *"Run `verify_physical_combat.gd` with `--k1j-only`, `--k1j-weapons-only` and `--k1j-blades-only` separately. Check the tour with `--play --k1j --tour-check` in the lab."*
   - [verify_physical_combat.gd](../../scripts/tools/verify_physical_combat.gd) does **not** handle `--tour-check`. That flag lives in [combat_playtest.gd](../../scripts/tools/combat_playtest.gd#L61) (see [play_combat.ps1](../../tools/play_combat.ps1#L23-L24)). Note also that `combat_playtest.gd` writes smoke notes to `res://scratch/combat-playtest/checks/smoke.txt` inside `-Project`.

2. **Three mismatches in `run-case.ps1` vs. the plan**
   - **`1280×720` conflict (Isolation #5 vs. Experiment 3):** Both [tools/run-case.ps1](../../tools/run-case.ps1#L46) and `%TEMP%\cfo10w30\run-case.ps1` hardcode `--resolution 1600x900`. Experiment 3 requires checking `1280×720` (and `1280×720` at `1.1×`). Specify explicitly whether to override via `-GodotExtra @('--resolution', '1280x720')` (after confirming Godot honors the last flag) or use `Invoke-FallowCheck -Resolution 1280x720` from [VERIFICATION.md](../../docs/VERIFICATION.md#L43-L63).
   - **`git archive` lab breaks `command.txt` provenance:** Line 55 of [tools/run-case.ps1](../../tools/run-case.ps1#L55) runs `git -C $Project rev-parse --short HEAD` and `git -C $Project status --porcelain`. Against a `git archive` folder (no `.git`), every run prints `fatal: not a git repository` to stderr and writes empty `commit= dirty=0`. **Fix:** Initialize a throwaway local Git repo in each lab snapshot (`git init` + initial commit tagged with the source SHA)—this also makes rollback verification (`git status`/`git diff`) trivial.
   - **Drift between repo and `%TEMP%` runner:** The installed `%TEMP%\cfo10w30\run-case.ps1` differs from [tools/run-case.ps1](../../tools/run-case.ps1): it still defaults `$Project` to `%USERPROFILE%\Desktop\christ-fallow-o10-b` (instead of `[Parameter(Mandatory)]`) and passes `--height-dir=$tiles` unconditionally. Always pass `-Project` explicitly (or sync the runner copy).

3. **Godot 4.8 export testing is currently blocked, and `export_presets.cfg` does not exclude `addons/*`**
   - `%APPDATA%\Godot\export_templates` is currently **empty** on this machine. Without Godot 4.8 export templates installed, *every* runtime candidate will automatically be forced to "export unverified." Install 4.8 templates upfront if export verification is a hard gate.
   - [export_presets.cfg](../../export_presets.cfg#L11) (`exclude_filter`) does **not** exclude `addons/*` (or `scratch/*`). For dev-only GDExtensions like Debug Draw 3D, merely disabling the plugin in Editor Settings does **not** prevent Godot from loading or exporting its `.gdextension` binaries. Export-exclusion testing needs to explicitly verify `export_presets.cfg` filtering and parse-safety when the addon is absent.

4. **Missing memory metric & shader-cache noise in Isolation #6**
   - Isolation #6 requires *"physics median, wall median and p95, memory and relevant counts"* via [benchmark_campaign_frames.gd](../../scripts/tools/benchmark_campaign_frames.gd). That script does **not** record `MEMORY_STATIC`, `MEMORY_STATIC_MAX`, or `RENDER_VIDEO_MEM_USED`—only frame timings, draw calls, and object/node/resource counts. Define how memory will be captured (a small lab-only monitor or OS working set).
   - Because `run-case.ps1` isolates `APPDATA` per run, every benchmark run compiles fresh Vulkan shaders unless `-SeedCachesFrom` is used. With only 45 warmup frames across 3 interleaved pairs, cold shader hitches can distort `wall p95`. Either seed identical caches for each A/B pair or flag shader-compile spikes separately.

5. **GDExtension ABI & binary-budget blind spot (Experiments 1 & 6)**
   - **Debug Draw 3D** and **LimboAI** are C++ GDExtensions shipping native `.dll`/`.so` binaries, while Christ Fallow runs **Godot 4.8** (`4.8.stable.official.6b1d9928d`). Prebuilt GDExtension releases frequently lag new minor versions or fail on export templates.
   - [check_binary_budget.ps1](../../tools/check_binary_budget.ps1#L122-L135) enforces the 300 MB cap on `assets/` only (not `addons/`), though native binaries in `addons/` still count toward the 25 MB/file limit and 500 MB Git history LFS trigger. Record binary footprint in Step 3.

6. **Known baseline verifier failures aren't flagged**
   - Experiment 5 runs `verify_audio_system.gd`, which has a documented clean-baseline failure (`KEY_F triggers javelin_throw SFX`, 1/295 checks) and intermittent `--voices` flakes ([VERIFICATION.md](../../docs/VERIFICATION.md#L205-L210)). Similarly, `verify_first_person_pov` and `verify_chieftain_combat` have documented intermittent flakes ([COMBAT_PHASE_3_REVIEW.md](../../docs/reviews/COMBAT_PHASE_3_REVIEW.md#L93-L95)). Note these upfront so they aren't misattributed to candidates.

---

### 2. Experiment-by-Experiment Critique & Improvements

#### Experiment 1: Debug Draw 3D
- **Parse-safety trap on "absent/removed":** If combat scripts reference `DebugDraw3D` directly, removing the GDExtension for release or rollback tests will cause GDScript `Parse Error`s. Require a **late-bound adapter** (e.g., `Engine.get_singleton("DebugDraw3D")` behind an optional debug observer) so gameplay scripts have zero compile-time dependency on the addon.
- **Pose sampling timing & PSX filter:** As documented in [COMBAT_PHASE_7_REVIEW.md](../../docs/reviews/COMBAT_PHASE_7_REVIEW.md#L11), final rendered bones are only readable in `Skeleton3D.skeleton_updated` (without forcing a flush). Also check legibility under [world_generator.gd](../../scripts/systems/world_generator.gd#L40-L41)'s PSX post-process layer (`_psx_layer`), which may pixelate thin 3D debug lines and 3D text labels.

#### Experiment 2: Active Ragdoll (`godot-active-ragdoll`)
- **Overlap with existing `physical_body.gd`:** Christ Fallow already has a custom 12-bone Jolt ragdoll ([physical_body.gd](../../scripts/entities/physical_body.gd#L25-L33)) using `Generic6DOFJoint3D` angular velocity motors + implicit PD + capture-point catch-up steps (`CAPTURE_LEAD`, `STEP_TRIGGER_DIST`, `STEP_MAX_REACH`). By contrast, `godot-active-ragdoll` is typically a `PhysicalBone3D` spring-torque demo—a fundamentally different rig architecture.
- **Improvement:** First audit what `physical_body.gd` already does for catch steps vs. what actually needs improvement (e.g., lateral/backward shove stepping, free-hand ground brace during falls, heel lift during A10 get-ups). Treat `godot-active-ragdoll` strictly as a **timeboxed standalone study**; do not spend effort porting its scene/scripts onto Christ Fallow's `RigidBody3D`+`Generic6DOFJoint3D` rig unless its mechanics transfer cleanly as a small original addition.

#### Experiment 3: ThemeGen & Iron & Oxblood Importer
- **Major codebase mismatch (`weapon_bench.gd`):** [weapon_bench.gd](../../scripts/ui/drawers/weapon_bench.gd#L74-L98) builds almost every row, border, hover state, and label color with imperative per-node overrides (`add_theme_stylebox_override`, `add_theme_color_override`, `add_theme_font_override`). A Godot `Theme` resource—whether native or ThemeGen-generated—**will be ignored** by those nodes unless the overrides are refactored into `theme_type_variation`s. Explicitly account for that refactor cost in the comparison.
- **Pack details to verify:** Inside [christ_fallow_iron_and_oxblood_complete_pack.zip](../../docs/design/ui/christ_fallow_iron_and_oxblood_complete_pack.zip), `README_GODOT_4_8_BRIEF.md` says "63 PNGs" while `sliced_assets/` actually holds **68 PNGs** (good catch in the plan), and it specifies `Cinzel Bold`, which was intentionally removed in Job 36 ([fallow_theme.gd](../../scripts/ui/fallow_theme.gd#L79); `assets/ui/fonts/` only ships Barlow Semi Condensed and Source Sans 3). Also check the brief's **Lossless + Mipmaps** import requirement against the V1 200 MB `assets/` budget (especially the 6.4 MB `title_fresco_option_a_2048.png` + 68 2× PNGs).

#### Experiment 4: Dialogue Manager & Lore Data
- **`Edit Resources as Table` doesn't fit `GameData`:** Christ Fallow does not store weapons, lineages, or locations as `.tres` `Resource` files—they live as GDScript `const` Dictionaries in [game_data.gd](../../scripts/core/game_data.gd) (only `data/world/crown_ridges.tres` exists in `data/`). Evaluating `Edit Resources as Table` therefore implies migrating display data into `.tres` resources; measure that migration/maintenance cost explicitly.
- **Include Godot's native CSV `TranslationServer`:** A native CSV display-name table doesn't need custom parsing—Godot natively compiles `.csv` into `Translation` resources resolved via `tr(&"ID")`. Compare that built-in path directly against custom CSV/JSON and `.tres` tables.
- **Dialogue Manager parity criteria:** [dialogue_box.gd](../../scripts/ui/dialogue_box.gd) is only 92 lines and already handles portraits, numbered `1–4` / `Esc` shortcuts, `CampaignOverlays` input blocking, and disabled replies with inline `disabled_reason` text. Make **disabled-option reasons**, **keyboard `1–4` / `Esc` parity**, and **`ChieftainProfile.REPLY_DELAY` voice beats** explicit pass/fail checks for Dialogue Manager.

#### Experiment 5: Spatial Audio Player 3D
- **Pool-reuse conflict:** [sound_manager.gd](../../scripts/core/sound_manager.gd#L193-L208) uses a fixed pool of 16 `AudioStreamPlayer3D` + 4 voice players teleported across rapid one-shots (50–90 ms cooldowns). Raycast-smoothed spatial plugins often interpolate filter/reverb state across frames and spawn per-player buses/effects—when a pooled player jumps from a cave to an open field, stale filter state can bleed into the next sound, or dynamic buses can spike CPU during large battles. Test **rapid pool reuse across acoustic zones** specifically.
- **Collision layer mismatch for occlusion rays:** Cave rock (`cave_shell.gd`, `opening_cavern.gd`) and terrain (`overhaul_chunked_terrain.gd`) sit on collision layer `1`, **but** trees, boulders, and resource nodes ([solid_props.gd](../../scripts/systems/solid_props.gd#L17)) sit on Chieftain-only layer `1 << 4` (layer 5) and stream only near the Chieftain. Decide and test which layers should occlude audio so overworld raycasts don't silently pass through boulders/trees or hit unloaded cells.
- **Baseline note:** Currently the repo has **zero** `AudioEffect` or `Area3D` reverb buses in `scripts/`, so the "native area effects" comparison requires building a small native baseline (`Area3D` reverb bus + single occlusion ray) as the control. Also specify whether `--combat-cues` and `--voices` flags on `verify_audio_system.gd` are in scope.

#### Experiment 6: LimboAI
- **Scaling test gap:** Testing LimboAI on *"one shield duelist"* evaluates authoring ergonomics, not *"scaling at battle caps."* [npc_duel_ai.gd](../../scripts/entities/npc_duel_ai.gd) is a 420-line stateless `RefCounted` helper (zero per-unit nodes), and [COMBAT_PHASE_3_REVIEW.md](../../docs/reviews/COMBAT_PHASE_3_REVIEW.md#L26) already shows `HumanUnit` physics + AI is the #1 tick cost at 1,500 points (52 fighters). Add a scaled stress test where all melee fighters in `custom-1500` run `BTPlayer`/blackboard instances so node/memory/tick overhead is measured realistically.
- **Determinism check missing:** `npc_duel_ai.gd` uses a fixed-seed RNG (`0x4B3143`) so combat verifiers stay repeatable. Require testing whether LimboAI's random/weighted tasks can be seeded deterministically; otherwise AI regression suites will flake.

#### Experiment 7: ProtonScatter (Biggest Architectural Mismatch)
- **There is no static 3D overworld `.tscn` scene in Christ Fallow.** [scenes/main.tscn](../../scenes/main.tscn) contains only 4 controller nodes. Terrain, camps, roads, `RegionalDressing` ([regional_dressing.gd](../../scripts/systems/regional_dressing.gd#L1-L8)), and `SettlementProps` ([settlement_props.gd](../../scripts/systems/settlement_props.gd#L65-L99)) are generated in code at runtime from heightfield data, batched into `MultiMesh` cells, tinted per season (`SEASON_LEAVES`), and registered into `SolidProps` + the walker grid.
- **Why this breaks the naive test:** ProtonScatter expects a terrain collider in the Godot Editor to scatter onto and bake into a `.tscn` subtree. Raw baked `.tscn` meshes won't have:
  1. An editor-visible terrain surface to paint on (you must first build a small editor heightfield proxy mesh),
  2. Dynamic building/worker-band clearance for camps (static baking only fits fixed-coordinate spots like `FirstCamp` or `ROUTE_DRESSING`, not dynamic settlements),
  3. `SolidProps` streamed footprints or walker-grid blocking,
  4. `RegionalDressing` seasonal leaf/grass tinting (`SEASON_LEAVES`).
- **Improvement:** Reframe Experiment 7 around **exporting baked ProtonScatter transforms into Christ Fallow's existing data format** (e.g., a transform table consumed by `SettlementProps`/`RegionalDressing`) over a small editor heightfield proxy, rather than baking raw scene nodes directly into `main.tscn`.

---

### 3. Suggested Process Improvements

1. **Add a 30-minute "Phase 0 Triage" before starting Experiment 1:** Check upstream Godot 4.8 Win64 support, licences, last commit dates, and prebuilt GDExtension DLLs (for Debug Draw 3D and LimboAI) across all 7 repos in one pass. If either GDExtension lacks working 4.8 Win64 binaries, you catch it immediately instead of mid-programme.
2. **Add explicit kill-early gates & timeboxes:** Cap Step 4's "tiny isolated project" proof per candidate; only invest in full Christ Fallow lab integration, 3× interleaved benchmarks, and full regression suites if the isolated test clears 4.8 compatibility, exportability (for runtime tools), and architectural fit.
3. **Standardize the lab bootstrap:** Document one repeatable lab-creation recipe (`git archive` → `git init` + commit with base SHA → `--headless --editor --import` → confirm baseline pass before touching any candidate) so `run-case.ps1` provenance and Step 7 removal proofs are fast and airtight.
