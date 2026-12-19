# Physical combat (K1)

> **Status (18 Dec 2026):** K1a–K1c are done: K1b at `847e305`, and K1c at `f5637a2` (approved; [K1c review](../reviews/JOB_27_K1C_REVIEW.md)). The owner [approved K1d](../reviews/JOB_27_K1D_REVIEW.md) and accepted the cost overrun for now. The owner [approved K1e](../reviews/JOB_27_K1E_REVIEW.md) at `132bcf9`. [K1f](../reviews/JOB_27_K1F_REVIEW.md) was partially approved at `db6465c`. The first-person arm work is in Job 31. [K1g](../reviews/JOB_27_K1G_REVIEW.md) was approved with the measured performance overrun. The helmet art rework is outstanding. A10 remains outstanding. [K1h](../reviews/JOB_27_K1H_REVIEW.md) was approved with the performance overrun accepted for now. The [K1h follow-ups](#k1h-follow-ups) remain open. [K1i](../reviews/JOB_27_K1I_REVIEW.md) was approved with the performance overrun accepted for now.
> K1 is Job 27's second step. It follows the [K0 go](../reviews/JOB_27_K0_REVIEW.md#owner-verdict) and the [K1 note](COOP_AND_COMBAT_FEEL.md#combat-feel-owner-note-6-dec).

## What the owner asked for

Held melee is how the Chieftain fights. The mouse drives the weapon, which stops on bodies, shields, rock and walls instead of passing through, and hits as hard as it was swung. Every body is fully physical: a hit staggers, twists, knocks back or knocks down at the joint it lands on, and the Chieftain's own body reacts the same way to enemy hits. NPCs, both enemies and the Chieftain's own people, may keep authored attacks with readable windups.

## Combat north star: Half Sword-style physical attacks (owner, 19 Dec)

**Read this before any combat change.** The owner said on 19 Dec that recent combat stages lost this thread. Fists and weapons still don't feel like Half Sword.

The owner wants the mechanics of Half Sword's physical melee. This is about how the controls and physics behave, never its content, look or name.
- Hold a mouse button and fling the mouse forward, back or across, and the physics throws the punch or swing.
- The fist or weapon follows the path the mouse draws, builds real speed, and carries on by its own momentum after the mouse stops. Only the arm's reach, a body, a guard or the world stops it.
- The whole body goes into the blow: the chest twists, the body leans, and a step forward adds to it.
- A slow move is a placement or a guard. A fast fling is a hard hit, and the force comes from the speed the hand really reached.
- Heavy weapons lag behind the hand and follow through. Light ones snap.

**Why K1b–K1i and 31A don't feel like that yet** (code review, 19 Dec):
1. `solid_weapon_melee.gd` places the hand by script. It moves an aim point around a fixed sphere and steps the hand toward it under per-weapon speed and acceleration caps (`arm_speed_cap`, `hand_speed_cap`, `accel_rate`). Hit force is computed from that scripted speed. The physical body follows the hand, but it doesn't create the motion.
2. The hand brakes before it arrives: its speed is set to distance × 18, so it always slows near the mouse target and never follows through.
3. Fists have no room to speed up. A jab travels 22 cm (`thrust_depth_m`) and needs about 140 px of mouse, and at 46 m/s² the fist peaks near 3 m/s. A real punch, and Half Sword's, is 7–10 m/s.
4. The body takes no part: the shoulder frame is fixed, and the chest, hips and legs don't twist, lean or shift weight into the blow.

**Rules for every combat agent from now on:**
- Judge each change against this section, not only against its own stage's checks. Say in the review how it moves combat toward the north star, or why it can't.
- Don't add more scripted speed caps, braking or authored arcs to the player's strike. Any motion limits come from muscle strength, mass and joints.
- Keep the owner's 16 Dec rule: the mouse sets the hand's target and muscle strength decides how fast it gets there. The mouse doesn't push the hand with a force. Fast mouse motion moves the target fast, and the hand chases it with strength-limited force and no braking.
- Keep held melee only: the camera stays still while an arm is held, LMB is the left arm and RMB the right, Q and E grab, and the thrust key stays.

**The planned stage: K1j, physical arm drive.** Fists first, then weapons, behind a switch (like K0) with matched old-and-new clips and a launcher so the owner can try it. [COMBAT_K1_31A_PLAN.md](../reviews/COMBAT_K1_31A_PLAN.md) puts it after the broken suites are fixed.
- The mouse moves a hand target through a large reach space around the shoulder; mouse speed becomes target speed.
- The hand (and later the held weapon) is a physics body chasing that target. It's driven by Jolt motors under a force limit set by strength, stamina and level, with no braking, so it overshoots by its own momentum. Raising script gains made light limbs blow apart in K1c; use the motors.
- The chest motor twists and leans toward the hand, and walking forward adds speed.
- Damage, stagger and knockdown use the hand's or weapon's real speed at contact.
- Weapon mass and length set lag and follow-through, which replaces most of the per-weapon speed table.
- **Acceptance, measured in a verifier:**
  - a fast fling reaches at least 7 m/s fist speed;
  - the fist doesn't slow before contact;
  - after the mouse stops, the hand keeps travelling until reach, a body or a guard stops it;
  - chest twist adds measurable speed;
  - a slow drag stays below the damaging strength band;
  - no blow-ups or joint stretch.

## Owner answers, 15 Dec

1. **Engine:** move to Godot 4.8 as soon as possible, before K1. That move is Job 37.
2. **Bodies:** fully physical wherever it can be afforded. Animation is fine as what NPCs aim for, but their bodies are physical too.
3. **The Chieftain's knockdowns:** only from a big hit while he is out of stamina.
4. **The swing:** held melee only. The player always does their own swing; the old automatic swing goes.
5. **Get-up clips:** briefed now as side job [A10](ASSET_BRIEFS_15_DEC.md#a10--getting-up-after-a-knockdown).
6. **The physical-body cap:** 6 fighters plus the Chieftain for now.

## Owner answers, 16 Dec: controls

After a review of how Half Sword's attack controls work (its mechanics only; nothing of its content), the owner chose:

1. **Arms on the mouse buttons:** LMB drives the left arm and RMB the right arm. Q and E grab with the left and right hand. Thrusts use a held key.
2. **How the hand moves:** the mouse sets the hand's target position and the arm's muscle strength decides how fast it gets there. The mouse does not push the hand with a force.
3. **Kicks:** add them.

See [Controls](#controls).

## Owner answers, 16 Dec: engine and K1a

- **Jolt** (`physics/jolt_physics_3d/simulation/velocity_steps=30`, approved 17 Dec for `project.godot` in K1b) is the physics engine for K1.
- **Notes on the first clips:**
  - The walk looks towed: the head and arms flap back.
  - The arms look loose and weightless and pass through his own body.
  - The owner wants Half Sword's sense of limb weight.
- **Knockdowns:** an impact of 19.8 or more knocks a tribesman down whatever his stamina. Later, some weapons may stun more for more stamina. The threshold may become a share of the victim's maximum HP.
- **Aim control (approved 16–17 Dec):** mouse aims the striking point directly (`aim_tip`) in the third-person camera frame via a whole-arm solver, with the war club resting head-forward (`club_fwd`). The on-screen aim reticle is **off by default** and toggleable on in Settings (`Preferences`).
- **Walking & balance (approved 16–17 Dec):** body-leading CoM walking (`body_lead`) for the Chieftain on foot (with explicit capsule hand-off for rolls, jumps, plunge, mounts, flight, and cave teleports), capsule-leading CoM (`capsule_com`) for NPCs, plus stance push, capture-point catch-up steps, and physical falls from lost balance (honoring the Chieftain's out-of-stamina knockdown rule).
- **Swing speed, impact response & Chieftain level scaling (owner note, 17 Dec):**
  - Raise base swing speed caps slightly (e.g. faster shoulder/elbow caps and snappier turn-in while preserving distinct weapon weight feel) and tune impact transfer so recipients show crisp, satisfying physical knockback, joint stagger, and stance push on hits.
  - Gradually scale the Chieftain's hit force with Chieftain level (both physical strike impulse / knockback & stagger transfer and a modest, bounded bump to arm strength / swing speed cap per level so leveling feels physically tangible without breaking Jolt joint stability or making heavy weapons feel weightless).
- **Spear length & stabbing (owner note, 16 Dec):** the current test Stone Spear (`2.03 m`, `1.29 m` past `Hand.R`) feels too long for one-handed use and currently smacks/sweeps more than it stabs. Revisit in K1b / K1f / Job 31 (`weapon_geometry.gd`): consider a shorter one-handed spear (versus a two-handed long spear), a shifted grip along the haft, and easier, more natural thrusting/stabbing controls.
- **Enemy AI melee attacks & dueling (owner note, 16 Dec):** beyond making existing authored clips physical in K1c, the owner wants enemy tribesmen's melee attacks upgraded for physical combat — multi-angle swings, weapon-appropriate attacks (e.g. spear thrusts vs club overhead/side strikes), active directional blocking/parrying against physical weapons, and reactive spacing/feints (scope into K1c or a dedicated follow-up stage before K1f).

## What exists today

- **Contact is analytic, not physical.** The Chieftain's blade is a segment from the chest along the cursor direction (`held_melee.gd`). `player_combat_sweep.gd` tests it against each human's 17 rest-pose zone boxes (`PROJECTILE_ZONE_VOLUMES`, `resolve_body_contact`), against a sphere for creatures, and with rays for rock. Nothing stops the blade at a body, so it passes into it.
- **Walls.** `strike_obstacle()` casts a ray with `hit_back_faces = false`. The cave shell's trimesh (`cave_shell.gd`) collides on both sides for movement, but its room walls face into the rock, so the blade ray never meets them.
- **Reactions are animation and a push.** A hit plays `Hit`, `GuardBreak` or `Stunned`, adds a knockback velocity to the `CharacterBody3D` and may stagger (`human_unit.gd` `_apply_hit_push`, `_apply_typed_hit_reaction`). There are no get-up clips.
- **Physics exists only for death.** `human_ragdoll.gd` builds 12 `PhysicalBone3D` capsules under a `PhysicalBoneSimulator3D` for a violent death within 25 m of the Chieftain or the camera, at most one build per physics frame.
- **Engine.** Godot 4.3 stable, Godot Physics, 60 ticks a second, no physics add-on.
- **Cost.** In the [Job 28 cap benchmarks](../reviews/JOB_28_WINDOWS_CLOSEOUT_REVIEW.md#2--cap-benchmarks) the CPU is the bottleneck: the scene physics tick runs at a 3.8–7.4 ms median and 20–31 ms at p95, and 1,500 points (52 fighters) is the worst case at about 17 fps on the laptop.

## Job 37: move to Godot 4.8

Godot 4.8 stable shipped on 10 Dec 2026. Jolt Physics has been built in since 4.4, so K1 needs no add-on. An existing project keeps Godot Physics until its setting changes; K1a picks between the two.

**What the move touches**, from the 4.4–4.8 upgrade guides and a search of the project:

| Change | Version | Exposure here |
|---|---|---|
| A `.uid` file beside every script and shader | 4.4 | 314 scripts. Commit the new files with the move |
| Scene and resource files saved with unique IDs | 4.6 | 5 scenes and 5 resources resave; a one-time diff |
| Glow defaults and blend mode (much brighter) | 4.6 | Low: the world and cave environments turn glow off (`world_generator.gd`). Only the `asset_showcase.gd` tool turns it on |
| `MeshInstance3D.skeleton` defaults to empty | 4.6 | The rigs set it explicitly (`crag_born_trial.gd`), and imported scenes store it. The skinned verifiers prove it, and the compatibility setting is the fallback |
| Volumetric fog brighter | 4.6 | None: fog volumes aren't used |
| An override with a typed return needs an explicit `return` | 4.7 | Unknown until the project compiles; fix each error |
| `Resource.duplicate(true)` copies differently | 4.5 | 134 `duplicate(true)` calls, nearly all on dictionaries and arrays, which are unchanged; check the rest |
| Navigation region updates are asynchronous; Jolt `Area3D` sees static bodies; Jolt `WorldBoundaryShape3D` flips | 4.5–4.7 | None: the game uses its own grid navigation and no `Area3D` or world boundary |
| `LookAtModifier3D.relative`, blend-space sync, `InputEvent.device` | 4.7 | None found |
| Alt+Enter toggles fullscreen by default | 4.8 | Check it against the Fullscreen preference |
| glTF importer naming | 4.5 | New imports only; the 678 `.glb` imports keep their settings |

**The job:**
1. Install Godot 4.8 beside 4.3, which stays for before-and-after comparisons.
2. Open the project on a branch, let it reimport, fix compile errors, and update `project.godot`, `run-case.ps1`, `AGENTS.md` and `docs/VERIFICATION.md`.
3. Run the full gate set from [VERIFICATION.md](../VERIFICATION.md) on 4.8.
4. Run the Job 28 benchmarks three times on each version. The 4.8 runs become K1's baseline.
5. Make before-and-after captures on 4.3 and 4.8, with an adult tribesman in view in each:
   - the title and Create Your Chieftain
   - camp 0 by day and at night
   - three Waking Hollow rooms and the Hollow Jaw
   - a Custom Battle
   - the Chieftain in first person
6. **Owner gate:** the captures, the benchmark table and the list of fixes.

The download is `Godot_v4.8-stable_win64.exe.zip` (66.8 MB) from the official `godotengine/godot-builds` releases on GitHub, checked against that release's `SHA512-SUMS.txt`.

## How physical the bodies are

**Every body in a fight is fully physical.** Each of the 12 bones (hips, spine, chest, head, upper and lower arms and legs) is a rigid body with its own mass. Joints have limits. In each joint, a muscle (a strength-limited drive written in script) pulls the bone toward a target pose.

- **Target pose, NPCs:** their authored clips. An NPC's attacks keep their timing and windups, but a blow that meets a shield or a body stops there, and a hit moves the body.
- **Target pose, the Chieftain:**
  - Each arm aims its hand at its own target while its mouse button is held (see [Controls](#controls)). Each arm has its own muscle strength, which drops as stamina runs out, and its own grip.
  - The legs follow the locomotion clips, with foot placement.
  - The weapon is a rigid body held in the physical hand, so its weight and momentum are real. A heavy club swings slower and hits harder than a spear.
- **Standing up:** a balance force lifts the hips and keeps the chest over the feet. The force is strength-limited, so a hard enough shove can beat it. The feet carry the body on real ground contact and friction.
- **Steering:** walking and the controller decide where the body wants to go. The body gets there by physics, so it can be pushed off course, stumble and catch itself.
- **A hit:** the muscles around the struck joint go slack for a moment in proportion to the hit, then recover. The impulse turns the body at that joint.
  - A hit bigger than the balance force knocks the fighter down.
  - For the Chieftain, that happens only while he is out of stamina.
- **Knocked down:** all muscles go slack. After 0.8–1.5 s the muscles follow a get-up clip from side job A10.
- **Dying:** all muscles release and stay released. The body is already physical, so there is no switch to a separate death ragdoll.
- **Riding, flying, the plunge and the cave interiors' scripted moves:** these keep their current control. The body rides along with its muscles at full strength.

**The risk is walking.** Self-balancing walking is the hardest part to make feel good. K1a prototypes it first. If it feels floaty or clumsy, the fallback carries the hips on the existing movement capsule while walking, with the rest of the body still physical. K1a shows both side by side so the owner can choose.

### Detail tiers

Fully physical bodies cost CPU, and the CPU is already the bottleneck, so the fights the player is in get them first.

| Tier | Who | Body | Reaction to a hit |
|---|---|---|---|
| **A, physical** | The Chieftain, and up to **6** fighters picked by distance to the Chieftain or the camera and by whether they are in melee with him | Fully physical, as above | Physical |
| **B, procedural** | Other humans within 25 m | Clips and the movement capsule, as today | A spring offset on the struck bone and its parents, gone in 0.3–0.6 s |
| **C, far** | Everyone else | As today | Today's `Hit` clip and push |

- A fighter enters tier A with one body build per physics frame, as the death ragdoll does now, and leaves it when out of the six or out of melee for 2 s.
- In Custom Battle the cap still holds, so 52 fighters cost no more than 7 physical bodies.
- Wildlife, mounts and bosses (Bone-Tooth, the Hollow Jaw guardian) keep today's hit zones. Physical animals are a later job.
- K1a measures what 4.8 can afford. The cap goes up only with the owner's go and desktop timings.

## The weapon is solid

- **The Chieftain's weapon:** a rigid body of one or two capsules (haft and head, or the fist). Its grip, tip and weight come from a per-weapon table. Contact is the physics engine's, with continuous collision on the head so a fast swing can't pass through a thin shield.
- **What it meets:** the world, cave rock (from either side), tier-A bodies and shields stop it. Tier B and C targets keep the analytic zone test, and the weapon is held at the zone's surface (`resolve_body_contact` already returns the entry point). No weapon sinks into anyone at any tier.
- **Hit strength:** comes from the head's momentum at contact, so slow, brisk and full sweeps give three clear strengths. Damage, stagger and knockdown follow from the impulse.
- **Kept from K0:** one credit per stroke (`hit_ids`), hit-stop, line of sight and the harvest rules.
- **Shields:** a box on the left hand of anyone carrying one.
- **NPC attacks:** an NPC's weapon ends its sweep at the first body or shield it meets, so a blow no longer passes through one fighter into the one behind. In tier A the attacker's arm recoils on a block.
- **Two-hand grips:** a weapon held in both hands is joined to both, which closes a loop through the arms and chest. K1a tests this on both physics engines.

## Controls

The mouse moves the hands, not the weapon directly. Every default below can be rebound in Settings.

> **Updated (16 Dec):** in K1a, the owner approved camera-frame direct striking-point aim (`aim_tip`, solved over the whole arm) and a forward-resting war club (`club_fwd`). See [K1a review](../reviews/JOB_27_K1A_REVIEW.md#aim-control-prototype-16-dec). Spear length, grip balance and making thrusts/stabs easier than side-smacks are logged for K1b / K1f / Job 31.

**The arms**

- **LMB is the left arm and RMB the right arm.** Holding a button raises that arm into guard. Moving the mouse while holding it sets that hand's target, so a pull back and then a sweep across makes a swing.
- **The hand follows its target position.** The arm's muscle strength limits how fast it gets there, so a heavy weapon lags behind the mouse and a tired arm is slower. Damage comes from the real speed of the fist or weapon head at contact.
- **Both buttons held** moves both hands together, which a two-handed weapon needs.
- **No button held:** the arms relax at the sides or in a loose guard, and the mouse turns the view as it does today. While a button is held, the view holds still, so the mouse only moves the hand. Outside a fight (weapon sheathed, Build mode, the map) RMB keeps its camera and click roles.

**Each weapon**

| Weapon | How it is held | Notes |
|---|---|---|
| Fists | One fist per button | Q or E grabs an item, a weapon or an enemy's limb; holding the grab keeps hold of it. Both arms gripping an enemy is a clinch. |
| One-handed (club, axe, short spear) | In the right hand, on RMB | LMB keeps the left hand free to guard or grab. Pressing LMB while RMB is held brings the left hand onto the haft for a two-hand grip. |
| Two-handed (long spear, maul) | Both hands, both buttons | Both buttons held swings it; holding it still braces it as a block. Letting go of one button drops to a weak one-handed hold. |

- **Thrust:** hold **T** and the mouse steers only the line of the thrust, which is easier to aim than a sweep.
- **Kick:** **X**, the front leg by default, aimed by the camera heading. Its target is an authored leg pose driven by the leg muscles, and its strength comes from the foot's speed at contact. It costs stamina and briefly weakens balance, so a blocked or missed kick can unbalance the Chieftain. It can push a shield or a fighter back.
- **Blocking is physical.** There is no block button: you guard by putting a weapon, shield or arm in the way. K1f assigns X to kick. The arm shortcuts default to U and O and can be rebound in Settings.
- **Key moves:**
  - **Q** (the Faith blessing today, unused while Faith is off for solo V1) becomes left grab. The blessing moves to **N** for when Faith returns.
  - **E** still interacts whenever a prompt is showing, and otherwise grabs with the right hand.
- **Controller:** LT and RT are the left and right arm, and the right stick moves the hand targets. LB and RB grab. Clicking the right stick holds a thrust. K1f maps Y to kick, A to jump, B to roll and X to interact. The left stick moves, the right stick looks when both arms are released, and D-pad up throws while down switches view.
- **Later:** sliding the grip along a long haft (choking up for close range).

## Fixes from the K0 review

| K0 finding | Where K1 fixes it |
|---|---|
| Room walls in the Waking Hollow stop no strike | K1b: rock stops the weapon body from either side; a verifier swings at the real room walls, not a test box |
| Early contact in first person on slow pushes | K1b: contact is the visible weapon's own body |
| Force saturates at 1.40 on any brisk sweep | K1b: strength from the head's momentum, with three clear bands |
| Third person hides contact behind the Chieftain | K1b: while a weapon is out, the camera sits over the right shoulder so the strike is in view; third-person aim follows the camera heading, not the ground under the crosshair |
| Weapons sink into bodies | K1b: the weapon stops at the body's surface |

## Stages

Each stage is a separate job. Each one stops for the owner's approval of recorded clips before it is committed, with an adult tribesman at gameplay scale in view and the same scale reference before and after.

1. **Job 37, Godot 4.8.** As above. **Owner gate:** captures, benchmarks and the list of fixes.
2. **K1a, physics spike on 4.8.** A throwaway trial behind `--k1-trial`, at camp 0 and in a Waking Hollow room. It runs on Godot Physics and on Jolt:
   - the fully physical Chieftain standing, walking, turning and swinging the Stone Spear and a club
   - both arms driven on their own (LMB and RMB), a two-hand grip on one weapon, and a kick
   - the capsule-carried walking fallback, side by side
   - 1 and 6 physical fighters taking hits and knockdowns

   **Measure:** the physics tick per body, jitter and joint stretch, and bodies that blow apart. **Owner gate:** the engine and the walking feel.
3. **K1b, the solid weapon.** It stops on bodies, shields, rock and the real walls, with no sinking. Strength comes from momentum, and the five K0 fixes land. Fists and the Stone Spear first (revisiting 1H/2H spear length, grip and natural thrusting), on the new controls: an arm per mouse button, the two-hand grip and the thrust key. Aim reticle off by default with a Settings toggle. Tune faster, snappier swing speed caps and introduce gradual Chieftain level scaling for hit force and arm strength.
4. **K1c, physical NPCs.** Tier A fighters become fully physical bodies following their clips, with crisp physical impact response (joint stagger, recoil impulse, stance push and catch-up steps on hits) and upgraded enemy AI melee attacks (multi-angle swings, weapon-appropriate strikes, directional blocking/parrying, reactive spacing). Tier B gets procedural reactions, and tier C is unchanged. NPC blades stop on bodies and shields.
5. **K1d, knockdowns, deaths and getting up.** Approved with provisional get-ups pending A10.
6. **K1e, the Chieftain's body in the campaign.** [Approved by the owner](../reviews/JOB_27_K1E_REVIEW.md). A10 remains outstanding.
   - Body-leading CoM walking (`body_lead`) on foot, with explicit capsule hand-off for rolls, jumping, the plunge, mounts, flight and cave teleports.
   - Stance push, catch-up steps and physical balance falls honoring the out-of-stamina knockdown rule.
   - Chieftain level progression wired into physical arm strength, swing cap and hit-force transfer.
   - Grabbing with Q and E (items, weapons, an enemy's limb, the clinch) and the kick.
   - The first-person camera on a physical chest.
7. **K1f, scale-out.**
   - All melee weapons (tuning swing speed, weight, impact response and level-scaled force curves across every weapon) and the controller layout.
   - The old automatic swing and its code removed.
   - Bone-Tooth and the Hollow Jaw guardian re-tuned against the new hits and level-scaled force.
8. **K1g, armour on the physical body.** *Approved. Helmet art follow-up open.* See [K1g](#k1g-armour-on-the-physical-body).
9. **K1h, weapon making and attack styles.** *Approved with follow-ups.* See [K1h](#k1h-weapon-making-and-attack-styles).
10. **K1i, ranged weapons in physical combat.** *Approved.* See [K1i](#k1i-ranged-weapons-in-physical-combat).

## Draft stages after K1f (17 Dec)

The owner asked whether the combat-feel phases cover weapon building and its attack styles, armour, and ranged weapons. All three exist in the game today, but K1a–K1f leave them almost untouched. These drafts extend K1 rather than replace anything. Each is its own job with the usual owner clip gate, and each runs after K1f and before Job 38 (audio).

### Owner answers, 17 Dec

- **Q1, armour weight:** it costs a little stamina and nothing more; armour doesn't slow the arms. Armour should be plainly useful, and its price is what it costs to make.
- **Q4, weapon making: the middle option.** The bench crafts fixed weapons from the ladder below, as option A. Internally, each weapon is defined as parts (head material and mass, haft length, binding) in `weapon_geometry.gd`, and its physical feel is read from those parts. No save field, no bench part-picker and no per-part meshes yet, so parts crafting (option B) can be added later without rework.
- **Q5, the V1 weapon ladder, in this order:**
  1. **Spears:** crude wooden spear, flint-tipped wooden spear, crafted flint-tipped wooden spear, animal-tooth spear, dino-tooth spear.
  2. **Clubs:** crude wooden club, wooden club, stone club, bone club, barbed bone club.
  3. **Slings:** leaf sling, hide sling, reinforced hide sling.
  4. **Throwing javelins**, on the same tier ladder as the spears.

  **18 Dec update.** K1h adds paired knives and cleavers, each in crude stone, flint, crafted flint, bone and obsidian. Slings and javelins remain in K1i. Separate hand axes and mauls are outside this ladder.
- **Q7, the javelin:** build and test both. The owner wants the held physical arm throw (pull back, sweep forward, release) and keeps the F quick throw for comparison.
- **Q8, the bow:** keep today's draw and release. K1i still adds physical hits, shield stops and the A8 draw art.
- **Q2 and Q3 (owner, 18 Dec).** Obsidian can deflect shallow heavy blows. Armour is permanent. Saves stay unchanged.
- **Q6 (owner, 18 Dec).** A flat blade deals reduced blunt damage. Q9 (owner, 18 Dec) allows a held weapon to deflect an arrow only on actual contact.

### What exists today

- **Armour:**
  - Four slots (body, head, legs, feet) in hide, bone and obsidian tiers (`GameData.ARMOR_DEFS`).
  - Each piece lists hit-zone `coverage`, per-damage-type `resistance` (blunt, slash, stab), `armor_bonus`, `hp_bonus` and `move_mult`.
  - Physical hits still reach HP through the old roll (`UnitCombatAI.resolve_melee_defense`).
  - NPC attackers aim at a bone the target's armour leaves open (`npc_melee_swing.gd` `aimed_bone`).
  - Nothing in the physics changes with armour: no deflection, no extra mass, and no change to stagger or knockdown.
- **Weapon making:**
  - The Weapon Bench makes named weapons and gear from fixed recipes (`GameData.CRAFT_RECIPES`, wood, hide, bone and obsidian, gated by tier).
  - Each weapon is one entry in `GameData.WEAPON_DEFS`, plus a row in `weapon_geometry.gd` for grip, tip, head, haft and weight.
  - Melee weapons: Wooden Club, War Club, Gloom Club, Stone Spear, Great Spear, Flint Dirk, Deep Shiv and Obsidian Cleaver.
  - Damage type is fixed per weapon, whatever part of it lands.
- **Ranged:**
  - The Hunting Bow, the Barbed Javelin (thrown on F) and the Rawhide Sling, plus Archer, Javelineer and Slinger enemies.
  - Projectiles already find the struck hit zone and surface (`HumanUnit.projectile_hit_zone`, `projectile_surface`), stop on a carried shield (`_projectile_shield`) and embed where they land (`embed_projectile`).
  - The bow keeps its own draw and release (`hunting_bow_pose.gd`).
  - Job 31 leaves bow, javelin and mounted weapons out. Side job A8 (the bow draw: an arrow pulled through the bow, a nock and a string) waits "until a bow job exists". K1i is that job.

### K1g: armour on the physical body

**Goal:** armour you can see working in a fight. A blow glances off a bone helm, a heavy plate soaks up stagger, and the wearer pays for it in weight.

- **Armour belongs to the body's parts.** Map each piece's `coverage` zones onto the 12 physical parts. For example, the head piece covers Head, and the tunic covers Chest, Spine and the upper arms. A contact on a covered part reads that piece.
- **Glancing blows on hard armour.** Bone and obsidian pieces deflect a contact at shallow incidence. Obsidian can also deflect a shallow top-band hit.
  - shallow means the angle between the weapon's velocity and the surface normal is past a tuned limit;
  - Bone lets every top-band hit through. Obsidian needs a shallower angle for that band.
  - The weapon slides off along the surface, loses a share of its speed and deals reduced or no damage, with a distinct cue.
  - Hide never deflects.
  - Blunt weapons glance less than edges and points.
- **Damage keeps today's numbers.** Resistance by damage type stays the HP rule, so balance and saves don't move. K1h decides the damage type from how the weapon lands.
- **Impact transfer.** Covered parts pass less of a hit's impulse into stagger and knockdown, by tier, so armour also means you get knocked down less often.
- **Weight (owner, 17 Dec):** armour costs a little stamina while swinging and nothing more. It doesn't slow the arms or balance, and the physical part masses don't change. `move_mult` keeps its role for walking speed. Hide costs nothing. Armour's price is what it costs to make.
- **NPCs.** Tier A NPCs get the same rules. Tier B and Tier C keep the HP rule alone. The duel AI's open-bone aiming stays and is extended: rank 3+ fighters avoid hard-armoured parts, and thrust at gaps.

#### Helmet art follow-up

The owner requested a visual rework of the helmets after approving K1g. Rework the Bone Helm and Obsidian Helm so each is recognisable by silhouette at gameplay distance. Use the Hide Hood as the tier-one reference. Compare front, profile and rear views on the same adult wearer before and after, then check the fit across head and hair variants during movement and combat. Keep equipment IDs, physical coverage, resistance and save data unchanged. Art direction is still open.

### K1h: weapon making and attack styles

**Goal:** each weapon family fights differently because of its shape, and crafting decides that shape.

- **Attack style from the weapon's shape (physics, no new controls):**
  - **Edge alignment.** An axe, cleaver or knife slashes only when its edge leads the contact. Landing flat turns the hit into a weaker blunt one. The edge direction goes into `weapon_geometry.gd`.
  - **Points.** Spears and dirks stab only when the tip leads along the shaft. A sideways contact is a blunt haft blow. This settles the 16 Dec note that the spear "smacks more than it stabs".
  - **Head weight.** A heavy head (club, maul) is slow to start and stop, but carries momentum and knockback. A light weapon recovers fast.
  - **Reach and grip.** A long haft gives reach but is clumsy up close. The deferred grip slide (choking up on a long haft) lands here.
- **Recipe and ID mapping.** The bench and Crafting Pit use fixed recipes. Stone Spear becomes the flint-tipped wooden spear, Great Spear the crafted flint-tipped wooden spear and War Club the Bone Club. The Flint Dirk Pair and Obsidian Cleaver keep their IDs and places on the new ladders. Gloom Club and Deep Shiv remain cave weapons. The barbed javelin and rawhide sling keep their existing recipes.
- **Physical parts.** Each preset selects a grip and animation frame, head material, head mass, length, binding and shaft mass. The result sets reach, inertia, speed limits and push. Existing models scale to the presets. There is no part picker or per-item save record. New stock counts are optional in v5.
- **Attack sets.** Spear thrusts and sweeps, club smashes and sideswings, fast paired knife cuts and jabs, and committed cleaver chops. Both knives can strike independently. A blade landing flat deals 48% blunt damage. A sideways haft hit applies blunt resistance at full base damage. These are tuning values for review.
- **Grip.** Fully draw back a long two-handed spear while holding thrust to shorten the forward reach by 29 cm. Release thrust to return to the full grip.

#### K1h follow-ups

The owner approved the combat changes and accepted the measured cost for now. Three items remain open.

- **Weapon models.** Replace the shared placeholder models so players can distinguish families and grades at gameplay distance. Give cleavers a readable cutting edge. Check the visible tip, edge and grip against physical contact in both views.
- **Left knife cut.** The owner saw the knife tip enter the wielder during the left cut. Rework the grip and wrist path through windup, contact and recovery. Compare both hands from the front, side and first person, including the longest knife. Check that the tip clears the body and the visible blade still lands where damage registers.
- **Weapon Bench.** Show a preview of each weapon and put a resource icon beside each required amount. Improve recipe grouping, readability, affordability and tier feedback, and the path from crafting to equipping. Review both UI scales with all twenty recipes unlocked and check how shortages and locked recipes appear.

### K1i: ranged weapons in physical combat

**Approved 18 Dec.** The owner accepted the performance overrun for now. [Clips, verification and costs](../reviews/JOB_27_K1I_REVIEW.md). The held shot uses middle mouse or rebindable Y. Left mouse also draws a bow or winds a sling. Right mouse cancels. Aim before winding up. The javelin uses forward speed from the simulated shoulder drive. F remains for comparison. The sling follows the tangent at release. A10 is still outstanding.

**Goal:** arrows, javelins and sling stones hit physical bodies like real objects, and the Chieftain aims and releases them with his physical arms.

- **Projectiles hit physical bodies.**
  - A projectile that strikes a Tier A body pushes the struck part with an impulse of mass × speed. It can stagger, and with K1d's thresholds a heavy javelin or a close sling stone can knock a fighter down.
  - It embeds on that physical part, so it moves with the body.
  - K1g's armour applies: an arrow can glance off a bone helm.
- **Shields and weapons stop projectiles physically.** A raised shield's solid body stops arrows and javelins, which stick in it. A held weapon in the path can deflect them. Arrows pass Tier B and Tier C through today's zone test.
- **The Chieftain's ranged controls (owner choice):**
  - **Bow (owner, 17 Dec):** keep today's draw and release (`hunting_bow_pose.gd`). The A8 asset gives the arrow, nock and string.
  - **Javelin (owner, 17 Dec):** build both and test them side by side. The held physical throw is the one wanted: pull back with the mouse, sweep forward and release, so throw speed comes from the arm's real speed, like a melee strike. F keeps the quick throw for comparison. Javelins follow the spear tier ladder.
  - **Sling:** whirl by circling the mouse, and release at the right moment of the circle. The tiers are leaf sling, hide sling and reinforced hide sling.
- **NPC ranged fighters.** Tier A archers and throwers play their draw and throw clips as muscle targets, and they react physically while aiming, so a hit spoils the shot. Their aim error and timing stay as tuned today.
- **Out of scope:** mounted ranged weapons, physical wildlife, and arrows as Jolt rigid bodies. Projectiles stay ray-stepped for cost and only apply impulses on contact.
- **Owner decisions 7–9.** Compare F with the held throw, retain bow draw and release, and allow an arrow to be knocked away only when it intersects the held weapon.

### Checks for K1g–K1i

- **K1g:**
  - A shallow strike on a bone helm deflects, and the same strike on a hide hood lands.
  - Heavy strikes penetrate bone. A shallow heavy strike glances off obsidian and a direct one lands.
  - Armoured parts stagger less than bare parts under the same impulse.
  - Armour adds its small stamina cost to swings, and arm speed doesn't change.
  - HP results match the old resistance table.
- **K1h:**
  - The same swing deals slash damage when the edge leads, and blunt damage when it lands flat.
  - A thrust stabs, and a side contact with the haft doesn't.
  - Head mass and haft length measurably change swing speed and reach.
  - Every family's NPC attack set rolls only its own attacks.
  - If option B is chosen: a made weapon survives save and load, and a save without the field loads the preset.
- **K1i:**
  - An arrow on a Tier A body moves the struck part and embeds on it.
  - A javelin can knock a fighter down past K1d's threshold.
  - A raised shield stops an arrow with no HP loss.
  - The bow, javelin and sling each land through their buttons and hotkeys.
  - NPC archers still hit at their tuned rates.
- **Every stage:** the existing gates, `verify_physical_combat` and the cost rule.

## Checks

- **Existing gates on every stage:** `verify_chieftain_combat`, `verify_held_melee`, `verify_first_person_pov`, `verify_downed_combat`, `verify_tactical_combat`, `verify_combat_mobility`, the cave suite (`verify_opening_cavern`, `verify_cave_expedition`, `verify_cave_threshold`, `verify_shrine_encounter`), `verify_player_gathering`, `verify_boss_mechanics`, `verify_custom_battles` at both scales and `verify_world_prompts`.
- **A new `verify_physical_combat`:**
  - Strikes at the real Waking Hollow room walls.
  - The weapon's depth inside a struck body stays under 3 cm.
  - Three sweep speeds give three strength bands.
  - The tier-A cap is never exceeded in a Custom Battle at 1,500 points.
  - A knocked-down fighter stands within 3 s.
  - The Chieftain stays up under big hits while he has stamina, and goes down under one when he has none.
  - A standing physical body doesn't drift or jitter while idle.
  - LMB moves only the left hand and RMB only the right; both together move both. Each is checked through the input path and through the rebound key, as for any action with a button and a hotkey.
  - A kick, a grab and a thrust each land through their keys.
- **The cost rule:** run the Job 28 benchmarks (`custom-600`, `custom-1500`, `custom-3000`) three times before and after K1c, K1d, K1f, K1g, K1h and K1i, on the same laptop, against Job 37's 4.8 baseline.
  - The physics tick median may rise by at most 0.5 ms.
  - The wall median and p95 must stay inside the baseline runs' spread.

## Files and ownership

- **Code to start from:** `held_melee.gd`, `chieftain_combat.gd`, `player_combat_sweep.gd`, `first_person_viewmodel.gd`, `crag_born_trial.gd` (`pose_held_melee`), `skinned_tribesman_trial.gd` (`PROJECTILE_ZONE_VOLUMES`, `resolve_body_contact`), `npc_melee_swing.gd`, `tactical_combat.gd`, `human_unit.gd` (hit reactions), `human_ragdoll.gd`, `player_controller.gd`, `combat_mobility.gd` and `core/boss_mechanics.gd`.
- **New code:**
  - `entities/physical_body.gd`: the tier-A body, its muscles and balance, grown out of `human_ragdoll.gd`.
  - `entities/physical_chieftain.gd` owns the local player's on-foot drive, capsule handoffs, stamina and level modifiers for the arm motors, grips, kick and chest camera offset. `physical_tier_manager.gd` reserves this body separately from the NPC slots.
  - `entities/physical_recovery.gd` handles Tier A ground contact, the 0.25 s blend, get-up targets and settled corpse pose. `PhysicalBody.should_fall()` owns the threshold. The provisional targets reverse existing falls until approved A10 resources replace them.
  - `entities/weapon_geometry.gd`: a per-weapon table of grip, tip, head and haft sizes and weight.
- **Job 31 (first-person hands, arms and weapons):**
  - **K1 owns** the contact code in `first_person_viewmodel.gd` (where the weapon is and where it stops) and `weapon_geometry.gd`.
  - **Job 31 owns** the meshes, the hand and arm visuals and the grip poses. It fills `weapon_geometry.gd` from side job A1's meshes.
  - K1b lands first; Job 31 rebases on it. The two never run at the same time.
- **Saves:** nothing new is saved. Physical state is transient; anyone knocked down when the game is saved stands on load. The save stays v5.
- **Co-op later:** neither engine is deterministic, so in co-op the host simulates and guests receive results. Nothing in K1 blocks that.

Sources: [Using Jolt Physics (Godot 4.8 docs)](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html), [Godot 4.6 release](https://godotengine.org/releases/4.6/), [the 4.8-stable builds](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable), and the [4.4](https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.4.html), [4.5](https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.5.html), [4.6](https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.6.html), [4.7](https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.7.html) and [4.8](https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.8.html) upgrade guides.
