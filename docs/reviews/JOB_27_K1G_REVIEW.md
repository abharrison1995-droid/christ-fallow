# Job 27 · K1g armour on the physical body

**Owner approved K1g on local `overhaul`, including the measured overrun.** The [helmet art rework](../design/PHYSICAL_COMBAT.md#helmet-art-follow-up) remains open. Starting checkpoint `db6465c` (K1f, partially approved). A10 remains outstanding. The get-ups still use provisional reversed falls. Job 31 retains the first-person arm shape and release transition work.

[Review the five helmet sweeps](../../scratch/k1g-review/review.html) on this machine. The page and WebPs stay in scratch. Playback is at two-thirds speed. The same adult sparring partner, camera and spear are used throughout. AI and the tier audit are suspended during each take so the partner stays on the mark. Both the Chieftain and partner have physical bodies. The verifier sends right mouse down, drags up and right, sweeps left and releases. It checks the struck part, strength band, HP and repeat contact while held. No new controls or HUD actions were added.

| Helmet | Sweep | Gap (m) | Speed (m/s) | HP lost | Result |
|---|---|---:|---:|---:|---|
| Hide | Light | 1.750 | 3.68 | 13.54 | Landed |
| Bone | Light | 1.750 | 3.68 | 0 | Glanced |
| Bone | Heavy | 1.755 | 13.58 | 30.87 | Landed |
| Obsidian | Heavy | 1.755 | 13.58 | 0 | Glanced |
| Obsidian | Heavy, closer | 1.560 | 12.77 | 22.57 | Landed |

These are controlled contacts. A few millimetres of spacing can change a shallow heavy hit into a miss. The closer hit connects earlier in the accelerating sweep.

## Rules under review

- The owner chose shallow heavy deflections on obsidian and permanent armour on 18 Dec. No durability or save changes.
- Headgear protects the head. Body armour covers hips, spine, chest and both upper arms. Leg armour covers the four leg segments. Both forearms remain openings for physical strikes. Footwear retains its existing zone stats. Tier B and C retain their HP rules.
- The first capsule crossing supplies the normal. Where the posed skin extends beyond the capsule, the ellipsoid surface supplies it. Incoming speed along the normal may be at most 42% of total speed for an edge or point and 20% for blunt contact. Heavy strikes only glance on obsidian, at 65% of those limits. A glance deals zero HP damage, keeps 55% of tangential speed for the player motor and redirects the NPC arm through recoil. Watch for the blue Glance popup. The sound uses the existing guard cue.
- On a landing hit the existing zone resistance calculation still determines HP. Bare, hide or pelt, bone and obsidian transfer 100%, 90%, 74% and 58% of impact. The stamina surcharge is 0.5 for bone torso armour and 0.25 for each bone helm or leg piece, doubled for obsidian. Hide and pelt cost zero. The Chieftain pays on committed contact. NPCs pay on swing initiation. Existing fatigue, movement multipliers and part masses are unchanged.
- Rank 3+ opponents seek a gap on a hard-armoured physical target. Spears thrust low for open legs. A full hard suit leaves the forearm available.

A 24-point stab on the same chest produced the following results. The controlled test suppresses the independent random stun roll so only the physical stagger is measured. HP loss matched the existing resistance and rating formula in all four cases.

| Gear | HP lost | Stagger (s) | Part impulse |
|---|---:|---:|---:|
| Bare | 19.95 | 0.400 | 14.52 |
| Hide | 15.78 | 0.360 | 13.06 |
| Bone | 9.15 | 0.296 | 10.74 |
| Obsidian | 2.25 | 0.232 | 8.42 |

The same right-button sweep reached 10.198 m/s bare and in obsidian plate. The remaining stamina was 79.73 and 78.73 respectively. A separate threshold check compares 20 N s on a bare chest with the same strike through plate. Profile checks cover head, leg and forearm choices by rank 3 spearmen. NPC glances use the same angle rule, though the recordings show player attacks.

## Verification

Run each case serially using the shared Windows Vulkan runner with a unique ID. Omit the case argument for blank rows. The movie run adds `-GodotExtra @('--write-movie', "$PWD/scratch/$id.avi")`.

```powershell
& "$env:TEMP/cfo10w30/run-case.ps1" -Id $id -Project $PWD.Path -QuitFrames 60000 -Script "res://scripts/tools/$script" -CaseArgs @($argument)
```

| Script | Case argument | Runner ID | Passed |
|---|---|---|---:|
| `verify_chieftain_combat.gd` |  | k1g-g1 | 43 |
| `verify_held_melee.gd` |  | k1g-g2 | 72 |
| `verify_held_melee.gd` | --cave | k1g-g3 | 68 |
| `verify_first_person_pov.gd` | --skinned-tribesman-trial | k1g-g4 | 178 |
| `verify_opening_cavern.gd` |  | k1g-g5 | 293 |
| `verify_cave_expedition.gd` |  | k1g-g6 | 162 |
| `verify_player_gathering.gd` |  | k1g-g7 | 90 |
| `verify_boss_mechanics.gd` |  | k1g-g8 | 63 |
| `verify_custom_battles.gd` |  | k1g-g9 | 179 |
| `verify_custom_battles.gd` | --large-ui | k1g-g10 | 179 |
| `verify_world_prompts.gd` |  | k1g-g11 | 63 |
| `verify_physical_combat.gd` |  | k1g-full5 | 117 |
| `verify_physical_combat.gd` | --movie-k1g | k1g-film8 | 41 |

Every passing case requires exit 0, the pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in either console.log or stderr.log. The first-person check count comes from individual PASS lines. Existing renderer warnings include material errors during model warmup and resource leaks at shutdown.

**Reruns.** Earlier shots lost the target pose while its AI was off, hit too squarely or missed outright. The final shots advance the target's animation and use the measured distances above. The first full runs missed the parry. With the incoming attack aimed explicitly at the chest the closest pass measured 0.243 m against a 0.24 m limit. The verifier now holds the attacker in the lane without random stun, roll or jump and lowers the two-handed guard. The final run registered a parry, one recoil and unchanged Chieftain HP (265.8). Gameplay parry tolerance and all three assertions are unchanged.

## Job 28 benchmarks

The same laptop ran the three Custom Battle sizes three times each before and after, using IDs `k1g-ab-pre-1` through `-3` and `k1g-ab-post-1` through `-3`. All six runs use the above runner with `-Realtime -Script res://scripts/tools/benchmark_campaign_frames.gd -CaseArgs @('--scenario=custom-caps','--warmup=45','--samples=180')`. The reference is the original `j37fix-48-bench{points}-r{run}` logs. Compare medians of three runs with Job 37 physics median plus 0.5 ms and the observed Job 37 ranges for wall median and p95. Spectator battles do not exercise player input.

**Cost rule missed at all three sizes.** Physics medians rose by 0.072–0.245 ms from K1f and exceeded Job 37's ceilings by 0.108, 0.155 and 0.429 ms. Wall median and p95 are above the historical range at every size. The pre-change build already missed seven of nine checks. There was substantial run-to-run variance, especially the 103.745 ms wall p95 in the third 1,500-point run. These measurements do not isolate how much of the increase came from armour. The owner accepted this overrun for K1g. The Job 37 limits remain unchanged.

| Points | ms | Job 37 | Before | After | Change | Job 37 limit | Result |
|---:|---|---:|---:|---:|---:|---:|---|
| 600 | Physics median | 3.580 | 3.943 | 4.188 | +0.245 | ≤ 4.080 | Miss |
| 600 | Wall median | 14.022 | 15.335 | 16.689 | +1.354 | 13.880–14.069 | Miss |
| 600 | Wall p95 | 21.193 | 22.478 | 26.701 | +4.223 | 20.378–22.482 | Miss |
| 1500 | Physics median | 7.682 | 8.265 | 8.337 | +0.072 | ≤ 8.182 | Miss |
| 1500 | Wall median | 26.072 | 35.649 | 38.222 | +2.573 | 25.422–27.782 | Miss |
| 1500 | Wall p95 | 40.083 | 53.690 | 58.686 | +4.996 | 39.151–45.360 | Miss |
| 3000 | Physics median | 5.883 | 6.592 | 6.812 | +0.220 | ≤ 6.383 | Miss |
| 3000 | Wall median | 21.242 | 29.663 | 30.509 | +0.846 | 20.492–22.455 | Miss |
| 3000 | Wall p95 | 31.675 | 41.226 | 43.624 | +2.398 | 30.734–32.972 | Miss |

Each run lists physics median / physics p95 / wall median / wall p95 in ms.

| Points | Build | Run 1 | Run 2 | Run 3 |
|---:|---|---|---|---|
| 600 | Job 37 | 3.580 / 12.354 / 14.069 / 22.482 | 3.558 / 12.251 / 13.880 / 21.193 | 3.666 / 11.676 / 14.022 / 20.378 |
| 600 | K1f | 3.953 / 11.940 / 15.467 / 22.158 | 3.943 / 12.382 / 15.335 / 22.478 | 3.919 / 13.330 / 15.166 / 22.519 |
| 600 | K1g | 4.329 / 16.636 / 18.608 / 31.219 | 4.188 / 12.743 / 16.689 / 25.802 | 4.052 / 13.270 / 16.618 / 26.701 |
| 1500 | Job 37 | 7.521 / 16.801 / 25.422 / 39.151 | 7.835 / 16.524 / 27.782 / 40.083 | 7.682 / 16.080 / 26.072 / 45.360 |
| 1500 | K1f | 8.239 / 16.408 / 35.159 / 55.113 | 8.265 / 15.848 / 35.953 / 50.666 | 8.511 / 16.860 / 35.649 / 53.690 |
| 1500 | K1g | 8.599 / 17.440 / 38.222 / 58.686 | 8.201 / 17.272 / 35.094 / 56.967 | 8.337 / 23.946 / 38.444 / 103.745 |
| 3000 | Job 37 | 5.534 / 12.475 / 20.492 / 30.734 | 5.898 / 13.870 / 22.455 / 32.972 | 5.883 / 12.932 / 21.242 / 31.675 |
| 3000 | K1f | 6.747 / 14.550 / 29.663 / 42.893 | 6.592 / 13.703 / 30.217 / 39.390 | 6.572 / 13.719 / 29.247 / 41.226 |
| 3000 | K1g | 6.672 / 14.879 / 30.509 / 41.559 | 6.899 / 23.744 / 38.510 / 66.979 | 6.812 / 14.832 / 29.575 / 43.624 |
