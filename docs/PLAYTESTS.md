# End-of-queue playtest series

**Paused · 24 December 2026.** Address [the current plan](design/DEMONIC_INFESTATION.md) before continuing. The delivered build still uses Bone-Tooth and Brok. Sessions 2–4 below describe that baseline. The replacement is Ash Horn in two forms followed by Barrius of Ugh.

**Owner sign-off** — Use the current local `overhaul` build with [these features](archive/v1-completed/SOLO_TRACKS.md). Sessions 1–12 cover the original campaign and combat tour. Sessions 13–16 cover the newer systems. Keep existing approvals, record any regressions and collect the remaining decisions in [Feedback](#feedback). Automated passes alone leave the hands-on verdict open.

[First sitting · Linux verification and open decisions](reviews/PLAYTEST_SIGN_OFF.md) · [First owner notes](reviews/OWNER_PLAYTEST_01.md) received. Sign-off remains open.

The first sitting guide pairs **10 and 11** for battle feel with the title route in **14** for a controlled rematch. Save a separate campaign with a completed Grand Arena for **13** and the other half of **14**. Keep a backup before testing save recovery.

## Combat tour · 21 Dec 2026

Double-click [Play Combat.cmd](<../tools/Play Combat.cmd>) on Windows. It runs the local build with isolated campaign data and K1j on. Allow time for the first campaign load. The session ends at 60,000 frames or one hour, whichever comes first. Relaunch and choose a trial with Home. Saved notes survive relaunches.

**Start with feel.** Hold RMB, place the fist slowly, pull back and fling. Keep holding as the mouse stops. Does the hand carry through, and do the shoulder and chest follow? Step into the same motion and check whether it lands harder. Use **Air only** to see follow-through without contact. Press **F7** to switch between K1j and the original drive at the same spacing and view. You can also choose the drive in the Home panel.

| Trials | What to try |
|---|---|
| 01–09 | Fists, spears, light and heavy clubs, left knife cut, short thrust and cleaver. Choose any of the 22 melee weapons in the picker. LMB and RMB hold each arm, both buttons give a two-hand grip where supported. Hold T and push to thrust. |
| 10–13 | Repeat in first person, push into Waking Hollow rock, grab with Q or E, kick with X and face a live shield fighter. Check input delay and the visible grip on release. |
| 14–16 | Wind up the javelin, sling and bow. Compare slow and fast releases. |
| 17 | Craft and equip. F8 cycles tier 1, empty supplies and full tier 3 supplies. |
| 18–20 | Compare a shallow head strike with direct contact on Hide, Bone and Obsidian. |
| 21–22 | Use F8 for a controlled chest hit. Check the landing, heel lift and hand support. Repeat the hit during the rise. |
| 23–25 | Down a low-HP enemy, enter Hollow Jaw with E, then try the shrine guardian. Leave the live boss until last. |

**Home** pauses the trial. Pick a verdict, type a note and optionally attach the frame from opening the panel. Save with **Ctrl+Enter** or **Save**. Resuming or starting another trial also saves a pending entry. Save before closing the game. The log in `scratch/combat-playtest/Combat-notes.txt` records the trial, weapon, drive, view, FPS sample and melee contact counters. Screenshots sit next to it. FPS is a spot reading. Contact speed is the last melee measurement.

**PgUp / PgDn** cycle trials, **End** resets the position and loadout, **Z** changes view and **J** toggles combat look. The practice partner stays still and heals. The duel, wounded enemy and boss are live. End resets the test setup within the running world. Relaunch for a fresh campaign after defeat or to restore a defeated guardian. For the optional blessing recovery check run `tools/play_combat.ps1 -Faith` and press N after releasing a swing.

**Verification.** Run `tools/Play Combat.cmd -Check`. Case `combat-tour-bc78779cb79e47f09930f8239f84c54a` passed 71 checks on the Windows runner, exit 0 with no failure markers in either log. The tour exercised mouse hold, fling, chest contact and release, HUD loadouts in 25 trials, the Home panel, Save button with screenshot, Ctrl+Enter, pending text on resume, F7 comparison in first person, End reset, bench stock modes, both F8 recoveries, cave entrance range and shrine setup. Check notes stay under `scratch/combat-playtest/checks/`. The test measures setup and input routing. Judge the weight, momentum and whole-body response by hand.

## How it works

- **During the queue.** Each job ends with its verifiers green, its review in [docs/reviews](reviews/), and proof in chat: the suite pass lines and check counts, plus captures for anything visual. Where a job would wait on an owner choice, the agent takes the provisional pick listed [below](#provisional-picks-to-confirm) and keeps going.
- **At the end.** Work through the sessions in manageable sittings. Split the ten-stage ladder across sittings if needed. Note anything wrong, ugly or unclear in the feedback block at the end of the session. A short note is enough: what you did, what happened, what you expected.
- **After.** The agent turns all the notes into one fix plan, grouped by track, for you to approve.

Start every session from the title screen. [Controls](../README.md#controls)

## Sessions

### 1. Create Your Chieftain

**Covers:** Job 6 (approved 8 Dec, recheck only), Job 10 uniform, Job 12 Peaksman Chieftain, Job 13 skin, face and portraits.

1. **Start → New Game.** Step through every lineage, the Peaksmen included, and all four bodies of each.
2. Check skin tone, face and starter attire in the preview, then **Preview Voice** for A, B and C.
3. Start a run as a Peaksman and as one other lineage. Compare the Chieftain in play with the preview, in both views (**Z**).
4. Press **I** on a tribesman for the Unit Inspector, and open the Colony drawer, to see portraits.

**Look for:** a look that matches between the screen, play and portraits; the uniform approach (A or B) reading well beside role gear.

**Decide:** uniform approach A or B (provisional pick below). Approve or change the Peaksmen look and the skin and face render.

### 2. The Waking Hollow, rooms 1–4

**Covers:** Job 3 (cavern Phase 2), Job 7b prompts in the cave, Job 14 cavern art.

Choose **Awaken at the Waking Hollow**. For [P5](reviews/P5_WAKING_HOLLOW.md), try the controls after the pause. Collect one item, save, reload and take the other. Check whether you can read the lion’s pounce and counter. With audio muted, find the shrine and walk past it before activating it. Check the second lesson after leaving. The [Job 3 review](reviews/JOB_3_WAKING_HOLLOW_REVIEW.md) describes the earlier route.

**Look for:** the gathering, combat and weapon lessons landing in order; the floating Interact keycap and nameplates readable in the dark; the cave dressing in both views, each room telling itself apart from the last ([Job 14 review](reviews/JOB_14_CAVERN_PHASE_5_REVIEW.md)), through the den and pen too.

**P7A** · Throw the last spear near the hide target. Look for the nearest visible shaft and recover it with Interact. Switch cameras with the POV button and Z. Are the reserves consistent with the number in hand and on the card?

### 3. Ash Horn and the Ascendant

Activate the painted shrine. Try parrying the spear, dodging the bash and using the pillars for space. Can you see the mask fall and the wings open in both views? Save during the change and Continue. Try Return to Last Checkpoint during the mask break. Only the Ascendant should return. Look for one phase indicator and a clear view of the floor. Check that the gate stays shut until the second defeat. Can you read the leap, charge and ground warnings and tell when to counter? Check camera clearance, wing clipping, damage, and the single Level 2 reward. [P6 review](reviews/P6_ASH_HORN.md)

### 4. New Game to the Campfire (Owner playtest C)

Follow the cave lessons and defeat both forms. Collect the bundle, refuse Barrius of Ugh, return and share three Food. Read his account and his suggestion after eating. Check the portrait, nameplate, roster, Inspector, Follow and Hold. Try both cameras with **Z**. Save in the pen and make sure he follows you outside. Use **B** and choose your own Campfire site. Reload and leave without him to check the alternate guidance. Outside, choose Hide before founding. Check that the recruitment decision survives a reload and that both regions start at zero pressure.

**P7 surface shrines.** After founding, read the scout report. Open the map, track the shrine and provision a patrol. Try leaving an adult on Hold near the fire and then taking everyone away. Does the report explain the difference? Fight the masked demon, leave one shrine uncontrolled, reload and revisit. Check the ring, the original trial and the pressure at the other site. Try the valley start as well.

**Extended (solo V1 roadmap, 12 Dec):** after the Campfire, recruit your **first valley follower**. Then save with **F9**, quit to the title, choose **Continue**, and load once more with **F10**. Check that Barrius, the new recruit, the Campfire and the guide step all come back as you left them. [Job 28](reviews/JOB_28_WINDOWS_CLOSEOUT_REVIEW.md#4--opening-cavern-campaign-ui-and-saves) automated this route on Windows (293 opening cavern checks, 410 save checks). This session judges how it feels.

### 5. Gathering in the valley

**Covers:** Job 1 defaults (approved 8 Dec, recheck only), Job 5 gathering completion and first-person fists.

Choose **Awaken in the Valley** and follow the nine steps in the [Job 5 review](reviews/JOB_5_GATHERING_AND_FP_FISTS_REVIEW.md#try-it): pickups, the guide, felling, breaking the rock, seeded nodes, respawn, seasons, first-person fists, saves.

**Look for:** a forearm that never floats free in first person; swings that feel worth the yield.

### 6. Text and prompts across the world

**Covers:** Job 7b (visual sign-off).

In the valley, walk past the settlement, a gather site, a mount and a rival leader in both views. Then set the UI scale to 90 % and 110 % and rebind Interact under Settings → Controls. Compare with the before and after pairs in `scratch/job7b_captures/`. [Job 7b review](reviews/JOB_7B_TEXT_AND_PROMPTS_REVIEW.md)

**Look for:** crisp nameplates at every distance tier (the villager plates looked faint in the captures); one glowing keycap on the single target in reach, showing the rebound key.

### 7. Bosses and combat mobility in the open

**Covers:** Job 15a (bosses beyond the cave), Job 15b (dodge roll, double jump, air attacks, NPC parity).

1. Roll with **C**. Press **Space** to jump and **Space** again in the air. Hold **Shift** to sprint and press **Ctrl** to toggle stealth crouch. Release a melee swing in the air. Try both views and check the roll cooldown in the HUD.
2. Fight a Regional Apex, a Winter Rare Alpha, the Hollow Jaw Shrine Guardian and an Arena champion. Watch for AoE slams, leap slams, ranged throws and charges, each with its ground warning.
3. Start a fight between your warriors and hostile tribesmen and watch them roll, jump and strike from the air.

**Look for:** telegraphs you can read and dodge; NPCs that never roll off cliffs, into deep water or out of caves.

### 8. Wild Bands

**Covers:** Job 8 (the walk through the regions), Job 9 (band life), Job 12 band camps and new clips.

1. Leave the Waking Hollow and walk the home valley and at least three other regions by day, evening and night. Look for bands beyond the starting camp. Approach and then leave one camp to check that its members return on a second visit.
2. Watch a wary member stop and face you and a friendly member nod. Use Interact to offer food after lighting a Campfire and reaching Tribal Level 2. Save with F9 beside a band, reload with F10, then try Continue from the title after a save away from camps.
3. Meet a hostile band during the Peace Buffer and again after it has expired. Fight it, subdue a member and bring them to a Healing Shack.
4. Let ten or more days run (sleep or wait). Revisit: bands refill, relevel, get taken over or re-form, and the Chronicle records it. Wait at a band at midnight to catch a takeover in sight: the members talk, then walk to their new band.

**Look for:** about 6 bands in each region, small ones at home; gesticulate, recline, squat-forage and scan clips; frame times that hold up near bands.

**Decide:** whether the band-crossing frame miss stands as a baseline exception, and whether the band-life rates feel right (provisional picks below).

### 9. The overworld redo (6R)

**Covers:** Job 2 audit matrix, Job 16 route and winter, Job 17 settlement and mount sample, Job 18 scale-out.

1. Read the [audit matrix](design/6R_AUDIT_MATRIX.md) and mark its Owner column. The agent will have followed the draft recommendations.
2. Travel the main routes in each season, winter included. Listen to footsteps and regional ambience. Job 16's route is camp 0 to the Earthroot ridge: check the autumn and winter leaves, the winter rime in camp, the ridge snow, Crown Peaks' contrast, and both winter animals beside their roads.
3. Ride the Boar and a regional Triceratops through turns and a gallop. Check the girth and the rider’s legs from both sides. Walk through busy drop-offs, hearth seats and Wild Band activity rings.
4. Follow the forest, shore, ridge and badlands roads from camp. Compare the first and second resource sites on each road. Check whether pickups are easy to spot and whether finding three more flint nodules feels right.

**Look for:** anything the redo kept that you'd remove, or removed that you'd keep.

### 10. Custom Battles

**Covers:** Jobs 19–21. Test the builder, both modes, results, rematch, side markers, projectile impacts and Rally.

Set up a player-versus-CPU battle and a CPU-versus-CPU battle from the builder. Spend points, use random fill, play to the results screen, then rematch. Try the largest army cap.

**Look for:** a builder that's easy to read, battles that run smoothly at the cap, results that make sense.

**Extended (solo V1 roadmap, 12 Dec):**
- After the results screen, press **Enter** for Rematch, then go **Back to Builder** and check both rosters are as you left them.
- Play one Player vs CPU battle at **1,500** and one at **3,000** points. Job 28 only spectated those sizes.
- **Army-size performance:** on your target desktop, note the frame rate at 600, 1,500 and 3,000 points once the armies meet. Or ask the agent to run the `custom-600`, `custom-1500` and `custom-3000` benchmarks there.

  For comparison, on the laptop's integrated GPU, [Job 28](reviews/JOB_28_WINDOWS_CLOSEOUT_REVIEW.md#2--cap-benchmarks) measured median frame times of:
  - 14–18 ms at 600 points (21 fighters)
  - about 57 ms at 1,500 points (52 fighters, the worst case)
  - about 30 ms at 3,000 points (41 fighters)

  The cost follows the number of fighters in melee, not the points.

- In a 30v30 spectator fight, identify each side from the marks at 720p and 110% UI scale. Check whether full labels obscure the action. Watch arrows, javelins and sling stones land, then check the ground stays readable.
- In player mode, issue Rally from the map and watch the fighters move. Note any freeze at first contact, first wound or first death. Include the point cap, fighter count and camera view. Compare the [desktop results](reviews/PERFORMANCE_SPIKES.md) separately from the laptop timings.

**Decide:** the default and maximum army caps, and whether to lower the 30-warrior limit (Job 28 suggests trying about 20 a side). See the provisional picks below.

### 11. Combat feel (K1j + Active Ragdoll + Option B fists)

**Covers:** Job 27 physical melee (`--k1j`), native Active Ragdoll upgrades (60 Hz Chieftain, Spine+Chest co-rotation, directional fall bracing, progressive fatal collapse, lateral-safe catch-up stepping), and Option B rig/fist shaping (`fddf480`).

Launch the [Combat tour](#combat-tour--21-dec-2026) (`tools/Play Combat.cmd` on Windows, or `tools/play_k1j.ps1` / live campaign). Test fists (straight jabs, hooks, slow placement vs fast flings, reach and body width), hafts, blades, and thrusts in both first and third person. Watch enemy shoves, directional fall bracing, and get-up recovery.

Take a hit from each side and watch the knees, feet and time to regain control. Repeat while rising. Record whether [sideways recovery](reviews/COMBAT_POLISH.md) feels stable and whether the next mouse-driven swing carries the expected momentum.

**Verdict:** K0 got a go on 15 Dec; K1a–K1j, Active Ragdoll, and Option B fists are merged on `overhaul` (`fddf480`). Playtest live to judge feel, weapon balance, and any remaining tuning before Job 38 audio.

### 12. Iron & Oxblood UI, New Controls & Without Faith

**Covers:** Job 29 Faith deferral (`GameData.FAITH_ENABLED := false`), Controls overhaul & unified Tribe Hub (`28749c9`), and Iron & Oxblood UI (`189c0df`) ([review](reviews/IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md)).

Start a valley campaign and play to the first festival. Test the consolidated HUD rail (**B** Build, **Tab** unified Tribe Hub switching across Colony, Pack, Armory & Crafting, Perks, Diplomacy and Warband — and pressing **Tab** again to close), verify **C** rolls and **R** opens no Faith drawer, check **Settings → Controls** keycaps and rebinding, and verify opening/closing any menu mid-swing never leaves melee, movement, or mouse capture stuck. Load a save from before Job 29 if you have one.

**Look for:** crisp Iron & Oxblood legibility across HUD, Build, Weapon Bench, Tribe Hub, World Map, Inspector, Dialogue, Morning Report, and Pause; zero Faith counter, drawer, hotkey or Faith wording anywhere; zero stuck combat or cursor states on menu open/close.

### 13. Grand Arena and introductions

At Tribal Level 8 use **B → Defences → Grand Arena** on a level 43 m site. Approach the red gate on foot, speak to the Arena Master with **E** and check the nearby Tribe → Arena route. Use the [Grand Arena](design/GRAND_ARENA.md) for every bout.

- Start the solo Gauntlet. Track difficulty from 1v1 through 1v3 and check progress after saving and reloading between stages. At 3, 6, 9 and 10 look for the gate salute, boar dismount, Teratorn landing and Azhdarchid approach respectively. Can you read the names before combat begins?
- Try Exhibition → Participate against a tribesperson or tamed mount. Check the gates lock during the bout and reopen afterwards. Confirm the loser survives.
- With at least four eligible adults, choose Exhibition → Spectate → Squad exhibition. Check both leads stand ahead of their squads. Watch one full pan, skip others with **Esc** and **Space**, then repeat with Reduced Motion. Check the camera, HUD and controls return.

**Decide** whether the floor feels large enough, the boss pacing works and each side is identifiable before the first hit.

### 14. Combat Test Sandbox

Open **Start → Custom Battle → Combat Test Sandbox**. Add opponents, vary level, choose a mount and try a two-handed loadout. Check the off-hand slot, immediate start, Rematch and Back to Builder. Confirm the campaign slot stays intact.

Repeat on foot through **Arena Master → reply 4**. Record gear, mount, XP and ladder progress before starting. Check save, load and sleep are unavailable during practice. Forfeit via Tribe → Arena, then finish a second bout normally. Verify borrowed equipment and temporary fighters leave and practice awards no XP.

### 15. Gathering, Pack and save recovery

- Compare a tool strike and three punches on a marked tree, rock or flint outcrop. Pick up a single piece with **E**, hold for nearby pieces and gather blue-flowered flax by hand. Check flint is recognisable beside ordinary stone.
- Compare default tribal storage with **Keep finds** enabled. Open **Tab → Pack** and **K**. Check the destination of harvests and loot. Split a stack, eat while hurt, equip gear, deposit and try a pickup at capacity.
- Drop a bundle outside, leave a loose piece nearby and save. Restart, load and recover the bundle with **E**. Check stack totals, remaining loose pieces and equipment for losses or duplication. Close the drawer and confirm movement resumes.

### 16. Enemy levels and Wave 1 audio

Compare **Lv.** on an enemy nameplate and in the Inspector. Check threat emphasis against a stronger opponent. Sample a wild band, raid, rival tribe, alpha and Arena challenger as the campaign progresses. Note if stronger equipment or tactics feel abrupt.

After the audio fix, compare a sustained walk through grass, foliage and dirt with the old mix. Listen from title into day, night, combat, a boss and the Arena. Try weather during rain or a storm, then move indoors. Change Music, Weather and Ambience independently and check settings after restart. Note missing cues, harsh loops or sound masking an incoming attack for [Job 38](design/AUDIO_PIPELINE.md).

### Later, on two connections: co-op

Jobs 22, 25 and 26 need a real two-connection test and a Steamworks app ID, so they wait until you can play with a second person. Jobs 23 and 24, the slots and the host-authority seams, are checked by the solo suites.

In the eventual two-player test, separate the characters across a band camp and the valley, then have the guest borrow and return the Hollow Jaw torch. Check camera isolation, the clock and collision around each player. Use Transfer in both the Inspector and Roster. Check that each squad follows its own commander, two simultaneous Rally markers persist independently, and the host alone calls militia.

## Provisional picks to confirm

The agent uses these so the queue never stops. Confirm or change each one during the matching session.

| Gate | Provisional pick | Session |
|---|---|---|
| Job 10: uniform approach A or B | **B**, the skinned tunic overlay: 160 triangles, 858 with the Hunter's gear, and it reads as one tribe where A only recolours the loincloth. Both are kept; `GameData.UNIFORM_APPROACH` switches. [Review](reviews/JOB_10_UNIFORM_SPIKE_REVIEW.md) | 1 |
| Jobs 16–18: the 6R audit matrix's Owner column | The draft keep, rework and remove recommendations | 9 |
| Job 17: the 6R settlement and mount sample (R3) | **As built**, and R4 scales it out: camp 0's dressing keeps its whole footprint 0.45 m outside each building's worker band (drop-offs 3.2 m, Crafting Pit 3.0 m, Training Hall 3.4 m, hearth seats 3.1 m). The Deer wears a fitted felt pad, seat and girth (472 triangles, against the old 124-triangle disc), and the village fringe gives way to the Hunter's capelet and the Shaman's trophy pelt. [Review](reviews/JOB_17_6R_SETTLEMENT_MOUNT_SAMPLE_REVIEW.md) | 9 |
| Job 16: the 6R route and winter (R1, R2) | **As built**: the Earthroot snowline drops 130 m (250–365 m), so the end of the camp-to-ridge road is white in winter. Splitstone and Embercrest stay bare. The winter snow is cooler and darker under a blue-grey haze, against the whiteout. Broadleaf dressing turns russet in autumn and dull brown in winter, never pale, and green ground gets a seasonal tint with winter rime. Footsteps are unchanged. Crown Peaks plays only the winter seasonal bed. The mammoth and rhino wait on gentle snow 12 to 36 m off `home_ridge_main` and `forest_ridge_rim`, at the same spot every winter. [Review](reviews/JOB_16_6R_ROUTE_WINTER_REVIEW.md) | 9 |
| Job 18: the Job 5 playtest | Proceed as built | 5 |
| Job 20 formation | Two centered lines up to ten across, with extra ranks as needed at 1.45 m spacing. Chiefs start 8 m from midfield. | 10 |
| Job 20 win rule | First Chieftain down loses, both down in the same physics tick draw. | 10 |
| Job 20 builder | Two scrollable ledgers, prefilled and independently editable, with shared cap and mode. | 10 |
| Job 21 results | Include both chiefs. Count each fighter down once and credit only enemy KOs. Try Enter for Rematch, then return to the builder and compare rosters. | 10 |
| Job 21 caps | Retain 600 default, 3,000 maximum and 30 warriors per side until the owner reviews rendered timings at 600, 1,500 and 3,000. Job 28's laptop timings are in; desktop timings are still owed. **Owner (14 Dec):** keep these caps until the desktop timings are in. | 10 |
| Job 20 spectator | Fixed side view centered on midfield with a 21 m camera boom. | 10 |
| Job 21: default and maximum army caps | Set from the benchmark numbers: the largest size that holds the frame-time target, and a default a step below | 10 |
| Job 19: unit costs and presets (B1) | **As built**: class base cost (Spearman, Knife-Raider and Javelineer 30, Archer and Brute 35, Slinger 25) × (100% + 10% a level above 1 + 10% a rank), plus each gear slot's crafting cost (obsidian 8, bone 2, hide and flint 1.5, other materials 1, rounded to 5, at least 5). Presets T0–T3 are level 1/2/4/7 and rank 0/1/2/4, with T1–T3 the tribesman upgrade kits: warriors cost 30–50 at T0 and 150–190 at T3. The basic Chieftain is free; Chieftain upgrades cost 20/55/155. [Review](reviews/JOB_19_BATTLES_CORE_REVIEW.md#cost-table) | 10 |
| Job 19: battle caps until Job 21 (B2) | Default cap **600** points a side, maximum **3,000**, at most **30** warriors a side plus the Chieftain. Job 21's benchmark replaces the cap picks. [Review](reviews/JOB_19_BATTLES_CORE_REVIEW.md) | 10 |
| Job 15: the Waking Hollow integration | Keep the short chase boom and opened-up nook ceiling, faceted den pillars, stronger room tints and the cave-rumble to valley-music hand-off. After a refusal, show the route out and allow a return to Brok before the seal. [Review](reviews/JOB_15_CAVERN_PHASE_6_REVIEW.md) | 4 |
| Job 15 §5: the captive's voice clip | Check the old take against the approved Barrius of Ugh dialogue. Reassess delivery after integration. [Review](reviews/JOB_15_CAVERN_PHASE_6_REVIEW.md) | 4 |
| Job 15a: boss phases and attacks | Use 65% and 30% HP transitions, the species-specific move sets, and the existing close-range thrust and bash lesson for Bone-Tooth. Judge the visibility of the rings and lanes, phase cadence and recovery windows. [Review](reviews/JOB_15A_BOSS_MECHANICS_REVIEW.md) | 3, 7 |
| Job 15b: roll, jump and NPC mobility | **Settled (22 Dec, `28749c9`):** `Space` jumps/double-jumps, `C` rolls, `Shift` sprints/gallops, and `Ctrl` toggles stealth crouch (all rebindable). Keep the 2 s base roll cooldown, 26 stamina cost, 0.24 s evasion, reduced-motion eye dip and one additional jump. [Review](reviews/IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md) | 3, 7 |
| Job 8: the band-crossing frame target | Accept the miss as a baseline exception: `d92ac9e` and Job 8 both exceed 16.7 ms on 38 of 180 frames | 8 |
| Job 9: band-life rates | As built: a refill every 2 to 3 days, a band level every 6 days, a 3% nightly rival takeover within 450 m, a 2.5% nightly neighbour takeover within 400 m, and re-forming after 7 days | 8 |
| Job 12: the Peaksmen look | **As built**: tall and upright (height 1.06, no hunch), slate hair with frost streaks, white fur headbands and ruffs, frost-marked cheeks and a cold grey-brown skin, against the Cave-Kin's stooped, dark-maned look. Six bodies, five portraits and a Peaksman Chieftain in the creator. [Review](reviews/JOB_12_PEAKSMEN_LOOK_REVIEW.md) | 1 |
| Job 13: skin tones, face presets and the live portrait | **As built**: five tones relative to each lineage's own skin (Pale, Light, Natural, Deep, Dark), five faces (Bare, Ochre Mask, Ash Brow, Charcoal Jaw, Clay Split) painted on the face's own triangles with a small hair and skin tint, 0 added triangles. Only the player's Chieftain gets the cached live portrait; other units keep the stock portraits. [Review](reviews/JOB_13_SKIN_FACE_PORTRAITS_REVIEW.md) | 1 |
| Job 14: the Waking Hollow's art and dressing | **As built**: a distinct palette per room (daylit mouth, warm camp, damp green crawl and nook, pale hunter's chamber, cold grey gallery, iron-red sooty den, ochre pen, bleached exit), 12 new props of 64 to 880 triangles, 19 shadowless lights with flickering fires and torches, and four daylight shafts. [Review](reviews/JOB_14_CAVERN_PHASE_5_REVIEW.md) | 2 |
| Job 12: band camps and clips | **As built**: each band home gets a fire with a 7 m light, a hide lean-to and the existing hide tanning frame as the drying rack, with no colliders or nav obstacles. Idle members gesticulate, recline, squat to forage and scan the horizon. [Review](reviews/JOB_12_PEAKSMEN_LOOK_REVIEW.md) | 8 |

## Deferred post-Solo-V1 hard stops

- **Job 22, the co-op transport spike:** needs your second internet connection (frozen until post-Solo-V1).
- **Job 25, the co-op slice:** needs Job 22.
- **Job 26, Steam relay and invites:** needs your co-op playtest and a Steamworks app ID.

## Feedback

**28 December 2026 · P8 K1j combat-feel pilot, owner feedback.** The new feel was good. Wide hooks took the fist out of first-person view. Alex requested a wider view, target lock in both perspectives and live arena results that show the final blow and fall while allowing the winner to walk. The revised pilot awaits hands-on review.

Copy this block once per session:

```text
Session N — <name>
Revision / platform / resolution / UI scale / input device
Verdict — keep, change or retest
Reproduction steps and capture path
Worked:
Broken:
Ugly or unclear:
Decisions:
```

### Owner notes

- **14 Dec 2026, the Azhdarchid (pterosaur) mount:** the rider showed under the animal instead of on its back. The pack 06 flight clips lifted the Body bone about 2 m as a review-stage preview, while `Farming.BLOCKOUT_SEATS` pins the seat at 1.72 m on the pivot. **Fixed with the wildlife swap:** the lift is stripped from TakeOff, Flap, Glide, Bank, Dive, WingBeat, Land, AirHit and AirDeath, so the flight controller owns altitude, and a gliding capture shows the Chieftain on its back. Confirm on a ridden flight.
