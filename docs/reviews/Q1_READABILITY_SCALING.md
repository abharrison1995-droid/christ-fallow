# Q1 battle readability and enemy scaling

Local review on `job/q1-readability-scaling`, based on `b73025f`. Owner approved Q1 on 23 Dec 2026. The [V1 queue](../V1_QUEUE.md) tracks a future art pass for the markers.

## What to look for

In a spectator battle the first army carries a gold diamond and the second a red downward pennant. The dark outline keeps the two silhouettes readable against sand and skin. Leaders, mounted units and ordinary fighters use the same side marks. Pips fade from 34 to 44 metres. The overlay skips hidden, first-person and offscreen actors. Wounded units retain field aid prompts. Custom Battles no longer offer campaign negotiation through either the E prompt or the underlying action.

In a player fight the opponent closest to the centre of the view can show a single name and level. Ordinary plates use a coloured rim, stripe and shape. Peach text flags a higher level than the Chieftain. The Inspector repeats the level on the human profile. Existing dynamic factions keep their saved colours. New factions use an unclaimed colour from the emergent palette. Map markers, buildings and unit trim resolve the same banner.

## Approved balance choices

* Start at 1, add 0, 1 or 2 for home, middle or outer, one per three Tribal Levels above 1 and one per six completed days. Cap at 10. No new difficulty setting.
* Bands retain their 3/6/10 caps and staggered member catch-up. Live and distant rival warriors use the same floor at equipment checks. Nomads keep their starting rank, health reduction and weapon family. Arena tier sets a minimum of twice the tier minus one.
* Human HP already gains 2.5 per level. Campaign enemies gain 1.5% melee and ranged damage per step before the existing gear and rank factors. Weapon tier rises at 4 and 7. Empty armour slots can gain hide and bone respectively. The physical equipment and crafted stock still matter.
* From level 1 to 10, the active guard bonus reaches nine percentage points and NPC roll and jump cooldowns fall by up to 15%. Level 7 unlocks the guarded-target feint for lower ranks. Its probability bonus reaches six points. Existing reach, stamina and safe landing checks still apply.
* Wildlife gains 2.5% HP and damage per step beyond those already represented by the authored ring multiplier. Rare alphas show two extra levels, capped at 10, and retain their existing promotion multipliers. Save v5 stores the base wildlife level separately from the alpha flag. Missing levels default to 1 and the saved ring still applies.
* The physical combat goal is to let players read a guard or an opening while their mouse-driven strike follows through. Q1 clears text from those sight lines. It leaves hand targets, joint forces, momentum, camera controls, impact speed and the player's attack motion unchanged. Custom Battle costs, presets and rank-based AI remain independent of campaign progression.

## Reproduction

Linux Mint 22.3, Godot 4.8.stable.official.6b1d9928d, Vulkan Forward+, RTX 3060 Ti. No Windows run. From Bash, source `~/Godot/4.8-stable/cf-qa-env.sh` and run one case at a time. Substitute the script name and arguments from the table. The runner records each exact command under `/tmp/cfo10w30/<id>/command.txt`.

```bash
source ~/Godot/4.8-stable/cf-qa-env.sh
W="$HOME/Desktop/christ-fallow-wt/q1-readability-scaling"
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -Project '$W' -Id 'q1-$(date +%s%N)' -QuitFrames 60000 -Script res://scripts/tools/verify_q1.gd"
```

The two benchmark cases use `benchmark_campaign_frames.gd` with `-Realtime` and either `-CaseArgs @('--scenario=custom-1500')` or `-CaseArgs @('--scenario=chieftain-melee','--k1j')`. The comparison uses 45 warmup frames and 180 measured frames at 1600×900.

## Rendered review

Open `/home/alex/Desktop/cf-lab-59175f992d/q1-readability-scaling/review.html`. The viewer switches between formation and contact at 1280×720, 1600×900 and 1920×1080, each at 100% and 110%. Click either frame to view native pixels. The armies each contain 30 spearmen plus a chief. Seed 421 and the capture ticks match, though the physical melee positions vary between runs.

At formation the baseline showed 31 plates and at contact it showed 39. The final spectator capture showed zero full plates and 31 markers on each side in all 12 frames. Marks can still overlap when fighters line up in projection. The separate campaign captures show a level 7 spearman and a level 9 rare alpha. This probe advances the day and Tribal Level directly before spawning them, so the paused top rail still shows the initial campaign values.

## Realtime comparison

| Scenario | Wall median, ms | Wall p95, ms | Max, ms | GPU median, ms | Render CPU median, ms | Median draws | Frames over 16.7 ms |
| --- | --- | --- | --- | --- | --- | --- | --- |
| custom-1500 | 3.917 → 3.978 | 11.297 → 10.558 | 20.320 → 21.898 | 1.340 → 1.346 | 0.942 → 0.957 | 1167 → 1195 | 2 → 1 |
| chieftain-melee --k1j | 8.101 → 6.467 | 14.130 → 12.022 | 58.147 → 53.823 | 1.469 → 1.456 | 1.253 → 1.237 | 1187 → 1199 | 3 → 3 |

Each scenario ran once per revision. The 1500-point armies each rolled 25 warriors plus a chief. Contact damaged 18 actors before and 20 after. The first-person run landed one hit in each take. Draw counts rose in both scenarios. The observations do not establish a speedup and the isolated melee spike remains.

## Verification notes

* The new checks cover regional and campaign progression, tier floors, same-gear stat comparisons, active guard and feint decisions, distant fighters, alpha promotion, overworld engagement, the Inspector and projected markers. Arena checks cover the ring camera, beast and warrior tiers, the two-handed cleaver, victory and recovery. K1j measured 8.72 m/s at contact with continued acceleration and 0.23 m/s on slow placement.
* Custom Battles covers keyboard and mouse entry, save protection, rematch and return. Campaign UI checks the Build button and B. World Prompts covers modal blocking, remapped interaction and cave prompts. The Arena verifier now uses Tab for the Tribe Hub and a held two-handed drag for the cleaver. A heavy windup against a beast no longer casts a missing faction ID to an integer.
* The initial Custom Battles run exited without a marker. The successful rerun uses the shared launch wait. The first Peaksmen streaming check required a bounded wait for a requested rig. The final Wild Bands log confirms the wait was exercised. The World Prompts run logged two ObjectDB instances at shutdown. Interrupted and failed attempts are omitted from the pass table.
* Each listed case used a fresh runner directory. The table requires exit 0, an explicit pass marker and zero occurrences of `FAIL `, `SCRIPT ERROR` or `Parse Error` in either console or stderr. The baseline used the capture-only version of the Q1 verifier. For gameplay verifiers, prepend `res://scripts/tools/verify_` to the suite name and append `.gd`. Pass any switches in `-CaseArgs`.

| Case | Runner ID | Result |
| --- | --- | --- |
| Q1 baseline capture | q1-base2-1797983687709422735 | Q1 VERIFICATION PASSED |
| Q1 battle and campaign | q1-q1-1797984471037731071 | Q1 VERIFICATION PASSED |
| world_prompts | q1-world_prompts-1797985718949972193 | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| custom_battles | q1-custom_battles-1797985619813780472 | VERIFICATION PASSED (182 checks) |
| campaign_ui | q1-campaign_ui-1797984159577357395 | CAMPAIGN UI VERIFICATION PASSED |
| campaign_ui --large-ui | q1-large-1797984211448666601 | CAMPAIGN UI VERIFICATION PASSED |
| wild_bands | q1-wild_bands-1797984516789772949 | WILD BANDS VERIFICATION PASSED (88 checks) |
| campaign_save | q1-campaign_save-1797984036546239277 | CAMPAIGN SAVE VERIFICATION PASSED (423 checks) |
| physical_combat --k1j-only | q1-k1j-1797984262785199712 | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| arena_trials | q1-arena_trials-1797985765597762847 | ARENA TRIALS VERIFICATION PASSED (144 checks) |
| raid_types | q1-raid_types-1797983795582048933 | RAID TYPES VERIFICATION PASSED (77 checks) |
| distance_rings | q1-distance_rings-1797983760893543260 | DISTANCE RINGS VERIFICATION PASSED |
| tactical_combat | q1-tactical_combat-1797986135072891761 | TACTICAL COMBAT VERIFICATION PASSED (34 checks) |
| before-large | q1-before-large-1797983563080936926 | CAMPAIGN FRAME BENCHMARK COMPLETE |
| after-large | q1-after-large-1797985814590677417 | CAMPAIGN FRAME BENCHMARK COMPLETE |
| before-melee | q1-before-melee-1797983597445074585 | CAMPAIGN FRAME BENCHMARK COMPLETE |
| after-melee | q1-after-melee-1797985849474993004 | CAMPAIGN FRAME BENCHMARK COMPLETE |

## Additional gate with a baseline failure

`verify_distant_colonies.gd` exited 1 on both the clean base (`q1-parity-base-1797986172368339725`) and Q1 (`q1-distant_colonies-1797985887766804410`). Both runs failed the same two resource checks. The existing 15% threshold was left intact.

| Seed 4202, three game hours | Live gain, both versions | Simulated gain, both versions | Difference | Military power, base → Q1 |
| --- | --- | --- | --- | --- |
| Ordinary | 235 | 276.25 | 17.6% | 546.96 → 556.05 |
| Mounted | 103 | 158 | 53.4% | 1185.06 → 1203.29 |

Military power matched between live and simulated actors within each run. The population differences were 0 and 1 respectively, and targets and rider assignments matched. The resource divergence predates Q1 and remains open. No economy tuning was included.
