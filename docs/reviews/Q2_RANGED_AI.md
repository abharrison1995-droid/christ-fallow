# Q2 · Ranged impacts and melee decisions

Review branch `job/q2-ranged-ai` starts at `eb64a02`, the Q1 commit on `overhaul`. All runtime evidence here is Linux Mint, Godot 4.8 Forward+ Vulkan on an RTX 3060 Ti. No Windows run.

## What to look for

- Fire into dry outdoor terrain. The arrow or javelin stays along the incoming direction, with a minimum downward pitch so shallow shots plant. A sling stone rests at the surface. Six low-poly dust particles share a MultiMesh per pool and settle in 0.32 seconds. The world recycles 48 slots oldest first, hides debris at 16 seconds and stops ticking an empty pool. The active shot list, collisions and Save v5 stay independent. Warm load clears the pool with combat cues. Cave props, deflections, water, boss shots and pebbles skip this effect.
- Watch the bow draw ease into tension, the javelin aim blend into release and the sling spin during the last 0.28 seconds of a nearby reload. Nearby ranged actions update at full pose cadence. The first sling shot retains its existing timing. A still image shows pose and placement only.
- Watch the sides of a melee. Two to six attackers spread around the target. Extra ranks rotate half a slot and step out by 1.05 m. Between attacks the unit steers tangentially toward its slot while preserving weapon spacing, HOLD drift and Arena limits. Slot searches cache a miss until the next 0.22–0.31 s decision.
- At melee ranks 1 through 5, a facing fighter gets 0–34% per eligible decision to roll against an incoming ordinary swing and 0–22% to jump into a recovering opponent's opening. Rank saturates at five. The opportunity is sampled every eleven physics frames offset by unit ID when the unit receives an AI tick within 25 m. Existing heavy, boss and ranged counters retain their own gates. Existing stamina, movement clearance and cooldown checks still apply.
- The Half Sword goal depends on contact speed, body momentum and follow-through. Opponents now move away from committed attacks and seek openings during recovery. The hand drive, player weapon path, body solver, damage and contact tests remain unchanged. No new controls, dependency, Faith setting or save fields.

## Reproduction

Use the isolated Linux runner one case at a time. The external review directory is `~/Desktop/cf-lab-59175f992d/q2-ranged-ai/fixes/`. Open `review.html` for original renders and `checks.md` for run IDs. The lab keeps copies under `logs/<id>/`. Each runner ID maps to `/tmp/cfo10w30/<id>/{console.log,stderr.log,exit.txt,cap/}`.

```bash
source ~/Godot/4.8-stable/cf-qa-env.sh
W="$HOME/Desktop/christ-fallow-wt/q2-ranged-ai"
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -Project '$W' -Id 'q2-review-$(date +%s%N)' -QuitFrames 60000 -Script res://scripts/tools/verify_q2.gd"
```

The baseline used the capture harness with `-CaseArgs @('--baseline')` before production edits. Seed 421 fields 15 spearmen and five each of archers, slingers and javelineers plus a chief per side. The camera follows live windups. No sling windup was captured during the baseline window. The comparison includes three spectator frames and a close-up lane at impact and after settling. Q2 additionally fires 96 shots into the ring, checks reuse and expiry, exercises the reload cleanup hook and tests rookie and veteran responses on a controlled decision beat.

For each suite substitute its script under `res://scripts/tools/`. The large UI run adds `-CaseArgs @('--large-ui')`. Physical combat runs use `--k1i-only` and `--k1j-only` separately. Each pass requires exit 0, its explicit marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines across both logs.

## Rally from the World Map

Both early Q2 runs and clean Q1 failed the start check at the ford. The map issued the order, updated the squad caption and sounded the horn. The lead spearman had zero horizontal velocity throughout the 18-frame check. All three were stationary at its end. A route trace showed the lead spearman waiting for request 25 with nine requests queued. The 77 m leg was clear but beyond the route follower's usual 64 m direct test.

When walking to a Rally slot, a unit now tests a direct leg up to 128 m on route acquisition. The same navigation agent checks terrain, obstacles, gate and mount clearance. A blocked or more distant route still goes to the asynchronous worker. Patrol, chase, ordinary Hold and travel keep the 64 m limit. This avoids a synchronous wait on a batch of unrelated paths.

With `verify_warband_rally.gd`, both R and the map button arm the order. After a valid click the lead spearman cleared the original 0.4 m displacement threshold in 18 physics frames. G then 1 replaces the order. The alternate run with `--combat-layout-a` verified the F1 shortcut. Radar reopens the map and the squad completes the ford under truce. The remaining gate, expiry, save/load and Arena cases also ran. The test script and frame threshold are unchanged.

## First-use render stalls

The original two Q2 runs peaked at 796.498 and 785.364 ms. Both also hit a second pause above 110 ms. The same early stall occurred on one Q1 run. In a separate instrumented reproduction (`q2-pipb-1797993371943034706`), the first sling stone in the sample appeared on a 782.110 ms frame. Vulkan surface pipeline compilations rose from 44 to 48 and specialization compilations from 40 to 42. A 600-point trace also recorded compilation on the opening slash and ground warning frames.

The loading screen already waits for the world mesh sampler. Custom Battle now stages the transient variants missed by that scan, including the sling stone, arrow, batched release cue, slash, warning, damage text and hit mark, and the blood mesh when gore is enabled. It uses the gameplay visual constructors without triggering damage, sounds, RNG or animation timers. The loading screen releases these samples with the regular warmup. Campaign reloads skip the added work. No change to the benchmark sample window, physics rate or battle rules. This shifts first-use work to loading. Total launch time was not benchmarked separately.

## Verified flows

| Scope | Passed |
|---|---|
| Projectiles and mobility | Projectile impacts 13, combat mobility 111 including C and Space remapping and the HUD, K1i 68, K1j 26 |
| Combat and AI | Tactical combat 34, NPC melee 30, decision AI 22, downed combat 30, raid types 77, Custom Battles 182 |
| Routing | Rally 50 on each control layout, Crown Ridges navigation, crossings 50 |
| Q1 coverage | World prompts 63, campaign UI default and large, Wild Bands 88, campaign save 423 |

The standalone navigator needs `--height-dir=<tile directory>`. The runner had no shared tile directory, so the rerun used the directory containing `heightfield.json` generated by this build in the Q2 capture case.

The passing NPC melee and combat mobility runs also logged eight and one engine `remove_child` messages respectively, the same counts as the clean Q1 controls. World prompts reported two leaked ObjectDB instances at exit. These diagnostics remain outside the specified log gate.

### Separate warm-reload exception

The extra `verify_o4b_reload_navigation.gd` run on Q2 (`q2-o4b_reload_navigation-1797994107186220670`) and its clean `eb64a02` control (`q2-control-reload-1798018703865783864`) both exited 1 with the same seven failed checks apart from actor IDs. Group 1’s outpost porter oscillated near x = −1329, z = −56.6 at 153–154 m along the 1,604 m outbound route through frame 3,000. The return, delivery and survivor checks failed. The group already had a path and no pending request. This is the travelling group issue listed in [Verification](../VERIFICATION.md), distinct from the fixed Rally queue delay. The travelling group code and the failing gate remain unchanged.

## Realtime comparison

Run `benchmark_campaign_frames.gd` with `-Realtime -CaseArgs @('--scenario=custom-1500')`, substituting 600 or 3000 for the other caps. Use `-Realtime -CaseArgs @('--scenario=chieftain-melee','--k1j')` for first person. All captured 45 warmup frames and 180 samples at 1600×900. The table compares the previous Q2 review with the fixes. Wall times are milliseconds. Repeated runs show the observed range.

| Scenario | Previous peak | New peak | New p95 | Frames over 16.7 ms |
|---|---:|---:|---:|---:|
| 600 | 104.612 | 12.060–12.218 | 5.249–5.321 | 0/360 |
| 1500 | 17.935–19.147 | 18.167 | 11.249 | 1/180 |
| 3000 | 785.364–796.498 | 16.089–18.433 | 9.191–10.139 | 3/720 |
| K1j first person | 58.873 | 64.774 | 12.763 | 4/180 |

K1j recorded a first-person hit for 13.77 damage. All four 3000 runs reached contact, with 11–13 actors damaged. Simulation speed ranged from 1.002× to 1.017×, previously 0.656× to 0.660×. The first-use stalls did not recur. Three individual frames still exceeded the 16.7 ms target. These short runs do not establish a worst case for every seed or driver.
