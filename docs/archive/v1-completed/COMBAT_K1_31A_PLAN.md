# Combat plan after K1i and Job 31A (19 Dec 2026)

This plan combines a review of the combat work so far (Job 27 K1a–K1i and Job 31A) with every follow-up still open. It is written for the agent who takes over. Work through the phases in order. Each phase stops for the owner's approval before it is committed, as every K1 stage did.

## Starting state

- **Branch.** Local `overhaul`, 11 commits ahead of origin and unpushed. K1 runs from `847e305` (K1b) to `1e1a4fa` (K1i). Every stage is approved; K1f only partly, with its first-person arm work moved to Job 31.
- **Job 31A is approved and committed** at `489f957` (19 Dec, by the Codex agent). [JOB_31A_REVIEW.md](JOB_31A_REVIEW.md) records it. The long spears (Crafted Flint and Dino Tooth) now hold one shaft with both hands from rest through recovery, with palms down.
- **Read first:** [PHYSICAL_COMBAT.md](../design/PHYSICAL_COMBAT.md) (status, stages, checks, K1h follow-ups, helmet follow-up), the K1d–K1i reviews in this folder, the 31A review, and [VERIFICATION.md](../VERIFICATION.md).
- **Rules** from AGENTS.md:
  - Run one Godot process at a time, through `%TEMP%\cfo10w30\run-case.ps1`.
  - Preserve each file's LF or CRLF. Git Bash `sed -i` strips CRLF.
  - Commit with `git -c user.name=Claude -c user.email=claude@localhost commit`, ending the message with the Co-Authored-By line.
  - Stage only your own files, by path. `docs/design/worldbuilding/` and `scratch/` are never committed.
  - Before committing, run `git diff --check` and `tools/check_binary_budget.ps1 -Staged`.
  - Push only when the owner asks.

## Findings

### Across K1

1. **Three gate suites broke during K1, and no stage review ran them.** On `1e1a4fa` the Job 31A agent saw these failures, identical with and without 31A:
   - `verify_cave_threshold`: 20 of 194 checks fail (retreats and turns on cave approaches).
   - `verify_shrine_encounter`: 4 of 45 fail (three approach checks and the guarded swipe).
   - `verify_downed_combat`: 1 of 30 fails (an aimed thrust that should finish an enemy and award XP).

   VERIFICATION.md lists all three in the combat and cave gate sets, but PHYSICAL_COMBAT.md's "existing gates on every stage" leaves them out. The likeliest cause is how the physical Chieftain's strikes and body reach enemy, boss and approach logic (K1d–K1f), but no one has tested that guess.
2. **Frame time has grown at every stage.** From K1d on, each stage missed the cost rule, and the owner accepted each miss "for now". Medians of three runs of `benchmark_campaign_frames.gd --scenario=custom-caps`:

   | Points | Measure | Job 37 | After K1i |
   |---:|---|---:|---:|
   | 600 | Wall median | 14.0 ms | 17.1 ms |
   | 1,500 | Physics median | 7.68 ms | 8.20 ms |
   | 1,500 | Wall median | 26.1 ms | 36.2 ms |
   | 1,500 | Wall p95 | 40.1 ms | 64.2 ms |
   | 3,000 | Wall median | 21.2 ms | 30.5 ms |

   Physics grew far less than wall time, so most of the cost is outside the physics step, and no review isolated where. The benchmark also runs in spectator mode, so it never exercises the local Chieftain body or the first-person viewmodel.
3. **A10 get-up clips are still owed.** Every knockdown since K1d stands up with a provisional reversed fall. `verify_glb_assets --require-gameplay-rig` fails its two A10 checks.
4. **Open owner follow-ups:**
   - the Bone Helm and Obsidian Helm art (K1g);
   - new weapon models so families and tiers read apart, including a real cutting edge on cleavers, which still use the shared maul model (K1h);
   - the knife tip entering the wielder on the left cut (K1h);
   - the Weapon Bench redesign, with previews and resource icons (K1h).

### Job 31A code review (updated for the committed `489f957`)

5. **Cave-wall clearing covers only the Stone Spear frame.** `first_person_viewmodel.gd` `clear_cave_wall()` returns early unless the frame is `STONE_SPEAR`. That leaves out:
   - the longest weapons, Great Spear (2.28 m) and Dino Tooth Spear (2.42 m), which use the `GREAT_SPEAR` frame and which 31A now holds two-handed at rest;
   - every club, cleaver and knife.

   In first person in the Waking Hollow, those weapons can show through rock while the physical weapon stops at it. Extend the clearing to every frame that `WeaponPose` handles, using each frame's point (`GREAT_POINT` already exists), and add a wall take for a long spear and a club to `--movie-31a`.
6. **Third-person arm recovery doesn't know about every action that takes the arms.** `CragBornTrial.recover_melee_arms()` is cancelled by mounting, airborne, knockdown, stagger, held shots, the javelin and the dash. It isn't cancelled by Q/E grabs, the kick, the blessing (with Faith on) or gathering swings. Check that none of these runs inside the 0.28 s blend window and fights it, and add any that do to the cancel list.
7. **`_fit_handle` copies imported weapon meshes.** For the first-person copy only, it rebuilds them with handles narrowed across their width. It doesn't correct normals for the uneven scale, and it drops each surface's LODs, format flags and blend shapes. The review already admits it "can also narrow the head". This is acceptable for now. It goes away when the new weapon models (phase 4) ship with handles that fit the hand.
8. **Unexplained early hits.** The first full spear capture (`j31a-spears1`) recorded early hits and later HP changes in both Animal-Tooth takes. A fresh run with that weapon first didn't reproduce them, and the review says the cause is unconfirmed. Hits that land when the player didn't mean to strike are a combat bug, not a visual one. Reproduce it: run the full `--only=spears` sequence several times with per-frame hit logging (attacker arm state, weapon tip and the struck part). The weapon order matters, so look for state carried over from the previous weapon, such as the stroke, `world_ready`, grip slide or the cave stop memory.
   - **Cave recovery still jumps.** On wall recovery the wrist moves up to 6.08 cm in one frame, against about 3 cm everywhere else.
   - The `verify_opening_cavern.gd` change only loosens the timing on the objective banner; it isn't arm work. It went in with the 31A commit.
   - *(Fixed in `489f957`: the header comment in `first_person_weapon_pose.gd`.)*
9. **Verification gaps in 31A.** After the final spear changes, only three suites were rerun: POV (179), the spear capture (72) and the full physical combat run (68). The Chieftain combat suite, held melee, Opening Cavern, Custom Battles and the rest last ran on earlier 31A states. 31A also has no frame-time measurement, and the cap benchmark couldn't show it anyway (finding 2). The three broken suites and the A10 asset check are still listed as outstanding.

Findings 5 and 6 are still open in `489f957`.

## Phase 1: Job 31A residuals

31A is approved and committed. This phase closes what it left open, as one small follow-up commit.

1. Fix finding 5 (cave-wall clearing for every weapon frame) and finding 6 (recovery cancelled by grabs, the kick, the blessing and gathering swings, wherever they overlap).
2. Chase finding 8's early hits until you have a reproduction or a stated cause. If you find it, fix it and add a check. If 20 full runs don't reproduce it, record that and add the hit log to the review, so the next sighting can be diagnosed.
3. Reduce the 6.08 cm wrist jump on cave recovery if the fix is small.
4. Run the gate set for controller, combat and caves on the result:
   - `verify_first_person_pov --skinned-tribesman-trial`, `verify_physical_combat` (plain and `--movie-31a --only=spears` without movie output), `verify_chieftain_combat`, `verify_held_melee` (camp and `--cave`);
   - `verify_opening_cavern`, `verify_cave_expedition`, `verify_player_gathering`, `verify_boss_mechanics`, `verify_custom_battles` (plain and `--large-ui`), `verify_world_prompts`.

   The three suites in finding 1 may fail only with the same counts as on `1e1a4fa`.
5. Record wall captures (a long spear and a club in first person at the Waking Hollow wall) and add a short addendum to the 31A review. Then stop for approval, and commit as "Job 31A follow-up: …".

## Phase 2: fix the three broken suites

1. Find the stage that broke each suite. Make throwaway exports with `git archive <commit>` into `%TEMP%`, and copy in the main checkout's `.godot` folder, as K1c's benchmark did. Run each suite on `847e305`, then halve the range down to the first failing stage among `f5637a2`, `da4a867`, `132bcf9`, `db6465c`, `097f0ce`, `05a18f5` and `1e1a4fa`. Delete the exports afterwards.
2. Read the failing checks against that stage's diff. Fix the game, not the test. Change a verifier only where it encodes behaviour the owner has since replaced. For example, the automatic swing is gone, so a test that waits for one must use the held strike instead. Record any such change in the review.
3. Add `verify_cave_threshold`, `verify_shrine_encounter`, `verify_downed_combat`, `verify_tactical_combat` and `verify_combat_mobility` to "existing gates on every stage" in PHYSICAL_COMBAT.md, so later stages can't break them silently.
4. **Done when** all three suites pass on the fixed tree and the full phase 1 gate set still passes. Write a short review (`docs/reviews/JOB_27_K1_REGRESSIONS.md`) and stop for approval.

## Phase 2b: K1j, physical arm drive (the owner's priority)

On 19 Dec the owner said fists and weapons still lack Half Sword-style physical attacks, and that earlier combat agents lost this thread. The goal, the diagnosis and the acceptance tests are in [the Combat north star](../design/PHYSICAL_COMBAT.md#combat-north-star-half-sword-style-physical-attacks-owner-19-dec). Read it first.

1. **Fists first, behind a switch** (like K0's comparison), with the old drive kept for comparison.
   - The mouse moves a hand target through a large reach space around the shoulder.
   - The hand chases it as a physics body on Jolt motors, with a force limit from strength, stamina and level and no braking.
   - The chest twists and leans toward the hand, and walking forward adds speed.
2. Hits use the real hand speed at contact through the existing strength bands, armour and knockdown rules.
3. Add the north-star acceptance tests to `verify_physical_combat` (for example `--k1j-only`).
4. Record matched old-and-new clips (a jab, a hook, a flung cross, a slow guard, a step-in punch) with an adult tribesman at gameplay scale. Give the owner a launcher to play it, like `tools/play_k0.ps1`. Stop for the owner's verdict on feel.
5. After a go: move the spears and clubs onto the same drive. The held weapon becomes a physics body in the hand, and mass and length set lag and follow-through. Then the knives, cleavers and the thrust. Check the 31A first-person hands still match the physical hand and weapon.
6. Phase 3's frame-time work should measure K1j as well. The extra bodies are on the Chieftain only.

## Phase 3: frame time

1. **Owner decision first:** either the goal is to get back inside Job 37's limits (physics median +0.5 ms, wall median and p95 within its spread), or the owner sets a new combat budget, for example a 1,500-point battle at a stated wall median and p95. Agree the target before cutting anything.
2. **Find where the time goes.** On the current tree, run `custom-caps` with Godot's profiler or timing probes, split into physics step, script `_physics_process` and `_process` by system, and rendering. Measure the same scenario on `847e305` for comparison. Also add a scenario with the local Chieftain fighting on foot in first person, since spectator mode hides the K1e body and the viewmodel.
3. Rank what costs the most, then cut it, measuring each cut. Some candidates to measure, not conclusions:
   - Tier A bodies and the staggered PD;
   - NPC duel AI and swing sweeps each frame;
   - posed-skin contact normals and per-contact armour copies (K1g, K1h);
   - projectile ray stepping and embedding (K1i);
   - pose capture and write-back;
   - extra draw calls from the new weapon and arm geometry.
4. Keep combat behaviour identical: the K1 checks and the phase 1 gates must still pass. Run the benchmark interleaved, before and after three times each (template: `scratch/k1-tools/k1c-bench-ab.ps1`), because batches drift by more than 0.3 ms.
5. **Done when** the agreed target is met. Write a review with before and after tables per stage, and stop for approval.

## Phase 4: weapon models and the left knife cut

1. Write an asset brief, or follow the asset pipeline, for distinct models of the V1 ladder: crude, flint-tipped, crafted flint, animal-tooth and dino-tooth spears; crude, wooden, stone, bone and barbed bone clubs; the knives; the cleavers with a readable edge; and the javelins on the spear tiers. Each must read at gameplay distance, with handle girth sized for the 31A hands so `_fit_handle` can be retired. Check the triangle cost of each weapon in the brief.
2. Update `weapon_geometry.gd` frames (tip, edge, grip, head) from the new meshes. The visible tip, edge and grip must match physical contact in both views.
3. **The left knife cut.** Rework the grip and wrist path through windup, contact and recovery. Compare both hands from the front, the side and in first person, including the longest knife. The tip must clear the body, and the visible blade must still land where damage registers.
4. Record review captures with an adult tribesman at gameplay scale, and stop for approval.

## Phase 5: the Weapon Bench

1. Redesign the bench drawer (`ui/drawers/build_drawer.gd` or the crafting section that owns it):
   - a weapon preview, using the live portrait or render approach;
   - a resource icon beside each required amount;
   - recipes grouped by family and tier;
   - clear can't-afford and locked states;
   - a direct path from crafting to equipping.
2. Review at both UI scales with all twenty recipes unlocked, including shortages and locked recipes. Follow the action from button and hotkey through state and HUD, as AGENTS.md requires.
3. Gates: `verify_campaign_ui --large-ui`, `verify_equipment_system` and the K1h ladder checks (`verify_physical_combat --k1h-only`). Stop for approval.

## Phase 6: helmet art

Rework the Bone Helm and Obsidian Helm so each is recognisable by silhouette at gameplay distance, using the Hide Hood as the tier-one reference. Show front, profile and rear views on the same adult wearer before and after. Keep the K1g armour coverage and glancing checks passing (`--movie-k1g` matched helmet strikes). Stop for approval.

## Phase 7: A10 get-up clips

This is a side job for the asset agent, briefed in `ASSET_BRIEFS_15_DEC.md` § A10. Once the owner approves the GLB:
1. Run `extract_village_clips.gd --set=getup --source=<approved GLB>`.
2. Confirm that recovery picks `GetUpFaceUp` and `GetUpFaceDown` with no code change.
3. Re-record `--movie-k1d`, then pass `verify_glb_assets --require-gameplay-rig` and the K1d checks.
4. Remove the "provisional get-up" notes from the K1d–K1i reviews' status lines and PHYSICAL_COMBAT.md.

## After the plan

Update PHYSICAL_COMBAT.md's status line, the Job 27 and Job 31 rows in V1_QUEUE.md and SOLO_V1_ROADMAP.md, and HANDOFF.md, so they say what is done. The phases are independent after phase 2. Phases 4, 6 and 7 are mostly art, so the owner can reorder them. Job 38 (audio) still comes last and needs the K1 sounds listed in its row.
