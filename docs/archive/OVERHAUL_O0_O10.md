# Christ Fallow — Overhaul Implementation Plan
Historical snapshot from `659a9a5`. [Active document](pre-v1/OVERHAUL_PLAN.md)


**Status: drafted and reviewed with the owner on 24 November 2026, then amended after a read-only review. The [pre-O0 questions and review decisions](#before-o0-starts) are answered.** **Progress on 30 November 2026:** O0 (`overhaul-o0`), [O1](#o1--world-layout-sketch-gate-g1), [O2](#o2--terrain-navigation-and-camera-engine), [O3](#o3--playable-blockout-gate-g2) (`overhaul-o3`, Gate G2 approved), [O13](#o13--caveman-voices-and-weapon-knockback), [O4a](#o4a--progression-rules) (`overhaul-o4a`), [O4b](#o4b--world-economy) (`overhaul-o4b`), [O5](#o5--combat-overhaul) (`overhaul-o5`, `C6` 60 fps battle gate), [O6](#o6--map-ui) (`overhaul-o6`), [O7](#o7--world-systems-and-content) (`overhaul-o7`), [VS](#vs--vertical-slice-gate-gv), [O8](#o8--asset-addition-and-overhaul-gallery-ga), [O9](#o9--building-overhaul-gallery-gb), and [O10](#o10--world-dressing-gate-g3) (`overhaul-o10`, Gate G3 approved with owner-accepted W30 exception) are complete on `overhaul`. [O11](#o11--mounted-units) Steps 1–2 (`18d9766`), the Day 2 wipe-out fix (`373044e`), and UI/UX v2 (`7e79aab`) are also landed on `overhaul`, leaving O11 Steps 3–12 and [O12](#o12--integration-and-release) ahead of the proposed post-overhaul phases. Post-overhaul **Phases O14–O16** ([Living Tribe](pre-v1/LIVING_TRIBE.md), [Living Valley](pre-v1/LIVING_VALLEY.md), Living Wilderness) are formalized at the end of this plan as **Proposed / Deferred** pending owner review. Record progress against each step here and in the [engineering handoff](../HANDOFF.md#resume-development).

The plan turns the four confirmed interviews and three added phase requirements into ordered, verifiable work. [Overhaul brief](pre-v1/CURRENT_FEATURES.md#overhaul-discovery) · [Agent guide](../../AGENTS.md) · [Roadmap](pre-v1/ROADMAP.md)

## Decision references

Decisions are cited by topic letter and number from the brief.

| Prefix | Source | Count |
| --- | --- | ---: |
| **M** | [Map UI decisions](pre-v1/CURRENT_FEATURES.md#map-ui-interview-decisions) | 26 |
| **W** | [World and environment decisions](pre-v1/CURRENT_FEATURES.md#world-and-environment-interview-decisions) | 41 |
| **P** | [Progression and settlement decisions](pre-v1/CURRENT_FEATURES.md#progression-and-settlement-interview-decisions) | 27 |
| **C** | [Combat decisions](pre-v1/CURRENT_FEATURES.md#combat-interview-decisions) | 19 |

The owner also required a building overhaul phase (P24), an asset addition and overhaul phase (P25), and a dedicated mounted-units phase (P26). These are listed under [plan requirements](pre-v1/CURRENT_FEATURES.md#overhaul-discovery).

## Finish line

The overhaul is complete when every gate below passes and the owner has approved every gallery.

| Gate | Measure | Source |
| --- | --- | --- |
| World performance | 60 fps at 1600×900, default settings, AMD host. Measured in a fully grown home settlement, a battle between two colonies, and travel between regions with no hitch over 50 ms. | W30 |
| Battle performance | A 30-versus-30 battle at 60 fps, with full contact fidelity within about 25 m of the camera or chieftain. | C6 |
| Travel | Near rivals about 5 minutes away on foot, far rivals about 8, and rival neighbours 8–10 minutes apart. At least two distinct routes between every pair of colonies. | P9, W7, W18 |
| Pacing | A starting settlement by the end of day 1, a small warband by days 3–4, the first mount around day 10, and a large army around day 25. Level 12 after about 40 game days (12–15 hours), and with O11 Level 14 after about 53 (18 hours). | P1, P11 |
| Map readability | Three timed tasks: find a route, tell explored from unexplored and last-known from live, and tell a waypoint from a rally. Each runs at 90% and 110% UI scale and at 1280×720, 1600×900, and 1920×810. | M25 |
| Owner approval | Every layout, blockout, dressing, asset, and building gallery has been approved. | W26, W28, P25 |

## Working rules

- Follow the [continuation protocol](pre-v1/ROADMAP.md#agentic-continuation-protocol) and the [engineering conventions](../../AGENTS.md#godot-43--repo-engineering-conventions). Use preloaded helpers without `class_name`, explicit types on `Variant` reads, and `remove_child` before `queue_free`.
- Each phase ends with a committed checkpoint, a recorded verification command, and its result. Throwaway spikes stay on their own branches. Only the measured outcome and the decision are recorded in [PERFORMANCE.md](../PERFORMANCE.md).
- Keep proposed work and verified results visibly separate in every plan document. When a phase changes a player entry point or moves a responsibility, update [AGENTS.md](../../AGENTS.md) in the same change.
- Use the new save version only. Each new persistent field gets validation in [CampaignSave](../../scripts/core/campaign_save.gd) and a missing-field default, so saves taken during the overhaul keep loading as fields are added. The expected fields are listed under [version 5 save fields](#version-5-save-fields).
- **Branch ownership.** Gameplay work lands on `overhaul`. A parallel asset agent works on `overhaul-assets`, cut from `overhaul`, and owns `assets/`, `tools/assets/`, `tools/audio/`, and the asset documents. It never edits `scripts/`, scenes, or gameplay data. Owner-approved asset batches merge into `overhaul` at phase checkpoint tags. [Asset brief](../../tools/assets/OVERHAUL_ASSET_BRIEF.md)
- **Test time.** The 20-minute day and long walks make real-time waiting impractical. Verifiers use the O0 time harness to advance game days, and they derive route times from navigation path length. Only a few sample walks run in real time.

### Approval galleries

Agents give the owner **many visual examples** at every approval point (W26, W28, P25). Each gallery is a private, commentable page that the owner can open and annotate. The repository keeps the source captures under `captures/` (ignored by Git), and the agent records the gallery link and the owner's verdict in this plan.

| Gallery | Required contents |
| --- | --- |
| **G1 — Layout sketch** | 3–4 alternative layouts drawn as top-down maps in the hide-and-ochre style, with route and travel-time overlays and close-ups of each region. |
| **G2 — Playable blockout** | Top-down and eye-level captures of every region and main route, timed walk results, and before-and-after images for every revision. |
| **G3 — Dressing** | Reference or mood images for each region before dressing starts. Afterwards, at least six in-game captures per region: command zoom, first person, a long vista, and dusk or night. |
| **GA — Asset batches** | Concept, blockout, and final images for each asset batch, with turntables for creatures and buildings. |
| **GA-V — Voices** | Every "uga", "booga" and hit-grunt take, playable on the page and also heard at each body pitch. The owner picks the takes to keep. |
| **GB — Buildings** | Each building family in every lineage dressing kit and regional material, at all four damage stages. |

A gallery passes only on the owner's explicit approval. Requested changes go back as a new revision with before-and-after images.

## Phase overview

```mermaid
flowchart LR
  O0[O0 Foundations and spikes] --> O1[O1 Layout sketch G1]
  O1 --> O2[O2 Terrain and navigation engine]
  O2 --> O3[O3 Playable blockout G2]
  O3 --> VS[VS Vertical slice GV]
  O4a --> VS
  O5 --> VS
  O8 --> VS
  VS --> O10
  O1 --> O6
  O0 --> O4a[O4a Progression rules]
  O3 --> O4b[O4b World economy]
  O4a --> O4b
  O0 --> O5[O5 Combat overhaul]
  O3 --> O6[O6 Map UI]
  O3 --> O7[O7 World systems and content]
  O1 --> O8[O8 Assets GA]
  O8 --> O9[O9 Building overhaul GB]
  O7 --> O10[O10 World dressing G3]
  O8 --> O10
  O9 --> O10
  O5 --> O11[O11 Mounted units]
  O0 --> O13[O13 Caveman voices and knockback]
  O13 -.-> O5
  O4b --> O11
  O6 --> O12[O12 Integration and release]
  O10 --> O12
  O11 --> O12
  O12 --> O14["O14 The Living Tribe (Proposed)"]
  O14 --> O15["O15 The Living Valley (Proposed)"]
  O15 --> O16["O16 The Living Wilderness (Deferred)"]
```

| Phase | Depends on | Can run alongside | Owner gate |
| --- | --- | --- | --- |
| O0 Foundations and spikes | — | — | Technology choices |
| O1 Layout sketch | O0 | O4a, O5 | **G1** |
| O2 Terrain and navigation engine | O1 | O4a, O5, O8 concept work | — |
| O3 Playable blockout | O2 | O4a, O5, O8 | **G2** |
| VS Vertical slice | O3, plus the slice's parts of O4a, O5, O6, and O8 | O4b, O7 | **GV** |
| O4a Progression rules | O0 | O1–O3, O5 | Pacing review |
| O4b World economy | O3, O4a | O6, O7 | Pacing review |
| O5 Combat overhaul | O0 | O1–O4 | Layout B selected. Arena trials and combat checks pending. |
| O6 Map UI | O1 renderer, O3 terrain | O4b, O7, O8 | Map acceptance tasks |
| O7 World systems and content | O3 | O4b, O6, O8 | — |
| O8 Asset addition and overhaul | O0 contracts for layout-independent batches. G1 for region-specific batches. | All phases | **GA** per batch |
| O9 Building overhaul | O8 kit conventions, O2 placement | O6, O7 | **GB** |
| O10 World dressing | O7, O8, O9 | O11 | **G3** |
| O11 Mounted units | O5, O4b, and its own interview | O10 | Mounted design approval |
| O12 Integration and release | All O0–O11, O13 | — | Release approval |
| O13 Caveman voices and knockback | O0. Lands before O5. | O1–O4a, O8 | **GA-V** voice takes, knockback table |
| O14 The Living Tribe *(Proposed)* | O4a, O4b, O5, O9, O13 (post-O12) | Asset batch `GA-L` clips | Living Tribe design & slice gates |
| O15 The Living Valley *(Proposed)* | O14A, O14E, O4b, `O15A-0` registries | Post-O14 UI/map polish | Vassalage & Endless Valley gates |
| O16 The Living Wilderness *(Deferred / Proposed)* | O15 stability & performance gates | — | Wilderness ecology scope review |

The critical path through O12 runs O0 → O1 → O2 → O3 → VS → O7 → O10 → O12. Post-overhaul expansion continues on **O14 → O15 → O16** as documented in [Living Tribe](pre-v1/LIVING_TRIBE.md), [Living Valley](pre-v1/LIVING_VALLEY.md), [Simulation Architecture](pre-v1/SIMULATION_ARCHITECTURE.md), and [Verification Plan](pre-v1/VERIFICATION_PLAN.md). Combat (O5) and progression rules (O4a) start immediately after O0 on the current development valley. That keeps them off the critical path. The asset agent starts its layout-independent batches as soon as the O0 contracts are published. O13, caveman voices and weapon knockback, is also off the critical path. It runs after O0 and lands before O5.

---

## O0 — Foundations and spikes

**Goal.** Establish a clean starting point, and settle the high-risk technology choices by measurement before any production work.

**Status: complete on 24 November 2026, tagged `overhaul-o0`.** Every step is done, and the [exit](#o0-exit) passed. [Next actions](../HANDOFF.md#next-actions)

1. **Release baseline — done 24 November 2026.** RC2 is parked by the owner's decision. `main` is tagged `pre-overhaul` at `2b29ca4`, and the `overhaul` branch starts there. [RC2 status](pre-v1/ROADMAP.md#10c-4-rc2-template-and-renderer-qualification)
2. **Legacy baseline record — done 24 November 2026.** Before anything is retired, run the [frame benchmark](../../scripts/tools/benchmark_campaign_frames.gd) and the full verifier suite on the 760 m valley. Record the numbers and the list of passing checks in [PERFORMANCE.md](../PERFORMANCE.md). This keeps a comparison point after O3 removes the old layouts.
   - Every benchmark and every verifier passed except one check in `verify_crag_born.gd`: the Forager offhand after a Colony role change.
   - That check predated the Phase 7 rule that assigned gear follows a unit through role changes. It was updated on 24 November 2026 and all three Crag-Born cases now pass.
   - [Results](PERFORMANCE_PRE_O11.md#o0-legacy-baseline)
3. **Save version 5 skeleton — done 24 November 2026.** Introduce the version 5 schema and the "incompatible save" title label (W11). The title must never modify or delete an old file. Store explored fog sectors as a packed bitset rather than today's JSON array of sector IDs ([MapExploration.serialize()](../../scripts/core/map_exploration.gd)), which would reach about 90,000 numbers at 6 km. The 760 m valley stays available as a development layout until O3 replaces it.
   - The game now writes version 5. [CampaignSave](../../scripts/core/campaign_save.gd) loads versions from `OLDEST_LOADABLE_VERSION` to `VERSION`. That range is 1–5 until O3 raises the oldest to 5, which retires v1–v4 with no other change.
   - A save outside that range is incompatible. [CampaignStorage](../../scripts/core/campaign_storage.gd) reports its version without changing the file. The title disables Continue with the hint "Incompatible save", and Load Game shows an "Incompatible save" heading with the version and what happens next. Before a new save replaces an incompatible file, the game keeps a copy such as `christ_fallow_save.v4.json`, so the player's old file is never lost.
   - Fog is stored as `{enabled, sector_count, explored}`, where `explored` is a base64 bitset, one bit per 20 m sector. The 760 m valley's 1,444 sectors take 244 characters, and 6 km would take 15,000. Version 4 sector lists still load. Both forms are checked strictly, including stray padding bits, and normalize to the same explored flags.
   - Verified on Forward+ Vulkan with no engine diagnostics: Campaign Save (219 checks) at the default resolution, Map Fog (84), Campaign UI, Expanded Valley, Wildcard Promotions, First-Person POV and Farming and Taming at 1280×720. Expanded Valley logged one shader-cache write error, from the renderer's cache, not the save. Campaign UI with `--large-ui` at 1920×810 passed with the host's known Vulkan buffer diagnostics.
4. **Test time harness — done 24 November 2026.** Add a test-only helper that advances whole game days, and a time-scale option for verifiers. Add a headless travel-time calculator that uses navigation path length at walk, sprint, and mount speeds.
   - [TimeHarness](../../scripts/tools/time_harness.gd) has two ways to pass days. `jump_days()` moves the calendar and applies the day-change rules without simulating the hours between. `run_days()` simulates every hour. `apply_time_scale()` and `--time-scale=N` raise the physics tick rate with the time scale, so each physics step still lasts 1/60 s.
   - [TravelTime](../../scripts/tools/travel_time.gd) divides navigation path length by the chieftain's walk, sprint (`GameData.LEADER_SPRINT_MULT`, now shared with `PlayerController`) and mount speeds. It works on a terrain-only grid without a campaign, or on the live grid with buildings. It doesn't model slope or stamina yet, because the live valley has neither.
   - [verify_time_harness.gd](../../scripts/tools/verify_time_harness.gd) passed at 1280×720, `--fixed-fps 60`, `--time-scale=8` on Forward+ Vulkan with no engine diagnostics. A scripted 258 m walk across a ford took 41.0 s against a 41.4 s estimate, and the sprint back took 29.3 s against 29.9 s. Truces expired after two jumped days. One simulated day ran 10,809 physics steps in 117 s of real time, about 1.5 times real speed, because rendering limited each frame to about 87 ms. Ten-day runs for Spike S3 should therefore run headless or expect about 20 minutes each.
   - Classic camp 1 at (0, −118) lies inside the river's grid cells. The calculator reports this as a destination in a blocked cell. The classic layout retires in O3.
5. **Asset contracts — done 24 November 2026.** Publish the overhaul asset contracts in the asset pipeline docs: scale, polygon and texture budgets, node names, shrine state nodes, creature hit-zone markers, armour attachment bones, and dressing-kit naming inside `Stage_*` nodes. This lets the asset agent finish exports without waiting for gameplay code. [Gameplay review of the draft](#o0-step-5--gameplay-review-of-the-draft-asset-contracts)
   - The gameplay review is done. The asset agent published the contracts in `tools/assets/README.md` on `overhaul-assets`, with the checker `tools/assets/overhaul/verify_o0_contracts.py`.
   - With the owner's approval, `overhaul-assets` at `2e2da58` was merged into `overhaul` in `09b6d5b`. The merge changed only `tools/assets/` and `tools/audio/`.
   - After the merge, the checker passed all 88 staged exports, 13.31 MB in total, and `.\tools\check_binary_budget.ps1` passed with 27.00 MB under `assets/`.
   - **Follow-up for the asset agent.** The asset docs list size limits that differ from step 6. Their single terrain image of up to 10 MB conflicts with step 6's 1.5 MB tiles, which the hook enforces. [Handoff](../HANDOFF.md#next-actions)
6. **Repository binary policy — done 24 November 2026.** `assets/` is already about 28 MB in Git. Before the first asset merge, choose Git LFS or a binary size budget for the heightmap, GLBs, textures, and audio, and have the owner confirm.
   - **Owner decision: a size budget in plain Git, without LFS.**
   - **Starting point.** The current tree held 27 MB under `assets/`, and all history packed to 26.6 MB. The end of the overhaul is projected at 100–150 MB of current files, under GitHub's 1 GB repository guidance.
   - **Budget rules:**
     - No file over 25 MB. Files over 5 MB are reported for review.
     - New music and ambience under `assets/audio/music/` or `assets/audio/ambience/` are committed as OGG. The four music WAVs from before the policy stay. Other WAVs, the sound effects, are at most 2 MB each.
     - The 6 km heightmap is split into 16 tiles of 1.5 km under `assets/terrain/`, each at most 1.5 MB, so an edit re-commits only the tiles it changes. A 16-bit tile of 768 × 768 samples is about 1.2 MB. This amends S1's single 19 MB heightmap for O2.
     - The current `assets/` tree stays under 200 MB.
     - Every asset batch records its file sizes, as the asset pipeline already does.
   - **Switch to LFS** if the packed history of all refs passes 500 MB, or a file has to exceed 25 MB. The owner confirms the switch.
   - **Check.** [check_binary_budget.ps1](../../tools/check_binary_budget.ps1) checks a tree (default `HEAD`) and reports the `assets/` total and the packed history. With `-Staged` it checks the files about to be committed, for batch review or a pre-commit hook. It exits 1 when a rule fails. The [pre-commit hook](../../tools/git-hooks/pre-commit) runs it on every commit in every worktree. A fresh clone installs the hook with `.\tools\install_git_hooks.ps1`. It was installed in the main repository on 24 November 2026.
7. **Spike S1 — terrain — done 24 November 2026.** Build a 6 × 6 km heightmap test (W10) with chunked meshes, collision, and distance LOD. Compare a custom chunked terrain against a third-party Godot 4.3-compatible terrain extension, if one exists at a vetted release. Measure frame time, memory, load and streaming hitches, the PSX look, and 1.5 km silhouettes with regional haze (W29).
   - **Decision: build the custom chunked terrain in O2.** It ran a 7 km flight at 60 m/s with a 9.4 ms median frame at 1600×900, against 13.0 ms for Terrain3D v1.0.0. It used half the memory (492 against 983 MB peak working set, 143 against 384 MB video), loaded in 0.8 s, and needs no GDExtension.
   - Neither implementation had a hitch over 50 ms. All collision rays hit the heightmap in both. Silhouettes read at 1.3–1.7 km under regional depth haze.
   - The spike code stays on the local branch `spike/s1-terrain`.
   - O2 still needs LOD morphing or an accepted pop-in, cliff texturing, depth fog per region in place of today's exponential fog, and 16-bit heights (about 19 MB raw for 6 km).
   - [Results and commands](PERFORMANCE_PRE_O11.md#o0-spike-s1--terrain)
8. **Spike S2 — navigation — done 24 November 2026.** Route 2–2.5 km paths over slopes, cliffs, deep water, fords, and lava (W6–W8, W23). Compare a hierarchical design, with a coarse portal graph through passes and fords plus local `AStarGrid2D` windows, against chunked `NavigationServer3D` navmeshes. Measure query time, rebuild cost when buildings appear, and agreement with the travel-time targets.
   - **Decision: build the hierarchical portal navigator in O2, with 64-cell (256 m) clusters.** On a 6 × 6 km test map it routed 2–2.5 km queries in 8.8 ms median and 18 ms at most, against 20 ms and 167 ms for one flat `AStarGrid2D`. It used 19 MB against 192 MB, matched the flat grid's routes within about 1%, and rebuilt for a new building in 41–76 ms.
   - Chunked `NavigationServer3D` navmeshes are ruled out on Godot 4.3. Every building forced a 31 s whole-map sync, an unreachable query took up to 68 s, and the bake's own slope test disagreed with the 4 m walkability.
   - Camps 2.0–2.5 km apart walked in 6.2–7.0 minutes at 6 m/s. Blocking a ford almost doubled one route, so the O1 layout tool must check the length of each second route.
   - O2 still needs per-cluster connected regions to reject unreachable queries at once, a worker or per-frame budget for queries and rebuilds, a saved or load-time portal graph, and a physics walker check over the S1 terrain.
   - The spike code stays on the local branch `spike/s2-nav`.
   - [Results and commands](PERFORMANCE_PRE_O11.md#o0-spike-s2--navigation)
9. **Spike S3 — distant colony simulation and travelling groups — done 24 November 2026.** Prototype the simplified colony model (W17). Run the same colony fully simulated and simplified for ten game days, and compare resources, population, army strength, and raid decisions within an agreed tolerance. Also prototype **travelling groups**: raids, porters, scouts, and traders that exist as lightweight route agents with their members and cargo. They turn into real units inside the full-detail range and back again outside it. A group must never be duplicated, lost, or created out of nothing, including across a save and load.
   - **Decision: build O4b's distant colony simulation as records driven by the live rules, and travelling groups as route agents with a per-ID ledger.** Over ten days on seeds 1–3, the simplified rivals made the same raid decisions as fully simulated ones: the same targets, counts within one, and first decisions within 0.03 day. From day 3, population, military power, warriors, tribal level and food stayed within 3%. A simplified ten-day run took 7.5 minutes against 40.
   - Wood and flint ran 14–60% high, outside the ±15% tolerance. They are surplus stockpiles that no rival decision reads yet. O4b must measure each role's throughput over several full runs, because the full simulation's own wood total varies by a quarter between runs.
   - The travelling-group check passed all 63 assertions. Every member ID stayed in exactly one place through materialization, a death, two save/load cycles, a single cargo delivery, and a colony released and captured again.
   - O4b must write the rival rules once against a villager interface used by both forms, add an abstract battle resolver for raids between two colonies when neither is in full detail, count records and group members when a load picks the next unit ID, and add a parity verifier.
   - The spike code stays on the local branch `spike/s3-colony`.
   - [Results and commands](PERFORMANCE_PRE_O11.md#o0-spike-s3--simplified-colonies-and-travelling-groups)
10. **Spike S4 — combat physics — done 24 November 2026.** Run 60 skinned units with swept weapon hit tests against zone colliders, ragdoll deaths through `PhysicalBoneSimulator3D`, and full fidelity within 25 m (C1, C6). Compare the built-in physics engine with a vetted Jolt extension release for Godot 4.3.
   - **Decision: keep the built-in physics engine (GodotPhysics3D).** Build O5's hit zones as unattached capsules that are posed only near an active swing. Generate ragdolls at death, colliding with the world but not with other ragdolls.
   - **Engine comparison.** The test used 60 skinned units at 1600×900 on the AMD host, against godot-jolt `v0.15.0-stable`. Rendered frames were the same within run-to-run noise, and Jolt saved about 0.8 ms of CPU per physics tick.
   - **Ragdoll stability.** Jolt was the only engine whose ragdolls stayed settled when corpses collide with each other. Built-in physics threw 13 of 44 corpses more than 3 m in one seed. With world-only ragdoll collision, both engines were stable.
   - **Against C6.** In a bare scene, full-detail combat for 60 units ran at 74–81 FPS mean, with a p95 of 17.3–18.2 ms. Combat physics added 1.8–2.6 ms to p95, and the rigs alone had a 15.6 ms p95. The skinned rigs, their animation and the per-unit script are the bigger costs.
   - **Costs.** Lazy zones cost about 3 ms per tick against about 4.5 ms for bone-attached zones. A ragdoll took about 1 ms to build. Twenty deaths in one tick produced a 26–37 ms frame, so O5 spreads ragdoll creation across ticks.
   - **What O5 must fix:**
     - The current attack clips are not authored for contact. Only 4–14% of full-detail swings connected, even with a calibrated aim yaw. O5 needs contact-authored clips or aim correction, and a rule for misses.
     - Zone and ragdoll capsules must be sized per lineage, on bodies without scale. Jolt rejects non-uniformly scaled capsules, and built-in physics accepts them silently.
   - **Reversal condition.** Switch to Jolt if corpses must collide with each other, or once the engine version has Jolt built in. Its native libraries must also fit the binary budget from step 6.
   - The spike code stays on the local branch `spike/s4-combat`.
   - [Results and commands](PERFORMANCE_PRE_O11.md#o0-spike-s4--combat-physics)
11. **Spike S5 — wound visuals — done 24 November 2026.** Measure a per-unit damage mask on the [skinned PSX shader](../../scripts/shaders/psx_unit_skinned.gdshader) for bruises, cuts, and punctures (C3, C4) at 60 units.
   - **Decision: place wounds in the rig's rest-pose space.**
     - Each body mesh carries its rest-pose vertex positions in `CUSTOM0`, built once per body.
     - Each unit's body materials hold the newest eight wounds as uniform arrays.
     - Global shader uniforms carry the gore level, Reduced Motion, and a campaign clock that stops while the game is paused.
     - The A8-M1 painted overlay cells are drawn as decals from those slots.
   - **Why not a UV mask.** The bodies have no textures, and every part is unwrapped over the full UV square, so a UV mask would repeat each wound across the body.
   - **Cost.** The test used 60 rigs at 1600×900 on the AMD host. GPU time with eight procedural wounds or eight painted decals per unit stayed within run-to-run noise of the current shader in both the battle and close views. A new wound costs about 10 µs of CPU.
   - **Load cost.** Building the rest-position copy takes 17–31 ms per body. O5 builds it at import or during loading.
   - **What O5 must handle:**
     - Swelling stays in colour, because displacing the flat-shaded rigs tears them at hard edges.
     - Gear hides wounds underneath it. Skinned armour (contract row 5) can carry the same mask.
     - At the battle camera a wound is a few pixels, so popups and wound icons (C19) carry the tactical read.
     - Wildlife needs moving onto the skinned PSX shader before C15 can show wounds on fur, scale and hide.
   - The wound overlay atlas is still to be drawn. The spike used a placeholder.
   - The spike code stays on the local branch `spike/s5-wounds`.
   - [Results and commands](PERFORMANCE_PRE_O11.md#o0-spike-s5--wound-visuals)

<a id="o0-exit"></a>**Exit.** Each spike report in [PERFORMANCE.md](../PERFORMANCE.md) records the command, host, numbers, and the chosen approach. The legacy baseline, time harness, asset contracts, and binary policy are committed. Amend this plan where a spike changes scope, and have the owner confirm the technology choices. When the exit passes, tag `overhaul-o0` on `overhaul`.

**Passed on 24 November 2026.** `overhaul-o0` is tagged on `overhaul`.

- **Met.** The spike reports, legacy baseline, time harness and binary policy are committed. Steps 7–11 record each spike's changes of scope.
- **Met: asset contracts.** They were published on `overhaul-assets` and merged into `overhaul` in `09b6d5b`.
- **Met: owner confirmation.** The owner confirmed all five choices on 24 November 2026:
  - S1: custom chunked terrain.
  - S2: hierarchical portal navigator.
  - S3: colony records and route-agent travelling groups.
  - S4: GodotPhysics3D with lazy zones.
  - S5: rest-space wound slots.

  The owner accepted S4's trade-off, so corpses collide with the world but not with each other. Switching to Jolt stays open under the reversal condition in step 10.

**Risks.** If no terrain or navigation approach meets the targets, the world scale (W10) goes back to the owner before O1 starts. Third-party extensions need a vetted, pinned release and an export test with the Windows template.

### O0 step 5 — gameplay review of the draft asset contracts

**Status: the gameplay agent's decisions, 24 November 2026. The asset agent records them in the contract. No game code reads the new names yet. Each one is implemented in the phase named.** The review compared the draft ("Overhaul asset contracts (draft)" in `tools/assets/README.md` on `overhaul-assets-concepts`) with the live loaders. The owner had already confirmed the triangle budgets.

These rules apply to every item:

- Contract nodes are **direct children** of the node named in the rule. [`_find_in_active_stage()`](../../scripts/entities/building_entity.gd) and the `ArrowOrigin*` lookup search one level only.
- The game matches names by **prefix**, so Blender and importer suffixes such as `_001` are harmless.
- Building tinting matches the substrings `trim`, `faction` and `banner` in node and material names, and turns the whole surface faction colour. [`_apply_glb_materials_and_tint()`](../../scripts/core/world_mesh_builder.gd) Only parts that should be faction colour may use those words. Use, for example, `Edging` for a plain trim part. O9 narrows the match to the exact `FactionTrim` slot.

| # | Draft item | Decision | Reason |
| --- | --- | --- | --- |
| 1 | `Stock_Empty/Half/Full` under the Outpost root; empty `FX_Smoke` / `FX_Ember` in damaged and critical stages | **Confirmed.** The Outpost file is `buildings/outpost_stages.glb`. The stock nodes are empties or meshes under the root. The game shows one stock node in the three standing stages, and hides all three on blueprints, placement ghosts and rubble. `FX_Smoke*` and `FX_Ember*` are empties directly under `Stage_Damaged` or `Stage_Critical`, and a stage can hold several. Without them, the game keeps today's single smoke source at the centre. | `build_building_stages()` keeps the whole GLB, so root nodes survive. Placement ghosts use the single-stage `build_building_mesh()`, which drops them. Prefix matching follows `ArrowOrigin*`, so the explicit `_<stage>` suffix used by `ArenaBrazierMount` isn't needed. |
| 2 | `Base_<Part>`, `Dress_<Lineage>_<Part>`, lineage keys, `Mat_Frame/Cover/Stone` | **Confirmed.** These rules apply as well:<br>• Nodes are direct children of each `Stage_*`.<br>• The second `_` token is the lineage, and `<Part>` is PascalCase with no underscores.<br>• `Base_` plus any one lineage set must read as a complete building, because dressing never hides a `Base_` part.<br>• The game frees, rather than hides, the five unused sets when it builds the visual.<br>• Factions without a set, such as Cave-Kin, use `CragBorn`.<br>• Each role slot is one shared material whose colour is the home-region default, so buildings look right before O9 remaps them.<br>• Flame, ember and crop materials keep their own names. | The keys are the `GameData.Lineage` names in PascalCase, and the six playable lineages match `PLAYABLE_LINEAGES`. O9 step 2 puts dressing inside `Stage_*`. `Mat_*` names do not contain the tint substrings. |
| 3 | Human hit zones from the 17 bones, with no body markers | **Confirmed, amended by S4.** The game builds zone shapes for each bone at runtime. S4 found that the shapes must not inherit the rig root's non-uniform lineage scale: Jolt rejects such capsules and built-in physics scales them silently. Zone capsules are therefore sized for each lineage in world units, on bodies without scale. Weapons and shields need no markers, and their contact shapes come from the gear mesh. | The mapping covers all 17 bone names that `verify_glb_assets.gd` checks. Every lineage shares the rest skeleton, so one table serves all 42 bodies. |
| 4 | Wildlife `HitZone_Head/Body/Legs[_suffix]` convex markers on bones | **Confirmed.** These rules apply as well:<br>• Every species has at least one shape for each of the three zones.<br>• Each shape is a rigid, unskinned mesh with a bone parent and at most 32 vertices.<br>• Names carry no `-col`, `-colonly` or `-convcolonly` suffix, because those would import as static bodies that block movement.<br>• The game hides the meshes and builds bone-attached shapes from them.<br>• `projectile_hit_center()`, cleave targeting and Watchtower aim use `HitZone_Body`. | This replaces the single point-and-radius test in [WildlifeEntity](../../scripts/entities/wildlife_entity.gd) and [Projectile3D](../../scripts/entities/projectile_3d.gd), and the `projectile_head_offset` and `projectile_hit_radius` values in `GameData`. |
| 5 | Skinned armour, one GLB per material, tier and zone | **Fits O5. Renamed** to `armor_<material>_t<tier>_<zone>.glb` with the mesh `Armor_<Zone>`, in `assets/models/gear/armor/`. Each GLB contains the full 17-bone `TribesmanArmature` at the shared rest pose and has no animations or bone parenting. The game moves the mesh under the body's `Skeleton3D`, binds it by bone name, and discards the GLB's skeleton. If one mesh clips on the broadest or leanest bodies, an optional `armor_<material>_t<tier>_<zone>_<lineage>.glb` fit variant takes precedence. | C10 and O5a make armour pieces cover zones, and `ARMOR_DEFS` gains zone coverage, so one item shows the zone pieces it covers. Code uses `armor` throughout: `ARMOR_DEFS`, `equipped_armor_id`, `equip_unit_armor()`, the `Armor` slot and the `gear/` folder. |
| 6 | Stuck projectiles: origin at entry, shaft along local +Z | **Confirmed.** The files are in `assets/models/gear/projectiles/`. The buried tip points along local −Z, the flight direction, matching `Projectile3D`'s `look_at`. The models are rigid and have no collider. The game parents each one to the hit bone's attachment for humans, to the parent bone of the hit `HitZone_*` for wildlife, or to the `Offhand` slot for shields. | Keeping the flight orientation means the stuck copy needs no extra rotation. |
| 7 | Shrine `State_*`, `TierMark_1..3`, `Interact`, `FX_Activate`, collider, file names; `landmark_<key>.glb` | **Confirmed.** `State_*`, `Interact`, `FX_*` and colliders are direct children of the root, and `TierMark_n` nodes are direct children of `State_Armed`. Tier marks are cumulative, so tier 2 shows marks 1 and 2. One collider set serves all three states. Several pieces are allowed, such as `Collider_1-convcolonly`, so an arch or a gap can stay walkable. `<variant>` and `<key>` are lowercase snake_case, and `<key>` is the game's landmark ID. | This follows W36–W38. Shrines get their own loader, so `State_` can't be confused with the building `Stage_` check in `has_building_stages()`. |
| 8 | `<cue>_a/_b.wav`, `variant_groups.json`, random pick, gain table in `SoundManager` | **Changed:** the per-cue gain moves into the manifest, and the file names stay. `assets/audio/sfx/variant_groups.json` maps each cue to `{"variants": [...], "gain_db": x}`, with paths relative to the JSON. `SoundManager` builds an `AudioStreamRandomizer` in random mode for each cue, without its own pitch randomisation. Cues without an entry fall back to `<cue>.wav`. The game clamps the gain to −12…+6 dB, and O5 adds a limiter to the SFX bus. Cue names never end in `_a` or `_b`. | `SoundManager` belongs to gameplay. A gain table in code would require a script change for every loudness pass. A `.json` file is exported under `all_resources`. |
| 9 | Ragdoll physical bones generated in Godot after S4 | **Confirmed.** `PhysicalBoneSimulator3D` bodies come from a per-skeleton capsule and joint table in code. One human template covers every body. Published wildlife bone names stay stable. If S4 finds poor shapes for a species, the game reuses its `HitZone_*` shapes before asking for authored ragdoll nodes. S4 built the human template at runtime with twelve capsules and hinge and cone joints, at about 1 ms per ragdoll. | glTF has no way to carry Godot physical bones or joints, and S4 owns the measurement. |

**Follow-ups for gameplay, not the asset contract.** The first-person viewmodel builds procedural forearms ([FirstPersonViewmodel](../../scripts/entities/first_person_viewmodel.gd)), so arm armour does not appear there until O5 changes it. The new verifier for names and budgets checks the prefix, depth and tint-substring rules above.

## O1 — World layout sketch (Gate G1)

**Goal.** Agree the fixed world layout from several visual alternatives (W5, W26, W28).

1. **World layout resource implemented.** The resource defines elevation input, region boundaries, deep and shallow water, cliffs, passes, fords, canyon mouths, lava, colony and outpost sites, named landmarks, shrine candidates, points of interest, three distance rings, and the 300 m Awakening area. [Resource](../../scripts/core/overhaul_world_layout.gd)
2. **Authoring and rendering implemented.** The authoring tool builds three fixed alternatives from authored landforms, colony sites, and roads. The drafts use the game's hide-and-ochre renderer, built here as the first part of O6, with route and travel-time overlays at a walk, a sprint, and a mount. The live World Map uses the shared hide and river painter. [Draft generator](../../scripts/tools/overhaul_layout_drafts.gd) · [Gallery builder](../../scripts/tools/build_g1_gallery.gd) · [Map painter](../../scripts/ui/hide_map_renderer.gd)
3. **Constraint checker implemented.** It reports for each alternative:
   - travel times from the player to near rivals (about 5 min) and far rivals (about 8 min), and between rival neighbours (8–10 min) (P9, W18)
   - at least two distinct routes between every pair of colonies (W7)
   - points of interest every 45–60 s along main routes, and sparse interiors (W15)
   - shrine candidates at least 300 m from any colony (W34)
   - regions matched to tribes (W13), 2–3 wild regions (W19), 4–6 named landmarks plus a signature landmark in each region (W41), and assigned distance rings (P10)
4. **Gate G1 approved on 24 November 2026.** The owner chose Crown Ridges. Its checked-in resource matches the reviewed gallery file byte for byte. [Crown Ridges resource](../../data/world/crown_ridges.tres) · [Gate G1 gallery](../../captures/galleries/g1/index.html)

**Exit passed.** The approved Crown Ridges data is in version control and passes the layout checker.

### G1 review and verification

The three draft resources describe the same 6 × 6 km extent with different terrain and road placements. The gallery contains 55 maps across whole-world views, every region, and every primary and fallback route pair. It includes a notes field for each draft and a copyable review. [Gate G1 gallery](../../captures/galleries/g1/index.html)

| Layout | Near rivals, walking min | Far rivals, walking min | Rival neighbours, walking min | Longest fallback ratio | Regions and landmarks |
| --- | --- | --- | --- | --- | --- |
| River Gates | 4.99 and 4.97 | 7.84 and 7.72 | 8.29–9.98 | 1.55× | 7 regions, 42 landmarks |
| **Crown Ridges (approved)** | 5.15 and 5.08 | 7.72 and 7.78 | 8.40–9.67 | 1.53× | 8 regions, 48 landmarks |
| Reedwater Basin | 5.13 and 4.98 | 7.68 and 7.69 | 8.28–9.60 | 1.53× | 7 regions, 42 landmarks |

For each draft the checker finds two routes for all ten colony pairs and reports both lengths. The fallback shares no road edge, intermediate colony, or marked crossing with its primary route. At least 81% of each fallback lies more than 120 m from the primary. Main-road stops are 45–60 seconds apart at the 6 m/s reference walk. There are 26–32 shrine candidates per draft, with the closest sites 356–438 m from a colony. The travel estimates use the authored roads and current sprint and mount speeds. O2 verifies those estimates on physical terrain.

The elevation source carries the S1 2 m sampling interval and 0–800 m unsigned 16-bit encoding. Its four-by-four grid uses 1,500 m tiles with shared edge samples. A 751 × 751 tile fits in 1,128,002 bytes. The draft resources define the height inputs for O2 terrain baking.

Run commands from the project root. Set fresh scratch directories for `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` on the headless check. The Forward+ launcher isolates them automatically. The optional art path loads the approved A4 map hide and pictograms for the captures. The renderer has a built-in hide and markers for a checkout without that staging pack. [Launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

```powershell
$gallery = Join-Path $project 'captures/galleries/g1'
$art = Join-Path $project 'captures/galleries/ga-wave2-blockout/a4/pack'
$reviewOut = Join-Path $env:TEMP ('cf-g1-review-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$fogOut = Join-Path $env:TEMP ('cf-g1-fog-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$rallyOut = Join-Path $env:TEMP ('cf-g1-rally-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
& $godot --headless --path $project --quit-after 360 -s res://scripts/tools/build_g1_gallery.gd -- --check-only
Invoke-FallowCheck build_g1_gallery.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 500 -GameArgs @("--out-dir=$gallery", "--map-art=$art")
Invoke-FallowCheck build_g1_gallery.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 500 -GameArgs @("--out-dir=$reviewOut", "--map-art=$art")
Invoke-FallowCheck verify_map_fog.gd -Resolution 1280x720 -QuitAfter 1200 -GameArgs @("--out-dir=$fogOut")
Invoke-FallowCheck verify_warband_rally.gd -Resolution 1280x720 -QuitAfter 1200 -GameArgs @("--out-dir=$rallyOut")
```

| Run | Result | Scratch log |
| --- | --- | --- |
| Headless layout checker | All three layouts passed. The checker rejected a missing fallback, a road through deep water, and a shrine at a colony. | `cf-g1-122ba1/check.log` |
| Forward+ G1 gallery | All resources round-tripped. Saved 3 overviews, 22 region maps and 30 route maps. The 55 PNGs are distinct, the file references resolve, and the generated JavaScript passed syntax check. | `cf-beb7d3/godot.log` |
| Forward+ Map Fog | 84 checks passed, including the World Map and Valley Radar entry points, exploration and reload. | `cf-77cc7e/godot.log` |
| Forward+ Warband Rally | 27 checks passed, including map rally placement, command replacement, pass-through navigation and reload. | `cf-9788e4/godot.log` |
| Headless after G1 approval | The tracked Crown Ridges resource passed all ten colony-pair route checks and the site and terrain-input checks. The other alternatives and rejection cases also passed. | `cf-g1-approval-a7f5b9/check.log` |
| Forward+ gallery after G1 approval | Loaded the tracked resource, round-tripped the data, and rendered all 55 maps into scratch. | `cf-fc65d8/godot.log` |

The Godot 4.3 Forward+ runs used Vulkan on AMD Radeon Graphics and exited 0 with clean engine logs.

## O2 — Terrain, navigation and camera engine

**Goal.** Make Crown Ridges traversable at full scale with the technology chosen in O0. Bake the terrain from the [approved layout resource](../../data/world/crown_ridges.tres).

1. **Terrain slice implemented.** The approved resource bakes to 16 shared-edge R16 tiles. The S1 quadtree streams meshes and nearby 2 m colliders. Edge skirts and separate split and merge distances keep coverage during LOD changes. The Forward+ scene checks 150 m detail, a 1.5 km silhouette, slope-projected cliff texturing, and regional depth haze (W6, W29). [Bake](../../scripts/tools/bake_overhaul_heightfield.gd) · [Streamer](../../scripts/core/overhaul_chunked_terrain.gd)
2. **Portal navigation implemented.** The terrain grid blocks cliffs, grades over 40°, deep water, and lava. Shallows and fords are wadeable (W7, W8, W23). Worker batches build the 256 m clusters at load, label disconnected regions, route long journeys, and rebuild affected local clusters as buildings change. The live footprint registry preserves shared-cell ref-counts and rotated gate clearance. The route cache drives `HumanUnit._steer_toward()` and penned wildlife. [Navigator](../../scripts/core/overhaul_navigation.gd) · [Walkability](../../scripts/core/overhaul_walkability.gd) · [Route cache](../../scripts/core/overhaul_route_follower.gd)
3. **Six-kilometre spatial and fog grids verified.** Wide radius queries use occupied cells. The 20 m exploration grid updates only newly seen mask pixels and round-trips 90,000 flags in a 300 × 300 map. [Spatial index](../../scripts/core/spatial_index.gd) · [Map exploration](../../scripts/core/map_exploration.gd)
4. **Terrain-aware movement and placement implemented.** The orbit and first-person cameras, the chieftain, mount, and wildlife follow the sampled terrain (W6). The Build hint explains a slope or hazard rejection. The campaign fixture uses the actual player controller, HUD, and entities with streamed Crown Ridges collision. [Player controller](../../scripts/entities/player_controller.gd) · [Ground motion](../../scripts/core/overhaul_ground_motion.gd)
5. **Terrain, navigation, and campaign-control verifiers implemented.** They cover the road network, terrain streaming, timed crossings and journeys, and the Phase 1 scenarios for overlapping obstacles, route detours, rubble, gates, and spatial movement. [Terrain](../../scripts/tools/verify_overhaul_terrain.gd) · [Navigation](../../scripts/tools/verify_overhaul_navigation.gd) · [Grounding](../../scripts/tools/verify_overhaul_grounding.gd)

**Engine exit passed.** All ten scripted walks through the portal navigator matched the O1 travel times within 10%. The 1600×900 travel sweep with portal traffic had zero hitches over 50 ms. O3 mounts the complete campaign and runs the integrated world checks for G2.

### O2 terrain verification

The procedural bake uses the approved [Crown Ridges layout](../../data/world/crown_ridges.tres). It cuts the Fallow River and lake beds, opens fords and passes, and shapes the escarpment, gorge, and volcanic relief. Each colony has a level building pad. The Crag-Goliaths' pad is lowered on the volcano's shoulder to keep the two riverside approaches walkable. The bake grades steep approaches around the existing road centerlines, which retain their G1 positions.

The bake emits 16 tiles of 751 × 751 unsigned 16-bit little-endian samples at 2 m spacing. Each tile is 1,128,002 bytes, under the 1.5 MB budget. The reader checks the manifest, byte counts and all 24 duplicated edges. The tiles are generated in scratch for this checkpoint.

The two physical crossing checks use a capsule with gravity, a 40° floor limit, and a 6 m/s target speed. The road survey measures the 3D length of the authored centerlines. The timed colony walks below cover the routes selected by the portal navigator.

Run from the project root. Use fresh scratch directories for `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` for both headless calls. `Invoke-FallowCheck` creates a separate isolated profile for each Forward+ run. [Launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

```powershell
$terrainTiles = Join-Path $env:TEMP ('cf-o2-tiles-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$bakeLog = Join-Path $env:APPDATA 'bake.log'
& $godot --headless --path $project --log-file $bakeLog --quit-after 300 -s res://scripts/tools/bake_overhaul_heightfield.gd -- "--out-dir=$terrainTiles"
# Give the next headless run its own fresh APPDATA and CHRIST_FALLOW_QA_APPDATA.
$dataLog = Join-Path $env:APPDATA 'data.log'
& $godot --headless --path $project --log-file $dataLog --quit-after 300 -s res://scripts/tools/verify_overhaul_terrain.gd -- "--height-dir=$terrainTiles" --data-only
Invoke-FallowCheck verify_overhaul_terrain.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 6500 -Capture -GameArgs @("--height-dir=$terrainTiles", "--walk")
Invoke-FallowCheck verify_overhaul_terrain.gd -Resolution 1600x900 -FixedFps 0 -DisableVsync -QuitAfter 30000 -GameArgs @("--height-dir=$terrainTiles", "--travel")
# Give the headless G1 regression its own fresh profile as well.
$g1Log = Join-Path $env:APPDATA 'g1.log'
& $godot --headless --path $project --log-file $g1Log --quit-after 360 -s res://scripts/tools/build_g1_gallery.gd -- --check-only
```

| Run | Result | Scratch log |
| --- | --- | --- |
| Headless bake, twice | Both exited 0 with clean logs. All 16 SHA-256 hashes matched between runs after the shared-edge check. The final bake took 24.78 s. | `cf-o2-bake-6a7076/bake.log`, `cf-o2-bake-e1ee21/bake.log` |
| Headless terrain data | All five building pads, deep river and lake, and the 0.35 m ford passed. All 13 authored roads stayed under 36° and their 3D lengths were within 8% of G1. Exit 0, clean log. | `cf-o2-data-c02115/data.log` |
| Headless terrain data with a modified edge | In a scratch copy of the tiles, change one byte at offset 1,500 of `height_0_0.r16` and rerun the data check. The reader rejected the seam as corrupt and exited 1. | `cf-o2-corrupt-b40a4d/corrupt.log` |
| Forward+ crossings and captures | The 108 m ford walk took 18.07 s and the 192 m pass walk took 32.07 s. All 216 collision rays matched the tile surface within 1 mm, including a tile corner and the world edge. Six previews were written per run. Both exited 0 with clean logs. | `cf-3cfa0b/godot.log`, `cf-b9f26b/godot.log` |
| Forward+ travel, first pass | The 8,357 m sweep at 60 m/s had a median of 11.60 ms, p95 of 15.39 ms, and max of 42.69 ms. All 11,661 frames had render and collision coverage. Exit 0, clean log. | `cf-84e809/godot.log` |
| Forward+ travel, final | The same 8,357 m sweep had a median of 8.58 ms, p95 of 10.69 ms, and max of 16.40 ms. All 16,023 frames had render and collision coverage. Exit 0, clean log. | `cf-d864bd/godot.log` |
| Headless G1 regression | The approved resource and alternatives passed, along with the original failure cases. Exit 0, clean log. | `cf-g1-regression-09d134/g1.log` |

The first terrain-data and Forward+ runs exposed five road approaches over 40°. The physics rays and LOD checks passed on those runs. The bake now grades those approaches. Development logs are `cf-o2-data-10221e/data.log` and `cf-2e0168/godot.log`. The final travel run reuses the LOD selection until the camera moves 3 m or a mesh commits, and uses triplanar texturing on slopes.

### O2 navigation and movement verification

The navigator builds 576 local windows from the 4 m traversal grid and uses connected-region labels to reject isolated queries. It reuses the legacy gate and building registry. Construction changes cell occupancy on the main thread, and a worker rebuilds the affected cluster windows and refreshes the portal links. A stale route is retried against the latest revision. Closing Antler Ford 1 sends the home-to-forest route through Antler Ford 2.

The gameplay fixture mounts the Crown Ridges terrain in the campaign scene. It verifies the `Z` and HUD POV controls, movement and reticle height, Campfire rejection and placement, the `E` mount and dismount flow, and live cached AI steering. The foundation limit is 12°. Lava applies 8 damage before armor every 0.4 s while in contact, including to mounted wildlife.

Use the same `$terrainTiles` directory from the terrain bake. The headless run uses fresh scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. The rendered launcher isolates both automatically. The timed walks use 32× game time with unchanged 1/60 s physics steps and a 6 m/s target speed. [Launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

```powershell
$navLog = Join-Path $env:APPDATA 'navigation.log'
& $godot --headless --path $project --log-file $navLog --quit-after 9000 -s res://scripts/tools/verify_overhaul_navigation.gd -- "--height-dir=$terrainTiles"
Invoke-FallowCheck verify_overhaul_grounding.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 8500 -Capture -GameArgs @("--height-dir=$terrainTiles")
Invoke-FallowCheck verify_overhaul_terrain.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 20000 -GameArgs @("--height-dir=$terrainTiles", "--journeys", "--time-scale=32")
Invoke-FallowCheck verify_overhaul_terrain.gd -Resolution 1600x900 -FixedFps 0 -DisableVsync -QuitAfter 30000 -GameArgs @("--height-dir=$terrainTiles", "--travel", "--portal-traffic")
Invoke-FallowCheck verify_phase1_nav.gd -Resolution 1280x720 -QuitAfter 1200
Invoke-FallowCheck verify_standing_gate.gd -Resolution 1280x720 -QuitAfter 1100 -Capture
Invoke-FallowCheck verify_map_fog.gd -Resolution 1280x720 -QuitAfter 1400 -Capture
Invoke-FallowCheck verify_first_person_pov.gd -Resolution 1280x720 -QuitAfter 1500 -Capture
Invoke-FallowCheck verify_warband_rally.gd -Resolution 1280x720 -QuitAfter 1200 -Capture
```

| Run | Result | Scratch log |
| --- | --- | --- |
| Headless navigation | Exit 0 twice. The final grid and graph took 4.68 s and 6.47 s on the worker. All ten route estimates matched within 10%. Eighteen requests had an 11.73 ms median and 22.01 ms max worker time. The border-wall case rebuilt two local clusters in 120.82 ms, with immediate occupancy and a stale request retry. Gates, ford replacement, isolated regions, the missing-route helper, and 90,000 explored sectors passed. | `cf-o2-nav-8e5c91/navigation.log`, `cf-o2-nav-c2f036/navigation.log` |
| Forward+ campaign controls | Exit 0. Grounded player movement, hotkey and HUD POV toggles, Campfire placement, `E` mount/dismount, lava on rider and mount, and cached AI steering passed. Two captures were written. | `cf-ef3cb3/godot.log` |
| Forward+ colony walks | Exit 0. All ten physics walks met the 10% timing limit with continuous collision coverage. The terrain recheck passed all 216 rays. | `cf-914046/godot.log` |
| Forward+ terrain and portal traffic | Exit 0. The 8,357 m sweep at 60 m/s drew 14,379 frames with continuous render and collision coverage. The median was 9.65 ms, p95 12.05 ms, and max 17.51 ms. The worker returned 556 routes with zero failures. | `cf-fdf5eb/godot.log` |
| Forward+ Phase 1 navigation | Exit 0. Spatial movement, construction/rubble, ford routes, and cold and warm load passed. | `cf-6c096a/godot.log` |
| Forward+ Standing Stone Gate | Exit 0. Rotated clearance, live infantry pass-through, and damage and restore passed. | `cf-bcae95/godot.log` |
| Forward+ Map Fog | Exit 0. All 84 checks passed. | `cf-e6eb65/godot.log` |
| Forward+ First-Person POV | Exit 0. Controls, HUD, mounting, succession, and load checks passed. | `cf-796432/godot.log` |
| Forward+ Warband Rally | Exit 0. Rally input, live ford and rotated gate traversal, and reload passed. | `cf-03768b/godot.log` |

The final runs above logged no engine diagnostics. The first full walk stalled where the ridge wall meets the pass opening. The grid now blocks cells touched by a wall unless their whole area fits inside the opening. A targeted repeat of the colony-walk command with `--pair=home-ridge` and `-QuitAfter 8500` passed in `cf-e6964e/godot.log`. The final campaign grounding run also includes the slope-fit fix that lets a foot capsule dismount on inclined ground. The first Standing Stone Gate launch omitted `-Capture` and stopped at the output directory check in `cf-5780ab/godot.log`.

| Colony pair | G1 estimate (min) | Timed walk (min) |
| --- | ---: | ---: |
| Home to forest | 5.15 | 5.26 |
| Home to shore | 5.08 | 4.96 |
| Home to ridge | 7.72 | 7.97 |
| Home to badlands | 7.78 | 7.87 |
| Forest to shore | 10.22 | 10.42 |
| Forest to ridge | 8.40 | 9.15 |
| Forest to badlands | 9.31 | 9.59 |
| Shore to ridge | 9.67 | 9.71 |
| Shore to badlands | 9.43 | 9.68 |
| Ridge to badlands | 15.50 | 15.69 |

## O3 — Playable blockout (Gate G2)

**Goal.** Play the whole world with placeholder art and prove routes and distances before any art is spent (W26).

1. **Crown Ridges campaign mounted.** New Game and Continue mount the approved layout through `CampaignSession`. The 16-tile heightfield cache is validated or baked off the scene thread. The portal graph remains available across title returns. The campaign grounds the leader and the four rival settlements at the authored sites, streams collision around the player, and renders regional ground, roads, water, and lava. [Campaign terrain](../../scripts/systems/world_generator.gd) · [Cache](../../scripts/core/campaign_terrain_cache.gd)
2. **Awakening adapted to the 300 m starting area.** Fog defaults to on. The five existing steps use the grounded wanderer, resource, Campfire and Sleeping Hut positions. Valley Radar follows the chieftain, and World Map waypoints retain terrain height. [Opening verifier](../../scripts/tools/verify_opening_tutorial.gd)
3. **Classic and expanded layouts retired.** Crown Ridges v5 is the playable save format. Versions 1–4 and v5 saves naming either retired layout are incompatible. Reading leaves the original intact. The first replacement preserves a copy, with the retired layout in the filename for older v5 saves. [Save verifier](../../scripts/tools/verify_campaign_save.gd) · [Crown Ridges verifier](../../scripts/tools/verify_crown_ridges.gd) · [O0 legacy comparison](PERFORMANCE_PRE_O11.md#o0-legacy-baseline)
4. **Travel checks passed.** Timed the four Awakening roads, four rival roads, and the forest–shore bypass at a walk, a sprint, and a boar ride. The driver steers the live chieftain along the authored road. It measures the stretch 28 m short of each settlement centre and checks against that road length and the live speed. [G2 tool](../../scripts/tools/build_g2_gallery.gd)
5. **Gate G2 approved on 25 November 2026.** The owner approved the Crown Ridges playable blockout after reviewing the gallery. The gallery contains 35 captures and all 27 route timings. [Crown Ridges G2 gallery](../../captures/galleries/g2/crown-ridges/index.html)

**Exit verified.** The owner approved G2. The travel trials and the Crown Ridges verifier runs are recorded below. The reviewed blockout build is tagged `overhaul-o3`.

### G2 timed roads

All 27 trials arrived without hazard damage and within 8.8% of the expected time. The Crag-Born chieftain walked at 6.24 m/s. Routes are timed at 60 physics steps per simulated second with 32× time scale. The driver suspends NPC simulation and keeps the chieftain's movement, terrain collision and hazards active. Times are minutes and seconds.

| Road | Metres timed | Walk | Sprint | Boar |
| --- | ---: | ---: | ---: | ---: |
| Awakening to Sunbough Forest | 1,797 | 4:54 | 3:33 | 3:43 |
| Awakening to Reedwater Shore | 1,771 | 4:44 | 3:26 | 3:35 |
| Awakening to Earthroot Highlands | 2,724 | 7:37 | 5:31 | 5:46 |
| Awakening to Embercrest Badlands | 2,745 | 7:31 | 5:27 | 5:41 |
| Highlands to Shore | 3,423 | 9:10 | 6:38 | 6:56 |
| Shore to Badlands | 3,339 | 9:11 | 6:39 | 6:57 |
| Badlands to Forest | 3,297 | 9:03 | 6:33 | 6:51 |
| Forest to Highlands | 2,969 | 8:37 | 6:15 | 6:32 |
| Forest–Shore bypass | 3,906 | 10:27 | 7:35 | 7:55 |

The first Highlands-to-Shore walk stalled on a downhill terrain seam. The driver can now steer around a stall using the regular movement controls. The rerun completed without triggering that adjustment. The first gallery put the eye-level camera too close to terrain at Ashmouth and Crown Peaks. The review version improved both views, the Splitstone view, and road-crossing framing. [First captures](../../captures/galleries/g2/review-01/index.html) · [Current 35 captures and times](../../captures/galleries/g2/crown-ridges/index.html)

### O3 verification

Run Forward+ checks with separate temporary `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` for each launch. Use the current [PowerShell launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell). The first New Game check runs without `--height-dir` to exercise the cold terrain cache. Subsequent checks may pass the validated Crown Ridges bake to keep renderer and gameplay results comparable. [O2 bake command](#o2-terrain-verification)

Run the commands below from the project root. Give each row a fresh scratch directory as `$qa` and set both environment variables to it for that launch. Set `$terrainTiles` to the verified 16-tile bake and `$gallery` to `captures/galleries/g2/crown-ridges`. Use `1600x900` for `$resolution` in the first table and the resolution shown in the regression table for its rows.

```powershell
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
& $godot --path . --rendering-method forward_plus --rendering-driver vulkan --resolution $resolution @engineArgs --log-file (Join-Path $qa 'godot.log') --script "res://scripts/tools/$script.gd" -- @gameArgs
```

| Script | Engine args | Game args | Result and scratch log |
| --- | --- | --- | --- |
| `verify_opening_tutorial` | Default | `"--out-dir=$qa/captures"` | Exit 0. All five steps and warm tutorial reload passed from a cold bake. Shader-cache write diagnostic at launch and Vulkan buffer errors after reload. `cf-o3-opening-10d309/godot.log` |
| `verify_opening_tutorial` | Default | `"--height-dir=$terrainTiles" "--out-dir=$qa/captures"` | Exit 0. Opening assertions passed. The buffer errors repeated after reload on the pre-baked path. `cf-o3-opening-0832b4/godot.log` |
| `build_g2_gallery` | Default | `"--height-dir=$terrainTiles" "--out-dir=$gallery" --capture-only` | First pass exited 1 because the overview capture timed out waiting for the full mesh queue. The repeat with a longer wait rendered all 35 images and exited 0. The repeat logged a parse error while reading the absent timing file, which the gallery builder now checks for. `cf-o3-g2-captures-a22397/godot.log`, `cf-o3-g2-gallery-4b53cf/godot.log` |
| `build_g2_gallery` | `--fixed-fps 60 --disable-vsync --quit-after 65000` | `"--height-dir=$terrainTiles" "--out-dir=$gallery" --timed-only --time-scale=32` | Exit 1 with 26 of 27 timed routes passing and a stall on the Highlands-to-Shore walk. `cf-o3-g2-travel-1fb14d/godot.log` |
| `build_g2_gallery` | `--fixed-fps 60 --disable-vsync --quit-after 28000` | `"--height-dir=$terrainTiles" "--out-dir=$gallery" --time-scale=32 --road=ridge_shore_rim` | Exit 0. The revised gallery rendered all 35 images before the timing run. All three Highlands-to-Shore modes passed. Vulkan reported buffer allocation errors during the last timed leg. The timing mode now streams collision without committing render meshes. `cf-o3-g2-reviewed-131c7c/godot.log` |

The 1280×720 cold-start repeat completed the five Awakening steps, v5 reload and Skip with a clean renderer log. Its 16 generated R16 tiles matched the O2 bake file for file by SHA-256. The current gallery renders the darker volcanic ground and the riverbank reeds. [Previous gallery](../../captures/galleries/g2/review-02/index.html) · [Current gallery](../../captures/galleries/g2/crown-ridges/index.html)

The 1600×900 opening benchmark recorded a 68.44 ms median wall frame, 84.78 ms p95 and 95.49 ms maximum over 120 frames. The median scene physics tick was 10.97 ms. The opening sample exceeded the 16.7 ms frame budget. The W30 gate measures a grown settlement, a colony battle, and regional travel. [Performance targets](#finish-line)

The source-project gameplay and asset verifiers passed on Crown Ridges after the targeted rechecks. Campaign UI and Arena Trials logged native Vulkan buffer errors on this AMD host. The renderer qualification remains in the parked RC2 work. The dinosaur and wildcard model verifiers use staged generator output. [Renderer qualification](pre-v1/ROADMAP.md#10c-4-rc2-template-and-renderer-qualification) · [Staged verifier scope](PERFORMANCE_PRE_O11.md#o0-legacy-baseline)

### O3 data and navigation probes

The headless probes use the same scratch environment and the same tile directory.

| Command | Result |
| --- | --- |
| `& $godot --headless --path . --max-fps 120 --quit-after 20000 --log-file $log -s res://scripts/tools/verify_overhaul_navigation.gd -- "--height-dir=$terrainTiles"` | First run caught an obsolete travel-helper call. After updating the call, the portal, obstacle, ford, and 90,000-sector checks passed. `cf-o3-portal-final-57d1bc/godot.log`, `cf-o3-portal-final-dd3252/godot.log` |
| `& $godot --headless --path . --log-file $log -s res://scripts/tools/verify_overhaul_terrain.gd -- "--height-dir=$terrainTiles" --data-only` | Exit 0. Terrain and road grade checks passed. `cf-o3-terrain-data-final-64847c/godot.log` |
| `& $godot --headless --path . --log-file $log -s res://scripts/tools/build_g1_gallery.gd -- "--height-dir=$terrainTiles" --check-only` | Exit 0. The G1 layouts still pass their authored data checks. `cf-o3-g1-final-f8c1f4/godot.log` |

### O3 Forward+ regression runs

Each row uses a separate scratch directory for both `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. A pass means exit 0 and the expected completion marker. Engine defaults in this table are `--resolution 1280x720 --fixed-fps 60 --disable-vsync --quit-after 7000`. Game arguments include `"--height-dir=$terrainTiles"` unless marked cold. Wall-frame mode omits the fixed FPS flag. VSync on omits the disable flag. The capture option adds `"--out-dir=$qa/captures"`. Use the invocation in the previous table with the listed resolution and flags.

| Script | Options | Result | Scratch log |
| --- | --- | --- | --- |
| `verify_opening_tutorial` | Cold, Capture | Incomplete. The frame limit expired during cold preparation. | `cf-124986/godot.log` |
| `verify_crown_ridges` | Default | Pass. | `cf-520c9a/godot.log` |
| `verify_campaign_save` | Default | Pass. 181 checks. | `cf-dff9be/godot.log` |
| `verify_map_fog` | Capture | Exit 1. The radar sample landed on its west compass glyph. | `cf-66edd2/godot.log` |
| `verify_wildcard_promotions` | Capture | Exit 1. The cache check reached a slope rejection before the reserved-footprint message. | `cf-3c3f90/godot.log` |
| `verify_river_fish_weir` | Capture | Pass. 34 checks. | `cf-a2c761/godot.log` |
| `verify_phase1_nav` | Default | Pass. | `cf-e5ec28/godot.log` |
| `verify_warband_rally` | Capture | Pass. | `cf-9f362d/godot.log` |
| `verify_standing_gate` | Capture | Pass. | `cf-6455b3/godot.log` |
| `verify_time_harness` | `--time-scale=8` | Pass. | `cf-0b0fb9/godot.log` |
| `verify_campaign_ui` | Default | Pass. Engine diagnostics in log. | `cf-514267/godot.log` |
| `verify_audio_system` | Default | Pass. 93 checks. | `cf-7cf322/godot.log` |
| `verify_audio_system` | `--voices` | Pass. 36 checks. | `cf-29320d/godot.log` |
| `verify_audio_system` | `--combat-cues` | Pass. 22 checks. | `cf-abbc6c/godot.log` |
| `verify_equipment_system` | Default | Pass. 197 checks. | `cf-b98b2e/godot.log` |
| `verify_arena_trials` | Default | Pass. 136 checks. Engine diagnostics in log. | `cf-f0e17d/godot.log` |
| `verify_first_person_pov` | Default | Exit 1. Two checks still expected a flat ground plane. | `cf-a783a2/godot.log` |
| `verify_perks_leveling` | Default | Pass. | `cf-78d507/godot.log` |
| `verify_diplomacy_leaders` | Default | Pass. | `cf-0f77b9/godot.log` |
| `verify_farming_taming` | Default | Pass. | `cf-8d0535/godot.log` |
| `verify_farming_taming` | `--crop-jobs` | Exit 1. The physical obstruction fixture sat below the terrain. | `cf-cf7d7f/godot.log` |
| `verify_valley_assets` | Capture | Exit 1. Two Sabertooths could not spawn on the escarpment. | `cf-65cacf/godot.log` |
| `verify_glb_assets` | Capture, `--require-gameplay-rig` | Pass. | `cf-1e7a2f/godot.log` |
| `verify_crag_born` | Capture, `--check-default-roster` | Pass. | `cf-e1b1ea/godot.log` |
| `verify_skinned_lineages` | Capture | Pass. | `cf-68af33/godot.log` |
| `verify_wildlife_lineup` | Capture, `--batch=woodland` | Pass. | `cf-893e17/godot.log` |
| `verify_wildlife_lineup` | Capture, `--batch=megafauna` | Pass. | `cf-45e53f/godot.log` |
| `verify_role_kits` | Capture | Pass. | `cf-90714b/godot.log` |
| `verify_flintmask_scout` | Capture | Pass. | `cf-085733/godot.log` |
| `verify_settlement_assets` | Capture, `--batch=settlement` | Pass. | `cf-457a2f/godot.log` |
| `verify_settlement_assets` | Capture, `--batch=warband` | Pass. | `cf-3afcf5/godot.log` |
| `verify_settlement_assets` | Capture, `--batch=farm` | Pass. | `cf-7da5e6/godot.log` |
| `build_g2_gallery` | 1600x900, `--quit-after 20000`, Wall-frame mode, VSync on, `--out-dir=$gallery`, `--capture-only` | Pass. | `cf-e5f650/godot.log` |
| `verify_opening_tutorial` | `--quit-after 14000`, VSync on, Cold, Capture | Pass. | `cf-775968/godot.log` |
| `verify_map_fog` | Capture | Pass. 67 checks. | `cf-3268e7/godot.log` |
| `verify_wildcard_promotions` | Capture | Pass. 53 checks. | `cf-ea77d6/godot.log` |
| `build_g2_gallery` | 1600x900, `--quit-after 28000`, `--out-dir=$gallery`, `--timed-only`, `--time-scale=32`, `--road=ridge_shore_rim` | Pass. | `cf-d47dd2/godot.log` |
| `benchmark_campaign_frames` | 1600x900, Wall-frame mode, `--scenario=opening`, `--samples=120`, `--warmup=60` | Pass. | `cf-4b21cf/godot.log` |
| `benchmark_simulation` | Default | Pass. | `cf-fa2b9d/godot.log` |
| `verify_overhaul_grounding` | Capture | Pass. | `cf-4b61cc/godot.log` |
| `verify_farming_taming` | Capture, `--crop-jobs` | Pass. | `cf-7ea226/godot.log` |
| `verify_valley_assets` | Capture | Pass. | `cf-1d51a0/godot.log` |
| `verify_first_person_pov` | Capture | Exit 1. The moving combat fixture could interrupt the chieftain during the camera-aligned cleave checks. | `cf-00ebb1/godot.log` |
| `verify_first_person_pov` | `--skinned-tribesman-trial` | Pass. | `cf-01a1d2/godot.log` |
| `verify_map_fog` | Capture, `--large-ui` | Pass. 67 checks. | `cf-0603c3/godot.log` |
| `verify_audio_system` | `--voices`, `--voice-test-tones` | Pass. 36 checks. | `cf-6f725d/godot.log` |
| `verify_first_person_pov` | Capture | Pass. | `cf-5c0747/godot.log` |
| `verify_first_person_pov` | Capture, `--skinned-tribesman-trial` | Pass. | `cf-4a3ddc/godot.log` |
| `benchmark_campaign_frames` | `--scenario=battle-off`, `--samples=40`, `--warmup=25`, `--fixed-step`, `--diagnostic=freeze-sky` | Pass. | `cf-3cfcb8/godot.log` |
| `verify_campaign_ui` | `--large-ui` | Pass. Engine diagnostics in log. | `cf-4c7b9c/godot.log` |
| `verify_farming_taming` | `--skinned-tribesman-trial` | Pass. | `cf-3fb162/godot.log` |
| `verify_farming_taming` | `--procedural-roster` | Pass. | `cf-24b3c7/godot.log` |
| `verify_farming_taming` | `--crop-jobs`, `--large-ui` | Pass. | `cf-3675be/godot.log` |
| `verify_crag_born` | `--check-default-roster`, `--procedural-roster` | Pass. | `cf-9790d5/godot.log` |
| `verify_skinned_lineages` | `--procedural-roster` | Pass. | `cf-d5fb16/godot.log` |
| `verify_campaign_save` | Default | Pass. 181 checks. | `cf-b5c280/godot.log` |

## VS — Vertical slice (Gate GV)

**Goal.** Prove the art direction and the fun on a small part of the world before assets are mass-produced. Without it, the first finished visuals would only arrive at O10.

**Preview review (26 November 2026).** The owner liked the Awakening Valley and Sunbough Forest blockout captures. Use those scenes as the visual reference for GV. The near-final gallery and recorded playthrough are the GV review.

1. Bring the player's temperate valley, the Sun-Stalkers' dense forest, and that rival tribe to near-final quality. This pulls forward each region's share of O4a/O4b economy, O5 combat, O6 Map UI, O7 content, and the A1–A3 assets for those two regions.
2. Play the slice from the opening through first contact with the Sun-Stalkers, a shrine event, and a small battle.
3. Publish **GV** with the same contents as a G3 region gallery, plus a recorded playthrough.

**GV review approved (28 November 2026).** The owner approved the staged Awakening Valley and Sunbough Forest preview at `20ff98d` after reviewing the matched gallery and recorded playthrough. The recorded run passed all 31 checks. A fresh project assembled from the asset promotion ZIP passed the 57-check gallery and 67-check playthrough on Forward+ Vulkan. The verified asset-only commit landed at `a7029e5` on `overhaul-assets`. Applying that commit’s exact change to `overhaul` passed the integration preflight. [Preview evidence](HANDOFF_PRE_O11.md#gate-gv-review) · [Promotion qualification](HANDOFF_PRE_O11.md#gv-promotion-qualification)

### GV follow-up work

The owner requested three future improvements. O8 covers asset preparation, and O10 covers integration and in-game review.

| Follow-up | Planned work | Acceptance |
| --- | --- | --- |
| Readable water crossings (A1, W7, W23) | Make every walkable route across water visibly wadeable or supported. Dress real shallows with a visible bed, exposed shoals, and gravel or pebbles. Where wading depth would be exceeded, use an authored footbridge, causeway, or a continuous rock walkway with clear bank approaches. | Check each crossing in first person and command zoom. Walk it with the chieftain, route a warband across it, and check mounted travel on routes that support mounts. Match the visible crossing, physical surface, and map route. Adjacent deep water remains impassable. |
| Shrine fanfare (A7, A8, W36) | Give confirmed activation a short audio cue and a clearer shrine effect. Give victory a distinct payoff cue alongside the reward. | In a live encounter, activation and victory each read clearly. Approaching or cancelling the interaction leaves the shrine quiet, and failure skips the victory cue. Verify the existing audio and Reduced Motion settings. |
| Terrain object variation (A1, A2, W14, W15) | Give each of Crown Ridges’ eight environments its own extra terrain props. Choose silhouettes and groupings from the local terrain and vegetation, including undergrowth, rocks, ground clutter, and roadside details where they fit. | Use matched views to review the first two sets in Awakening Valley and Sunbough Forest. At G3, show each environment’s own props in context along roads, at camp approaches, or around landmarks. Check route clearance and include the expanded sets in the performance runs. |

**First O8 review set (28 November 2026).** The owner approved the shingle shoal, stone causeway, timber deck, and six Awakening Valley and Sunbough Forest terrain props. The owner also called for extra terrain props tailored to every environment. All nine approved GLBs imported successfully in Godot. The seven authored fords already have shallow walking beds. The survey measured a maximum of 0.346 m across 21 open lanes. O10 should make those beds visible with water clarity and shingle, and use the stone or timber modules where a supported crossing is needed. The shrine audition offers separate activation and victory sounds, a static Reduced Motion state, and a preview of the victory effect for O10 review. [Artifacts and verification](HANDOFF_PRE_O11.md#gv-promotion-and-o8-follow-up)

**Exit.** The owner approves GV. Lessons from the slice are written back into the A1–A3 batch specifications and this plan before the remaining regions are produced.

## O4a — Progression rules

**Goal.** Rework levelling, unlocks, upkeep, and growth (P1–P7, P11–P13, P16–P23, P27). This phase starts on the development valley and moves to the blockout once O3 is ready.

**Complete (25 November 2026).** All eight steps and the three scripted Day 1 exits pass. The local checkpoint is `overhaul-o4a`. The longer pacing trial and owner review follow in O4b. [Resume checklist](../HANDOFF.md#next-actions)

1. **Time implemented.** A day lasts 1,200 simulation seconds. Workers have 12 game hours of daylight, three of dusk, and nine of night. The Peace Buffer starts at 07:30 in Awakening and lasts until 07:30 the next morning, with a warning 30 seconds before it ends. Midnight advances truces and tribute. Untended crops take one day, tending advances the crop's progress, and the pen feeds every 120 seconds. Livestock mature in 300 seconds and children in three game days. Campfire healing, birth checks, prayers, and blessing recharge follow the longer day. [Verification](#o4a-clock-verification)
2. **XP rules implemented.** Construction, region visits, landmark discoveries, first contacts, alliances, and peace tributes each pay once per milestone. Hauling deposits resources, and small actions give smaller XP awards. Combat and Arena wins earn XP. The new curve requires 60 XP for Level 2, 540 cumulative for Level 5, 1,600 for Level 8, and 3,925 for Level 12. Version 5 records XP per source and the milestone history. Older Crown Ridges saves carry their level and fraction of progress forward. Shrine events can award through the same rules when their gameplay arrives in O7. Longer pacing will be measured in the opening and world-economy playtests. [Verification](#o4a-xp-verification)
3. **Building levels and Masonry specialisation implemented.** Campfire, Hut, Lodge, Storage, Crafting Pit, and Palisade start at Level 1. Crops and the Weir unlock at 2, the Totem at 3, the Weapon Rack and Healing Shack at 4, the Barracks and Animal Pen at 5, the Watchtower at 6, the Standing-Stone Gate at 7, and the Arena at 8. Build shows the required Tribal Level, and Perks lists the next buildings. Great Lodges grants extra pen space. [Building checks](#o4a-building-level-verification)
4. **Daily upkeep and army limits implemented.** Midnight charges a base ration of one Food per person and two per warrior. Call of the Hearth reduces warrior rations by 10% per rank. The first shortage lowers adult morale. A second consecutive shortage also reduces health and work speed, with a one-HP floor. Warrior appointments require housing for the tribe and a crafted weapon. An existing assigned weapon counts, or the appointment consumes one from the stockpile. The Warhorn uses each adult civilian's work kit and adds the warrior ration difference for time spent mobilised. Housing governs ordinary growth and hiring, with an 80-person technical limit. [Upkeep checks](#o4a-upkeep-verification)
5. **Warriors and gear implemented.** Ranks I–III take one, two, and three days of daylight training respectively at the base rate. Rank IV opens at Tribal Level 6 and Rank V with Warrior Lords at Level 9. Barracks Drillmasters speeds training at the Barracks. A landed hit awards five times the base Barracks rate per attack interval, and Battle-Hardened Veterans increases that award by 50%. Arena victories give larger awards. Interactive shrine awards follow in O7. Gear Tier II opens at Level 4. Tier III opens at Level 8 and costs one Obsidian along with the existing materials. The Obsidian Cache provides the stone until regional supplies arrive in O4b. [Rank and gear checks](#o4a-warrior-ranks-and-gear-verification)
6. **Growth and herds implemented.** A birth requires a free bed and 10 Food beyond the tribe's rations, with one ration reserved for the newborn. Children come of age after three game days. Nomad hiring starts at Level 3 and costs 14 Food, or 12, 10, or 8 with Call of the Hearth. Animal Pens run food herds from Level 5. The chieftain can ride trained Deer at Level 7, Boars at Level 9, and Mammoths at Level 11. An existing rider stays mounted when restored from a save. [Growth checks](#o4a-growth-and-riding-verification)
7. **Earned rival progression implemented.** Rivals pay the shared Food cost and use the same housing, weapons, and level checks. Construction, crafting, hunting, and other completed actions award XP. They fund one building project at a time, add huts near their housing limit, and assign a farmer when they have a finished field and Food in reserve. [Rival checks](#o4a-opening-and-rival-verification)
8. **Verification complete.** The Perks, Farming, and Awakening verifiers cover the changed entry points. The progression and upkeep checks cover Day 1 settlement, Food, growth, and rival milestones. [Opening and rival checks](#o4a-opening-and-rival-verification) · [Upkeep checks](#o4a-upkeep-verification)

**Exit verified.** The three scripted openings reach Level 2 with a Campfire, two huts, storage, and seven villagers on Day 1. Food covers the first midnight and the XP source totals are recorded below.

### O4a clock verification

Run each case with a fresh short temporary directory as `$qa`. Point `$terrainTiles` at the 16-tile Crown Ridges bake. The following launcher uses Godot 4.3 Forward+ on Vulkan.

```powershell
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
& $godot --path . --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --disable-vsync --fixed-fps 60 --quit-after $frames --log-file (Join-Path $qa 'godot.log') --script "res://scripts/tools/$script.gd" -- "--height-dir=$terrainTiles" @gameArgs
```

| Script | Frame limit | Extra game args | Result and scratch log |
| --- | ---: | --- | --- |
| `verify_opening_tutorial` | 7,000 | — | Pass. The title starts Crown Ridges with the 20-minute countdown. The five guide steps, reload, and Skip passed. `cf-de5b7e/godot.log` |
| `verify_farming_taming` | 7,000 | — | Pass. Tending, pause, harvest, pen feeding, juvenile growth, riding, and current and earlier v5 farm saves passed. `cf-cfac0c/godot.log` |
| `verify_farming_taming` | 7,000 | `--crop-jobs` | Pass. Claims, blocked approach, and Food in transit across reload passed. `cf-634101/godot.log` |
| `verify_campaign_save` | 7,000 | — | Pass. 189 checks including invalid day length, cold load of the shorter calendar, prayer and hearth timing, child growth, and current v5 round trips. `cf-a9e7ec/godot.log` |
| `verify_diplomacy_leaders` | 7,000 | — | Pass. Tribute pays from stock at midnight and the truce expires on its second day change. `cf-39ce1d/godot.log` |
| `verify_perks_leveling` | 7,000 | — | Pass. Divine Conduit reduces the longer blessing cooldown and the progression regression passes. `cf-6aa0f4/godot.log` |
| `verify_time_harness` | 9,500 | `--time-scale=32` | Pass. One full game day took 72,037 physics steps. The warning and raid protection expired on schedule. Both ford timings passed. `cf-113b1e/godot.log` |
| `verify_crown_ridges` | 7,000 | — | Pass. Spawn protection, grounded sites, routes, map, wildlife, and reload passed. `cf-8056eb/godot.log` |
| `verify_time_harness` | 13,000 | `--time-scale=8` | Both ford timings passed. The run ended before the full-day completion marker. The rendering-loop retry logged Vulkan buffer errors and was stopped. `cf-6e95b3/godot.log`, `cf-33dd49/godot.log` |

The pre-change 180-second baseline used the same launcher and limits. Opening, Farming, and Crop Jobs passed with scratch logs under `cf-o4a-clock-baseline-da3707/`. Its `verify_time_harness --time-scale=32` run exited 1 because the sprint frame count included partial frames at input boundaries. The current verifier accounts for those frames and separately checks the physics step length. The nested baseline scratch directories also logged Vulkan shader-cache writes. The short candidate directories had clean logs.

With the same isolated environment, `& $godot --headless --path . --fixed-fps 60 --quit-after 13000 --log-file (Join-Path $qa 'godot.log') --script res://scripts/tools/verify_time_harness.gd -- "--height-dir=$terrainTiles" --time-scale=8` completed the day in 72,013 physics steps, exit 0. The dummy renderer logged null-mesh diagnostics. `cf-o4a-clock-headless-830787/godot.log`

### O4a XP verification

Use the [clock launcher](#o4a-clock-verification) at 1280×720 with `$frames = 7000` and an empty `@gameArgs` for each case.

| Script | Result and scratch log |
| --- | --- |
| `verify_overhaul_progression` | Pass. Settlement-first reached Level 2 on the first Campfire and hut and recorded 80 construction XP and 30 recruitment XP with seven people. Combat-first reached Level 2 with 30 wolf XP and 34 construction XP. Rebuilds and alliances paid their milestone once. Region, landmark, and rival contact XP passed with fog off, including warm reload. `cf-89c39b/godot.log` |
| `verify_opening_tutorial` | First pass exited 1 at the new XP assertion. Instant Campfire placement used its own completion path. It now uses the same construction award as a completed blueprint. `cf-86aab5/godot.log` |
| `verify_opening_tutorial` | Pass on the repeat after the Campfire fix. Level 2 on Day 1 with 60 construction XP and 15 recruitment XP. `cf-0cf1e9/godot.log` |
| `verify_perks_leveling` | Pass. Level and skill-point targets, Perks and Build drawers, and runtime effects passed with the new XP curve. `cf-0e094b/godot.log` |
| `verify_diplomacy_leaders` | Pass. The leader interaction and diplomacy actions still work with the milestone ledger. `cf-09be87/godot.log` |
| `verify_campaign_save` | Pass. The save and reload suite remained green after adding the XP fields. `cf-a61e86/godot.log` |
| `verify_farming_taming` | Pass. Crop, animal, and mounted campaign flows passed with the smaller XP awards. `cf-541838/godot.log` |
| `verify_wildcard_promotions` | Pass. The Obsidian Cache claim and landmark save state passed. `cf-f27d85/godot.log` |

### O4a building level verification

Use the clock launcher at 1280×720 with `$frames = 7000`. Set `@gameArgs` to the flag shown for the Arena build case.

| Script | Extra game args | Result and scratch log |
| --- | --- | --- |
| `verify_perks_leveling` | — | Pass. Fixed Tribal Level gates, the six starter buildings, the next building in Perks, and the Masonry benefits passed. `cf-ab3d3f/godot.log` |
| `verify_arena_trials` | `--build-only` | Pass. The Arena is locked at Level 1 and can be placed and constructed at Level 8 with unspent points. The rotated floor stays walkable. `cf-c7bc2d/godot.log` |
| `verify_river_fish_weir` | — | Pass. Level 2 unlock, rotated placement, dry-bank work, storage, and reload passed. `cf-a23956/godot.log` |
| `verify_farming_taming` | — | Pass. Pen and crop gameplay passed after moving extra pen capacity to Great Lodges. `cf-238374/godot.log` |

### O4a upkeep verification

Use the clock launcher at 1280×720 with `$frames = 7000`. Each run used separate scratch campaign data.

| Script | Extra game args | Result and scratch log |
| --- | --- | --- |
| `verify_colony_upkeep` | — | Pass. Housing and equipment, both Warhorn controls, tool strikes, pro-rated Food, two shortage stages, the HP floor, and warm reload passed. `cf-98ba4c/godot.log` |
| `verify_equipment_system` | — | Pass. The Warhorn switches to tools and standing down restores the chosen bow and pelt visuals. Knockback and equipment checks passed. `cf-8ff11f/godot.log` |
| `verify_perks_leveling` | — | Pass. Colony hiring, warrior assignment, perks and training passed. `cf-df0b0a/godot.log` |
| `verify_campaign_save` | — | Pass. Warhorn work kits, class selection, and campaign persistence passed. `cf-0b6ede/godot.log` |
| `verify_diplomacy_leaders` | — | Pass. Tribute and Food upkeep both charge on the day change and the truce survives its first rollover. `cf-fae5b5/godot.log` |
| `verify_opening_tutorial` | — | Pass. Guided XP and normal Awakening recruitment passed. `cf-aef1e1/godot.log` |
| `verify_overhaul_progression` | — | Pass. Recruitment, regular hauling, early XP and warm progression reload passed. `cf-5638d9/godot.log` |
| `verify_crag_born` | `--check-default-roster` | Pass on the repeat with the three-day maturity fixture. `cf-798e43/godot.log` |
| `verify_campaign_ui` | `--large-ui` | Pass. Maturing refreshes the live roster at 110% UI scale. The run logged the AMD host's Vulkan allocation errors. `cf-8a492b/godot.log` |

The initial upkeep and equipment launches had script compilation errors in the militia stats and rig paths. The latter changes were corrected before the repeats. Their original logs are `cf-8e32ce/godot.log` and `cf-04712c/godot.log`. The first Crag-Born run exited 1 because its age fixture used the shorter calendar. `cf-dd0400/godot.log`

### O4a warrior ranks and gear verification

Use the clock launcher at 1280×720 with `$frames = 7000`. Use a fresh `$qa` for each run. The settlement case also takes `"--out-dir=$(Join-Path $qa 'captures')"`.

| Script | Extra game args | Result and scratch log |
| --- | --- | --- |
| `verify_perks_leveling` | — | The first retry passed the new rank and training checks and exited 1 on the retreat path with two fixture Barracks. The rank test now removes its Barracks before that path. `cf-62b9dd/godot.log` |
| `verify_perks_leveling` | — | Exit 0 on repeat. Barracks timing, the Rank IV and Rank V gates, the combat bonus, Rank V reload, and retreat all passed. `cf-0a984c/godot.log` |
| `verify_equipment_system` | — | Exit 0, 208 checks. Tier II and III level gates, Obsidian cost, and Training XP at projectile contact passed along with the equipment and knockback cases. `cf-2fbc74/godot.log` |
| `verify_wildcard_promotions` | — | Exit 0, 51 checks. The cache grants the stone once, an earlier claimed save receives it during migration, and F10 and Continue preserve the reward. `cf-f3754a/godot.log` |
| `verify_campaign_save` | — | Exit 0, 190 checks. Old ranks migrate to the Rank V ceiling. `cf-c5e953/godot.log` |
| `verify_first_person_pov` | — | Exit 0. Tier II equipment refresh and the first-person controls and save paths passed. `cf-71140b/godot.log` |
| `verify_arena_trials` | — | Tier III gear, the Trial, the Exhibition rank reward, forfeit, and the warm reload checks passed. Stopped after Vulkan buffer allocation failed, exit -1. `cf-6d40c6/godot.log` |
| `verify_settlement_assets` | `--batch=settlement` | Exit 1 on startup because the command omitted the capture directory. `cf-15b2cd/godot.log` |
| `verify_settlement_assets` | `--batch=settlement`, `--out-dir` | Exit 0 on repeat. Dusk healing, Crafting Pit upgrade, construction, damage stages, and reload passed. `cf-09e20a/godot.log` |

Early Perks, Equipment, Cache and Save runs had missing script preloads. The Save attempt was stopped and its repeat passed. The invalid logs are `cf-91762f/godot.log`, `cf-be900e/godot.log`, `cf-44faaa/godot.log`, and `cf-5b229e/godot.log`.

### O4a growth and riding verification

Use the clock launcher at 1280×720 with `$frames = 7000` and fresh scratch campaign data for each case.

| Script | Extra game args | Result and scratch log |
| --- | --- | --- |
| `verify_colony_upkeep` | — | Exit 0. Level 2 refuses a hire with Kinship. Level 3 hires for 14 Food with no perk. The hut waits until the store can cover the birth and all rations, including the newborn's. `cf-159b75/godot.log` |
| `verify_farming_taming` | — | Exit 0. Level 5 herds breed and train. Deer, Boar, and Mammoth refuse early rides and accept them at Levels 7, 9, and 11. An earlier mounted Boar save remains mounted. `cf-f647a1/godot.log` |
| `verify_farming_taming` | `--crop-jobs` | Exit 0. Crop work, claims, stalled approaches, and carry state pass. `cf-543338/godot.log` |
| `verify_perks_leveling` | — | Exit 0. The Colony button hires at the discounted price and applies the recruit perks. `cf-b86322/godot.log` |
| `verify_first_person_pov` | — | First run exited 1. The Tier II fixture had reset the level to 4 before testing mount reloads. The mount fixture now sets its own level. `cf-32f85f/godot.log` |
| `verify_first_person_pov` | — | Exit 0 on repeat. The chieftain mounts, dismounts, and restores the different species across warm and cold loads. `cf-8e9349/godot.log` |
| `verify_overhaul_grounding` | — | Exit 0. E riding and dismounting on a slope and mounted hazard damage pass. `cf-ecf79d/godot.log` |
| `verify_audio_system` | `--voices` | Exit 0, 36 voice checks. The O13 manifest and live interaction and hit cues pass. `cf-20578a/godot.log` |
| `verify_audio_system` | — | Exit 0, 93 checks. A saved boar rider mounts silently below the riding unlock. `cf-e2720b/godot.log` |

### O4a opening and rival verification

Use the clock launcher at 1280×720 with `$frames = 7000`, fresh scratch campaign data, and no extra game args.

| Script | Result and scratch log |
| --- | --- |
| `verify_overhaul_progression` | Exit 0. The settlement-first and combat-first openings build and feed their starter colonies. A rival pays midnight Food, gains 18 XP from completing its first Lodge and 1 XP from crafting, and receives zero XP from the day change or an idle AI tick. Warm save and milestone checks also pass. `cf-055c6b/godot.log` |
| `verify_opening_tutorial` | Exit 0. The title starts the guided opening. The guide, mid-build reload, completed starter colony, first midnight, and Skip pass. `cf-e8f228/godot.log` |
| `verify_diplomacy_leaders` | Exit 0. Tribute and truce rollover pass with the rival XP changes. `cf-d80137/godot.log` |
| `verify_crown_ridges` | Exit 0. Crown Ridges campaign entry, terrain, routes, spawn protection, map, wildlife, and reload pass. `cf-f9b498/godot.log` |
| `verify_colony_upkeep` | Exit 0 on the final rules. Warhorn, midnight charges, birth rations, and Nomad hiring pass. `cf-6c6557/godot.log` |

| Day 1 opening | Villagers | Food before midnight | Rations | Tribal XP by source |
| --- | ---: | ---: | ---: | --- |
| Guided | 7 | 45 | 7 | 80 first construction, 30 recruitment |
| Settlement-first | 7 | 39 | 7 | 80 first construction, 30 recruitment |
| Combat-first | 7 | 71 | 7 | 30 hunted wildlife, 80 first construction, 30 recruitment |

All three reached Level 2 and completed a Campfire, two Sleeping Huts, and a Storage Mound on Day 1. Each unlocked fields and paid all seven rations at the first midnight. The verifiers stage travel and the wolf encounters, use the campaign's harvest, placement, assist, and recruitment handlers, and advance the clock to verify payment. Longer playthroughs and the owner pacing review are part of O4b.

## O4b — World economy

**Goal.** Connect the progression rules to the large world (W14, W17, W20, W21, P8–P10, P14, P15).

1. **Signature resources — implemented and verified (25 November 2026).** Added `GameData.SIGNATURE_RESOURCES` (8 regional stocks: `river_clay`, `heartwood`, `fish_reeds`, `highland_stone`, `obsidian`, `red_ochre`, `chert`, `bog_iron`), grounded deposits per region in `WorldGenerator`, `[E]` once-only sample collection (`GameState.collect_signature_sample()`), regional material requirements on `ANIMAL_PEN` (`fish_reeds: 1`), `STANDING_STONE_GATE` (`highland_stone: 1`), `WATCHTOWER` (`highland_stone: 1`), `ARENA_PIT` (`heartwood: 2`), `obsidian_cleavers` (`obsidian: 1`), and `obsidian_plate` (`obsidian: 1`), Tier 3 rival fallback in `FactionController`, HUD cost/stock labels (`BuildDrawer`, `ColonyDrawer`), and v5 validation (`signature_samples`, non-negative regional `resources` floats) with missing-field defaults for earlier Crown Ridges v5 saves. Verified via [verify_world_economy.gd](../../scripts/tools/verify_world_economy.gd) (`cf-1a1381/godot.log`) plus 10 regression suites ([O4b Step 1 results](HANDOFF_PRE_O11.md#o4b-step-1-signature-resources-verification)).
2. **Outposts — implemented and verified (25 November 2026).** Unlocked `"OUTPOST"` at Tribal Level 5 (`PerkSystem.BUILDING_LEVELS`, `BuildDrawer`), snapped and restricted to one non-destroyed outpost per authored site in `crown_ridges.tres` (`OutpostRules`). Added procedural 4-stage outpost geometry with O0-contract `Stock_Empty`/`Stock_Half`/`Stock_Full` nodes (`WorldMeshBuilder`, `BuildingEntity`), local `outpost_storage`, stationed worker extraction and home porter batch delivery (`UnitAIRoutines`), `[E]` and `ColonyDrawer` Outposts management, full storage destruction and worker recall when raided, rival Level 5 outpost construction and staffing (`FactionController`), and optional v5 save validation (`CampaignSave`). Player outposts remain always fully simulated regardless of distance. Verified via [verify_world_economy.gd](../../scripts/tools/verify_world_economy.gd) (`cf-21df0a/godot.log`) plus `verify_perks_leveling`, `verify_campaign_save`, and `verify_overhaul_progression` ([O4b Step 2 results](HANDOFF_PRE_O11.md#o4b-step-2-outposts-verification)).
3. **Physical traffic — implemented and verified (25 November 2026).** Promoted `TravellingGroups` ([scripts/core/travelling_groups.gd](../../scripts/core/travelling_groups.gd)) for portal-routed outpost porters (`BuildingEntity`), daily tribute porters (`DiplomacyConquestRules`), and rival warband raids and scouts (`FactionController`). Non-player groups dematerialize outside `460 m` and materialize within `400 m` of the chieftain, player units, Watchtowers, or player Outposts while player groups always remain live; Truces turn outbound raids back (`turn_back_raids_between`), road deaths permanently drop unit IDs and undelivered cargo, `ColonyUpkeep` includes travelling faction members in daily rations, and optional v5 `travelling_groups` persistence preserves groups across warm and cold reloads with a strict per-ID conservation ledger and single-delivery guarantee. Diplomacy remains in-person on `E`. Verified via [verify_travelling_groups.gd](../../scripts/tools/verify_travelling_groups.gd) (`cf-d2763a/godot.log`) plus `verify_world_economy`, `verify_diplomacy_leaders`, `verify_warband_rally`, and `verify_campaign_save` ([O4b Step 3 results](HANDOFF_PRE_O11.md#o4b-step-3-travelling-groups-verification)).
4. **Distance rings — implemented and verified (25 November 2026).** Added `DistanceRingRules` ([scripts/core/distance_ring_rules.gd](../../scripts/core/distance_ring_rules.gd)) classifying Crown Ridges `"home"`, `"middle"`, and `"outer"` rings: outer settled rivals (`1` Badlands, `4` Ridge) gain XP at `1.5×` (`GameState.award_xp()`) and start with `+1` Warrior, `+1` Civilian, and `+1` Sleeping Hut (`WorldGenerator._spawn_rival_colonies()`); wildlife and regional apex predators scale HP/damage at `1.0×` / `1.15×` / `1.35×` via idempotent `WildlifeEntity.apply_ring_scale()` with optional v5 `ring_scale` persistence (`CampaignSave`); nomadic caveman packs scale stats by cave ring on spawn (`FactionController._process_caveman_faction()`); and `shrine_tier()` exposes `1`/`2`/`3` by ring for O7 shrines. Verified via [verify_distance_rings.gd](../../scripts/tools/verify_distance_rings.gd) (`cf-84ccad/godot.log`) plus `verify_overhaul_progression`, `verify_crown_ridges`, `verify_colony_upkeep`, and `verify_campaign_save` ([O4b Step 4 results](HANDOFF_PRE_O11.md#o4b-step-4-distance-rings-verification)).
5. **Distant colony simulation — implemented and verified (25 November 2026).** Promoted simplified rival colonies via [ColonySimulation](../../scripts/core/colony_simulation.gd), [ColonyMember](../../scripts/core/colony_member.gd), and [RivalColonyRules](../../scripts/core/rival_colony_rules.gd) running live O4a rules at `4 Hz` with calibrated per-role gather durations (`trip_overhead = 2.4 s`, `food_trip_factor = 1.25`). Distant rival settlements simplify beyond `460 m` and restore full villagers/buildings inside `400 m` of the chieftain, player units, Watchtowers, or player Outposts, while the player tribe (`0`) and all player Outposts remain always live. `resolve_abstract_battle()` handles off-camera raids against simplified colonies with permanent casualties, combat XP, and loot; simplified upkeep, tributary porters, rival outpost porters, and optional v5 `colony_simulation` save/load preserve the strict conservation ledger. Verified via [verify_distant_colonies.gd](../../scripts/tools/verify_distant_colonies.gd) (`cf-2221aa/godot.log`: live vs simplified Faction 2 `3.0 h` daylight window within `7.8%` resource gain, `0.000` power diff, `0` pop diff, matching raid target) plus `verify_travelling_groups`, `verify_world_economy`, `verify_campaign_save`, and `verify_overhaul_progression` ([O4b Step 5 results](HANDOFF_PRE_O11.md#o4b-step-5-distant-colonies-verification)).
6. **Pacing playtests and W21 exit.** The previous P11 trajectory used injected XP and advanced individual systems. Its Day 10 rival row was collected after Day 25. [The replacement verifier](../../scripts/tools/verify_o4b_pacing.gd) records the actual campaign clock, unique live and abstract unit IDs, earned XP by source, completed builds, equipped warriors, and a successful ride. [Traffic accounting](../../scripts/tools/verify_travelling_groups.gd) stages arrivals and losses. [The navigation verifier](../../scripts/tools/verify_o4b_reload_navigation.gd) runs production movement from a shared mid-route save.

### O4b final review

**Traffic and terrain.** The navigation reproduction stopped the live player porter at 1,414 of 1,580 m. The streamed collider returned steep capsule contact normals on a sampled walkable grade. Terrain colliders use a uniform basis and inverse-scaled heights. Movement follows the sampled uphill rise within the walkable step limit. The 216-ray height check and the Forest and Ridge walks passed in Godot 4.3 Vulkan Forward+ (exit 0, `%TEMP%/cf-o4b-terrain-final-026953/godot.log`). The [Godot heightmap notes](https://github.com/godotengine/godot-docs/blob/master/classes/class_heightmapshape3d.rst) describe the uniform-scale requirement. See the [launcher, arguments and stall repros](HANDOFF_PRE_O11.md#o4b-final-review-verification).

**W21 round trips.** The warm reload and separate cold process used the same genuine mid-outbound v5 save. Both exited 0 in Godot 4.3 Forward+ Vulkan. The player porter delivered 6 Heartwood, the rival porter 6 Chert, and trade delivered 15 Food and 15 Wood outbound and 2 Heartwood on return. The four groups finished both legs in 2,333 render frames per run. Both Outpost workers resumed their stations. The three raid survivors returned and two attacker and two defender losses matched the recorded IDs. Both ledgers had zero duplicates. Logs are `%TEMP%/cf-o4b-nav-observed-warm-b88953/godot.log` and `%TEMP%/cf-o4b-nav-observed-cold-1e50c8/godot.log`. [Snapshot, exact commands and engine diagnostics](HANDOFF_PRE_O11.md#o4b-final-review-verification)

**Trade accounting.** Agree terms in person via `E`. The live porter carries 15 Food and 15 Wood. Rival goods remain in escrow until exchange. Hostility turns back the unspent payment and releases the escrow for a surviving rival. An outbound ambush loses the payment and releases escrow. A return ambush loses the carried cargo. An unreachable outbound route releases the carrier and refunds both parties. If a route home becomes unreachable after exchange, the rival keeps payment and the stranded goods are lost. The first successful delivery home earns 20 XP once per partner. Version 5 stores exchange and pending-route state with defaults for earlier saves. The staged traffic check passed in `%TEMP%/cf-o4b-traffic-complete-31141a/godot.log`. See the [exact command and limitations](HANDOFF_PRE_O11.md#o4b-final-review-verification).

**Balance for review.** XP to reach Levels 2, 5, 8 and 12 rises from 60 / 540 / 1,600 / 3,925 to 100 / 725 / 1,945 / 4,710. Level 2 remains available from the Day 1 settlement's 110 XP. The campaign keeps a 1,200-second day and a 1,200-second opening Peace Buffer. Caveman dispatch starts 12 seconds after the buffer and is subject to the active population cap. Rival cooldowns run again after the warband returns. The one-active-raid rule and treaties still apply.

| Player Tribal Level | Caveman pack | Spawn check interval | Caveman cap | Rival score for attacking player | Rival cooldown | Opportunist cooldown |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1–2 | 1–2 | 92 s | 6 | −25 | 120 s | 88 s |
| 3–4 | 2–3 | 70 s | 8 | 0 | 93.75 s | 68.75 s |
| 5–7 | 2–4 | 52 s | 10 | +15 | 75 s | 55 s |
| 8–10 | 3–5 | 38 s | 12 | +30 | 60 s | 44 s |
| 11–14 | 4–6 | 28 s | 14 | +45 | 48.75 s | 35.75 s |

The controlled dispatch probe exercised live and distant opportunists. At neutral opinion the victim score did not trigger a raid at Level 1 and selected the player at Level 12. With valid targets, their measured cooldowns were 88.00 s and 35.75 s in both modes. The Caveman pack samples at Levels 1, 3, 5, 8, 11 and 12 were 2, 2, 3, 5, 4 and 4. The sample uses the production dispatch paths with a staged player level and timer. See [the Vulkan runs](HANDOFF_PRE_O11.md#o4b-final-review-verification).

**Rival snapshots on the earned Guided campaign.** Clock values use decimal game hours. Entries show level, earned XP, home + travelling population, and total military power. First contacts used in-person `E` with staged chieftain approaches. Traveller counts use unit IDs across live and abstract records.

| Event and actual clock | F1 outer | F2 middle | F3 middle | F4 outer |
| --- | --- | --- | --- | --- |
| Opening, Day 1 at 07.50 | L1, 0, 11+0, 914.8 | L1, 0, 9+0, 563.4 | L1, 0, 9+0, 406.8 | L1, 0, 11+0, 713.9 |
| F2 contact, Day 1 at 18.17 | L1, 66, 11+0, 914.8 | L1, 79, 9+0, 563.4 | L1, 43, 9+0, 406.8 | L1, 66, 11+0, 713.9 |
| F4 contact, Day 1 at 20.13 | L1, 66, 11+0, 914.8 | L1, 79, 9+0, 563.4 | L1, 43, 9+0, 406.8 | L2, 120, 11+0, 713.9 |
| Peace Buffer expiry, Day 2 at 07.50 | L1, 70.5, 12+0, 914.8 | L1, 85, 11+0, 563.4 | L1, 49, 11+0, 406.8 | L2, 160.5, 14+0, 713.9 |
| Day 10 at 00.00 | L2, 159, 16+0, 1130.4 | L3, 417, 15+2, 401.7 | L4, 541, 14+1, 295.9 | L2, 231, 16+0, 817.8 |

**P11 before the final hiring adjustment.** The normal campaign clock and original simulation step drive these scripted trials at 32×. Actions use production placement, interaction, equipment, and combat methods with staged chieftain positions and cursor placement. Routes and player travel times around those interactions are outside this trial. Resource and XP state come from gameplay. Each Day 1 settlement requires a Campfire, two huts, Storage Mound and 6–8 people.

| Target | Guided | Settlement-first | Combat-first |
| --- | --- | --- | --- |
| Day 1 settlement | Complete, 7 people, 232 XP | Complete, 7 people, 232 XP | Complete, 7 people, 234 XP |
| Level 2 within Day 1 | 09.63, 105 earned XP | 09.63, 100 earned XP | 10.32, 102 earned XP. First hunt earned 2 XP before the Campfire. |
| 6–8 armed warriors by Days 3–4 | First six on Day 2 at 10.84. Six at each day-end check | First six on Day 2 at 10.75. Six at each day-end check | First six on Day 2 at 10.07. Six at each day-end check |
| Level 5 around Day 8 | Early, Day 5 at 22.89 | Early, Day 5 at 03.78 | Early, Day 5 at 22.47 |
| First successful ride around Day 10 | Missed through Day 10 | Missed through Day 10 | Unmeasured after defeat on Day 8 |
| Level 8 around Day 20 | Unmeasured | Unmeasured | Unmeasured |
| 30+ warriors around Day 25 | Unmeasured | Early, Day 8 at 08.92 | Unmeasured after defeat on Day 8 |
| Level 12 around Day 40 | Unmeasured | Unmeasured | Unmeasured |

The first Guided and Combat-first continuations stopped on Day 2 after victory evaluation marked all four simplified rivals defeated. Their saved distant colonies still held people and buildings. The defeat check now includes simplified colonies and abstract travellers. All three continuations resumed from earlier, unaffected v5 checkpoints. The corrected runs reproduced all three six-warrior timings and the Peace Buffer clock. The distant-colony verifier passed the new elimination checks (exit 0, `%TEMP%/cf-o4b-distant-victory-cc4de9/godot.log`). The Guided and Settlement-first runs reached Day 10. Combat-first ended at Day 8, 02.69, with zero remaining player units. Levels 8 and 12 were unmeasured.

[Trial commands, save checkpoints and logs](HANDOFF_PRE_O11.md#o4b-final-review-verification)

**Owner gate passed.** On 26 November 2026 the owner accepted O4b after one more adjustment and directed work to move on. Paid hiring is limited to eight per tribe per game day from Level 3. Housing, Food cost and Kinship discounts still apply. The allowance resets at midnight and persists in v5. The earlier trials reached 80 people by the end of Day 3 in all three openings. This adjustment slows paid recruitment and its XP without raising the riding thresholds. The focused hiring regression verifies 112 Food and 40 XP for eight unperked hires. A full campaign-clock rerun on this adjustment is unmeasured. O5 follows the accepted `overhaul-o4b` checkpoint.

## O5 — Combat overhaul

**Goal.** Deliver the confirmed combat design (C1–C19), proven first in the Arena. This phase starts after O0 on the current world.

1. **O5a — Damage model.** Give each weapon a primary damage type of blunt, slash, or stab, and add four hit zones (C3). Armour pieces cover zones and resist types, so `ARMOR_DEFS` gains coverage and per-type resistance (C10). Wounds bleed, injure a limb, or daze until treated, heal over game days, and persist in the save (C11). The downed state stays, with zone weighting and ragdoll deaths on a finishing blow or overkill (C12). Hit reactions follow damage type (C13), starting from the [O13](#o13--caveman-voices-and-weapon-knockback) knockback chance, which swing force and armour then scale. Arrows and javelins resolve zones by contact and stick in bodies and shields (C14). Wildlife uses simplified zones and species armour (C15). Blessings interact with wounds (C18).
   - **Verified first slice.** Weapon damage types, human zone weights and armour coverage run through the existing damage entry point. The equipment suite covers these cases and the existing knockback and persistence paths. [First damage-model checkpoint](HANDOFF_PRE_O11.md#o5a-damage-model-checkpoint)
   - **Verified posed projectile zones.** Registered arrow and javelin hits select the first posed bone volume along the shot direction. The swept sphere still registers hits and supplies the upright estimate for procedural targets and probes that miss the posed volumes. A live arrow dealt 37.80 damage to a head moved outside the upright head zone. Forward+ Vulkan equipment suites exited 0 with 221 skinned and 210 procedural checks. The Arena gameplay regression exited 0 with 135 checks and rendering disabled. [Commands, logs and limitations](HANDOFF_PRE_O11.md#o5a-posed-projectile-verification)
   - **Verified persistent wounds.** A typed hit dealing at least 12% of max HP after mitigation can cause a lasting injury. Slashes and stabs bleed at 0.45 HP/s down to 1 HP. Arm injuries reduce damage by 25% and increase attack cooldowns by 25%. Leg injuries reduce movement speed by 25%. Limbs recover over two campaign days, or four times faster at a Healing Shack. Blunt head hits daze for one second, or three when the hit deals at least 25% of max HP. Friendly Campfires, Shamans, Healing Shacks, and healing blessings stop bleeding. Wounds persist in v5 and advance for distant colonies and travellers. The focused Forward+ run passed 29 checks with rendering, and the final 30-check run passed with rendering disabled. [Commands, results and limitations](HANDOFF_PRE_O11.md#o5a-combat-wounds-verification)
   - **Verified impact attachment and wildlife zones.** Arrows and javelins attach to the struck bone or the visible shield, using a snapped visual or a procedural fallback. Healing, treatment and death clear them. Wildlife resolves head, body and leg hits and applies species armour. The focused Forward+ run passed 21 checks across live models and the staged Slateback markers. [Damage measurements, commands and limitations](HANDOFF_PRE_O11.md#o5a-projectile-impacts-and-wildlife-verification)
   - **Verified incapacitation, finishers, and reactions.** Non-leaders downed in campaign combat have a 60 s rescue window. Hostile melee and ranged finishers and overkill by at least half of max HP use a bounded world-only ragdoll on skinned units within 25 m. Heavy blunt hits stagger, stabs slow movement, and slashes flinch. The focused Forward+ runs passed 30 skinned and 27 procedural checks, including both v5 reloads, and the equipment suite passed 221 checks. The Arena regression used simulation only. The 30-versus-30 performance gate remains open. [Commands, results and limitations](HANDOFF_PRE_O11.md#o5a-downed-combat-and-hit-reaction-verification)
2. **O5b — NPC contact and ragdolls.** NPCs keep their animations while their hits resolve through weapon-to-body contact, with physical reactions and ragdoll deaths (C1). NPC skill rises with rank (C17). Fidelity is full within 25 m and simplified beyond (C6).
   - **Verified animated weapon contact.** Nearby armed NPCs deal damage after an animated weapon sweep crosses the intended target's posed volume. Six weapons, evasion during windup, truce, overkill ragdolls and distant fallbacks passed the focused Vulkan checks. [Commands and results](HANDOFF_PRE_O11.md#o5b-npc-melee-contact-verification)
   - **Verified rank-dependent tactics.** Higher ranks target exposed zones more often, guard and parry more often, and can counter sooner after defending. Rank V led all four seeded spear and club trials with equal starting HP and damage. [Values, duel results and commands](HANDOFF_PRE_O11.md#o5b-rank-dependent-aim-and-defense)
   - **Performance gate open.** The 1600×900 default-settings Vulkan 30-versus-30 battle measured 251.15 ms median frame time on AMD Radeon Graphics. All 100 frames exceeded 16.7 ms. Continue O5c in sequence and meet the 60 fps target before the O5 exit. [Benchmark commands and logs](HANDOFF_PRE_O11.md#o5b-30-versus-30-performance)
3. **O5c — The chieftain's swing.** A directional momentum flick in which the direction picks the strike and the flick speed sets the force (C2). Holding attack locks the camera, and at command zoom the swing is relative to the cursor (C7). Weapons deflect on contact, a directional guard is added, and a well-timed guard parries (C8). One stamina pool covers swings, guarding, sprinting, and dashing (C9).
   - **Verified directional combat and stamina.** Layout B uses left mouse for melee, I for inspection, F for javelins, and hold X for an aimed guard. Player and NPC combat apply exhaustion to force and cadence. The focused Vulkan run passed 35 checks, including warm and cold v5 stamina, a live NPC parry, and weapon deflection with staged blade contact. [Values, commands and evidence](HANDOFF_PRE_O11.md#o5c-chieftain-combat)
4. **O5d — Feedback.** Bruise, cut, and puncture masks. A gore setting of Off, Reduced, or Full, and static blood spurts under Reduced Motion (C4). Popups carry a damage-type and zone mark, and wound icons appear over units and in the Inspector and Colony roster (C19). The chieftain readout shows stamina and wounds, following the [shared HUD proposal](pre-v1/CURRENT_FEATURES.md#shared-hud-proposal) (C16).
5. **O5e — Arena duel and control comparison.** The owner chose [layout B](pre-v1/CURRENT_FEATURES.md#binding-alternatives-to-prototype) on 26 November 2026. Use B for the shipped controls and the opening tutorial. Duel a single Spearman, a single Club Brute, and three Knife-Raiders in first person and at command zoom, with each damage type, with and without armour (C5). Run A as the comparison baseline and B as the selected layout, both extended for swing, guard, and stamina. Record time-to-action, wrong actions, and order accuracy (C16).
6. **Opening tutorial.** The Awakening guide's step 5 hint and completion check teach the old Cleave on `LMB` and Javelin on `RMB`/`F` ([AwakeningGuide](../../scripts/core/awakening_guide.gd)). Update step 5, the [tutorial beacon](../../scripts/core/tutorial_beacon.gd) prompts, and [verify_opening_tutorial.gd](../../scripts/tools/verify_opening_tutorial.gd) for the momentum swing and the chosen control layout.
7. **Retire the procedural roster (Done).** Removed the `--procedural-roster` human unit fallback path, launch flag, and verifier branches across [CragBornTrial](../../scripts/entities/crag_born_trial.gd), [HumanUnit](../../scripts/entities/human_unit.gd), and the combat/lineage verifiers so every human unit uses skinned rigs (`HumanMeshBuilder` remains active only for Awakening preview and the asset showcase).
8. **Verification (Done).** Extended and passed the Arena, equipment, first-person POV, audio, wound, feedback, combat, skinned-lineage, terrain, and save verifiers, and passed the `C6` 30-versus-30 60 fps gate at 1600×900 default Forward+ Vulkan (`15.869 ms` and `14.919 ms` median wall frame). [Performance qualification](../PERFORMANCE.md#o5-c6-60-fps-battle-qualification) · [O5 exit ledger](HANDOFF_PRE_O11.md#o5-exit-verification)

**O5 performance gate closed.** After earlier diagnostics on allied contact, heightfield sampling, engine breakdown, and streamed 2 m triangle colliders (`204.58 ms` median), surface-merged skinned meshes/PSX shader optimization, 2-split `70 m` shadow tuning, 4 m spatial indexing + open-ground kinematic NPC sweeps (`move_open_ground_npc()`), staggered non-contact/warrior updates, distant non-hazard wildlife culling, and VFX pooling dropped `battle-30` median wall frame time to `15.869 ms` and `14.919 ms` (`<= 16.7 ms` gate) across two matched default 1600×900 Vulkan runs while keeping posed melee contact, wound masks, terrain grounding, and v5 persistence intact. [Benchmark results and logs](../PERFORMANCE.md#o5-c6-60-fps-battle-qualification)

**Exit (Done — tagged `overhaul-o5`).** Layout B passes the Arena input and matrix checks, both default 30-versus-30 runs pass the 60 fps gate, `--procedural-roster` is retired, wounds survive warm and cold v5 loads, the opening tutorial teaches Layout B, and the full O5 exit verification sweep passed with exit `0`. [O5 exit verification](HANDOFF_PRE_O11.md#o5-exit-verification)

## O6 — Map UI

**Goal.** Deliver the confirmed World Map and Valley Radar (M1–M26) on the real terrain. The renderer is first built in O1 to draw the G1 sketches. The rest of the phase starts at O3 with placeholder pictograms, and its final art arrives through O8.

**Preview review (26 November 2026).** The owner liked the live map and the staged barkcloth, pictograms, and radar art. The O6 exit uses the final captures and readability tasks across all three zoom bands.

1. **Renderer.** A hide-and-ochre map baked from the layout and terrain data, with hatched slopes, painted water, and pictograms (M2, M7). It has three zoom bands with labels sized by UI scale (M10), and covers every named landmark, shrine state, and notable building (M21, W38).
2. **Routes and waypoint.** One waypoint (M9), a live route line with distance and on-foot or mounted time, and dotted unknown ground (M8). The route is planned only over explored ground, and unexplored stretches are treated as straight unknown lines, so its bends never reveal unseen passes or fords. The in-world smoke column and HUD distance tag clear on arrival (M4, M15). An auto-travel toggle follows the route and stops on input, alerts, or hostiles (W22).
3. **Knowledge.** Three fog states (M5). Last-known camp records with the day seen, structures, and strength band persist in the save (M12). Fog off means full live knowledge (M23).
4. **Live map.** Tokens for squads and hostile groups (M11). Four alert triggers, and clicking an alert centres the map (M6, M14). The map opens centred on the chieftain (M16), squads can be selected and rallied (M17), and keyboard controls are added (M18). It also has a legend (M19), a rival hover card that opens Diplomacy (M22), Reduced Motion variants (M24), and Arena behaviour (M26).
5. **Radar.** A leader-centred, north-up view with ranges of 80 and 150 m, edge arrows, and scaling with the UI (M3, M13, M20).
6. **Verification complete.** Rewrote [verify_map_fog.gd](../../scripts/tools/verify_map_fog.gd) and [verify_warband_rally.gd](../../scripts/tools/verify_warband_rally.gd) around the three acceptance tasks (M25), passing the full `(90%, 110%) × (1280×720, 1600×900, 1920×810)` matrix and all O6 regression suites with exit `0` ([O6 verification ledger](HANDOFF_PRE_O11.md#o6-map-ui-verification)). The owner approved the zoom-band captures.

**Exit complete.** The automated map readability matrix (`90%` and `110%` UI scale across `1280×720`, `1600×900`, and `1920×810`) and rally/UI/save/Arena/POV/grounding suites all passed with exit `0`. The owner approved the O6 captures and `overhaul-o6` marks `a33c33a`.

## O7 — World systems and content

**Goal.** Fill the world with things to find and fight, using placeholder art until O8 delivers.

1. **Procedural placement (W12, P23).** A v5 campaign seed selects a dry nomad camp near one authored cave, opening wanderer positions, later-day spawn bands, herd positions within their habitats, and regional resource scatter. The five settlement supply clusters keep their established haul distances. Saves store the seed and the live units and wildlife. Older v5 saves default to the original scatter seed.
2. **Shrines and ritual sites (W33–W40).** The seed draws 12–16 dry candidates at least 300 m from colonies and gives preference to wilderness and roads. The chieftain opens a danger and reward card with `E`. Bone shrines offer Beast Onslaught or Apex Hunt. Ritual sites offer Raid Waves or Hold the Ritual. The warband can fight alongside the chieftain. A win pays Arena-scaled XP and gear or resources. A clear starts three game days of dormancy, and a third clear spends the shrine. Re-arming increases difficulty and lights cumulative marks. Leaving 60 m or falling ends the encounter. V5 stores the selected sites, event types, clears, and re-arm times. Loading mid-event removes its temporary enemies and preserves persistent HP and wounds.
3. **Landmarks and roads (W15, W31, W41).** All 48 authored named sites have a world model and map glyph. Springs heal, vistas explore surrounding ground, and the tar at Tusk Sink slows and damages the chieftain. Antler Beacons mark major fords, the Obsidian Cache is in the Badlands, and four collidable bone caves occupy authored wild or border sites. Live roadside features mark the existing cadence along the four main roads.
4. **Apex creatures (W24).** Crowned Stag, Shadow Stalker, Mire Leviathan, Iron Aurochs, Embercrest, Ochre Terrorbird, Frost Megacerops, and Bog Snapper each roam a fixed regional home range. Their live map glyphs require sight when fog is enabled. Sandjaw stays in the Arena.
5. **Asset handoff.** Shrine models load through row 7 of the [O0 contract](#o0-step-5--gameplay-review-of-the-draft-asset-contracts). The blockouts use shared split colliders, state roots, cumulative tier marks, and the interaction and effects anchors. Runtime loaders accept contract names for landmarks and the staged A3 apex models.

**Exit verification.** `overhaul-o7` passed the dedicated Forward+ test and all eight regressions with exit `0`. The 1600×900 acceptance command uses the isolated scratch variables from the [handoff](HANDOFF_PRE_O11.md#o7-world-systems-verification).

```powershell
& $godot --path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync --resolution 1600x900 --script res://scripts/tools/verify_world_systems.gd --log-file "$run\godot.log" -- "--height-dir=$tiles" "--out-dir=$run\cap"
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\check_binary_budget.ps1 -Staged
```

The O7 verifier passed 133 checks, including eight timed intervals across the four main roads at 48.67–49.88 s. Its log is `%TEMP%\cfo7-regression\world_systems\godot.log`. The staged binary budget printed `BINARY BUDGET OK` and exited `0`. [Regression commands, assertions, and log paths](HANDOFF_PRE_O11.md#o7-world-systems-verification)

## O8 — Asset addition and overhaul (Gallery GA)

**Goal.** Produce every asset the decisions need (P25) through the [asset pipeline](../../tools/assets/README.md), with owner approval at concept, blockout, and final.

| Batch | Contents | Needed by |
| --- | --- | --- |
| A1 Regional ground, flora, and atmosphere | Sets for all eight Crown Ridges regions covering ground palettes, varied trees, plants, rocks and ground clutter, shallow riverbeds and crossing pieces, haze, ash fall, mist, and wind effects. Give each environment its own extra terrain props and distinctive silhouettes (W7, W14, W23). | O10 |
| A2 Landmarks and shrines | 40–50 named landmarks, the bone shrine and pagan ritual site variants, regional roadside prop variants, and the relocated beacons and cache (W15, W31, W34, W41) | O7, O10 |
| A3 Apex creatures and wildlife | About 6–7 new apex creatures and the regional wildlife rosters, as skinned rigs meeting the creature contract (W24) | O7, O10 |
| A4 Map art | Hide textures, the pictogram set, and the smoke-column waypoint (M2, M15, M21) | O6 |
| A5 Outpost | The Outpost building meeting the four-stage building contract (W20) | O4b, O9 |
| A6 Combat gear | Armour pieces that show their zone coverage, and visible stuck projectiles (C10, C14) | O5 |
| A7 Audio | Regional ambience loops, swing sounds by force, impacts for each damage type on flesh and armour, guard and parry, exhaustion, shrine activation and victory cues, lava, and waterfalls (W14, C3, C8, C9, W36) | O5, O7, O10 |
| A8 Interface and effects | Damage-type, zone, wound, and stamina icons, wound masks for skin, fur, scale, and hide, the smoke column with its Reduced Motion version, shrine activation and victory effects, and lava embers (C4, C19, M15, M24) | O5, O6, O7, O10 |

Each batch extends the Blender 4.5 generators and verifiers, and is recorded in the [catalog](../../tools/assets/CATALOG.md) and [overhaul tracker](../../tools/assets/OVERHAUL.md).

A parallel asset agent produces these batches on `overhaul-assets` from the [overhaul asset brief](../../tools/assets/OVERHAUL_ASSET_BRIEF.md). It starts with the layout-independent batches (A4–A8) and with A1–A3 style tests. A1–A3 are finalised after G1 fixes the regions and landmarks, and after GV feeds back its lessons.

### Extra terrain props by environment

Build on the staged Wave 6 outcrops and Wave 8 flora. The owner approved the supplemental sets for all eight environments. The other six sets have two props each, and their 12 GLBs passed the Godot Forward+ fixture. The full set of 18 extra terrain props and three crossing meshes is committed on `overhaul-assets` at `c0049e0`. O10 covers in-game placement and captures. [Gallery, archive, and verification](HANDOFF_PRE_O11.md#o8-six-environment-terrain-prototypes)

| Environment | Extra prop direction | In-game context for review |
| --- | --- | --- |
| Awakening Valley | Approved forked alder, willow and sedge, and flowering tussocks | Open roadside and ford approach |
| Sunbough Forest | Approved understory yew, mossy hollow log, and split boulder | Shaded road edge and landmark approach |
| Reedwater Shore | Leaning reed fans and low shelves of water-polished cobbles | Open lake margins near shore paths |
| Earthroot Highlands | Wind-sculpted mats of turf and fractured flint scree | Exposed ridges and rising tracks |
| Embercrest Badlands | Broken basalt columns and ridged patches of cooled lava | Dry margins around lava flows and ash roads |
| Splitstone Canyon | Layered ochre slabs and low clusters of fallen sandstone chips | Canyon bends and cliff-foot trails |
| Crown Peaks | Frost-split chert plates and wind-flattened alpine cushions | High passes and sheltered rock edges |
| Siltfen Marsh | Exposed root knees and raised grass hummocks | Mud margins beside wetland paths |

**Exit per batch.** The owner approves the GA gallery and the batch verifier passes in Forward+.

## O9 — Building overhaul (Gallery GB)

**Goal.** Vary buildings by lineage and region without changing gameplay footprints (P24).

1. Keep one silhouette and footprint per building. Add a dressing kit for each of the six playable lineages, covering roofs, totems, trims, and decoration, plus regional material sets of timber, stone, hide, reed, and volcanic rock.
2. Extend the building GLB contract so dressing nodes sit inside each `Stage_*` node, while `FactionTrim` tinting and the collider stay unchanged. `MeshFactory.build_building_stages()` picks the kit and material from the owning faction and its region.
3. Add terrain foundations so buildings sit cleanly on uneven ground.
4. Publish **GB** for each building family.

**Gate GB approved.** The staged O9 models use the owning faction’s kit and the building’s regional palette. Solid buildings can add a terrain-sampled visual foundation within their existing collision footprint. Forward+ exercised all 816 family, lineage and region combinations and captured 19 views. All 17 approved building GLBs and import sidecars are committed at `794f85a` on `overhaul-assets`. Gameplay asset integration remains open. [Gallery and verification](HANDOFF_PRE_O11.md#o9-building-review)

**Owner review.** The owner accepted the other 13 building families and requested four changes, then approved all four revisions. The revised Shaman Shack has an antlered skull, bone charms, darker cloth, and violet ritual light. The Weapon Rack displays axes, javelins, a club, a flint blade, a hide shield, and lineage-specific weapons. Watchtower kits differentiate the upper deck with tusks, feathers, forked boughs, stone corners, charred stakes, and reed screens. Blood-Pit Arena kits add jagged gates, rough stone, blackened pikes, ribs, and dark ochre marks around the fighting surface. [Revised assets and checks](HANDOFF_PRE_O11.md#gate-gb-art-revisions)

**Exit.** The owner approves GB. [verify_glb_assets.gd](../../scripts/tools/verify_glb_assets.gd) and [verify_settlement_assets.gd](../../scripts/tools/verify_settlement_assets.gd) pass for every kit and material, and navigation footprints are unchanged.

## O10 — World dressing (Gate G3)

**Goal.** Make each region distinct and finished (W14, W15, W28).

1. **Reference review complete (26 November 2026).** The owner liked the staged Wave 10 references for all eight regions in the visual review. Use them for dressing.
2. Integrate the A1–A3 assets, regional ambient audio, the points of interest, and vistas.
3. Integrate and verify the [GV follow-up work](#gv-follow-up-work) for readable water crossings, shrine fanfare, and terrain object variation.
4. Publish at least six in-game captures per region, including views that show each region’s own extra terrain props in context. Revise until approved.
5. Run the world performance gate in all three cases (W30).

**Crossing pass.** The owner approved the shallow and deep water treatment and asked for a more natural gravel path. Each of the seven fords now has a continuous gravel bed that tapers into its banks, with small embedded stones and a sparse fringe. River and lake water show their beds through the same depth limit used by movement. [Staged project, captures, and verification](HANDOFF_PRE_O11.md#o10-crossing-readability)

**Candidate B, "Waymarks and Weather" (owner art selection, 29 November 2026).** All eight regions now use the approved A1–A3 kits and their own extra props. Dressing gathers into clusters downwind, and roads are lined with verges and waymark cairns. Camp approaches have paired gateway props, and each landmark, roadside feature and shrine has its own grouping. Valley and Forest play their approved ambience. The other six regions use generated loops until assets are promoted. Each region also has its own drifting particles: pollen, motes, spray, wind, ash, dust, snow or mist. Shrine activation and victory now have their own fanfare. The [G3 manifest](../../scripts/tools/o10_g3_manifest.json) defines Candidate B's 48 views, including the shared camera coordinates and times of day in Awakening Valley and Sunbough Forest. The W30 misses are an accepted exception. [Candidate B review, commands and results](HANDOFF_PRE_O11.md#o10-gate-g3-candidate-b)

**Exit.** The owner approves G3, and the world performance gate passes. The settlement and battle misses are an owner-accepted exception. G3 was approved on 30 November 2026 and Candidate B is merged into `overhaul`. O10 is tagged `overhaul-o10` locally, with Rally's driver errors as a known issue. [Sweep](HANDOFF_PRE_O11.md#overhaul-sweep-after-the-o10-merge)

**Performance follow-up.** Candidate B (`f5fae58`) and the W30 settlement/battle profiling fixes (`codex/o10-candidate-b` + `codex/o10-settlement` `9c57a26`) are merged into `overhaul` (`overhaul-o10`). Travel passes with no hitch over 50 ms. The grown settlement (29.0, 31.1 and 29.0 ms wall medians) and the 30-versus-30 battle (18.0, 17.9 and 17.5 ms) still miss 60 fps. **The owner accepted both misses as an exception on 30 November 2026.** [W30 status and remaining misses](pre-v1/HANDOFF_O11_O18.md#o10-w30-profiling-and-fixes) · [Earlier combined checks](HANDOFF_PRE_O11.md#o10-candidate-b-with-staged-colony-release)

## O11 — Mounted units

**Goal.** Add mounted warriors and extend the player’s riding progression (P26).

**Owner direction (26 November 2026).** Build on the current Deer, Tusked Boar, and Woolly Mammoth rides. Add a Triceratops as the next ground mount after Mammoth, followed by a flying mount. The [Triceratops model examples](../../tools/assets/examples/DINOSAURS.md) give the asset agent a starting point.

1. Run a short `/grillme` interview with the owner first. Set the two unlock milestones, choose the flying species, and decide which mounts can carry the chieftain or warriors. Cover training and rank, Food upkeep, squad orders and formation, ground navigation, takeoff and landing, and how charges interact with momentum, zones, and armour.
2. Implement on top of the O5 combat model and the O4b economy. Record the decisions in the brief.

**Status (30 November 2026).** The owner answered the interview and approved the [design](pre-v1/O11_DESIGN.md). Steps 1 and 2 are merged into `overhaul` at `18d9766`. The later steps are not built. [Merge checks](pre-v1/HANDOFF_O11_O18.md#o11-merge-checks)

**Exit.** The owner approves the mounted design. Verify the new unlock order, ground riding and flight, and warm and cold load of riders and mounted squads.

## O12 — Integration and release

1. Run the complete verifier suite on the new world in an isolated `APPDATA`, under Forward+, at 1280×720, 1600×900, and 1920×810.
2. Run every finish-line gate, and record the results in [HANDOFF.md](pre-v1/HANDOFF_O11_O18.md#2-verified-baseline) and [PERFORMANCE.md](../PERFORMANCE.md).
3. Update [README.md](../../README.md) controls, [AGENTS.md](../../AGENTS.md) routes and invariants, and [FUTURE.md](pre-v1/FUTURE.md).
4. Build and qualify a new Windows release candidate with the process used for RC2. [RC2 process](pre-v1/ROADMAP.md#10c-4-rc2-template-and-renderer-qualification)

## O13 — Caveman voices and weapon knockback

**Complete on 24 November 2026.** The owner approved all 13 GA-V voice takes and confirmed the step 6 knockback values. The approved clips, manifest, and gameplay are on `overhaul`.

- Tribespeople say "uga" or "booga" when the chieftain interacts with them, and grunt when they are hit.
- Some weapons get a knockback chance, such as 30%.

**Schedule.** This phase depends only on O0. It can run now on the current valley, alongside O1, O4a and the asset batches. It should land before O5, because O5a's hit reactions (C13) build on its knockback.

**Ownership.**
- The asset agent makes the voice clips on `overhaul-assets`, in `tools/audio/` and `assets/audio/sfx/`.
- The gameplay agent does everything else on `overhaul`.

**Before O13.** Hits from humans and creatures pushed human targets at 6.5 m/s, reduced by lineage resistance. Bosses and Club Brutes used a 1.45× force multiplier, and Valk-Tor spears used 1.25×. SoundManager played 16 single-file cues.

### Steps

1. **Voice clips (asset agent, gallery GA-V) — approved and integrated.**
   - Make short Stone Age voice takes:
     - at least three "uga" and three "booga" takes for interactions;
     - at least four pain grunts for hits.
   - Name and register them as contract row 8 requires: files `voice_uga_a.wav`, `voice_booga_a.wav`, `voice_grunt_a.wav` and so on, grouped in `assets/audio/sfx/variant_groups.json` under the cues `voice_interact` (all uga and booga takes) and `voice_hit` (all grunts).
   - The clips must be original: synthesised by a generator in `tools/audio/`, or recorded by the owner. Third-party clips need a licence the owner has approved.
   - Each clip is under 1 s and well under the 2 MB sound-effect limit.
   - The owner approved all four "uga" takes, all four "booga" takes, and all five grunts in GA-V on 24 November 2026. The 13 WAVs, their Godot import metadata, and the manifest came from asset commit `510aec3`. Each WAV matched its gallery copy by SHA-256. [GA-V listening gallery](../../captures/galleries/ga-v/index.html)
2. **Variant manifest in SoundManager — implemented and verified with the approved clips and generated tones.**
   - Implement contract row 8: read `variant_groups.json`, and build an `AudioStreamRandomizer` for each cue, with no pitch randomisation of its own.
   - Apply `gain_db`, clamped to −12…+6 dB.
   - Fall back to `<cue>.wav` when a cue has no entry, and play nothing, without an error, when neither exists.
   - The 16 existing cues keep working unchanged.
   - The Windows export preset includes the manifest by path.
3. **Who speaks, and when — implemented and verified.**
   - Every human can speak: villagers, wanderers, warriors, rival leaders, captives and Nomadic Cavemen. Wildlife does not.
   - `voice_interact` plays from the target unit's head when the chieftain:
     - recruits a wanderer with `E`;
     - gives field aid to a wounded unit with `E`, or sends them to a Shaman Shack with `E` or the Unit Inspector button;
     - opens negotiation with a rival leader;
     - inspects a unit by clicking it or aiming at it in first person.
   - When `E` recruits several wanderers at once, only the nearest one speaks.
   - `voice_hit` plays from a human each time it takes damage and survives. This includes the chieftain and Arena knockouts. A death plays no grunt.
4. **Voice pitch and limits — implemented and verified.**
   - Pitch follows the body: adult men about 0.9×, women about 1.15×, children about 1.4×, plus a small random spread.
     - The Goliath lineage is lower, and the Swift-Kin lineage is higher.
     - Each unit keeps the same pitch across a save and load, derived from its unit ID.
   - A unit says nothing within 1.5 s of its last interaction line, or within 0.6 s of its last grunt.
   - At most four voices play at once. Beyond that, the line nearest the camera wins.
   - Voices use the SFX bus and its volume slider, with the usual 3D attenuation.
   - At command zoom, grunts are audible only within about 25 m of the camera focus, so a large battle doesn't become a wall of noise.
5. **Knockback chance on weapons — implemented and verified with the approved values.**
   - Add `knockback_chance` (0–1) and `knockback_force` (m/s) to each entry in `GameData.WEAPON_DEFS`.
   - [UnitCombatAI.apply_melee_damage()](../../scripts/entities/unit_combat_ai.gd) and the projectile hit path pass the attacker's weapon to the target. The chieftain's own cleave uses the same path.
   - On each hit, a roll against the chance decides between two outcomes:
     - **Knockback:** a full push of `knockback_force` and a 0.4 s stagger that interrupts movement and attacks.
     - **No knockback:** only a small flinch push of about a quarter of today's push.
   - The target lineage's `knockback_resist` scales both the chance and the force, multiplying each by (1 − resist).
   - The boss, Club Brute and Valk-Tor multipliers stay as force multipliers.
   - Creature attacks keep today's always-on push until O5a gives creatures their own reactions.
   - Knockback applies to human targets only in this phase.
   - The roll comes from a seeded campaign random generator, so verifiers can force or count rolls.
   - An equipped weapon supplies its values to a melee strike. A launched arrow or javelin carries its own weapon definition through impact. The Nomadic Cavemen's bone clubs use the War Club values.
6. **Knockback table — confirmed by the owner on 24 November 2026.**

   | Weapon | Chance | Force | Reason |
   | --- | ---: | ---: | --- |
   | Bone War-Club (`WAR_CLUB`) | 30% | 8.5 m/s | Heavy blunt hit, the owner's example |
   | Obsidian Cleaver (`OBSIDIAN_CLEAVER`) | 20% | 7.5 m/s | Heavy chopping blow |
   | Chieftain Great-Spear (`GREAT_SPEAR`) | 15% | 7.0 m/s | Long two-handed thrust |
   | Stone Spear (`STONE_SPEAR`) | 10% | 6.5 m/s | Thrust that can push back |
   | Barbed Javelin (`BARBED_JAVELIN`) | 10% | 6.0 m/s | Heavy thrown point |
   | Flint Dirk Pair (`FLINT_DIRK`) | 0% | — | Quick light cuts |
   | Hunting Bow (`HUNTING_BOW`) | 0% | — | Light arrows |
   | Unarmed punch | 0% | — | Self-defence only |

   Valk-Tor adds 10 percentage points of chance to spears and javelins before lineage resistance. Its 1.25× force multiplier applies on a successful knockback. A miss uses the small flinch push.
7. **Player-facing text — implemented and verified.**
   - Show a weapon's knockback chance on the Crafting recipes, the Colony loadout and the Unit Inspector's weapon line, for example "Knockback 30%".
   - Update the [README](../../README.md) combat notes and the [Valk-Tor blessing](../../scripts/core/game_data.gd) summary.
   - Nothing new is saved. The knockback table is game data, and the stagger timer resets on load.
8. **Verification — run with isolated Godot user data.**
   - **Audio.** Extend [verify_audio_system.gd](../../scripts/tools/verify_audio_system.gd) with a `--voices` case. It loads the manifest, plays each interaction from the target unit, and checks the cooldowns, the four-voice cap, pitch kept across a reload, no grunt on death, and the 30-versus-30 throttle.
     - `--voices` checks all 13 approved WAVs through the production manifest. Adding `--voice-test-tones` runs the generated fixture and checks both gain clamps.
   - **Knockback.** Extend [verify_equipment_system.gd](../../scripts/tools/verify_equipment_system.gd):
     - Force a knockback roll and a miss for each weapon, and measure the push.
     - Check that a War Club's rate over 1,000 seeded hits lands within 27–33%.
     - Check lineage resistance and the Valk-Tor bonus.
     - Check the "Knockback" text in the Crafting, Colony and Inspector views.
   - **Regression.** Rerun the opening tutorial, Arena Trials and Campaign Save verifiers.
   - **Performance.** Run the battle frame benchmark with voices active and compare frame times. The approved clips raised the on-camera median by 1.4–1.7 ms in the paired runs below.

**Exit passed.** The owner approved GA-V and the knockback table. The production voice and equipment verifiers passed on Forward+ Vulkan with clean logs.

### O13 Forward+ verification

The commands below use `Invoke-FallowCheck` from the project root with the default fixed 60 FPS. Each launch used Godot 4.3 stable, Forward+ Vulkan on AMD Radeon Graphics, and a fresh scratch directory for both `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. Every row exited 0, printed its pass marker, and logged zero errors or warnings. Logs are under `$env:TEMP\<directory>\godot.log`. [PowerShell launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

The approved WAVs imported with exit 0 and a clean log at `cf-e78e07\import.log`. The command was `& $godot --headless --editor --path $project --log-file $importLog --import` with both user data environment variables set to the isolated directory.

```powershell
$openingOut = Join-Path $env:TEMP ('cf-o13-opening-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$povOut = Join-Path $env:TEMP ('cf-o13-pov-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
```

| Arguments to `Invoke-FallowCheck` | Result | Log directory |
| --- | --- | --- |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--voices')` | 36 checks with all 13 approved WAVs | `cf-e55162` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--voices','--voice-test-tones')` | 36 checks with tones, including both gain clamps | `cf-002feb` |
| `verify_equipment_system.gd -Resolution 1600x900 -QuitAfter 1200` | 197 checks with the confirmed values. War Club 325/1,000 | `cf-9d0fe5` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 900` | 93 audio regression checks with the production manifest loaded | `cf-0f75c3` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--voices')` | 35 checks with tones at `e390400` | `cf-2bd71a` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--voices','--procedural-roster')` | 35 checks with tones and procedural rigs at `e390400` | `cf-b14b2c` |
| `verify_equipment_system.gd -Resolution 1600x900 -QuitAfter 1200` | 197 checks. War Club 325/1,000 | `cf-b1abcc` |
| `verify_equipment_system.gd -Resolution 1600x900 -QuitAfter 1200 -GameArgs @('--procedural-roster')` | 190 checks. War Club 325/1,000 | `cf-135e6f` |
| `verify_opening_tutorial.gd -Resolution 1280x720 -QuitAfter 1200 -GameArgs @("--out-dir=$openingOut")` | Tutorial passed with captures | `cf-7d11ef` |
| `verify_arena_trials.gd -Resolution 1280x720 -QuitAfter 1400` | 136 checks | `cf-e7632d` |
| `verify_campaign_save.gd -Resolution 1280x720 -QuitAfter 1200` | 219 checks | `cf-fb4dc3` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 900` | 93 checks | `cf-80aa2a` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--combat-cues')` | 22 checks | `cf-cffb0d` |
| `verify_first_person_pov.gd -Resolution 1280x720 -QuitAfter 1400 -GameArgs @("--out-dir=$povOut")` | First-Person POV passed with captures | `cf-087463` |

The Windows export pack contained the exact approved manifest and nonempty imported audio for all 13 WAVs. `& $godot --headless --path $project --log-file $packLog --export-pack 'Windows Desktop' $zipPath` exited 0 with a clean log at `cf-12be52\export.log`. The ZIP and both user data environment variables used the isolated directory.

An isolated export probe copied the Windows preset into a scratch project with a placeholder manifest. `& $godot --headless --path $probe --export-pack 'Windows Desktop' $zipPath` exited 0, and the resulting ZIP contained `assets/audio/sfx/variant_groups.json`. The probe log is in `cf-7d4463\export.log`.

### O13 battle frame benchmark

#### Approved clips

```powershell
foreach ($mode in @('control', 'production', 'production', 'control')) {
    Invoke-FallowCheck benchmark_campaign_frames.gd -Resolution 1280x720 -FixedFps 60 -QuitAfter 1100 -DisableVsync `
      -GameArgs @('--scenario=battle', '--warmup=75', '--samples=240', "--battle-voices=$mode")
}
```

All four launches exited 0 with clean logs. Each production run played 154 sampled grunts on-camera and zero off-camera. The on-camera wall median rose by 1.403 ms and 1.740 ms in the paired runs. The on-camera p95 shifted by −1.023 ms and +0.596 ms.

Times are median / p95 / p99 in milliseconds. Settings and the 171-unit fixture match the generated-tone runs below. The on-camera medians ranged from 2,785–2,791 visible draws and 5,677.5–5,684 shadow draws. The off-camera medians were 42 and 3,286 respectively. All 240 frames in each sample exceeded 16.7 ms on this host.

| Run | View | Wall time | Scene physics tick | Render CPU | Viewport GPU | Sampled grunts |
| --- | --- | --- | --- | --- | --- | --- |
| Control 1, `cf-0abbb5` | On | 65.437 / 78.475 / 89.463 | 31.545 / 41.287 / 46.037 | 9.277 / 13.698 / 14.621 | 10.019 / 11.518 / 13.489 | 0 |
| Production 1, `cf-347a27` | On | 66.840 / 77.452 / 91.568 | 32.421 / 39.642 / 41.780 | 9.485 / 13.260 / 14.587 | 9.898 / 14.098 / 19.495 | 154 |
| Production 2, `cf-a0a783` | On | 67.538 / 78.862 / 88.685 | 32.642 / 40.252 / 48.436 | 9.521 / 13.859 / 14.541 | 10.161 / 14.647 / 16.984 | 154 |
| Control 2, `cf-d6ff78` | On | 65.798 / 78.266 / 89.929 | 31.846 / 40.550 / 45.687 | 9.370 / 13.712 / 14.421 | 9.519 / 11.122 / 16.889 | 0 |
| Control 1, `cf-0abbb5` | Off | 60.284 / 75.985 / 93.642 | 32.254 / 42.432 / 52.802 | 5.067 / 9.373 / 10.529 | 8.484 / 17.666 / 38.415 | 0 |
| Production 1, `cf-347a27` | Off | 59.985 / 72.442 / 85.312 | 31.795 / 40.317 / 50.226 | 4.964 / 9.426 / 9.868 | 9.017 / 21.231 / 35.139 | 0 |
| Production 2, `cf-a0a783` | Off | 58.775 / 70.412 / 80.708 | 31.004 / 38.803 / 45.874 | 4.786 / 9.303 / 10.145 | 7.526 / 9.109 / 10.323 | 0 |
| Control 2, `cf-d6ff78` | Off | 58.643 / 69.495 / 79.788 | 31.020 / 39.169 / 45.596 | 4.857 / 9.108 / 10.158 | 7.496 / 8.943 / 10.948 | 0 |

#### Generated tones

```powershell
foreach ($mode in @('control', 'tones', 'tones', 'control')) {
    Invoke-FallowCheck benchmark_campaign_frames.gd -Resolution 1280x720 -FixedFps 60 -QuitAfter 1100 -DisableVsync `
      -GameArgs @('--scenario=battle', '--warmup=75', '--samples=240', "--battle-voices=$mode")
}
```

Both modes ran the same gameplay revision with seed `17394`, the expanded valley, 171 units throughout the sample, 2× MSAA, stock shadows and PSX, and the same command-camera position for each view. The simulation stepped at 60 Hz and the benchmark timed rendered frames. Each run completed with exit 0 and a clean log. The randomized tone groups produced 105 and 110 sampled grunts on-camera and zero off-camera. The on-camera wall median shifted by −0.471 ms and +1.733 ms across the two comparisons. The repeats showed no consistent frame-time cost from tone playback.

Times are median / p95 / p99 in milliseconds. The on-camera median visible and shadow draws ranged from 2,785–2,799 and 5,676–5,692. All off-camera runs had 42 and 3,286 median draws, respectively. All 240 frames in each sample took more than 16.7 ms on this host.

| Run | View | Wall time | Scene physics tick | Render CPU | Viewport GPU | Sampled grunts |
| --- | --- | --- | --- | --- | --- | --- |
| Control 1, `cf-910466` | On | 66.044 / 82.261 / 102.636 | 31.879 / 41.472 / 47.589 | 9.437 / 13.993 / 15.404 | 9.530 / 14.487 / 36.813 | 0 |
| Tones 1, `cf-ac5bab` | On | 65.573 / 77.861 / 87.830 | 31.857 / 39.700 / 44.015 | 9.222 / 13.792 / 15.180 | 9.483 / 10.993 / 12.159 | 105 |
| Tones 2, `cf-d97246` | On | 67.163 / 78.327 / 87.297 | 32.675 / 41.214 / 44.711 | 9.478 / 13.281 / 14.618 | 9.636 / 14.459 / 28.485 | 110 |
| Control 2, `cf-e729f3` | On | 65.430 / 77.744 / 87.129 | 31.467 / 40.432 / 46.874 | 9.369 / 13.748 / 14.257 | 9.524 / 11.595 / 15.831 | 0 |
| Control 1, `cf-910466` | Off | 58.675 / 70.229 / 80.391 | 30.910 / 38.193 / 46.110 | 4.867 / 9.075 / 9.912 | 7.453 / 9.163 / 11.373 | 0 |
| Tones 1, `cf-ac5bab` | Off | 58.853 / 72.508 / 82.867 | 31.001 / 40.371 / 46.681 | 4.925 / 9.198 / 10.231 | 7.448 / 9.251 / 10.026 | 0 |
| Tones 2, `cf-d97246` | Off | 58.731 / 71.130 / 81.429 | 30.892 / 39.505 / 46.065 | 4.882 / 9.155 / 9.812 | 7.544 / 9.113 / 10.099 | 0 |
| Control 2, `cf-e729f3` | Off | 58.591 / 70.147 / 80.930 | 31.006 / 39.834 / 45.649 | 4.881 / 9.270 / 9.957 | 7.410 / 8.906 / 11.338 | 0 |

An earlier `Invoke-FallowCheck benchmark_campaign_frames.gd -Resolution 1280x720 -FixedFps 0 -QuitAfter 1100 -DisableVsync -GameArgs @('--scenario=battle','--warmup=45','--samples=180','--battle-voices=tones')` run completed cleanly in `cf-ec9314`, with 201 sampled grunts on-camera and zero off-camera. Its first launch, `cf-e37a24`, exposed a GDScript parameter name collision that was corrected. Early `--voices` development runs in `cf-c42ac9`, `cf-558a9d`, and `cf-57f7b4` exposed an incorrect wanderer count in the fixture, a first-person physics timing issue in the fixture, and third-person clicks reading the system cursor position. The final run checks the click event's position. The initial equipment run in `cf-0b13f1` exposed an unsupported `PackedStringArray` method in the test helper.

---

## O14 — The Living Tribe *(Proposed)*

> **Scope boundary for active O4a–O12 work:** Do not change O4a's automatic 1,200 s day rollover, O4b–O12 rules, or pre-O14 save contracts ahead of schedule; O14–O16 begin only after O12 (or explicit owner sign-off).

**Goal.** Transform the settlement into a self-sustaining Stone Age community with believable daily routines, player exhaustion and sleep pacing, distinct physical occupations, social bonds, and living rival villages. *(Mapped from Brief Phase 11; see [Living Tribe](pre-v1/LIVING_TRIBE.md), [Simulation Architecture](pre-v1/SIMULATION_ARCHITECTURE.md), and [Verification Plan](pre-v1/VERIFICATION_PLAN.md).)*

1. **O14A — Daily Life (`DailyCycle`, Exhaustion & Daily Report).** Add the 6-band daily cycle on the 1,200 s O4a clock, `02:00` player exhaustion without forced collapse, authoritative progression locks across every reward/build/recruit/XP path, physical hut or fallback-campfire sleep transition (`10`-step checkpoint), idempotent morning reset, and fog-safe Daily Tribal Report.
2. **O14B — Medieval Dynasty Workforce (`ActivityRegistry` & Clips `GA-L`).** Unify crop, fishing, and gather leases into `ActivityRegistry` with 7 leak-free release rules across 8 physical occupations, graceful evening cargo preservation, and 17 occupational clips on the unified 17-bone rig.
3. **O14C — NPC Autonomy (`NPCNeeds` & `NPCBrain`).** Track per-unit hunger, energy, social needs, lightweight personality traits, and staggered utility AI governed by the 8-level priority hierarchy (combat/Warhorn/Arena overrides intact).
4. **O14D — Tribal Society (`SocialSystem` & `HousingSystem`).** Evening settlement leisure, staggered social conversation groups (`13` personal/social clips), sparse `-100..+100` affinities, and explicit dwelling bed slots replacing `unit_id % huts.size()`.
5. **O14E — Living Rival Settlements.** Extend unified civilian simulation and cultural flavor across settled rivals synchronized with O4b/S3 near/distant/abstract fidelity tiers.
6. **O14F — Generations *(Deferred until O14A–O14E pass)*.** Households, parent-linked reproduction, multi-stage aging, elder mentorship, and villager biographies.

**Exit.** Multi-day sleep transitions and exhaustion guards pass (`verify_daily_cycle.gd`, `verify_player_exhaustion.gd`, `verify_daily_accounting.gd`), `ActivityRegistry` and housing suites pass, and matched settlement frame benchmarks meet budget.

## O15 — The Living Valley *(Proposed)*

**Goal.** Keep Crown Ridges politically alive through conquest, vassalage, rebellion, nomadic resettlement of persistent ruins, and endless post-victory sandbox play. *(Mapped from Brief Phase 12; see [Living Valley](pre-v1/LIVING_VALLEY.md).)*

1. **O15A-0 — Dynamic `FactionRegistry` & `SettlementRegistry` *(Prerequisite Reorder)*.** Replace hardcoded `0..6` / `[1, 2, 3, 4, 6]` loops across campaign, save, UI, and map scripts with monotonic `faction_id >= 7` (never recycled) and independent `settlement_id` site records. Bumps save schema to `v6` with deterministic `v5 -> v6` upgrader.
2. **O15A — Conquest Reformation, Selective Recruitment & Persistent Ruins.** Replace `ASSIMILATE`/`RAZE` with **Disband** (selective <=3 survivor recruitment preserving identities/housing, persistent non-sinking ruins with one-time salvage guard) vs. **Establish Vassal**.
3. **O15B — Autonomous Vassalage & Production-Based Tribute.** Vassals develop under real constraints; configurable percentage tribute (`5–50%`, `20%` default) taxes only O14A provenance-tagged daily production above protected survival reserves.
4. **O15C — Vassal Loyalty & Wars of Independence.** Track `0–100` loyalty and drive telegraphed grievance/withhold/ultimatum rebellions using real vassal populations, gear, and buildings.
5. **O15D — Nomadic Migration & Resettlement.** Non-feral nomads and displaced refugees scout abandoned `settlement_id` ruins, establish camps, and organically birth new civilizations under bounded faction/population limits.
6. **O15E — Dynamic Rival Politics.** Generalize vassalage, conquest, alliances, and collapse across settled AI civilizations.
7. **O15F — Endless Civilization.** Decouple valley-unification milestone display (`victory_achieved_once`) from permanent simulation stop (`campaign_finished`), letting campaigns continue indefinitely with bounded `WorldHistory`.

**Exit.** All `verify_dynamic_factions.gd`, `verify_vassalage.gd`, `verify_tribute_accounting.gd`, `verify_rebellion.gd`, `verify_settlement_resettlement.gd`, and 30–60 day `verify_long_campaign.gd` soak gates pass.

## O16 — The Living Wilderness *(Deferred / Proposed)*

**Goal.** Revisit seasonal resource shifts, animal migration, predator territories, deeper fishing/hunting ecology, weather/volcanic hazards, rare megafauna, and staged wildcard assets once O14 and O15 stabilize. *(Mapped from Brief Phase 13; see [Living Valley §10](pre-v1/LIVING_VALLEY.md#10-phase-o16--the-living-wilderness-deferred--proposed).)*

---

## Main risks

| Risk | Mitigation |
| --- | --- |
| Terrain or navigation can't reach 6 km at 60 fps | The O0 spikes decide the technology before any production work. If neither approach passes, the scale goes back to the owner before O1. |
| Physics combat costs too much in large battles | Full fidelity only within 25 m, measured in S4 and again at the O5 exit. |
| Retiring layouts and old saves breaks many verifiers | Old layouts stay available for development until O3. O3 explicitly rewrites or removes the dependent verifiers. |
| The asset volume delays the critical path | Placeholder art keeps O3–O7 playable. Asset batches run in parallel and are ordered by the phase that needs them. |
| Pacing misses after the 20-minute day | Per-source XP logging in O4a, and measured playtests with an owner review in O4b. |
| Third-party extensions break on Godot 4.3 export | Pin a vetted release, and test the Windows export template in O0. |
| Voices turn large battles into noise | O13 caps voices at four at once, adds cooldowns for each unit, and limits command-zoom grunts to about 25 m from the camera focus. |
| The repository grows too large with new binaries | The O0 binary policy is a size budget in plain Git, checked by `tools/check_binary_budget.ps1`, with a switch to Git LFS past 500 MB of packed history. |
| Two agents overwrite each other's work | Branch ownership rules. The asset agent never edits `scripts/`, and batches merge only at checkpoint tags. |
| Travelling groups break at the boundary of the full-detail range | The S3 spike proves conversion and save and load before O4b builds on it. |
| Art direction is wrong at scale | The vertical slice (GV) is approved before the remaining regions are produced. |
| O14/O15 autonomous AI & multi-faction scale exceeds 16.7 ms frame budget | Maintain 3-tier O4b/S3 simulation fidelity, 20 Hz distant animation sampling, `ActivityRegistry` slots, sparse relationships, world faction/pop caps, and matched benchmarks per slice. |
| Production tribute double-taxes stockpiles or exhaustion gets bypassed | Authoritative `DailyCycle` rule guards + resource-ledger provenance tagging settled idempotently once per sleep (`last_settled_day`). |

## Version 5 save fields

These are the fields expected to be added through the phases. Each needs validation and a missing-field default. (Phases `O14` adds optional fields onto `v5`; `O15A-0` bumps to `v6` with automatic `v5 -> v6` migration.)

| Field group | Phase |
| --- | --- |
| World layout ID and campaign placement seed (shrine draw, wanderers, herds, and resource scatter) | O0, O3, O7 |
| Explored fog sectors as a packed bitset (done) | O0 |
| Day length and time of day. Existing Crown Ridges saves without `day_length_seconds` use the former 180-second calendar to convert timer progress. | O4a step 1 |
| Per-source XP totals and completed XP milestones | O4a step 2 |
| Consecutive days of hunger per unit and pending militia Food for the current day | O4a step 4 |
| Obsidian stock. Earlier saves with a claimed cache and gear below Tier III receive one stone. Earlier warrior ranks carry forward up to Rank V. | O4a step 5 |
| Signature resource stocks and sample claims, outposts and their storage, travelling groups with members and cargo, distant colony simulation snapshots (`colony_simulation`), and wildlife `ring_scale` | O4b |
| Wounds per unit, with type, zone, and remaining healing | O5 |
| Last-known rival camp records (day seen, structures, and strength band) | O6 |
| Shrine and ritual-site states (armed, dormant, or spent, tier, and re-arm timer) and landmark effect cooldowns | O7 |
| Mounted squads and their mounts | O11 |
| Daily exhaustion, sleep settle day, daily ledger & report, unit needs/personality/`bed_slot`, sparse social affinities | O14 (`v5` additive) |
| Dynamic `FactionRegistry` (`>= 7`), `SettlementRegistry`, ruins/`salvage_claimed`, vassal loyalty/rates/rebellion state, migrating nomads, `WorldHistory` | O15 (`v6` migration) |

## Before O0 starts

The owner answered these on 24 November 2026:

1. **RC2 is set aside.** The five outstanding 1600×900 default-settings Vulkan checks are parked, not failed. The overhaul starts from the tagged `pre-overhaul` baseline.
2. **The overhaul runs on a separate long-lived `overhaul` branch.** It is cut from `main` at the `pre-overhaul` tag. Each phase ends with a checkpoint tag on that branch, such as `overhaul-o0`. `main` keeps the RC2-era game until the owner decides to merge.
3. **Approval galleries are private, commentable pages.** The owner confirmed the format.

The owner settled these review decisions on 24 November 2026:

4. **Warhorn militia** fight with their work tools, are exempt from the weapon rule, and draw warrior rations only while mobilised. [O4a](#o4a--progression-rules)
5. **The player's outposts are always fully simulated**, whatever their distance. [O4b](#o4b--world-economy)
6. **Rivals build outposts and send porters** under the player's rules. [O4b](#o4b--world-economy)
7. **The procedural roster fallback is retired.** [O5](#o5--combat-overhaul)

The same review added the legacy baseline, time harness, asset contracts, binary policy, packed fog bitset, travelling groups, vertical slice, shared renderer, explored-only routing, tutorial update, A7 and A8 batches, branch ownership, and the save field list.
