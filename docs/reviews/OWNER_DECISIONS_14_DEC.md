# Owner decisions · 14 Dec 2026

Six decisions block the rest of the solo V1 queue. Each one can be made from this page without playing. Playtest-only gates are listed at the end and are not repeated here.

All in-game images are Windows Forward+ captures from `overhaul` at `eda32a1`. The scratch capture script is `scratch/owner_review_captures.gd`.

## Owner answers (14 Dec)

1. **B:** fix the Place button style, the Large-scale category cutoff and the description contrast, then go on to Title, Create Your Chieftain and the HUD.
2. **Look yes, rollout iii:** budget versions at ≤ 2,200 triangles first, with skin matched to the Creator and Fen-Tidal swatches. Keep Job 15b's clips.
3. **Own species** in Siltfen Marsh. It appears on the route only behind a QA flag, for the frame-time benchmark. Ask for ≤ 3,000 triangles.
4. **Keep** the Wild Banks and Stone Divide colours.
5. **Reedwater only.** Fallow Field waits.
6. **Keep** 600 / 3,000 / 30 until desktop timings exist.

The asset requests are in [Asset briefs, 14 Dec](../design/ASSET_BRIEFS_14_DEC.md).

## Quick answer sheet

Reply with one line per decision, for example `1 B: fix the Place button` or `3 own species, ask for ≤3,000`.

| # | Decision | Options | My recommendation |
|---|---|---|---|
| 1 | Build menu look (Job 36) | A approve · B approve with changes · C rework Build first | **B**: approve, with the Place button and the Large list fixed in the next pass |
| 2 | EmberChief and Brine (Job 32) | Look: yes or no. Rollout: i pilot only · ii roll out now · iii budget versions first. Jump and roll clips: keep or swap | **Yes, iii, keep**. The Chieftain alone may use the heavy mesh now if you're happy with that |
| 3 | Glassfin (Job 33) | Own species, or a variant of the existing Stegosaurus. Mesh: accept as is, or ask for a reduction | **Own species**, territorial, in Siltfen Marsh, **ask for ≤ 3,000 triangles** |
| 4 | Wild Banks and Stone Divide colours | Keep · revert named pieces | **Keep**, unless the greener ridge grass bothers you |
| 5 | Pack step 5 (Reedwater, Fallow Field) | Start both · Reedwater only · wait | **Reedwater only**; the Fallow Field creatures follow Glassfin's answer |
| 6 | Custom Battle caps | Keep 600 / 3,000 / 30 · lower to 20 warriors a side | **Keep** until desktop timings exist |

## 1 · Build menu, Ochre & Bone (Job 36)

**What you're deciding:** whether the Build menu's new look is right, so the same Theme can go onto Title, Create Your Chieftain and the HUD.

![Build menu](owner-decisions/build-menu.jpg)

The four images are:
- **Top left:** Normal scale, short of stone.
- **Top right:** Large scale, short of stone.
- **Bottom left:** Normal scale, affordable.
- **Bottom right:** closed, showing the HUD the rest of the job will restyle.

**What works:**
- `B` and the HUD button both open the menu, and Esc closes it.
- The 3D preview is large, and a disabled Place button shows the exact shortage ("Short: 2 Stone (4/6)").
- `verify_build_focus` passes at 1280×720 and 1920×810, at both scales.
- Custom Battle, the POV toggle and both UI scales are untouched.

**What I'd change:**
- **Place button:** in the affordable state it becomes a long red brush stroke. Every other button in the panel is a thin outlined box, so it reads as a different UI. Either commit to the brush stroke for every primary action, or use the ochre outline with a fill.
- **Large scale:** the category list cuts off at "Craft & Ritual". It scrolls, but a half-visible heading looks broken.
- **Description and cost:** the text under the preview is small and low-contrast against the dark panel.

**If you approve:** I restyle Title, then Create Your Chieftain, then the HUD, one at a time, with captures of each at both scales.

## 2 · EmberChief and Brine (Job 32)

**What you're deciding:**
1. Whether the new Chieftain and Fen-Tidal recruit bodies look right.
2. How far they go.
3. Which jump and roll clips to keep.

![EmberChief and Brine before and after](owner-decisions/pilot-before-after.jpg)

The left column is the current Crag-Born Broad Chieftain and Fen-Tidal Twin Knots recruit. The right column is the same campaign with `--ember-brine`. The rows are full body, face and three-quarter.

**What the pilot does:** it swaps only the mesh. The rig, the gameplay clips, the gear, the tribal uniform and the Creator's skin and face paint all stay on the live systems. `verify_ember_brine` passes the Creator look, a uniform change, save and cold load.

**What I see:**
- **Faces:** far more readable at gameplay distance, with eyes, brows, a beard and face paint. Brine's fin crest says Fen-Tidal at a glance.
- **Skin:** the Creator's *dark* skin tone comes out lighter and redder on EmberChief than on the current body. Brine is teal where today's Fen-Tidal are green. Tell me whether either is intended; otherwise I'll match them to the Creator swatches.
- **Weight:** EmberChief is 4,442 triangles and Brine is 5,052. The lineage body budget is ≤ 2,200, and today's bodies are 1,894 and 1,906. Rolling both out to every villager and warrior roughly multiplies character geometry by 2.5. Battle frames are CPU-bound today (GPU 8–11 ms), so this probably costs less than it sounds, but it hasn't been measured at 50 fighters.

**Your choices:**
- **Look:** yes or no. If no, say what to change.
- **Rollout:**
  - **i. Pilot only:** it stays behind the flag.
  - **ii. Roll out now:** EmberChief becomes the Crag-Born Broad Chieftain body and Brine the Fen-Tidal Twin Knots body, at today's triangle counts.
  - **iii. Budget versions first (recommended):** the asset agent cuts both to ≤ 2,200, then they roll out. A single Chieftain could use the heavy mesh now as an exception; that's your call.
- **Jump, double jump and roll:** EmberChief ships its own clips. The pilot keeps Job 15b's, which the combat mobility timing is tuned to. I recommend **keep 15b's**.

**Knock-on:** Job 34's CarryBundle, SetBundleDown and CampfireSit clips are made for this rig, so they follow your rollout answer.

## 3 · Glassfin (Job 33)

**What you're deciding:**
1. What Glassfin *is* in the game.
2. Whether its mesh is accepted as delivered.

![Glassfin at true scale](owner-decisions/glassfin-scale.jpg)

The scene, left to right, is the in-game Mossplate Stegosaurus, an adult Crag-Born, a Slateback Boar and Glassfin. The game places regional wildlife at its authored size, so this is how big each would be. The top row is Idle and TailSweep at first contact; the bottom row is Threat and Stomp at forepad plant.

**What the pack gives:**
- 8 named clips: Idle, Walk, Run, Threat, TailSweep, Stomp, Hit and Death.
- Ten hurt volumes and a body proxy.
- Measured contact windows: TailSweep 0.692–1.004 s and Stomp 0.733–0.804 s.
- All 24 checksums pass.
- It ships no AI, damage or spawn code. That's Job 33's work.

**What I found:**
- **"Sunscute variant" doesn't map onto anything in the game.** Sunscute came from the old Integration Pack and was never added. Glassfin is a stegosaur, and the game already has the **Mossplate Stegosaurus** (a passive grazer in Sunbough Forest, with its own TailSweep). So the real choice is between its own species and a variant of the game's Stegosaurus.
- **Size:** about 7 m nose to tail, roughly 1.7× the Mossplate. It dwarfs the tribesman.
- **Weight:** 4,708 triangles. The budgets are ≤ 1,600 for regular wildlife and ≤ 3,000 for apex creatures, and the Mossplate is 1,352.
- **Look:** violet hide with teal crystal plates. It doesn't resemble anything else in the game, which suits a named encounter more than a common animal.

**Your choices:**
- **What it is:**
  - **Own species (recommended):** "Glassfin", territorial, at home in Siltfen Marsh (the Fen pack's region), with its own stats and the two measured attacks. It's a one-off encounter beast, not a herd animal.
  - **Stegosaurus variant:** a fourth plate colour alongside Mossplate, Rustplate and Slateplate, sharing their grazer rules. Its size and Stomp would still need their own numbers, so this saves little.
- **Mesh:**
  - Accept 4,708 as an exception.
  - **Ask the asset agent for ≤ 3,000 (recommended).** That's the apex allowance, and the size justifies it.
- **Where Job 33's test encounter goes:**
  - The spec said "on the route", but the Job 30 route is the Day 1 valley, and a 7 m creature there would be the biggest thing a new player meets.
  - I'd put it on the route behind a QA flag for the frame-time check, and give it a real home in Siltfen Marsh.

## 4 · Wild Banks and Stone Divide colours (pack step 2, already pushed in `df8277b`)

**What you're deciding:** whether the new colours stay. The shapes and collision already match the old models.

![Wild Banks and Stone Divide before and after](owner-decisions/wild-banks-stone-divide.jpg)

**What changed most:**
- The ridge-road grass patches are greener and stand out more.
- The flowering tussocks are more orange.
- The oak leaves are darker.
- The badlands rocks have more broken outlines.

**Choices:**
- **Keep (recommended).**
- **Revert named pieces:** each one is a one-file revert, because the old models are in Git.

## 5 · Pack step 5: Reedwater and Fallow Field

**What you're deciding:** whether step 5 starts now. It was planned "after Job 33". The route dressing is done, and only Glassfin is left in Job 33.

![Reedwater workyard props](owner-decisions/reedwater-props.jpg)

**Reedwater** is eight static workyard props with an adult tribesman for scale:
- the props are a rush loom, pounding block, seed hampers, water sling, herb shelves, fuel bay, dugout cradle and coil bench (cut off at the right edge);
- they are 686–1,252 triangles each, all under the 1,300 settlement cap;
- each comes with a placement and clearance note;
- they have no game hooks, so integrating them means dressing them around the matching camp buildings with Job 17's worker-reach rules.

![Fallow Field studies](owner-decisions/field-studies.jpg)

**Fallow Field** is four new creature studies, all under the 1,600 wildlife budget:

| Creature | Kind | Visible triangles |
|---|---|---:|
| Thornvault | Armoured | 1,196 |
| Quillrush | Pursuit hunter | 1,044 |
| Siltlance | Shore wader | 1,168 |
| Kilnwing | Flyer | 848 |

You approved their art (R2, including the Death clips) on 13 Dec. They are fictional new species, not replacements, so each one raises the same questions as Glassfin: which region, which tier, and add or replace. Kilnwing also carries a 1.49 m preview lift in its air clips, the same issue that put the pterosaur rider under the mount.

**Choices:**
- Start both.
- **Reedwater only (recommended).**
- Wait for Glassfin.

## 6 · Custom Battle caps (Job 21, in Playtests Session 10)

**What you're deciding:** whether the 600 default, 3,000 maximum and 30 warriors a side stay. The laptop timings are in. Desktop timings would need your PC.

Wall-clock frame medians on this laptop, against a 16.7 ms budget:

| Cap | Job 28 | After Job 35 |
|---|---:|---:|
| 600 | 14.5–18.0 ms | 19.1 ms |
| 1,500 | 56–59 ms | 47.0 ms |
| 3,000 | 30.2–30.4 ms | 31.9 ms |

1,500 is the worst cap because it fields the most fighters (52). Points don't drive the cost; fighters in contact do.

**Choices:**
- **Keep (recommended)** until desktop numbers exist.
- Cap warriors at 20 a side now, which Job 28 measured at about 30 fps here.

## Not covered here (playtest only)

- **Job 27 K1, Job 31 and pack step 4 (First Light):** these need your Session 11 verdict on the K0 combat feel.
- **The playtests in [PLAYTESTS.md](../PLAYTESTS.md):** these are unchanged.
