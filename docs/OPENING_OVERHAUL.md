# Phase O17 — Opening & Feral Recruitment Overhaul (Gameplay Design)

> **Status: Proposed** — Prioritized post-O12 phase (**Phase O17**, ahead of [Phase O14 — The Living Tribe](LIVING_TRIBE.md), [Phase O15 — The Living Valley](LIVING_VALLEY.md), and [Phase O16 — The Living Wilderness](LIVING_VALLEY.md#10-phase-o16--the-living-wilderness-deferred--proposed)). Do not begin gameplay implementation until O12 completes (or explicit owner sign-off is given) and open design numbers are reviewed.

**Companion specs:** [Tactical Combat Overhaul (O18)](COMBAT_OVERHAUL.md) · [Overhaul Plan](OVERHAUL_PLAN.md) · [Living Tribe (O14)](LIVING_TRIBE.md) · [Living Valley (O15–O16)](LIVING_VALLEY.md)

---

## 1. Creative Vision & Motivation

Currently, [`AwakeningGuide`](../scripts/core/awakening_guide.gd) opens by sending the Chieftain straight to three passive wild wanderers who automatically join on proximity (`dist < 4.5 m` in [`unit_combat_ai.gd`](../scripts/entities/unit_combat_ai.gd)) before the player has even gathered a resource or lit a Campfire.

**Owner Direction (1 December 2026):** Overhaul the beginning and tutorial flow so the opening feels grounded, exploratory, and earned:
1. **Solo Exploration & Gathering First:** The Chieftain begins alone—walking around the starting clearing, scouting nearby landmarks/resources, and manually harvesting (`[E]`).
2. **Establish a Base & Early Levels:** Light the Campfire, build initial camp infrastructure (shelter/healing tent), and advance a level or two (Tribal Level 1–2) before recruiting any followers.
3. **Discover & Win Over a Roaming Feral Tribesman:** Once the camp is established, the player encounters a roaming **feral tribesman** in the surrounding wilds and recruits them through one of two active paths—never passive walk-up auto-joining.

---

## 2. Core Owner Requirements vs. Adjustable Design Proposals

| Parameter / Decision | Status | Summary |
| :--- | :--- | :--- |
| Solo start: explore, gather, establish base, and reach Lv. 1–2 before first recruit | **Core Requirement** | Replaces immediate Step 1 auto-recruitment of passive wanderers. |
| Roaming feral tribesmen do **not** run away like skittish wildlife | **Core Requirement** | Ferals hold ground, react warily or territorially, and engage directly rather than bolting on sight. |
| Dual recruitment paths: **Food Offering (% chance)** OR **Fight -> Healing Tent -> Captive Feeding/Recruitment** | **Core Requirement** | Gives both peaceful/diplomatic and martial/RimWorld-style captive recruitment playstyles. |
| Exact Tribal Level gate for first feral discovery (`Lv. 2` vs. `Lv. 2–3`) | **Adjustable Proposal** | Proposed default: unlock/trigger first feral discovery once Campfire + basic camp are built and tribe reaches **Level 2**. |
| Food-offering cost, % join chance, and cooldown | **Adjustable Proposal** | Proposed default: 2–3 Food per offering, ~25–35% join chance (rising modestly with repeat peaceful offerings or perks), with a short cooldown and clear visual/HUD reaction. |
| Captive healing tent availability & recruitment duration | **Adjustable Proposal** | Requires an early healing tent / Shaman Shack (or Field Healing Tent tier unlocked by Lv. 1–2) with captive bed slots; captive needs ~1–2 days of feeding/care while resistance ticks down to `0`. |
| Peace Buffer & early-game XP pacing adjustment | **Adjustable Proposal** | Rebalance early solo XP sources (exploration, harvesting, first builds, feral encounter) so the player reaches Level 2 smoothly without waiting on worker labor. |

---

## 3. Proposed Awakening Arc (`AwakeningGuide` Overhaul)

Replaces the legacy 5-step sequence (`Recruit 3 -> Campfire -> Harvest/Role -> Sleeping Hut -> Combat/Order`) with a solo-first progression:

| Step | Stage | Player Experience |
| :--- | :--- | :--- |
| **1** | **First Steps & Gathering** | Walk out into the Awakening clearing, inspect the surroundings, and manually gather initial Food, Wood, Stone, and Flint (`[E]`). |
| **2** | **Claim the Clearing** | Press `[B]` Build to light your **Tribal Campfire** and establish your home camp. |
| **3** | **Prepare Shelter & Camp** | Construct your initial **Sleeping Hut** and **Healing Tent / Shaman Shack** (helping build with `[E]`) and earn enough early XP from gathering, exploring, and building to reach **Tribal Level 2**. |
| **4** | **Discover a Roaming Feral** | A nearby roaming **feral tribesman** is revealed/spotted near the camp perimeter. Choose either to **offer Food** peacefully or **subdue them in combat** and bring them back to your healing tent. |
| **5** | **First Follower & Command** | Once your first feral tribesman joins the tribe, assign their role in `[C]` Colony and issue your first order / practice combat readiness. |

*Skip behavior preserved:* Skipping the Awakening Guide still hides guidance cleanly while leaving the Peace Buffer and world feral spawns active.

---

## 4. Roaming Feral Tribesmen & Dual Recruitment Paths

### 4.1 Behaviour in the Wild
- Roaming feral tribesmen patrol or wander territories outside the immediate Campfire ring (replacing passive proximity-recruiting wanderers for the early game, or coexisting cleanly with later Nomad hiring).
- **Non-fleeing stance:** Unlike skittish wilderness prey ([Phase O16](LIVING_VALLEY.md#10-phase-o16--the-living-wilderness-deferred--proposed)), feral tribesmen **do not run away** when the Chieftain approaches. They turn to face the player, keep a wary/defensive posture, and hold their ground—allowing either peaceful interaction or a direct fight.
- **Aggro boundary:** Approaching slowly without swinging keeps the feral wary/interactable (`[E] Offer Food`). Attacking them (or invading an aggressive feral's personal threat ring with weapons drawn) starts combat.

### 4.2 Path A — Peaceful Food Offering
1. Chieftain approaches a non-hostile feral tribesman within interaction range (`~3.5–4.2 m`) while carrying sufficient camp/personal Food.
2. Pressing `[E]` offers Food (proposed: `2–3` Food).
3. A clear animation/emote and HUD toast show the attempt and roll a **percentage chance** (proposed base `30%`, optionally rising on subsequent calm offerings) for the feral to accept and immediately join Faction `0` as a full tribesperson.
4. On refusal, the feral eats/takes the offering, gains a brief cooldown before the next offering, and either stays wary (allowing another try) or—on a small chance—turns hostile if crowded.

### 4.3 Path B — Subdue, Heal & RimWorld-Style Captive Recruitment
1. **Subdue in Combat:** Fighting a feral tribesman to `0` HP (or low knockout threshold) puts them into a **downed / subdued** state rather than instant permanent death (with a generous bleeding/recovery window so the player can rescue/capture them).
2. **Transport to Healing Tent:** The Chieftain interacts (`[E] Carry Captive` / `Capture`) to pick up or escort the subdued feral to a constructed **Healing Tent / Shaman Shack** with a free bed/captive mat.
3. **Heal Wounds:** Inside the healing tent, the captive recovers HP and heals O5 wounds over time (tended by the Chieftain or a Shaman once available).
4. **Captive Upkeep & Trust / Resistance Loop (RimWorld-style):**
   - While housed as a **Captive** (`is_captive = true`), the feral remains non-hostile at the healing tent / captive spot, does not perform colony work, and consumes daily Food rations (or manual `[E]` feeding at the tent).
   - Each feeding / day of care reduces the captive's **resistance** (e.g., `100 -> 0` over ~1–2 game days, faster when healed and well-fed, stalled or reversed if starved/neglected).
   - Once resistance reaches `0`, the captive **agrees to join the tribe** (`is_captive = false`, full Faction `0` tribesperson with intact identity, gear, and skills), triggering a HUD notification and Tribal XP reward.
   - **Edge cases to cover:** Player can manually **Release** a captive at any time; destroying the healing tent frees or displaces captives cleanly without softlocks; starving a captive for multiple consecutive days causes them to flee/break loose rather than softlocking a bed slot; captives cannot be drafted by Warhorn (`H`) or Arena until recruited.

---

## 5. System, Save & Verification Impact

- **Affected Runtime Systems:**
  - [`scripts/core/awakening_guide.gd`](../scripts/core/awakening_guide.gd) — New 5-step solo-first guide, objective beacons, and hints.
  - [`scripts/entities/unit_combat_ai.gd`](../scripts/entities/unit_combat_ai.gd) & [`scripts/entities/human_unit.gd`](../scripts/entities/human_unit.gd) — Feral wary AI (no flee), food-offering cooldown/roll, subdued/downed capture state, captive tent stay, and resistance-to-recruit tick.
  - [`scripts/entities/player_controller.gd`](../scripts/entities/player_controller.gd) — `[E]` Offer Food, Carry/Deliver Captive, and Feed/Talk to Captive prompts.
  - [`scripts/entities/building_entity.gd`](../scripts/entities/building_entity.gd) & [`scripts/core/perk_system.gd`](../scripts/core/perk_system.gd) — Healing Tent / Shaman Shack captive bed capacity and Level 1–2 build availability.
  - [`scripts/core/colony_upkeep.gd`](../scripts/core/colony_upkeep.gd) — Captive Food upkeep accounting and starvation/release edge rules.
  - [`scripts/ui/unit_inspector.gd`](../scripts/ui/unit_inspector.gd) & [`scripts/ui/drawers/colony_drawer.gd`](../scripts/ui/drawers/colony_drawer.gd) — Captive status, resistance meter, feeding status, and Release control.
- **Save Schema (`v5` additive, optional defaults):**
  - Per-unit optional fields: `feral_state` (`"roaming"` / `"wary"` / `"subdued"` / `"captive"`), `captive_building_id`, `captive_resistance` (`0.0–100.0`), `food_offer_cd`, `captive_missed_rations`.
  - Earlier `v5` saves without these fields default to non-captive / normal units and pass `CampaignSave` validation unchanged.
- **Verification Gates:**
  - Rewrite/expand [`scripts/tools/verify_opening_tutorial.gd`](../scripts/tools/verify_opening_tutorial.gd) to prove solo gathering -> Campfire -> shelter/healing tent -> Lv. 2 -> feral discovery and **both** Food-offering recruitment and Subdue -> Healing Tent -> Feed -> Join captive recruitment.
  - Add warm/cold save-reload assertions in [`scripts/tools/verify_campaign_save.gd`](../scripts/tools/verify_campaign_save.gd) covering subdued ferals, captives mid-healing, captives mid-resistance, and malformed captive IDs.
  - Re-verify early-campaign survival and milestone timing in [`scripts/tools/verify_o4b_pacing.gd`](../scripts/tools/verify_o4b_pacing.gd).
