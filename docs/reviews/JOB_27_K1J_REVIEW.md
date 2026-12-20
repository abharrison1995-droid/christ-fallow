# Job 27 K1j · Physical fists

## Owner playtest

From the project root, run one session at a time. Close the first window before opening the second.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\play_k1j.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\play_k1j.ps1 -Legacy
```

Hold LMB for left or RMB for right. Push forward for extension, pull back to chamber, sweep across for a hook. Try a slow placement followed by a fast cross, then repeat while stepping in with W. Z changes perspective. J toggles combat look. The adult partner stands still between hits and can be pushed out of range. Walk up to repeat.

The normal game keeps 31A. The launcher selects `--play --k1j` or `--play --legacy-fists` in an isolated range. The new drive applies to unarmed melee on foot. Weapon work awaits the owner's verdict.

## What the mouse controls

The [combat north star](../design/PHYSICAL_COMBAT.md#combat-north-star-half-sword-style-physical-attacks-owner-19-dec) calls for a fling that carries through on momentum. Each button raises a 0.65 kg Jolt body. Mouse displacement moves its target relative to the simulated shoulder. The motor pulls along the error, with a 116 N base budget scaled by the Chieftain's stamina and level. It requests a change from the body's current velocity, without a speed ceiling or an arrival brake. The body uses the rig's ordinary passive damping.

The chest motor turns and leans into the target. Shoulder travel carries the target forward as the player steps. The arm limit uses the rig's own upper arm, forearm and knuckle offset. At extension only outward motion relative to the shoulder is removed. World and body stops use the existing swept contacts. Impact uses the incoming Jolt velocity before the stop, through the existing bands, stamina, armour, stagger and knockdown logic. Release removes the hand and joint.

The simulated hand is a separate motor-driven body. The shoulder supplies its reference and the game enforces reach and swept stops. The rendered arm uses the rig's two-bone solve after the chest pose. This is a fists experiment, with no new weapon mass model. In first person the K1j eye sits 18 cm farther back while unarmed so the close guard stays visible.

## Measurements

`verify_physical_combat.gd --k1j-only` on the default adult rig, runner `k1j-checks2`, passed 26 checks. The twist comparison preserves lean and uses the same two mouse events. Each measurement comes from a single range trial.

| Measure | Result |
|---|---|
| Left jab, right jab and cross peaks | 9.42, 9.84 and 10.50 m/s |
| Speed through contact | 0.08 → 1.72 → 4.69 → 7.65 → 9.47 m/s |
| Contact | One heavy hit, 11.78 HP |
| Travel after the final mouse input | 34.6 cm forward to reach |
| Twist disabled / enabled | 8.86 / 9.84 m/s, 22.2° peak chest turn |
| W step | 10.98 m/s |
| Slow placement | 20.5 cm, 0.67 m/s peak, below the 1.2 m/s threshold |
| Stability | No blowups, 2.55 cm maximum sampled joint gap against the existing 5 cm tolerance. No measured reach excess. |
| First person | Wrist pivot matched the camera-local physical grip within the 1.5 cm check |

## Runner

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id "k1j-$id" -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" `
  -QuitFrames 60000 -Script "res://scripts/tools/verify_$suite.gd" -CaseArgs $flags
```

For capture use `physical_combat` with `--movie-k1j` and `-GodotExtra @('--write-movie', "$PWD/scratch/k1j/$id.avi")`. Local files stay under `scratch/k1j/`. Each pair uses the same mouse events, partner distance and timing. The observer switches sides for the left jab so the active arm faces the viewer.

The scratch probe `k1j-extra1` exercised the bound right-arm key, LMB together with the right arm, T, independent release, and a Waking Hollow wall stop. A wood shield stopped the fist once with zero HP loss. The observed motor force at full stamina went from 116 N at level 1 to 136.3 N at level 8. At level 1 with two stamina it fell to 68.3 N. Both launcher argument sets were dry-run with a stand-in runner. Live feel still needs owner play.

## Matched recording

`k1j-final` passed all 13 capture checks. The final focused rerun `k1j-audit` passed all 26 checks. The 39-second `scratch/k1j/K1j-comparison.mp4` shows 31A on the left and K1j on the right at 60 fps, each take followed by a quarter-speed replay. Contact sheets were checked for both views. The first captures showed a stale spear in the partner's hands. The final range keeps the role gear off the paused partner.

| Take | 31A contact | K1j contact |
|---|---:|---:|
| Left jab | No damage | 9.93 m/s |
| Right hook | No damage | 4.17 m/s |
| Flung cross | 1.77 m/s | 8.96 m/s |
| Slow guard | No damage | No damage |
| Step-in punch | No damage | 13.47 m/s |
| First-person jab | 1.96 m/s | 10.50 m/s |

The hook reached 11.30 m/s before connecting at 4.17 m/s. The impact calculation used the lower contact speed. The recorded step-in uses a closer partner and different input timing from the isolated W check.

## Regression gates

The default drive passed all 19 runs below. The final comparison-only changes keep the paused sparring partner bare-handed. IDs have prefix `k1j-`. Each required exit 0, the suite pass marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines across console and stderr. Material warmup and shutdown resource messages remain as in phase 2.

| Runs | Checks |
|---|---|
| `pov` with `--skinned-tribesman-trial`, `plain` physical combat, `spears` with `--movie-31a --only=spears` without movie output | Pass, 117, 72 |
| `chief`, held melee at `camp` and `cave` with `--cave`, `k1e` with `--k1e-only` | 48, 72, 68, 29 |
| `opening_cavern`, `cave_expedition`, `cave_threshold`, `shrine_encounter` | 293, 162, 194, 45 |
| `downed_combat`, `tactical_combat`, `combat_mobility` | 30, 34, 111 |
| `player_gathering`, `boss_mechanics`, `world_prompts` | 90, 63, 63 |
| `custom_battles` and `large` with `--large-ui` | 179 each |
