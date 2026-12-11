# Job 15b — Combat mobility and NPC parity

Job 15b delivers [D0–D2](../design/COMBAT_MOBILITY.md) from base `63abf51` on `overhaul`. The branch descends from `overhaul-o0`.

## Playable changes

- **Space** rolls in the held direction or along the current facing. The base cooldown stays at 2 s, scaled by Swift Stride & Harvest Hands. A roll costs 26 stamina, moves at 2.6× the current on-foot pace for 0.25 s and evades for the first 0.24 s. It recovers for 0.17 s. The rig plays `Roll` and the first-person camera dips as both arms tuck. Reduced Motion keeps the horizon level. The HUD shows the remaining cooldown beside the jump binding.
- **Alt** jumps on foot and a second press adds a single air jump. Settings → Controls can rebind Dodge Roll and Jump / Double Jump. Releasing melee in the air drives an overhead plunge from the same directional windup, with a downward contact arc and up to 0.45 m of added reach. Landing clears the jump count. The shared V2 rig uses `Jump`, `DoubleJump` and `AirAttack` in both environments.
- Warriors in local combat can react to heavy melee, ranged aim and boss warnings. They jump to close a gap on an archer or punish boss recovery and strike on descent. NPCs test the intended move and each movement leg against terrain contacts and navigation in the valley, or rock and walkable sectors in the cave. Brok uses the same actions in Follow or Charge. Bone-Tooth still uses his authored cues and attacks.
- Rolls avoid melee and allow projectiles to continue past an evading target. A roll can evade Bone-Tooth's bash without triggering the guard-break or low-HP retry path. Space still takes off and climbs while mounted. The v5 save format stays the same.

The combat helper now takes the cave and navigation objects from its caller. This keeps it loadable by standalone verifiers during startup. The first-person regression drives the roll through Space and checks the camera and both arms during gameplay.

## Forward+ evidence

The Windows runner uses a fresh app-data directory for every case and a shared Vulkan lock. Each accepted run must exit 0, print its pass marker and contain zero `FAIL `, `SCRIPT ERROR` or `Parse Error` entries in its console and stderr logs.

Run each suite through `%TEMP%/cfo10w30/run-case.ps1` with the project explicitly targeted, `-QuitFrames 60000` and `-Script res://scripts/tools/<suite>.gd`. The run folders under `%TEMP%/cfo10w30/` hold the recorded commands and logs.

| Suite | Run | Exit | Pass marker |
|---|---|---:|---|
| `verify_combat_mobility` | `j15b-m03` | 0 | `COMBAT MOBILITY VERIFICATION PASSED (111 checks)` |
| `verify_chieftain_combat` | `j15b-r3-cc` | 0 | `CHIEFTAIN COMBAT VERIFICATION PASSED (73 checks)` |
| `verify_tactical_combat` | `j15b-r3-tc` | 0 | `TACTICAL COMBAT VERIFICATION PASSED (34 checks)` |
| `verify_downed_combat` | `j15b-r3-dc` | 0 | `DOWNED COMBAT VERIFICATION PASSED (30 checks)` |
| `verify_first_person_pov` | `j15b-r3-fp` | 0 | `FIRST PERSON POV VERIFICATION PASSED` |
| `verify_opening_cavern` | `j15b-r2-oc` | 0 | `OPENING CAVERN VERIFICATION PASSED (293 checks)` |
| `verify_cave_expedition` | `j15b-r2-ce` | 0 | `CAVE EXPEDITION VERIFICATION PASSED (161 checks)` |
| `verify_boss_mechanics` | `j15b-r2-bm` | 0 | `BOSS MECHANICS VERIFICATION PASSED (63 checks)` |

The mobility case covers the Space and Alt inputs, swapped bindings, the HUD cooldown, evasion and a live arrow, Reduced Motion, both jumps and actual plunge damage in both views. It also drives an NPC through combat against an archer and checks water, cliff, cave wall and chasm bounds. The opening and cave regressions cover the normal quests, exits and save paths.

The mobility run produced 18 captures at 1600×900 under `scratch/job15b/captures/`. Start with `valley-tp-roll.png`, `valley-fp-roll.png`, `waking-hollow-tp-double-jump.png` and `waking-hollow-npc-plunge.png`.

## Owner review

Sessions [3 and 7](../PLAYTESTS.md) remain deferred. Use the timings above as provisional picks. Confirm that the roll tuck, first-person eye dip, jump height and plunge contact are readable during a live fight, and that the NPC response cadence works in groups.
