# Combat mobility and NPC parity

> Tickets D0–D2, Job 15b. Added 10 Dec 2026 to run right after Boss Fight Mechanics (Job 15a) and before Phase 6R polish (Job 16), so dodge rolls, double jumps, and air attacks are playable against the new bosses. Order, owners and gates live in the [V1 queue](../V1_QUEUE.md).
>
> Code references name the file and symbol at `6872ccd`.

## Locked requirements (owner, 10 Dec 2026)

1. **Dodge roll with cooldown:** upgrade the current on-foot dash (`player_controller.gd` `_try_dash()`, `_dash_cd`) into a dodge roll with an explicit cooldown, i-frames/evasion window, and a third-person **roll animation** (plus matching first-person camera/viewmodel feedback).
2. **Double jump & air attacks:** add on-foot **jump** and **double jump** to the Chieftain (distinct from mounted `is_airborne()` flight), and allow **attacks from the air** (aerial swings / plunge strikes).
3. **NPC parity:** NPCs (`unit_combat_ai.gd`, `tactical_combat.gd`) can also perform cooldown-gated dodge rolls, jumps/double jumps, and air attacks in combat while staying within navigation and cave interior bounds.

## Tickets

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes: **S** scripted Forward+ verifier, **R** rendered capture or playtest, **O** owner approval.

**D0 — Dodge roll, cooldown & roll animation (`player_controller.gd`, `skinned_tribesman_trial.gd`, `human_unit_visuals.gd`, `first_person_viewmodel.gd`).**
- **Cooldown & feel:** preserve `_dash_cd` (`2.0 s` base × `PerkSystem.get_leader_dash_cd_mult`) and `ChieftainCombat.DASH_COST` stamina gating; tune roll duration, burst impulse, i-frame window, and recovery.
- **Animation:** author/register a `Roll` clip in `moves/village/` and `skinned_tribesman_trial.gd` for the 17-joint V2 tribesman skeleton; trigger it on third-person dodge roll and pair with first-person viewmodel roll/duck motion.
- **Save risk:** none.
- **Acceptance:** S (in D2) and R capture of third-person and first-person dodge roll.

**D1 — Double jump & air attacks (`player_controller.gd`, `player_combat_sweep.gd`, `chieftain_combat.gd`, `skinned_tribesman_trial.gd`).**
- **On-foot jump & double jump:** add jump input and an air-jump counter (reset on `is_on_floor()`), keeping mounted flight `is_airborne()` separate and unchanged.
- **Air attacks:** allow melee windup and contact sweeps while on-foot airborne (`_can_use_melee()`, `player_combat_sweep.gd`), with downward/plunge reach and clean landing recovery.
- **Animation:** register `Jump`, `DoubleJump`, and `AirAttack` clips in `skinned_tribesman_trial.gd` and `human_unit_visuals.gd`.
- **Save risk:** none.
- **Acceptance:** S (in D2) and R capture of double jump and air attack.

**D2 — NPC combat mobility parity & `verify_combat_mobility.gd` (new).**
- **NPC AI (`unit_combat_ai.gd`, `tactical_combat.gd`, `human_unit.gd`):**
  - Add cooldown-gated NPC dodge rolls (e.g. reacting to incoming heavy/boss telegraphs or ranged threats) and tactical jump / double-jump + air-attack opportunities.
  - Guard all NPC rolls and jumps with `ValleyNavigation` / `CaveInteriorCommon` bounds checks so units never roll or leap off cliffs, into deep water, or out of cave interiors.
- **Verifier (`scripts/tools/verify_combat_mobility.gd`):**
  - Player dodge roll enters cooldown, triggers roll animation/state, and blocks spam until cooldown expires.
  - Player can jump, double jump, and land an air attack on a target.
  - NPCs execute cooldown-gated dodge rolls, jumps/double jumps, and air attacks without leaving valid nav/cave bounds.
- **Regressions:** `verify_chieftain_combat`, `verify_tactical_combat`, `verify_downed_combat`, `verify_first_person_pov`, `verify_opening_cavern`, `verify_cave_expedition`, `verify_boss_mechanics`.
- **Save risk:** none (runtime combat state only; no new required save fields).
- **Acceptance:** S, R, and O playtest.

## Job 15b as built

- **Space** rolls along held movement or the Chieftain's facing. It spends 26 stamina and uses the existing two-second cooldown and perk multiplier. The 0.42-second action includes 0.24 seconds of evasion and 0.17 seconds of recovery. The HUD shows the cooldown. First person lowers the eye line and tucks the arms, with a smaller dip and level horizon in Reduced Motion.
- **Alt** jumps and a second press gives one additional jump until landing. Both foot bindings are configurable in Settings → Controls. Mounted Space input still takes off or climbs. Releasing a melee windup while on foot in the air uses a downward swept strike with 0.45 m extra reach.
- Warriors near the Chieftain can roll on a heavy tell, ranged aim or boss warning. A melee warrior can jump to close on an archer or strike into boss recovery. A second jump carries them across a remaining gap, and a descending strike uses the same blade arc as the Chieftain. Navigation and cave rock and sectors bound the planned and actual move. Brok can react when following or charging inside the hollow.
- The movement clocks and air-jump counter are runtime state. No campaign save fields were added. Tuning is provisional for [Sessions 3 and 7](../PLAYTESTS.md).
