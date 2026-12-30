# Shield activation and hand grip fit — Big Steve
30 December 2026. Parent f369ebf2070f1181d9020672628f2f27501655b9.
Isolated candidate only; no live branch or save changes.

## Cause and correction
The reviewed wood, bone and hide shields were baked single meshes without
the legacy separate Grip node. Their existing leather grasp was narrow and
too close to the board, and the old fallback estimated its centre rather
than reading an authored marker. The three exact approved source hashes are
recorded in scripts/entities/shield_grip_activation.json. Only rear bail
support and leather wrap geometry is changed by the deterministic generator
tools/assets/activation/refit_shield_grips.py. It widens the wrapped grasp to
0.21m in model space, provides rear clearance and an empty marker aligned to
the horizontal handle. Original approved source GLBs, index topology,
materials and front-facing vertices are unchanged.
New derivative totals: wood 2238, bone 2300, buckler 2196 triangles.

Default (no review flag) first-person, third-person dynamic loadouts and
static role kits route exactly these three shield IDs through ShieldArt.
Rollback: --legacy-shield-art. Missing resource falls back to original.
The physical combat solver, shield extents, equipment stats, IDs and hand
mesh are unchanged. The existing legacy fit behavior is preserved for the
old meshes. New static kit marker traversal uses local transforms before
tree entry, avoiding errors when kits assemble before entering the scene.

## Actual in-game fit, not merely imported assets
Live campaign combat lane on main PC, 960x540, Godot 4.8 Vulkan Forward+,
RTX 3060 Ti, fixed 60 simulation, disposable application data.
All three IDs in rest, active guard, recovery and third-person; exact
rendered source path, actual grip marker, hand span and alignment checked.
Candidate palm-to-marker error at most 0.018 mm; palm mesh projection clears
the measured board rear-plane proxy by 10.85–17.60 mm. This is a clearance
proxy and not a guarantee against every vertex intersection in every pose.
Third-person purchase error <0.032 mm. Existing hand mesh preserved; a
broader articulated-finger/arm and weapon-grip overhaul is separate.
Matched screenshots show legacy and refitted purchase from rear observer
and actual active guard; no claim of unrelated weapon activation.

Physical K1i: 77/77, including arrows and javelins sticking to the raised
shield for zero damage and two shield impulses. The full opening verifier
367/367 includes the shield loan, tutorial card, lion pounce reduced to 2
of 12 damage, Ash Horn raising and bashing with his shield, checkpoint,
Continue and Skip. The unmodified original P2 verifier confirms the
wood shield's curled fingers and steady shields during thrust in both
views; its two non-shield unarmed jab failures are separately compared
against a matched rollback. Do not tune fists or physical behavior merely
to hide those unrelated results.

## Final matched results
- Candidate shield fit: 84/84, rollback: 60/60.
- K1i combat: 77/77; full opening: 367/367. All four exit 0,
  no stderr (588 clean checks).
- Original P2: 71/73 on candidate and identically 71/73 with legacy shield
  rollback. Both failures are the same FP left/right direct 90 px unarmed
  jab checks (vertical deviation .042328m exceeds .04m); the complete
  logged FP trajectories are identical between modes. Both view-specific
  steady shield and FP curled-finger checks pass. No new regression found.
  Preserve this known failure for the later combat-feel work.
- Current verdict: GO for this three-shield visual activation inside the
  isolated candidate. No production promotion. Human handling review and
  wider equipped/armoured hand poses remain for later playtest.
