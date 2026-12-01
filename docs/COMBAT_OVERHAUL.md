# Phase O18 — Tactical Combat Overhaul (Gameplay Design)

> **Status: Proposed** — Prioritized post-O12 phase (**Phase O18**, ahead of [Phase O14 — The Living Tribe](LIVING_TRIBE.md), [Phase O15 — The Living Valley](LIVING_VALLEY.md), and [Phase O16 — The Living Wilderness](LIVING_VALLEY.md#10-phase-o16--the-living-wilderness-deferred--proposed); can run right after or alongside [Phase O17 — Opening & Feral Recruitment Overhaul](OPENING_OVERHAUL.md)). Builds directly atop O5 (hit zones, wounds, ragdolls, Layout B chieftain combat), O11 (mounted combat), and O13 (voices and weapon knockback). Do not begin gameplay implementation until O12 completes (or explicit owner sign-off is given).

**Companion specs:** [Opening & Feral Recruitment Overhaul (O17)](OPENING_OVERHAUL.md) · [Overhaul Plan](OVERHAUL_PLAN.md) · [Performance Baseline](PERFORMANCE.md)

---

## 1. Creative Vision & Motivation

Phase O5 gave Christ Fallow directional chieftain combat, posed weapon sweeps, anatomical hit zones, wounds, and ragdolls. However, NPC-versus-NPC and warband melee still reads too much like characters **walking straight at each other and trading unblocked swings**, while ranged troops rely on simple stand-and-backpedal logic.

**Owner Direction (1 December 2026):** Overhaul the combat loop so clashes read as physical, reactive Stone Age fights:
1. **Active Blocking & Guard Play:** Fighters raise shields/weapons to block and occasionally parry incoming strikes instead of absorbing every swing face-first.
2. **Tactical Footwork & Movement:** Units circle, space to their weapon's reach, take brief recovery steps between exchanges, and flank rather than piling straight into one point.
3. **Stun / Daze Chances:** Heavy blows, head hits, blunt impacts, and guard breaks carry a small chance to briefly stun targets, creating visible openings.
4. **Ranged Troop Overhaul:** Archers and Javelineers behave like real skirmishers and back-line fire support—holding firing lanes, repositioning laterally, and firing legible volleys.

---

## 2. Core Owner Requirements vs. Adjustable Design Proposals

| Parameter / Decision | Status | Summary |
| :--- | :--- | :--- |
| Active NPC blocking, combat footwork/movement, small stun chances, and improved ranged troops | **Core Requirement** | All four pillars are required so battles stop looking like static straight-line collisions. |
| 25 m fidelity radius & 30v30 frame-budget protection | **Core Requirement** | Full tactical footwork, blocking stances, and stun choreography run inside the O5 ~25 m fidelity radius; distant units use lightweight simplified resolution to protect `C6`/`Q6A` budgets. |
| Block probability, posture/stamina cost, and guard-break rules | **Adjustable Proposal** | Proposed: NPCs guard based on rank, weapon/shield class, and stamina (`NPC_STAMINA_MAX`); blocking consumes stamina and triggers guard-break stagger when depleted. |
| Stun chance & duration | **Adjustable Proposal** | Proposed: small base chance (`~8–15%` scaled by blunt/heavy strikes, head zone hits, or guard break) for a `0.8–1.2 s` stun, followed by a `4–5 s` stun-immunity window to prevent stunlocking. |
| Ranged troop roster & skirmish rules | **Adjustable Proposal** | Upgrades existing Archers and Javelineers (with optional future Slinger slot if approved); back-line lane keeping, lateral strafe/reposition, clear draw/throw telegraphing, and friendly-line awareness. |

---

## 3. Pillar 1 — Active Blocking, Parrying & Guard Breaks

- **NPC Guard State:** Melee units (Spearmen, Club/Axe fighters, Knife Raiders, Leaders, and skilled rivals) actively raise guard between attack beats or when reading an incoming melee wind-up inside the 25 m fidelity radius.
- **Class & Rank Differentiation:**
  - Higher-rank warriors and defensive classes (e.g., Spearmen / shielded fighters) hold steadier guards and have a modest chance to **parry** (deflecting with a brief counter-window).
  - Light/aggressive classes (e.g., Knife Raiders, Feral Cavemen) block less often and rely more on lateral footwork and aggression.
- **Stamina / Posture Economy:** Blocking reduces or negates HP damage (allowing small chip damage from heavy/blunt weapons) at the cost of `_npc_stamina`. Running out of stamina on a heavy block triggers a **Guard Break** (brief stagger/stun opening).
- **Chieftain Readability:** Player strikes against a blocking NPC produce distinct wooden/stone clash VFX, block SFX, weapon recoil, and reduced damage—rewarding feints, heavy/blunt swings, flanking, or timing counter-parries.

---

## 4. Pillar 2 — Combat Footwork, Spacing & Engagement Slots

Replaces straight-line "walk directly at target center" steering in [`melee_approach.gd`](../scripts/entities/melee_approach.gd) and [`unit_combat_ai.gd`](../scripts/entities/unit_combat_ai.gd):
- **Engagement Slots (No Clump Stacking):** Each engaged target exposes radial engagement slots around its perimeter so attackers naturally fan out and flank instead of stacking on one vector. Units waiting for an open slot circle slightly outside reach rather than pushing blindly into allies' backs.
- **Weapon-Reach Spacing:** Fighters maintain a preferred combat band suited to their weapon (Spearmen hold further out at spear tip range; Club/Knife fighters press inside reach).
- **Active Exchanges & Micro-Movement:**
  - Between swings, fighters perform short lateral circle steps (`strafe_dir`), brief half-step retreats while recovering stamina, or short lunge steps on attack release.
  - Flanking fighters attempt to step around an opponent's guard arc when multiple allies engage one target.
- **Preserved Tactical Orders:** `HOLD`, `CHARGE`, `RETREAT`, `FOLLOW`, `GUARD_BASE`, `RALLY`, mounted `Charge` run-throughs (O11), and Arena ring boundaries remain authoritative—footwork never pulls a `HOLD` unit far off its line or out of the Arena ring.

---

## 5. Pillar 3 — Stun / Daze Mechanics

- **Triggers (Small, Readable Chances):**
  - Small baseline chance on solid melee hits (higher for **blunt** weapons, heavy strikes, and **head-zone** impacts; very low or zero on glancing/blocked light hits).
  - Guaranteed brief stun/stagger on **Guard Break** or clean **Parry** counter.
  - Projectiles (heavy javelins / headshots) can carry a small interrupt/daze chance without turning volleys into permanent stunlocks.
- **Effect:** Interrupts any active swing or draw, disables attack and guard for `~0.8–1.2 s`, slows or halts movement, and plays a clear `Stunned` / dazed pose with subtle overhead/impact VFX and audio cue.
- **Anti-Stunlock Guard:** Every stunned unit receives a `~4–5 s` stun-immunity cooldown so coordinated mobs or fast weapons cannot lock the Chieftain or a warrior permanently in place.
- **Mounted Interaction:** Riders can be dazed (interrupting saddle swings) without forcibly dismounting unless the mount dies (preserving O11 mount-death rules).

---

## 6. Pillar 4 — Ranged Troop Overhaul

Upgrades Archers and Javelineers so ranged support feels purposeful and readable alongside melee lines:
- **Back-Line Positioning & Firing Lanes:** When friendly melee units are engaged ahead, ranged troops prefer holding a band behind the melee line and sidestepping laterally to find clear sightlines rather than marching into the melee pile or firing blindly into allies' backs.
- **Smarter Skirmishing (Replacing Naive Backpedaling):** When a melee enemy closes in, ranged troops use short lateral/diagonal disengagement steps toward friendly melee cover or high ground (respecting `RANGED_KITE_SPEED_MULT` so melee can still catch isolated archers cleanly), then draw a backup melee defense if cornered.
- **Readable Cadence & Volleys:** Distinct aim/draw/throw wind-up poses and brief aim-hold beats before release so players can see volleys coming, raise their guard, or sidestep projectiles.
- **Target Priority & Suppression:** Prefer exposed targets, opposing ranged troops, or low-flying scouts (preserving O11 flyer interception rules) over heavily shielded front-liners when valid targets are in range.
- **Optional Future Class Consideration:** Evaluate whether Stone Age **Slingers** (blunt ranged stones with small stun chance, fast skirmish) should join Archers and Javelineers during O18 design review.

---

## 7. Animation, Audio & Performance Budget

- **Animation Clips (`Gallery GA-C` on the 17-bone rig):**
  - `GuardIdle` / `BlockRaise`, `BlockImpact`, `GuardBreak`, `Stunned` (short daze loop), `StrafeLeft` / `StrafeRight` / `StepBack`, and clearer `BowDraw` / `BowHold` / `JavelinAim` clips.
  - Procedural upper-body/stance fallbacks allow gameplay verification before final `GA-C` clips merge.
- **Audio Cues:** Shield/wood/stone block clacks, parry ring/snap, guard-break thud, stun daze cue, and bowstring draw/twang polish (capped under O13 voice/SFX budgets).
- **Performance Invariant:**
  - Slot assignment and tactical footwork updates run on staggered ticks (`~0.15–0.25 s`) for units within `25 m` of the camera/chieftain, using existing `SpatialIndex` queries—zero per-frame full-scene scans.
  - Units outside `25 m` use simplified combat cadence (preserving `O5` C6 and `O11` Q6A benchmark parity).

---

## 8. Verification Plan

- **New / Expanded Verifiers:**
  - `verify_tactical_combat.gd` (new): Tests NPC block activation, stamina drain & guard break, parry counter window, engagement-slot spread (no straight-line stacking), lateral footwork/reach spacing, stun trigger + stun-immunity cooldown, and ranged back-line lane/skirmish behavior.
  - Regression coverage across [`verify_npc_melee.gd`](../scripts/tools/verify_npc_melee.gd), [`verify_chieftain_combat.gd`](../scripts/tools/verify_chieftain_combat.gd), [`verify_downed_combat.gd`](../scripts/tools/verify_downed_combat.gd), [`verify_combat_feedback.gd`](../scripts/tools/verify_combat_feedback.gd), [`verify_projectile_impacts.gd`](../scripts/tools/verify_projectile_impacts.gd), [`verify_arena_trials.gd`](../scripts/tools/verify_arena_trials.gd), and [`verify_mounted_units.gd`](../scripts/tools/verify_mounted_units.gd).
  - Matched `benchmark_campaign_frames.gd` foot and mounted `battle-30` runs confirming no frame-time regression.
