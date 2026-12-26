# Opening tutorial cavern — design

> **26 December implementation.** [P6](../reviews/P6_ASH_HORN.md) replaces the guardian with Ash Horn and his winged Ascendant form. Only the second defeat opens the pen. Barrius of Ugh accepts three Food and proposes finding a home.

> **25 December implementation.** [P5](../reviews/P5_WAKING_HOLLOW.md) moves the cache before the crawl, replaces the whelp with a cave lion and requires deliberate shrine activation. The two paused lessons frame the route. The old room order below remains a reference for legacy saves.

> **24 December revision.** [Demonic infestation](DEMONIC_INFESTATION.md) and [the new opening sequence](../reviews/OWNER_PLAYTEST_01.md) supersede the boss and companion direction below. Keep this design as the delivered baseline for migration and regression checks.

> **Status: Design approved by the owner (6 Dec 2026), with changes. Phases 1–6 are built.** Phase 1 passed Owner playtest A. Owner playtest C is in the [end-of-queue series](../PLAYTESTS.md#4-new-game-to-the-campfire-owner-playtest-c). This covers [roadmap §8.4](../archive/pre-v1/POST_TRACK_D_PLAN.md#84-opening-tutorial-cavern-follow-up). The owner's decisions are recorded in [§8](#8-owner-decisions).

## 1. Brief

> Plan a separate cavern for the opening sequence. The player learns basic combat, acquires their first weapons, defeats an introductory boss, levels up from that victory, and then hires their first tribesman.

Owner direction (6 Dec 2026):

> New Game starts just outside the cave, with explicit instructions to enter the cave, defeat the Alpha, Bone-Tooth, take in a tribesman, leave the cave, and found your own place wherever you wish. Hiring opens a voiced dialogue with the captive. Once the tribesman is hired, a short tutorial shows the buttons that command them, and it says that not every tribesman is this desperate.

The cavern ties these beats to systems that already exist:

| Beat | Existing system |
| --- | --- |
| Gathering | Manual `[E]` harvests (`tutorial_harvest_count`) |
| Basic combat | Fists, pebble throw, guard and stamina from O18 and Post-Track D Phase 3 |
| First weapons | The Stone Spear and Wood Shield equipment items |
| Level-up | `GameState.award_milestone_xp()`. The first threshold is 100 XP (`PerkSystem.LEVEL_XP[0]`). |
| First tribesman | `FeralRecruitment` captive and join paths, and `VillagerPortraits` for the dialogue |
| Commanding | Warband orders (`HUDDrawers.TACTICAL_ORDER_SPECS`: Follow, Hold, Charge, Retreat, Guard) and Colony roles |
| Founding | The Campfire, which can already be placed anywhere valid in the valley |

## 2. The opening

New Game puts the Chieftain **just outside the mouth of the Waking Hollow**, on the edge of the Awakening clearing. An opening objective card lists five steps, and each one ticks off as the player completes it:

1. **Enter the cave**
2. **Defeat Bone-Tooth, the Alpha of the Hollow**
3. **Take in a tribesman**
4. **Leave the cave**
5. **Found your own place, wherever you wish:** light a Campfire anywhere in the valley

The player leaves the cave armed, at Tribal Level 2, with one follower who already knows how to take orders. There is no fixed place to settle: the Campfire works anywhere the build rules allow, and the guide's text says so.

**The clock:** Day 1 holds at 07:30 from New Game until the player leaves the cave, so the Peace Buffer, rival timers and rations start on emergence. The player can step back outside before finishing; the clock stays held, and the objective card keeps pointing at the cave.

## 3. Route

![Waking Hollow route](opening-cavern-proposal-map.svg)

The route is about 150 m long and takes 8–12 minutes. It is linear, with no flooding and no torch. Embers, glow fungus and daylight cracks light it, so the Hollow Jaw torch loan stays unique to the expedition. It uses the Splitstone rock and shader language from Hollow Jaw.

| # | Room | Teaches | Content |
| --- | --- | --- | --- |
| 0 | **Cave Mouth** (outside) | Look, move, the objective card | The New Game spawn. A short pan shows the mouth, and the card says to go in. The first Chronicle entry is "Awoke before the Waking Hollow". |
| 1 | **Waking Hollow** | Interact, gathering | Cold embers and three gatherables (cave forage, a flint nodule and deadwood). They count toward the guide's harvest goal. |
| 2 | **Crawl Run** | Crouch, fists, guard, pebble throw | A low lip forces a crouch. One weak foe teaches fists, guard and the pebble throw (`F`). This could be a small cave hyena whelp scaled from the existing rig, or the Giant Bat on a short leash. |
| 3 | **Fallen Hunter** | Equip, attack, block, javelin throw | A dead hunter's remains hold the first weapons: a **Stone Spear** and a **Wood Shield**. A hide target teaches the javelin throw. The Weapon Crafting Station is later where weapons are *made*. |
| 4 | **Trial Gallery** | Circling, guard against two foes, stamina | Two light foes attack at once. Across a chasm, the player sees the captive behind a bone fence. |
| 5 | **Boss Den** | Reading tells, dodging, punishing recovery | Bone-Tooth fights in a round den, with pillars that break his line of approach. Downing him awards a one-time milestone of about 100 XP, which reaches **Tribal Level 2** and shows the existing level-up toast. His **loot bundle** holds 5 Food and a hide. |
| 6 | **Captive Pen** | Dialogue and hiring, then commanding | A bone gate opens after the boss. Interacting with the captive opens the hiring dialogue ([§5](#5-the-captive-dialogue)). After the hire, the command tutorial runs here ([§6](#6-command-tutorial)). |
| 7 | **Exit Slope** | Transition | A rising tunnel comes out on the hillside beside the original mouth. A short daylight reveal shows the valley, and a rockfall seals the cavern behind the player. The old mouth stays as a small sealed landmark. |

## 4. The Alpha: Bone-Tooth

Bone-Tooth is a feral exile champion who holds the captive. He teaches block, parry and guard-break, which carry straight into raids and O18 tactical combat. He gives the hiring beat a story reason. He is beaten by being downed (O17 subdue), so the fight never needs a killing blow.

- **Cost:** the existing human rig, gear and tactical AI. No new GLB.
- **Scripted phases:** a spear-thrust tell, a shield-bash guard break, and a stagger window at low health.
- **Afterwards:** he flees through a crack once downed, and his loot bundle stays behind for the player to pick up with Interact.

Old Grin (a hyena matriarch) and a young cave bear were considered and set aside. Hyenas already appear five times in Hollow Jaw, and a bear would pre-empt the Hollow Jaw shrine guardian.

## 5. The captive dialogue

Interacting with the captive, by click or the Interact key, opens a dialogue box. The box shows the captive's portrait and name. World input pauses while it is open, and the valley clock is already held.

The captive speaks one voiced caveman line, which is also shown as text:

> "Christ chap, you've caught me in a bit of a predicament."

The player has two replies:

| Reply | Result |
| --- | --- |
| **Join me** (3 Food) | Spends the Food, frees the captive and adds them to Faction 0. Acceptance is guaranteed. The button shows the cost and is disabled, with the reason, until the player holds 3 Food from Bone-Tooth's loot. |
| **Leave them for the velociraptors** | Closes the dialogue. The captive stays bound, and the player can talk to them again before leaving. If the player leaves the cave without them, the rockfall seals the cave, the Chronicle notes it, and the guide's follower step points to roaming ferals instead. The opening never blocks progress. |

**Voice line:** a short OGG of Brok's line plays through the `SoundManager` positional voice pool with the Master and SFX preferences. The text stays on screen for players with audio off. Phase 6 uses an offline provisional reading for [Owner playtest C](../PLAYTESTS.md#4-new-game-to-the-campfire-owner-playtest-c).

## 6. Command tutorial

As soon as the tribesman joins, a short step-by-step card teaches commanding. Every key shown comes from the live Preferences bindings, and each order also works from its HUD button:

1. **Select your tribesman**: click them or open the Inspector.
2. **Follow** (`F1`): they walk at your heel.
3. **Hold Position** (`F2`): they stay put. Walk away to see it.
4. **Charge** (`F3`), **Retreat** (`F4`) and **Guard Base** (`F6`): described, with a note on when each is useful.
5. **Roles** (`[C]` Colony): once you have founded a camp, you can assign them a job.

The card has to complete Follow and Hold to finish. Those set the guide's existing "ordered" flag.

It ends with this note:

> Not every tribesman is this desperate. Roaming ferals in the valley are wary. Most take several Food offerings before they trust you, or you can subdue them and win them over at a Shaman Shack.

The note matches the current rules: a first offer has a 35% chance, each further offer adds 20%, and the third is guaranteed.

## 7. Awakening Guide changes

The opening objective card covers the cavern. The guide then continues:

- **Step 1 (harvest):** complete from the cavern gathers.
- **Step 2:** becomes "Found your own place" (light a Campfire anywhere). Its log no longer points at the clearing.
- **Step 3 (camp):** the weapon and Level 2 gates are already met, so the step keeps the Sleeping Hut and Shaman Shack. The Weapon Crafting Station becomes the next suggested build, for crafting weapons for future followers.
- **Step 4 (follower):** becomes "Win a second follower" from a roaming feral, by several Food offerings or by subduing one. If the player left the captive behind, it reads "Win your first follower".
- **Step 5 (orders):** unchanged, but its order requirement is already met by the command tutorial.

`tutorial_step` keeps its numbering, so saves stay compatible.

**O17 change (approved):** O17's "solo start, camp and Level 2 before the first recruit" requirement is replaced. The first recruit now happens in the cavern. The scripted hire bypasses the roaming-feral gate (a Campfire and Level 2). Roaming ferals keep that gate.

## 8. Owner decisions

| # | Decision | Approved |
| --- | --- | --- |
| 1 | Where it starts | **Changed:** New Game starts just outside the cave mouth, with explicit objectives: enter, defeat Bone-Tooth, take in a tribesman, leave, and found a place anywhere. |
| 2 | The boss | Bone-Tooth, the feral exile Alpha, downed rather than killed. |
| 3 | The first tribesman | The boss's captive, hired with a guaranteed Food offering through a voiced dialogue ([§5](#5-the-captive-dialogue)). The tutorial explains that other tribesmen take several offerings. This replaces O17's "solo until Level 2". |
| 4 | Level-up | A one-time boss milestone that reaches Tribal Level 2. |
| 5 | Weapons | A Stone Spear and Wood Shield from the Fallen Hunter. The Weapon Crafting Station stays for crafting weapons for followers. |
| 6 | The valley clock | Held at 07:30 on Day 1 until the player leaves the cave. |
| 7 | After leaving | A rockfall seals the cavern. The mouth stays as a small landmark. |
| 8 | Opting out | New Game offers "Awaken at the Waking Hollow" (the default) or "Awaken in the Valley". The guide's Skip moves the player out and grants everything: spear, shield, Level 2, the follower and the command tutorial's flag. |
| — | Added | The command tutorial after the hire ([§6](#6-command-tutorial)). |

Details the owner did not specify, decided here and open to change at playtest:
- Refusing the captive can be undone until the player leaves the cave.
- "Join me" costs 3 Food, the existing offering cost. Bone-Tooth's loot holds 5.
- The exit comes out beside the original mouth, so the player does not backtrack.

## 9. Engineering outline

- **Module:** a lean `scripts/systems/opening_cavern.gd`, with `opening_cavern_layout.gd` built on the Hollow Jaw sector and Splitstone builders. The shared pieces move into a stateless helper. `CaveExpedition` (1,670 lines, single-site and torch-driven) is left untouched, and Hollow Jaw save fields are not touched.
- **Campaign start:** `GameState.start_new_campaign()` populates the valley as today. It then places the Chieftain at the cave-mouth spawn on the clearing edge, holds the clock and shows the objective card. The interior is isolated, like Hollow Jaw, with its origin offset from Hollow Jaw's.
- **Dialogue:** a small reusable `scripts/ui/dialogue_box.gd` (new), opened through the HUD. It shows a portrait from `VillagerPortraits`, the line, a voice cue and up to four replies. It blocks world input through `blocks_world_input()`, and Esc picks the last ("leave") reply. Replies work by click and by number keys.
- **Save v5 (optional):** an `opening_cavern` dictionary. It holds `active`, `objective`, `beat`, `gathered`, `cache_taken`, `loot_taken`, `defeated` (foes and boss), `captive_unit_id` or `captive_state`, `refused`, `command_tutorial`, and `completed`. A load inside the cavern restores the player at the last room checkpoint. A missing or invalid block falls back to "completed", so old v5 saves load unchanged.
- **Input and HUD:** `PlayerController` and HUD world-input blocking work as they do in Hollow Jaw. Prompts follow the live Preferences bindings. The World Map and Valley Radar show the cave-mouth anchor while the player is inside.
- **Assets:** target ≤ 1.5 MiB new. Rock is procedural Splitstone, with no GLB. New pieces: the hunter remains, bone fence and gate, hide target, the captive bindings, the loot bundle, and one voice OGG. Every creature and human reuses an existing rig.
- **Verification:**
  - A new `verify_opening_cavern.gd` covers:
    - the objective card ticking through all five steps
    - every beat with both the button and the hotkey
    - the boss phases and loot, and the Level 2 toast
    - both dialogue replies by click and key, Join me disabled without Food, and the voice cue
    - the command tutorial's orders by button and hotkey
    - emergence and the clock release, and founding away from the clearing
    - skip and the New Game choice
    - warm and cold loads in each room
  - Re-run the opening tutorial, campaign save, campaign UI, chieftain and tactical combat, First-person POV, O4B pacing and GLB assets suites.

### Phase 1 as built

- **Modules:**
  - `scripts/systems/cave_shell.gd` holds the stateless sector, wall and Splitstone builders. `hollow_jaw_layout.gd` now uses it, and its geometry stays byte-identical.
  - `opening_cavern_layout.gd` lays out 16 sectors (the two chasm sectors cannot be walked) at an origin 400 m from Hollow Jaw.
  - `opening_cavern.gd` owns state, the exterior mouth, the interior, transitions and saves.
- **Shared interior contract:**
  - `GameState.active_interior()` returns whichever interior is active, and `interior_at(point)` finds one by position. Player movement, camera, projectiles, knockback, the World Map and the Valley Radar route through these two helpers.
  - `GameState.is_world_held()` freezes the clock at 07:30 on Day 1, the Peace Buffer, raids, rival processing and the colony simulation until the player leaves the cave.
- **Stand-ins:**
  - The Fallen Hunter cache, the Bone-Tooth capsule and the captive capsule are placeholders, each taken with Interact.
  - Bone-Tooth grants the `opening_cavern_alpha` milestone (Level 2) and opens the bone gate.
  - The captive follows the player out as a Forager. The fight, the dialogue and the command tutorial arrive in Phases 2–4.
- **Before playtest A (owner requests, 6 Dec 2026):**
  - The cave start removes the valley start's Day 1 wanderers, and the log no longer asks for them. Wanderers arrive from Day 2 far out in the valley, as before.
  - `FeralRecruitment` refuses food offers and Healing Shack deliveries while the world is held, so the captive is the only tribesman taken in before leaving the cave.
  - The objective card's Skip asks first ("Skip the cave" or "Keep playing", and Esc keeps playing).
  - Inside the cave the guide beacon shows only a ground arrow. It follows the walking route (`ROUTE` in the layout), room by room, to the current goal: the den, then the Captive Pen, then the Exit Slope.
  - The pause menu offers **Return to Last Checkpoint** inside the cave.
  - The player's own Chieftain nameplate has a smaller, fixed screen size everywhere.
  - The mouth sign has a fixed screen size and is the only prompt at the start.
- **Phase 1 save block:**
  - The optional v5 `opening_cavern` block holds `state` (pending, completed or skipped), `active`, `entered`, `cache_taken`, `boss_defeated`, `tribesman_taken`, `left_cave`, `checkpoint` (0–6), `mouth_position` and `mouth_yaw`.
  - If the block is missing or invalid, the game has no opening and moves a leader saved inside the cave to safety.
  - Phase 4 extends the block with the fields listed above.

### Phase 2 as built

- **Room 1, gathering:**
  - Three gatherables stand by the embers: cave forage (2 Food), a flint nodule (1 Flint) and deadwood (2 Wood).
  - Interact takes each one within 2.4 m. The HUD's action button does the same, labelled with the live Interact binding.
  - Each gather is booked under `GATHERING` and credits the guide's harvest goal through the same solo-harvest hook as the player nodes.
- **Room 2, the whelp:**
  - A Hyena Whelp (30 HP, 3 damage) waits in the Whelp Nook. It is Hollow Jaw's hyena rig at 0.62 scale, with the same Snap stages, strike probe and hit-stop.
  - Its bite is tested against the chieftain's whole body column, so the small jaws can land. Its first snap logs a warning to guard.
  - It notices the leader only inside its own sectors and in line of sight. Knockback never carries it out of its room.
  - Fists, guard and the pebble throw (`F`) all work on it.
- **Third-person strikes on foot:** a strike pitches down to a hostile animal in front, as saddle strikes already do. This applies only when the animal's body sits more than 0.35 m below the chest and the flat swing would miss it. Before this, a chest-high swing passed over the whelp. People, a grown hyena and anything else a flat swing already meets are unchanged, and first person still aims with the view.
- **Room 3, the Fallen Hunter:**
  - A bone skeleton holds the hunter's Stone Spear and Wood Shield. Interact or the action button takes and equips both.
  - The hide target stands on the rock layer. A javelin that `Projectile3D` stops there sets `target_struck`. A pebble on it only points the player to the spear.
- **Room 4, the Trial Gallery:** two Gallery Hyenas (0.8 scale, 44 HP, 4 damage) close in from opposite sides, while the captive is visible across the chasm.
- **Tutorial foes:**
  - Every foe carries the `opening_foe` meta, so it leaves no harvest and pays no XP. Food stays gated for Phase 4's hire.
  - Each defeat is recorded by id, and a defeated foe is not rebuilt when the interior is.
- **Coaching:** the objective card shows a hint for each room. The HUD shows a contextual action button (gather, take the spear and shield, step outside, face Bone-Tooth) that matches the Interact key, and refreshes whenever the action or hint changes.
- **Save:** the optional block adds three fields:
  - `gathered`: gather ids.
  - `defeated`: foe ids.
  - `target_struck`: a bool.

  The two lists keep only unique, non-empty strings, up to 32. A non-bool `target_struck` reads as false. Older blocks without these keys load unchanged.
- **Verification:** `verify_opening_cavern.gd` covers every gather by key and by button, the whelp's notice, a pebble hit, a guarded bite, and fists in third person. It also covers the remains and the gear by button, the javelin into the target, both hyenas attacking and falling to the spear, and the Phase 2 state across F9, warm F10 and cold Continue. Legacy and malformed blocks are checked too, for 128 checks in all.

### Phase 3 as built

- **Module:** `scripts/systems/opening_cavern_boss.gd` is a stateless helper that holds Bone-Tooth's spawn, phases and flee. His state is a Dictionary meta on the unit. `opening_cavern.gd` owns his life cycle, the den checkpoint, the gate, the loot and the save. `HumanUnit` hands his frames to the cavern (`process_cave_boss`), and a lethal blow lands in `on_boss_downed` instead of death.
- **Bone-Tooth:**
  - He uses the shared human rig with the Stone Spear and Wood Shield, a Crag-born spearman in bone-toggle pelts. He has 160 HP, and his faction is the opponent (-4), hostile to the player only.
  - He is a child of the cavern interior, so he is never written as a valley unit. He is in the spatial index while he fights and leaves it when downed or unloaded.
  - O18 rules apply on his side: the guard, parry and guard break of a defending NPC, hit-stop, and stun. He raises his shield against a Chieftain swing he can see coming, at most once every 1.7 s.
  - Rock rays decide his sight. Knockback and his own steps slide around the three den pillars and never carry him out of the den. His animation step sees no knockback, because HumanUnit's own knockback step clamps to the valley's bounds, far outside the cave.
- **His pattern:** thrust, thrust, bash. Below 35% health it becomes thrust, bash, with shorter gaps.
  - **Spear thrust:** a 0.6 s tell with the spear drawn back to the shoulder, then the shared O18 spear swing played 1.45 times slower, for 12 damage. A held guard takes 35% of it. A guard raised just before contact parries it (or deflects it, blade on blade) and staggers him. Recovery is 1.05 s, or 1.6 s after a parry.
  - **Shield bash:** a 0.75 s crouched coil, then a 1.7 m lunge behind a raised shield. It breaks a held guard: the guard drops, the Chieftain loses 40 stamina and staggers for 0.95 s, and takes 3 damage. Unguarded it hits for 8 with a chance of knockback. A dodge roll or step aside makes it whiff into a 1.35 s recovery. [Job 15b mobility](COMBAT_MOBILITY.md#job-15b-as-built)
  - **Stagger:** the first time he falls below 35% health he is stunned for 2.6 s, with a popup and a log line.
- **Checkpoint and retry:**
  - Reaching the den sets the checkpoint at the den threshold, in the Den Approach, facing in.
  - At the threshold the card offers **Challenge Bone-Tooth**. He also wakes when the Chieftain enters the den within 12 m and in sight, or strikes him.
  - Pause → Return to Last Checkpoint, or a blow that would fell the Chieftain, puts the Chieftain at the threshold at full health. An undefeated Bone-Tooth goes back to full health and waits again. The Chieftain never dies in the den.
- **Defeat:**
  - A lethal blow downs him (O17 subdue): he kneels at 1 HP and leaves the index and collision. Then he flees to a crack in the east wall and unloads, with no corpse, Food or XP.
  - The one-time `opening_cavern_alpha` milestone reaches Tribal Level 2 with the existing toast. The bone gate opens and his bundle appears by the south fire.
  - The objective card points to the bundle, then through the gate, where **Go through the bone gate** steps the Chieftain to the Captive Pen side.
- **Loot:** Interact or the card's **Take Bone-Tooth's bundle** button gives 5 Food and a hide, once.
- **Save:** the optional block adds `loot_taken` (a bool; anything else reads false). Older blocks load with the bundle waiting if Bone-Tooth was already defeated. A load before his defeat rebuilds one waiting Bone-Tooth. Job 15a preserves his saved HP through the optional `boss_hp` field. [Boss mechanics](BOSS_MECHANICS.md#job-15a-as-built)
- **Unchanged:** Skip still grants the spear, shield, Level 2 and the follower, but not the bundle. Phase 4 replaced the Phase 1 captive stand-in.
- **Verification:** `verify_opening_cavern.gd` covers:
  - the checkpoint, the Challenge button and Interact key, and the pillars against rays, sight and knockback
  - a guarded thrust and its punish, his shield, a first-person parry, a guard-breaking bash and a first-person dodge
  - the stagger, both kinds of retry, the defeat, flee and unload with Level 2 once, the gate, and the bundle by button and by key
  - F9, warm F10 and cold Continue before his defeat, before the loot and after it, and an older block without `loot_taken`

  With the earlier phases this makes 188 checks.

### Phase 4 as built

- **Modules:**
  - `scripts/systems/opening_cavern_captive.gd` is a stateless helper that holds the bound captive's spawn, the follower's spawn and both one's frames.
  - `scripts/ui/dialogue_box.gd` is the dialogue box. `campaign_overlays.gd` hosts it, and `hud_controller.gd` routes its keys.
  - `opening_cavern.gd` owns the dialogue, the hire, the command tutorial and the save.
  - `HumanUnit` hands the captive's and follower's frames to the cavern through the `opening_captive` and `opening_follower` metas.
  - Interact still goes through `player_interaction.gd` and the interior's `interact()`.
- **The captive:**
  - Brok, a Crag-born `HumanUnit` on the shared rig, is tied to a stake in the Captive Pen. He is a child of the interior, with faction -1 and no collision, and stays outside the spatial index.
  - The card offers **Talk to the captive**, and his label shows the live Interact key.
- **The dialogue:**
  - It shows his portrait, his name and the §5 line, and blocks world input.
  - The Chieftain speaks first in the chosen voice through `ChieftainProfile.chieftain_speaks()`, and Brok answers after the `reply()` beat.
  - **Join me (3 Food)** is chosen by `1` or a click. It is disabled, with the reason shown, until Bone-Tooth's bundle is taken and 3 Food is held.
  - **Leave them for the velociraptors** is chosen by `2`, Esc or a click.
  - **Gap:** there is no new voice clip. Brok answers from the shared `voice_interact` cue, and the §5 clip moves to Phase 5.
- **Hiring:**
  - Join me spends 3 Food. Brok joins Faction 0 as a warrior where he was tied, the card ticks, and the Chronicle records it.
  - In the cave, Follow and Charge walk him at heel, with a breadcrumb trail around corners and a snap behind the Chieftain after a stall. Other orders hold him in place.
  - On the climb out or on Skip, he steps out beside the Chieftain on Follow as an ordinary colonist.
- **Refusing:** he stays bound and can be asked again. Leaving without him seals the cave, writes a Chronicle entry, and turns the guide's step 4 into "Win your first follower".
- **Command tutorial:**
  - The card asks for **Follow**, then **Hold Position**, by the live `[G]` then number keys (or `[F1]`/`[F2]` under `--combat-layout-a`), or by the order strip's buttons.
  - Hold completes the lesson and sets `tutorial_ordered`. The log then describes Charge, Retreat, Guard Base and `[C]` roles, and ends with the §6 note.
  - An unfinished lesson stays on the card after the exit.
- **Guide:**
  - On the Waking Hollow route, steps 1–3 have their own logs, and step 3 names the Weapon Bench next.
  - Step 4 needs a second recruit after a hire ("Win a second follower"), or the first after a refusal ("Win your first follower").
- **Save:**
  - The optional block adds `captive_unit_id` (a whole number), `refused` (a bool) and `command_tutorial` (0–3), each validated with a default.
  - A follower saved in the cave is moved back to the Chieftain's heel on load.
- **Verification:** `verify_opening_cavern.gd` adds:
  - F9, warm F10 and cold Continue in every room
  - the dialogue by button and by key, the voiced beat, both disabled reasons and every reply route
  - the hire, Follow by button and Hold by key, with the heel walk and the hold
  - Brok leaving with the Chieftain
  - the Phase 4 save keys

  This makes 251 checks. [Review](../reviews/JOB_7_CAVERN_PHASE_4_REVIEW.md)

### Phase 5 as built

- **Modules:**
  - `scripts/systems/opening_cavern_dressing.gd` is a stateless helper. It places the room dressing, fits wall veins, torches and glow worms to the Splitstone shell, and adds the room lights and the daylight shafts. `opening_cavern.gd` calls it from `_add_lights()` and flickers its fire lights in `_process`.
  - The gameplay props stay on `opening_cavern.gd` and keep their node names and verifier-read references. Only their visuals changed: the gatherables, the Fallen Hunter with his Stone Spear and Wood Shield, the hide target (its box collider is unchanged), the chasm fence, the bone gate, the loot bundle and the captive's stake.
  - Twelve new GLBs live in `assets/models/cave/waking_hollow/`, built by `tools/assets/generate_waking_hollow_dressing.py`. The rest reuse the cave, lore and settlement GLBs.
  - `splitstone_cave.gdshader` gains a `hollow_surface` switch, which `Layout.hollow_material()` sets on both shells. Hollow Jaw is unchanged.
- **Rooms:**
  - Mouth Tunnel: a daylight shaft, fallen rock and shelf fungus.
  - Waking Hollow: the ember pit, a sleeping pelt, a tipped pot, three stalagmites, glow fungus and an ochre vein. Soot darkens the rock above the embers.
  - Crawl Run, Low Lip and Whelp Nook: damp green-grey stone, glow fungus and glow worms on the roof, and the whelp's gnawed bones.
  - Fallen Hunter: pale stone under a daylight crack, the skeleton on his hide with the spear and shield, the ochre-ringed hide target, a flint vein and stalagmites.
  - Trial Gallery: cold blue-grey stone, tall stalagmites, old kills and rubble, fungus on the chasm rim and five lashed bone-fence sections across the far side.
  - Den Approach: two skull totems and a torch.
  - Bone-Tooth's Den: iron-red stone with soot, his hearth and roast spit as the two fires, a pelt bed, a tanning frame, bone piles, a totem and two torches. The bone gate is four tall fence sections inside a tusk frame; the frame stays after the gate opens.
  - Captive Pen: warm ochre stone, a brazier, a torch, a warning totem and bones. The captive's post, bowl and mat stay; only the bindings (`CaptiveStake`) go when he is freed.
  - Exit Slope: a daylight shaft, rubble and fungus.
- **Lights:** 19 shadowless OmniLights (budget 20), at most 7 reaching any room's station. The ember pit, both den fires, the brazier and five torches flicker.
- **Collision:** most dressing can be walked through. Stalagmites, three totems and the brazier have small posts on the world layer only, at least 1.4 m off the walking route and every prompt. The den pillars keep their box colliders and take the Splitstone material.
- **Voice clip at Phase 5:** Brok answered from the shared `voice_interact` cue. The Phase 4 takes used an external service and the custom clip was deferred to Phase 6.
- **Verification:** `verify_opening_cavern.gd` checks that the dressing GLBs load, the light budget holds, the shafts are present and no solid piece stands on the route or by a prompt. `capture_waking_hollow_rooms.gd` tours ten stations in both views and records frame times. [Review](../reviews/JOB_14_CAVERN_PHASE_5_REVIEW.md)

### Phase 6 as built

- The cave-mouth card offers Enter within the same reach as Interact. After the boss the beacon leads to his bundle, then the pen. Refusing Brok leaves the dialogue available and directs the player to the Exit Slope. The banner, card and guide carry the refusal into the valley and point to the Campfire.
- Brok keeps his Hold order and post across warm and title loads. Following Brok is restored at the Chieftain's heel. At emergence the same warrior steps out on Follow beside the Chieftain.
- A cave rumble fades in using the ambience preference. Surface ambience and peaceful music return on stepping back out, emergence or Skip. Cavern combat music gives way to valley music even on a quick exit.
- A short chase boom and a shorter ceiling transition clear the Whelp Nook. The den pillars have faceted Splitstone surfaces over the original box colliders. Pale limestone and blue-grey rock read more clearly in the hunter's chamber and gallery.
- Brok's line uses a provisional offline OGG take. The Chieftain speaks in their chosen voice and Brok replies through the same positional voice pool, controlled by the Master and SFX preferences. The line remains visible in the dialogue.
- The extended `verify_opening_cavern` runs through the creator to Campfire placement via the Build drawer, alternates card and key routes with `--capture-review`, and forks the saved pen to check refusing Brok through founding. It also checks Skip and the Valley start. [Job 15 review](../reviews/JOB_15_CAVERN_PHASE_6_REVIEW.md)

### Delivery phases

| Phase | Deliverable | Checkpoint |
| --- | --- | --- |
| 0 | This design approved | **Done:** owner sign-off on 6 Dec 2026 |
| 1 | Walkable blockout, the cave-mouth start and objective card, emergence and skip | **Done:** 112 checks passed, then Owner playtest A |
| 2 | Rooms 1–4 tutorial beats, weapon cache and light foes | **Built:** every prompt works by button and hotkey, and `verify_opening_cavern.gd` passes 128 checks |
| 3 | Bone-Tooth and his loot | **Built:** `verify_opening_cavern.gd` passes 188 checks. Next: **Owner playtest B**, the boss fight ([review](../reviews/JOB_4_BONE_TOOTH_REVIEW.md)) |
| 4 | Captive dialogue and voice line, hiring, command tutorial, Level 2, the guide rework and saves | **Built:** warm and cold loads in every room, and `verify_opening_cavern.gd` passes 251 checks. The voice clip moves to Phase 5 ([review](../reviews/JOB_7_CAVERN_PHASE_4_REVIEW.md)) |
| 5 | Art and dressing pass | **Built:** captures of every room in both views and per-room frame times; `verify_opening_cavern.gd` passes 285 checks with `--capture-review`. The voice clip moves to Phase 6 ([review](../reviews/JOB_14_CAVERN_PHASE_5_REVIEW.md)) |
| 6 | Integration and sign-off, and Brok's voice clip | **Built:** New Game to the Campfire, with Skip and refusal branches and a provisional offline voice take. [Review](../reviews/JOB_15_CAVERN_PHASE_6_REVIEW.md). Owner playtest C moves to the [end-of-queue series](../PLAYTESTS.md#4-new-game-to-the-campfire-owner-playtest-c). |
