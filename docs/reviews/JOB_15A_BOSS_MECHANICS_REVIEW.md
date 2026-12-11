# Job 15a review — Boss mechanics and HP phases

**Base** `e5a98e3` on `overhaul`. [Design](../design/BOSS_MECHANICS.md) · [Queue](../V1_QUEUE.md)

## Encounters

- The top HUD shows the active boss, HP, phase and current special windup. The HP bar's notches mark 65% and 30%. An HP threshold emits a transition cue once, a phase's move set unlocks at its threshold, and the delay between specials falls from 3.1 to 2.4 to 1.7 seconds, in addition to the recovery window.
- Rings and lanes conform to terrain and fade at rock boundaries. The authored line is committed during the windup. Charges sweep the lane to the point reached, leaps have an airborne arc, and slams hit once at impact. A ranged move fires a real projectile into the warned lane. Solid cover and the Chieftain's guard affect the shot.
- Regional apexes use species profiles. Stalkers, raptors and terror birds pounce. Heavy animals charge, slam and use a late shockwave. The Crowned Stag gains a leap. Leviathans and tyrants throw rocks, and the Bog Snapper gains a spine spread. Winter promotion enables the heavy profile.
- The shrine guardian introduces its authored swipe before starting specials. It can add a slam, a leap and a late charge in the shrine. The Grand Champion uses the shared specials in the pit, and the Arena tyrant uses its wildlife profile.
- Bone-Tooth still opens with thrust and bash. The bash now has a locked lane. At range, he gains the spear throw and then the leap. His authored stagger is at 30%. Den retries still restore full HP, and his nonlethal defeat still awards the opening milestone and opens the gate.
- Wildlife restores phase from its existing saved HP. Bone-Tooth's optional v5 `boss_hp` preserves damage on reload and falls back to full HP in older or malformed saves. Each restored boss resumes without a queued attack. Arena opponents remain temporary.

## Verification

The new gate starts the campaign through the creator. It checks natural apex AI, then uses controlled combat positions to compare standing in a warning with dashing away, guarding and using cover. It enters Hollow Jaw and the Waking Hollow through Interact and uses the Tier IV start action to check the champion. Warm F10 restores apex HP and Bone-Tooth's phase, and title Continue restores Bone-Tooth again.

The Arena gate finds a clear footprint through the build camera and uses the placed pit for Interact, the HUD start action and later bout checks. Its isolation shot crosses an outside wolf's hit volume and checks that the wolf takes no damage. The shrine gate starts each authored swipe scenario with a fresh special cooldown and verifies that a live javelin leaves the committed swipe playing.

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id b15-v4 `
  -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 60000 `
  -Script res://scripts/tools/verify_boss_mechanics.gd
```

Each passing case requires exit 0, the pass marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` matches in `console.log` and `stderr.log`. Commands, logs and captures are in `%TEMP%/cfo10w30/<case>`.

| Suite | Case | Exit | Pass marker |
|---|---|---:|---|
| `verify_boss_mechanics` | `b15-v4` | 0 | `BOSS MECHANICS VERIFICATION PASSED (63 checks)` |
| `verify_shrine_encounter` | `s15-sh1` | 0 | `SHRINE ENCOUNTER VERIFICATION PASSED (45 checks)` |
| `verify_cave_expedition` | `n15-ce1` | 0 | `CAVE EXPEDITION VERIFICATION PASSED (161 checks)` |
| `verify_cave_threshold` | `n15-ct1` | 0 | `CAVE THRESHOLD VERIFICATION PASSED (194 checks)` |
| `verify_cave_persistence` | `n15-cp1` | 0 | `CAVE PERSISTENCE VERIFICATION PASSED (43 checks)` |
| `verify_opening_cavern` | `n15-oc1` | 0 | `OPENING CAVERN VERIFICATION PASSED (293 checks)` |
| `verify_arena_trials` | `g15-ar1` | 0 | `ARENA TRIALS VERIFICATION PASSED (137 checks)` |
| `verify_chieftain_combat` | `n15-cc1` | 0 | `CHIEFTAIN COMBAT VERIFICATION PASSED (73 checks)` |
| `verify_tactical_combat` | `n15-tc1` | 0 | `TACTICAL COMBAT VERIFICATION PASSED (34 checks)` |
| `verify_downed_combat` | `n15-dc1` | 0 | `DOWNED COMBAT VERIFICATION PASSED (30 checks)` |
| `verify_living_wilderness` | `n15-lw1` | 0 | `ALL 49 LIVING WILDERNESS CHECKS PASSED` |
| `verify_campaign_save` | `n15-cs1` | 0 | `CAMPAIGN SAVE VERIFICATION PASSED (410 checks)` |
| `verify_campaign_ui` | `n15-ui1` | 0 | `CAMPAIGN UI VERIFICATION PASSED` |
| `verify_campaign_ui --large-ui` | `n15-ul1` | 0 | `CAMPAIGN UI VERIFICATION PASSED` |
| `verify_first_person_pov` | `n15-fp1` | 0 | `FIRST PERSON POV VERIFICATION PASSED` |
| `verify_combat_feedback` | `n15-cf1` | 0 | `COMBAT FEEDBACK PASSED (33/33 checks)` |

The seven Forward+ captures are in `scratch/job15a/` and `%TEMP%/cfo10w30/b15-v4/cap/`. They show a valley charge, slam, leap and rock throw, a Hollow Jaw leap, an Arena charge and Bone-Tooth's spear throw.

## Provisional tuning

Keep the shared 65% and 30% thresholds, the close-range opening lesson on Bone-Tooth and the species move sets for the deferred playtests. Sessions 3 and 7 cover reads, fairness, recovery and the transition into each new phase. [End-of-queue playtests](../PLAYTESTS.md)
