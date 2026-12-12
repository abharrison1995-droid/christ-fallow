# Job 18 | Roadside gathering, saddles and camp clearance

## Starting checkout

On 12 Dec 2026 the active Windows checkout was on local `overhaul` at `e222d80f80bd26051a1f88e4bef5a90d2de60efb`, six commits ahead of its tracking ref. The index and tracked working tree were clean. The existing untracked `scratch/` directory belonged to earlier work. The required `overhaul-o0` ancestry check exited 0.

The overnight review and starting checkout share tree `fa75ed241a5f108c6efd00bc419f9b844ffab3db`. Jobs 20, 21, 23 and 24 preceded the two Job 18 commits. `ac05053` refit the Boar and Triceratops saddles at their existing anchors. `e222d80` reserved nearby worker approaches and the Wild Band activity rings. The active checkout still had only the seven Job 1 and Job 5 gathering nodes.

## What a player can find

The seven starter nodes keep their IDs, classes, ranges and first draws from the seeded placement stream. Sixteen further nodes use IDs `pn:7` through `pn:22`. There are two beside each of the first two authored resource sites on four roads, about 0.3 and 1.2 km along the routes. Each site has a tree or rock to strike and a pickup for Interact. Candidates must be on dry ground and leave 2.5 m clearance from scenery solids, the road surface and other resource centres. The normal class spacing also applies between player nodes.

| Road | First site | Second site |
|---|---|---|
| Forest | Tree and sticks | Tree and sticks |
| Shore | Rock and loose stones | Rock and loose stones |
| Ridge | Rock and flint | Rock and flint |
| Badlands | Tree and sticks | Tree and flint |

Common nodes return after 36 game hours and flint after 72. Added sites reuse the v5 optional node-progress block. The gathering verifier collects the second badlands flint through the interaction controller, checks stock and the respawn deadline, and reloads it warm, through F9/F10 and cold. It checks positions at the Waking Hollow start and after a cold load. Seeded NPC resources retain their own types and claims.

## Evidence carried over

The Windows cases under `C:\workspace\cf-qa` record the executable, commit, switches and isolated application data in each case’s `command.txt`. At the starting commit, `r-mounted_units` passed 216 checks, `r-first_person_pov` 181, `r-wild_bands` 87, `r-solid_props` 51, and `r-campaign_save` 410. The completed opening and rally reruns passed 293 and 50 checks. Cave expedition, threshold and persistence passed 161, 194 and 43. Both Campaign UI scales passed 177 each. Both Custom Battle scales passed 175 each and host actions passed 24. Player slots reported 35 passes but its command records a dirty review checkout, so that run provides no exact-tree sign-off.

The Windows motion case captured ten frames per species with forward and sprint input. Both animals moved 3.57 m. The rider stays over the seat in the sampled turns. The wide Triceratops still hides the lower legs. The capture’s settlement survey reports 17/17 clear of worker bands, seats, front lanes and blocked cells. The separate transferred Linux survey found both side props at all 48 band homes with zero ring incursions or overlaps. Those counts cover the surveyed seed.

The Windows shrine encounter passed 44/45. The held-guard swipe dealt 20.1 of 20.1 damage on both `e222d80` and the comparison base `87b6bb7`. Initial opening and rally timeouts have completed Windows reruns. The dusk retreat failure in the transferred Linux saddle notes passed on Windows.

## Outpost regression | cf840e1

World Systems found the outpost gate and brazier but no platform on both the G5 tree and the clean integrated tree. The pre-transfer Windows control at `87b6bb7` passed 277/277, including all three pieces. On seed 147 the platform had valid headings between 215° and 235° at the existing radius. The preferred slots missed that sector. The isolated fix tries intermediate rear and side headings after the original slots, with the same terrain, worker, extraction-lane and footprint checks. An intermediate equipment rerun caught a Godot 4.3 parse error in a constant array concatenation. The corrected implementation combines the arrays at slot selection. The unchanged World Systems verifier then passed all 277 checks, including the three individual prop checks and resource positions after the season changed.

## Windows verification

The active-checkout cases used the following command from the project root. Each case directory contains its exact command, stdout, stderr, Godot log, exit code and disposable application data.

```powershell
$qa = 'C:\workspace\cf-j18-closeout'
& "$env:TEMP\cfo10w30\run-case.ps1" -Id $case -QaRoot $qa -Project (Get-Location).Path `
  -QuitFrames 60000 -Script "res://scripts/tools/verify_$suite.gd" -CaseArgs $options -TimeoutSec 2400
```

| Case or suites | Result |
|---|---|
| `player_gathering`, `solid_props`, `campaign_save` | 90, 51 and 410 checks passed. Walker tests include all ten solid player trees and rocks. Campaign save passed 410 again after the outpost fix. |
| `wild_bands`, `opening_tutorial`, `world_economy` | 87, 101 and 57 passed. |
| `glb_assets --require-gameplay-rig`, `valley_assets` | 723 and 153 passed. |
| `settlement_assets --batch=settlement`, `--batch=warband`, `--batch=farm` | All three batches passed. The suite emits one marker per batch. |
| `flight`, `farming_taming`, `living_wilderness` | 186, 132 and 56 passed. |
| `overhaul_terrain`, `o10_crossings`, `seasonal_festivals`, `long_campaign` | 37, 50, 100 and 23 passed. |
| `world_systems` | 277/277 after the isolated outpost fix (`fixed-world_systems`). |
| `standing_gate` | First run failed the live-colonist walk. The unchanged rerun and the overnight-tree comparison both passed the explicit gate marker. |
| `equipment_system` | 329/332. Stagger cancellation, duration before 0.4 seconds and stagger immediately before saving failed on G5, the integrated tree, and the pre-transfer control. The Job 24 review also records these exact assertions. |
| `audio_system` | 299/300. The documented F-key javelin sound exception recurred. |
| `o4b_pacing --opening=guided --through-day=3 --time-scale=32` | Exit 1. At the end of day 1 the tribe was level 1 with one member. It ended on day 2 at hour 13.74, population zero and level 1. The existing guided pacing exception remains open. |
| `benchmark_campaign_frames --scenario=wild-bands --samples=180 --warmup=180` with `-Realtime` | The 49 m crossing streamed out the departing band and loaded all five arriving members. 90/180 frames exceeded 16.7 ms, median 16.711 ms, p95 24.031 ms. The identical command on the clean overnight tree missed 115/180, median 18.065 ms, p95 28.110 ms. Both exited 1. |

Of 24 distinct Windows gates in the closeout, 20 passed after the outpost correction and standing-gate retry. The four exceptions above remain visible in the raw logs.

The headless Godot 4.3 editor import exited 0. The full binary budget passed at 115.94/300 MB. No assets were removed. The triangle command measured all 31 settlement dressing props and both refitted saddles as individual props. All 33 passed the 1,300 cap, including the Boar at 728 and Triceratops at 1,088. The explicit directory and file selection excludes unrelated legacy staged buildings.

```powershell
& $godot --headless --editor --path . --import
$props = Get-ChildItem assets/models/environment/settlement/*.glb,assets/models/gear/mounts/saddle_boar.glb,assets/models/gear/mounts/saddle_triceratops.glb
$propArgs = foreach ($file in $props) { '--prop'; $file.FullName }
& $python tools/assets/verify_settlement_triangles.py @propArgs
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\check_binary_budget.ps1
```

Owner approval is pending. Sessions 5, 8 and 9 cover roadside density and gathering feel, the band-crossing frame spike, busy worker approaches and band camps, mount fit at speed and regional Triceratops variants. The audit matrix’s Owner column remains open.
