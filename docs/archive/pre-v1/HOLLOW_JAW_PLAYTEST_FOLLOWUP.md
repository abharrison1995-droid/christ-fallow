# Hollow Jaw playtest follow-up

## Scope and starting point

This plan follows the Shrine Cavern playtest. The owner reported swapped-looking hands between camera views, a spare shaft appearing beside the shield outdoors, awkward right-mouse camera movement, and rough torch grips, attacks, cave art, and wildlife.

Use the approved cave route, chamber scale, and overworld entrance location as the layout baseline. The camera playtest exposed a gap between the cave mouth and the terrain. The exterior entrances also need larger silhouettes and more surrounding rock and environmental dressing. Player controls and hand presentation apply above and below ground. The wildlife rebuild covers the Hollow Jaw bear, cave lion, hyena, bat, and salamander. The brown bear silhouette is a useful reference from the earlier review. The opening tutorial cavern remains a separate design task. [Approved layout and tutorial notes](POST_TRACK_D_PLAN.md#83-approved-hollow-jaw-interior-redesign)

| Phase | Deliverable | Checkpoint |
| --- | --- | --- |
| 0 | Repeatable playtest saves and comparison captures | The reported loadouts and inputs are reproducible |
| 1 | Consistent hands, a refitted torch, and a clean throw | Spear and shield outdoors, then spear and torch inside |
| 2 | Direct mouse look and predictable cursor handoff | Walk, fight, use a panel, and resume in both views |
| 3 | A tuned spear, shield, and torch combat pass and a grounded cave threshold | **Owner playtest A** covers combat and walking through the entrance in both views |
| 4 | A Hollow Jaw entrance landmark, a shrine art sample, and a rebuilt bear encounter | **Owner playtest B** covers entrance, cave art, and wildlife direction |
| 5 | Finished cave dressing and the rest of the wildlife roster | Walk and fight through the entire expedition |
| 6 | Verified build and a repeatable end-to-end save | **Owner playtest C** for the full expedition |

## Phase 0 — Reproduce the playtest

- Checkpoint the current work locally. Prepare isolated saves at the overworld mouth with a stone spear and wood shield, and at the shrine approach with the torch equipped and the guardian alive.
- Capture the same idle stance from behind, from the front, and in first person. Inspect the actual bone attachments and follow the same equipment through entry, exit, and reload. The code already gives the world rig right- and left-hand attachments. The third-person reversal still needs a rig-and-pose check. The spare javelin is separately mounted on the first-person left arm when a throwing weapon is equipped.
- Record one pass each of attack, guard, throw, camera movement, and cursor handoff with the existing controls. Keep the saves, captures, and commands together for later comparisons.

## Phase 1 — Hands, torch, and throw

- Use the same anatomical assignment in both views. The right hand holds the spear. The left holds the shield outside and the loaned torch inside. Check imported bone orientation, posed wrists, and weapon transforms before adjusting the camera model.
- Give the javelin a distinct right-hand throw pose. It appears only for the throw and clears on release or cancellation. The spear returns to its ready pose and the left-hand item stays in its grip. The equipped bow and paired dirks keep their own two-hand poses.
- Refit the torch handle to the fist in both rigs. Check grip, flame clearance, light position, and silhouette in idle, walking, crouch, guard, attack, and throw. Turn the torch off to verify the handle still reads clearly.
- **Acceptance** — Capture the same loadout from both angles and both views. Run idle → throw → gear swap → cave entry → torch toggle → cave exit → save/reload. Each hand shows at most one readable item throughout and the shield returns on exit. [World rig](../../../scripts/entities/crag_born_trial.gd) · [Viewmodel](../../../scripts/entities/first_person_viewmodel.gd)

## Phase 2 — Camera and input

- First person uses direct mouse look during world play. Third person starts with the settlement cursor. Press J to toggle combat look or release the cursor in either view. Confirm the binding and default during the controls playtest.
- Release the cursor for menus, the map, build placement, and pause. Resume the appropriate view when returning to the world and test window focus loss. Keep guard and throw on their current bindings for this pass. Give bow cancellation an explicit input path.
- Check sensitivity, pitch limits, zoom, and wall clearance. Keep camera motion independent of attack gestures, with attack direction committed at a defined point in the swing.
- **Acceptance** — Look and strafe without holding right mouse, switch POV beside a rock face, open and close the map mid-aim, and return to settlement selection and build placement without an unexpected attack or stuck cursor. [Player input](../../../scripts/entities/player_controller.gd) · [Camera](../../../scripts/entities/player_camera_rig.gd)

## Phase 3 — Combat feel

- Build a complete spear-and-shield sequence first. Tune idle, windup, commit, impact, and recovery. Use the same contact timing in both camera views. Apply the same spear timing with the torch equipped and fit the left arm around that motion.
- Capture a hit, a miss, a guarded strike, a javelin release, and a repeated attack sequence. Check close range, strafing, and fights near walls. Confirm guard direction and stamina are readable, swings respect rock and target reach, and knockback stays in the cave. Check bow draw and cancel and club combat for regressions.
- Fix the gap below the Hollow Jaw mouth before the combat playtest. Fit the visible base and the walkable threshold to the terrain at the left edge, center, and right edge. Check flat ground, uphill and downhill approaches, and cross-slopes. Walk in and retreat in both views. The approach and threshold must meet continuously, with no floating edges, unintended step or jump, or collision snag. Check that the exterior return spot is grounded and clear.
- **Review checkpoint (uncommitted)** — The spear thrust now runs windup, commit, contact at phase 0.20–0.62 (peak 0.40) and recovery, with the third-person clip retimed so its strike lands on the shared peak. Hits hold for 55 ms, guarded and rock impacts recoil the spear or the guarding arm, and rock between the chieftain and the target stops the swing. Cave knockback stays inside a valid chamber. Cave mouths now take their footprint from the terrain: buried rock bases, an opening below the threshold, a floor apron on the walking surface, ground-reaching colliders, and a lintel that keeps head room over the lane. [Mouth builder](../../../scripts/systems/world_sites.gd) · [Spear timing](../../../scripts/entities/chieftain_combat.gd) · [Threshold verifier](../../../scripts/tools/verify_cave_threshold.gd)
- **Owner playtest A** — Start with the outdoor spear-and-shield save, fight in both views, then enter and repeat with the torch. Bring paired captures and the exact controls. Use owner feedback on sensitivity, grip, and attack feel to settle the control defaults before the art sample is evaluated.

## Phase 4 — Art and wildlife sample

- Bring a short asset shortlist to review. Show one fractured Splitstone wall and floor junction, the painted shrine face, the open and sealed return arch, and the guardian at player height. Identify which approved lamps, pigments, and dressing are carried forward and which meshes or materials are newly authored. Use the existing Blender and GLB pipeline.
- Build one exterior landmark sample at Hollow Jaw. Use larger, fractured rock shoulders and boulder clusters to widen and raise the visible silhouette. Add smaller scree and region-appropriate environmental props around the approach. Keep the entrance recognizable from along the trail, with a clear walking lane, readable mouth, and grounded rock bases. Review the view from the approach and at the threshold.
- Finish the sample in Shrine Cavern. Check painted markings, fractured strata, wet patches, light falloff, and cave silhouette with the torch lit and out. Fit collision to the visible stone and keep the combat lanes readable.
- Rebuild the bear encounter on the Phase 3 timing. Show idle, a grounded walk, a clear windup, swipe contact, recovery, and the death pose. Test circling, dodging, guarding, ranged contact, the offering, and the lit shortcut.
- **Review checkpoint (uncommitted)** — Hollow Jaw now has a fractured crag crown, two leaning shoulders, approach boulders, scree, wind turf and pines. Each is fitted to the ground beneath it and kept clear of the lane, the opening and the return spot. Shrine Cavern adds fractured strata on six walls, two painted panels and three seep pools, each fitted to the measured wall. Colliders sit within 0.3 m of the visible stone. The guardian's swipe now has a rear-up windup that tracks the chieftain, a committed line, contact across frames 18–21 with a 55 ms hit-stop, and a recovery. New flinch and death clips hold their pose. The first-person torch now lights the chamber like the world torch. [Asset shortlist](HOLLOW_JAW_PHASE4_SHORTLIST.md) · [Shrine encounter verifier](../../../scripts/tools/verify_shrine_encounter.gd)
- **Owner playtest B** — Start at the shrine approach. Walk it lit and unlit, circle the guardian in both views, win, and use the shortcut. Bring chamber captures and a player-height wildlife pose sheet so the owner can review materials, silhouette, and motion before rollout.

## Phase 5 — Full cave rollout

- Roll the approved exterior dressing out to the other cave entrances. Fit the rocks and threshold to each site and repeat entry and retreat on representative slopes.
- Apply the approved stone, lighting, and prop treatment to the entrance descent, Bone Hall and its alcove, the flood passage, and the Alpha Den. Fit each room around its encounter, both banks and water routes, and the optional squeeze.
- Rebuild the cave lion, hyena, bat, and salamander. Give each a recognizable silhouette and a rig and motion suited to its role. Check ground contact on the quadrupeds, bat flight clearance and the torch ward, and the salamander’s non-hostile motion by the water. Give each attack a recognizable tell, a contact frame, and a recovery. Use an encounter sheet to review roles and placements before dressing all spawns.
- **Acceptance** — Enter from the existing mouth, retreat from each encounter, cross the ford and shelf under their applicable water states, and complete the shrine route. Check sightlines, animal clearance, hit shapes, and frame timing from player height. Confirm the Deep Dweller path and its peaceful interaction remain walkable.
- **Review checkpoint (uncommitted)** — Hollow Bark, Stonehand and High Throat now use terrain-fitted rock, a full-width dark opening and camera-only rock hulls alongside the approved Hollow Jaw canyon landmark. Inside Hollow Jaw, Splitstone walls, painted panels, seep pools and lamps mark the descent, Bone Hall and its alcove, both flood banks and the Alpha Den. The lion, hyena and bat use committed attacks with contact windows and recovery. The salamander stays peaceful at the ford. [Asset list and capture instructions](HOLLOW_JAW_PHASE5_ASSETS.md) · [Encounter sheet](HOLLOW_JAW_PHASE5_ENCOUNTERS.md)

## Phase 6 — Integration and sign-off

- Run the Godot 4.3 headless import before the Forward+ cases. Run one Vulkan process at a time using the repository’s Windows wrapper. Cover cave expedition, first-person POV, chieftain and tactical combat, equipment, mounted units, campaign save, and GLB assets. Review each exit code, pass marker, and error log. [Verification instructions](../../../AGENTS.md#verification-on-windows)
- Verify warm and cold v5 loads inside the cave and outside after retreat. Check that defeat, offering, Chronicle, and shortcut flags survive. Include import sidecars and measure the asset delta against the 200 MiB limit. Keep the evidence and test saves in scratch.
- **Owner playtest C** — Deliver a clean launcher at the original mouth and a second checkpoint near the final fight, with comparison captures, known issues, and verification results. The owner can review the full expedition or go straight to the guardian.
- **Review checkpoint (uncommitted)** — All 13 Forward+ suites pass after a clean headless import, with no failures or script errors in either log. The chieftain combat suite still logs the known Vulkan buffer diagnostics. The new [Cave persistence](../../../scripts/tools/verify_cave_persistence.gd) suite plays a real expedition, then checks that the guardian defeat, offering, Chronicle entries and open shortcut survive warm and cold loads, both inside the cave and outside after retreat, and that no reward repeats. The O9 building review verifier works again. `assets/` is 181.39 MiB, +10.08 MiB for the cave work, with 0 files over 25 MB and every `.import` sidecar tracked. Owner playtest C gives one launcher at the original mouth and another at the Shrine approach, with Phase 5 before-and-after captures, fresh Phase 6 captures, known issues and the verification record. Both checkpoints were confirmed by a cold Continue.
