# Christ Fallow engineering handoff

## Resume development

- **Linux baseline, 22 Dec 2026.** The [stabilisation review](reviews/LINUX_BASELINE_2026_12_22.md) records title entry, combat cues, campaign teardown and local frame times. Keep these measurements separate from Windows and laptop budgets.
- **Physical combat diagnostics, 22 Dec 2026.** Optional `--combat-debug` developer diagnostics with `.gdignore`-isolated, on-demand Debug Draw 3D 1.7.3 (`scripts/debug/debug_draw_adapter.gd`, `scripts/debug/combat_diagnostics.gd`) are ready in the `job/debug-draw-3d` worktree ([review](reviews/DEBUG_DRAW_3D_DIAGNOSTICS_REVIEW.md)). Default disabled, zero overhead when off, excluded from release exports, and verified across Configs A–D. Next phase: active ragdoll investigation.

- **Desktop handoff.** Work on `overhaul`. Set `GODOT_EXE` to the Godot 4.8 console executable if needed. Open the project once in the editor for import, then close it before starting `tools/Play Combat.cmd`. See [Windows verification](VERIFICATION.md) and the [combat tour](PLAYTESTS.md). Session notes, scratch files and local worldbuilding drafts stay on the original machine.
- **UI direction.** The [Iron & Oxblood source archive](design/ui/christ_fallow_iron_and_oxblood_complete_pack.zip) is part of the planned overhaul. Unpack outside the checkout for review. The current game still uses Ochre & Bone. Treat the brief as reference material. Title artwork and implementation choices remain open. Audio is coming separately. Existing names are placeholders pending the owner's human-written lore. Preserve internal IDs and saves when updating display names.


- **Combat · 21 Dec 2026.** [31A](reviews/JOB_31A_REVIEW.md) and cave regressions are addressed. [K1j](reviews/JOB_27_K1J_REVIEW.md) adds physical punches, sweeps and thrusts. Launch `tools/play_k1j.ps1` for the opt-in Jolt drive. Add `-Legacy` for comparison. Keep [mouse momentum and whole-body follow-through](design/PHYSICAL_COMBAT.md#combat-north-star-half-sword-style-physical-attacks-owner-19-dec) central. Phases 3–6 cover the frame budget, weapon models, bench and helmets. [Phase 7](reviews/COMBAT_PHASE_7_REVIEW.md) installs both approved A10 targets. The owner approved phase 7 at `fa54fd1`. Use the [combat tour](PLAYTESTS.md#combat-tour--21-dec-2026) for live feedback. Check the backward landing, spear grip and first-person frame time. Job 38 audio stays last.


- **Solo V1 closeout, 12 Dec.** [Job 18 Windows evidence](reviews/JOB_18_6R_GATHERING_REVIEW.md) covers the transferred saddle and camp refits and the roadside gathering rollout. Owner review is in Sessions 5, 8 and 9. [Job 27 K0](reviews/JOB_27_K0_REVIEW.md) got the owner's go on 15 Dec. The [K1 spec](design/PHYSICAL_COMBAT.md) has the owner's answers. K1a is under way and paused on aim control ([K1a review](reviews/JOB_27_K1A_REVIEW.md)).
- **Solo V1 roadmap, 12 Dec.** The owner approved [Jobs 28–36 and side jobs A1–A9](SOLO_V1_ROADMAP.md). They're now in the [V1 queue](V1_QUEUE.md#jobs), with extended playtest Sessions 4 and 10.
  - [Job 28](reviews/JOB_28_WINDOWS_CLOSEOUT_REVIEW.md) (`31ed7a3`) gives Jobs 20, 21, 23 and 24 their Windows evidence and records the laptop cap benchmarks. The army caps still wait on desktop timings in Session 10.
  - [Job 29](reviews/JOB_29_FAITH_DEFERRAL_REVIEW.md) defers Faith behind `GameData.FAITH_ENABLED` (off; `--faith-enabled` restores it). Read patrons and tenets through `GameData.patron_of()` and `tenets_of()`.
  - [Job 29](reviews/JOB_29_FAITH_DEFERRAL_REVIEW.md) is committed as `02732a9`.
  - **13 Dec:** Job 30's board and the four approved route pins are in `9ef8166` ([A4 handoff](design/job30/A4-handoff.md)). First slices of Job 32 (Ember and Brine pilot, behind `--ember-brine`), Job 33 (camp 0 dressing and exit framing) and Job 36 (the Build menu) are merged as `2383572` and `a96e240`, with Windows evidence in the [V1 queue](V1_QUEUE.md) status. `verify_world_prompts` can fail 16/63 once as a cascade after the Weapon Bench drawer step; rerun before treating it as a regression.
  - **15 Dec:** Job 33's Glassfin is in `683f875`: its own `GLASSFIN` species (`scripts/entities/glassfin_strikes.gd` holds the TailSweep and Stomp windows, contact boxes and extra hurt markers), one per campaign in Siltfen Marsh and one beside the route meadow behind `--glassfin-route`. `verify_glassfin --glassfin-route --benchmark` covers it.
  - **15 Dec:** the pilot heads' own ochre mask band (`cb8eb45`) and Job 34's A3r2 living clips for carry, hearth and bed (`b85adbc`). Job 32 is closed with the pilot kept behind `--ember-brine`; the owner wants everyone built the same way, so the [character kit](design/CHARACTER_KIT.md) (C0–C5, proposed) replaces whole bodies with shared parts.
  - **K0 verdict (15 Dec): go**, from the recorded review pack. Held melee is the Chieftain's style; NPCs keep authored attacks; K1 adds active ragdoll and physical bodies and needs its spec.
  - **15 Dec:** Job 36 (Ochre & Bone) is done (`4c0b8f9`, pushed). The K1 spec is written and the owner answered it: fully physical bodies, held melee only, a knockdown for the Chieftain only from a big hit while out of stamina, 6 physical fighters plus the Chieftain, and the move to Godot 4.8 first.
  - **16 Dec:** [Job 37](reviews/JOB_37_GODOT_48_REVIEW.md) moves the project to **Godot 4.8**. The owner chose the K1 controls after a review of Half Sword's: LMB and RMB each drive one arm, Q and E grab, T thrusts, X kicks, and the hand follows the mouse position with muscle strength ([Controls](design/PHYSICAL_COMBAT.md#controls)).
  - **16 Dec:** the owner approved Job 37 (`2dfa30c`, local, unpushed). In [K1a](reviews/JOB_27_K1A_REVIEW.md) they chose **Jolt** and a seven-step plan. Steps 1–3 are done in the `christ-fallow-k1a` worktree (untracked files on `k1a-trial`): hit gates, Jolt arm motors and arm weight. The arm now holds its weapon within 4–6°, but the owner still can't aim it. The mouse moves a hand point in the body's frame, and nothing aims the weapon itself.
  - **Asset packs 05–08** still have their own sequence. Wild Banks and Stone Divide drop-ins first, then wildlife, then First Light.
  - Asset side jobs run outside the checkout. The job that owns a file integrates the asset, and only after the owner approves its review.
  - Co-op (Jobs 22, 25 and 26) waits until after solo V1.

- **Branch:** local `overhaul`. Commits stay local until the owner asks for a push; `git status --short --branch` shows how far it is ahead of `origin/overhaul`. `git merge-base --is-ancestor overhaul-o0 overhaul` must exit `0`. Each job runs in its own worktree off `overhaul` and waits for the owner's approval before it is committed and fast-forwarded.
- **Last feature commits:** V1 Job 5, gathering completion and first-person fists (the commit after `fbf0a4c`), Job 6, Create Your Chieftain and voices (`333b115`), Job 4, Cavern Phase 3 (Bone-Tooth and his loot, `f562dfa`), Jobs 1–3 (`c126110`, `7f41d45`, `90ac30e`), the large-mount stall fixes (`51af373`, `2fb9179`) and the verifier focus fix (`d9772a2`).
- **Pre-Job 4 cleanup and refactor (Job 7a, delivered early):** `2c97a60` docs, `9bd0f19` deterministic downed combat and the verifier harness, `45da2be` PlayerController split, `93e0307` world spawners and SolidProps footprints, `d4d0607` shared cave helpers, `c3894e6` docs reconciliation, and `16dc8db` review nits. Behaviour is unchanged; the full gate is in [REFACTOR.md](REFACTOR.md#v1-refactor-before-wild-bands). Job 7a's post-Job 7 re-check remains.
- **Active work:** the [V1 queue](V1_QUEUE.md). Jobs 1–7, 7a, 7b and 11 are committed; Jobs 8 and 9 (Wild Bands core and life) are committed ([Job 8 review](reviews/JOB_8_WILD_BANDS_CORE_REVIEW.md), [Job 9 review](reviews/JOB_9_WILD_BANDS_LIFE_REVIEW.md)). Job 10 (the uniform spike) is committed with approach B, the skinned tunic overlay, as the provisional pick ([Job 10 review](reviews/JOB_10_UNIFORM_SPIKE_REVIEW.md)). Job 12 (the Peaksmen look, four village clips and band camps) is committed, with a Peaksman Chieftain through the cave suite and the look as a provisional pick for playtest Sessions 1 and 8 ([Job 12 review](reviews/JOB_12_PEAKSMEN_LOOK_REVIEW.md)). Job 13 (skin tone, face paint, starter attire on the creator and the leader's live portrait) is committed with the look as a provisional pick for playtest Session 1 ([Job 13 review](reviews/JOB_13_SKIN_FACE_PORTRAITS_REVIEW.md)). Job 14 (cavern Phase 5: room dressing, 12 new props, lights and daylight shafts in `opening_cavern_dressing.gd`) is committed with the look as a provisional pick for playtest Session 2, with Brok's voice clip delivered in Job 15 ([Job 14 review](reviews/JOB_14_CAVERN_PHASE_5_REVIEW.md)). The band crossing's frame miss matches the `d92ac9e` baseline and waits on the owner in playtest Session 8. Job **16** (overworld 6R routes and winter) is next in the queue. Jobs now run one after another without owner gates, each posting its proof in chat.
- **Job 15:** the Waking Hollow runs from Create Your Chieftain to the Campfire, with saved checkpoints, Skip and the Brok refusal branch. The local OGG plea, audio hand-off, room polish and verification are in the [Job 15 review](reviews/JOB_15_CAVERN_PHASE_6_REVIEW.md).
- **Job 15a:** the shared boss phase bar, attack warnings and specials cover regional apexes, winter alphas, the shrine guardian, Arena champions and Bone-Tooth. [Job 15a review](reviews/JOB_15A_BOSS_MECHANICS_REVIEW.md).
- **Job 15b** adds the Space roll and Alt jump by default, with an extra jump in the air and a plunging melee sweep. Combat NPCs use the same moves within valley and cavern bounds. The controls and timings are provisional for Sessions 3 and 7. [Job 15b review](reviews/JOB_15B_COMBAT_MOBILITY_REVIEW.md).
- **Job 17:** the 6R settlement and mount sample (R3) is committed, with the sample as a provisional pick for playtest Session 9. It ran in parallel with Job 15 on its own worktree branch and was cherry-picked after it. Its recipe is what R4 (Job 18) scales out ([Job 17 review](reviews/JOB_17_6R_SETTLEMENT_MOUNT_SAMPLE_REVIEW.md#the-r4-recipe)).
- **Job 16:** the 6R route and winter (R1 and R2) ran in parallel on its own worktree branch and is committed after Job 15b. The Earthroot ridge gets winter snow, Crown Peaks' winter has more contrast, and broadleaf dressing and green ground follow the seasons. Crown Peaks plays only the winter seasonal bed, and the mammoth and rhino wait on snow beside their roads. Every call is a provisional pick for playtest Session 9 ([Job 16 review](reviews/JOB_16_6R_ROUTE_WINTER_REVIEW.md)).
- **Job 24** — [Host actions](reviews/JOB_24_HOST_ACTIONS_REVIEW.md) and [leader reference audit](reviews/JOB_24_LEADER_AUDIT.md). No network activation. Run the Windows regression set and the N0 internet test before moving to the two-player slice.
- **Job 23** — [Solo two-slot harness](reviews/JOB_23_PLAYER_SLOTS_REVIEW.md). Local army ownership, Inspector and Roster transfers, optional v5 fields. No connection flow yet. Keep the N0 two-connection test open.
- **Jobs 19–20** — [Battle core](reviews/JOB_19_BATTLES_CORE_REVIEW.md) and [playable battles](reviews/JOB_20_BATTLES_PLAYABLE_REVIEW.md). Start → Custom Battle opens both armies. Chieftain fall ends the battle. The cloud branch is based on `87b6bb7`. Run both UI scales and the Windows Forward+ gates before sign-off. [Job 21](reviews/JOB_21_BATTLES_RESULTS_REVIEW.md) adds results, rematch and cap scenarios on e51e205. The owner still needs rendered timings for the cap decision.
- **Owner actions:** every playtest and approval, the [6R audit matrix](design/6R_AUDIT_MATRIX.md) Owner column included, is in the [end-of-queue playtest series](PLAYTESTS.md), played once the queue is done. Its provisional picks stand until then.

[Agent guide](../AGENTS.md) · [Verification](VERIFICATION.md) · [Refactor patterns](REFACTOR.md) · [Performance](PERFORMANCE.md)

## Ready to start

The owner can't playtest for now, so visual and feel reviews go to them as before and after captures or recorded clips, with an adult tribesman at gameplay scale in view.

### K1a: physics spike on Godot 4.8

- **Status (16 Dec):** engine chosen (Jolt); steps 1–3 done; paused on aim control. Start from the [K1a review](reviews/JOB_27_K1A_REVIEW.md): it holds the code's location, the run tools, the measurements, and the diagnosis of why the aim doesn't follow the mouse. Fix that before step 4. The bullets below are the original brief.
- **Spec:** [PHYSICAL_COMBAT.md](design/PHYSICAL_COMBAT.md), with the owner's answers of 15 and 16 Dec. Read [Stages](design/PHYSICAL_COMBAT.md#stages), [Controls](design/PHYSICAL_COMBAT.md#controls) and [Detail tiers](design/PHYSICAL_COMBAT.md#detail-tiers) first.
- **Starts after** the owner approves [Job 37](reviews/JOB_37_GODOT_48_REVIEW.md). Its 4.8 benchmarks are the cost baseline K1 measures against.
- **Build a throwaway trial behind `--k1-trial`**, at camp 0 and in a Waking Hollow room, on Godot Physics and on Jolt:
  - the fully physical Chieftain standing, walking, turning and swinging the Stone Spear and a club;
  - both arms driven on their own (LMB left, RMB right), a two-hand grip on one weapon (a closed loop through both arms) and a kick;
  - the capsule-carried walking fallback, side by side with physical walking;
  - 1 and 6 physical fighters taking hits and knockdowns.
- **Measure:** the physics tick per body, jitter and joint stretch, and bodies that blow apart.
- **Owner gate:** recorded clips with an adult tribesman in view; the owner picks the physics engine and the walking feel. No K1b work before that.
- **Review tooling:** `scripts/tools/capture_k0_clips.gd` records with run-case's `-GodotExtra @('--write-movie', '<abs path>.avi')`, and `scratch/k0-review/tools/` (untracked) turns the AVIs into labelled clips and a page. Reuse them.
- **Watch:** Godot 4.8 refuses a freed Object as a typed argument to a deferred call, and `Quaternion(from, to)` errors on a zero vector. Both caught real bugs in Job 37.

## Next actions

1. Check the checkout with `git status --short --branch` and the ancestry check above.
2. In a fresh clone, install the pre-commit hook with `.\tools\install_git_hooks.ps1` and run `& $godot --headless --editor --path . --import` before any Forward+ run.
3. Run the gate sets for the job's areas on the starting checkout before editing. [Gate sets](VERIFICATION.md#gate-sets)
4. Before each commit, run `git diff --check` and `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\check_binary_budget.ps1 -Staged`.

## Release candidates

| Build | Source | Notes |
|---|---|---|
| `TrackD-rc1` | `bff4682` | Latest packaged Windows x64 build: `Desktop/christ-fallow-releases/TrackD-rc1/`, ZIP SHA-256 `6c1fc8cbdb9a644a3263904a2f60d3a1a46552ebf4a546dbfbf1a292c05784d8`. 3/3 packaged Forward+ smoke tests passed. |
| `O18-rc1` | `6af7608` | Tactical combat release candidate. |
| `O12-rc1` | `92b0253` | First integration release candidate, built with the RC2 MinGW `lto=none` template. |

Packaging details, hashes and smoke-test flows are in the [archived handoff](archive/pre-v1/HANDOFF_O11_O18.md#o12-integration-and-release).

## Completed milestones

O0–O18 and the Post-O16 Tracks A–D are complete: Crown Ridges, GV, G3, O10, O11 Mounted Units (`20cf8d1`), O12 Integration and Release, O14 Living Tribe (`f37e0f1`), O15 Living Valley (`4736b88`), O16 Living Wilderness (`cc3619a`), O17 Opening and Feral Recruitment (`4518743`), O18 Tactical Combat (`6af7608`), Track A (`60f8135`, `ee7f4fe`, `7b4c932`), Track B (`ad0ed8d`), Track C (`bd547ff`, `7cce191`, `f6f8644`) and Track D (`4946f9a`, `bff4682`). The owner approved Crown Ridges at G2, the GV preview, O10 Candidate B at G3, O11 assets on 1 Dec 2026, and the 8 regions, Track B assets and Track D on 2 Dec 2026.

## Verified baseline

The current gameplay baseline is the Job 1–6 verification recorded in the [V1 queue](V1_QUEUE.md#delivered-jobs) and the track specs. The refactor gate on `d4d0607` had 16 cases, all green (see [REFACTOR.md](REFACTOR.md#v1-refactor-before-wild-bands)). Job 4's gate is in its [review](reviews/JOB_4_BONE_TOOTH_REVIEW.md#what-the-evidence-covers), and Job 6's in [its review](reviews/JOB_6_CREATE_YOUR_CHIEFTAIN_REVIEW.md#what-the-evidence-covers), and Job 5's in [its review](reviews/JOB_5_GATHERING_AND_FP_FISTS_REVIEW.md#what-the-evidence-covers). Known failures that reproduce on a clean checkout are listed in [Known baseline exceptions](VERIFICATION.md#known-baseline-exceptions). O10 frame budgets are in [Performance](PERFORMANCE.md#o10-w30-frame-budget).

## Continuing on another device

1. Carry the local `overhaul` history and its checkpoint tags to the new machine. The public clone below starts at the last published revision.
   ```shell
   git clone https://github.com/abharrison1995-droid/christ-fallow.git
   ```
2. Install the Godot 4.8 console build (required) and Blender 4.5 LTS (only to regenerate `.glb` assets). On Windows set `$env:GODOT_EXE` and optionally `$env:BLENDER_EXE`; on Linux or macOS export `GODOT_EXE` and `BLENDER_EXE`.
3. Populate `.godot/` with the headless import, then launch with `& $godot --path .` (PowerShell) or `"${GODOT_EXE:-godot4}" --path .` (Bash).
4. `.gitignore` excludes `.godot/`, `captures/`, `qa_out/`, `tmp/`, `notebooklm_export/`, `*.lnk` and temp and cache files. Tracked `.import` files and `assets/` travel in Git. Keep test application data and `--out-dir` captures in OS temp folders.

## Historical records

- [O11–O18 handoff](archive/pre-v1/HANDOFF_O11_O18.md): O12 release, O11 Step 3–12 checks, merge checks and the O14–O18 delivery notes.
- [Pre-V1 plans and logs](archive/pre-v1/): the overhaul plan, roadmap, O11 design, Post-Track D plan, Hollow Jaw phase logs and the O14–O18 design docs.
- [O0–O10 handoff](archive/HANDOFF_PRE_O11.md), [closed overhaul phases](archive/OVERHAUL_O0_O10.md) and [historical performance](archive/PERFORMANCE_PRE_O11.md).
