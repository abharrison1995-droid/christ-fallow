# Q5A · Physical gathering and material costs

Review worktree `job/q5a` based on `0c5bcd3`. The external review folder is `~/Desktop/cf-lab-59175f992d/q5a/`. Open `index.html` for the matched Q4 and Q5A renders and the six HUD captures. The lab keeps the command, original output and exit status for each accepted case under `logs/<tag>/`.

## Player flow

- Swing at the blazed tree, a marked boulder or a flint outcrop. A tool hit releases a piece and three punches do the same. Four timber pieces yield 20 Wood, five stone pieces yield 25 Stone and three flint pieces yield 9 Flint. Exhaustion halves the amount. The tree and boulder regrow in 36 game hours and flint in 72.
- Use the bound Interact key (default E) or pad X. Pressing takes one piece. Holding for 0.32 seconds sweeps remaining pieces within 3 m once. The prompt follows the existing interaction priority. Only collection updates stock and solo milestones. Flax is a hand pickup worth 4 Fiber and regrows in 24 hours.
- The physical strike still needs the weapon's speed threshold, a clear path and fresh stroke contact. The motor, collision and damage rules stay intact. Mining and chopping use work recoveries after impact. Foraging and lifting use separate reach poses. Both views use the existing rig and viewmodel.
- Drops arc to terrain and settle as visible meshes. There is no persistent rigid-body simulation or kicking loose materials around. At 64 pieces the next paying strike waits for space without taking that yield from the node. Q5B owns personal inventory. Q5A pickups go directly to tribal stock.

## Economy and saves

The HUD and daily ledger use the central resource order. New factions start with 6 Fiber and 0 Obsidian. Wild food gathering supplies 1 Fiber per completed gather in live and distant simulation. The Leaf and Hide Slings each use 1 Fiber. The Reinforced Hide Sling, Hunting Bow, Cured Hide Tunic and Forager Lodge use 2 each. The Sleeping Hut uses 3. Obsidian stays on the existing regional, cache and tier III paths. Faith stays hidden by default with the existing QA override.

Save v5 keeps the original 23 player IDs and appends seven. Missing Fiber and Obsidian default to zero. The optional `harvest_pieces` block stores only material, amount and numeric landing coordinates. The reader validates type, finite values, material, yield limit, map bounds and count before restore. An absent list means empty ground.

## Linux verification

From the worktree, source `~/Godot/4.8-stable/cf-qa-env.sh`. Run each suite separately through the shared GPU lock. The template below uses Bash with a fresh ID per run.

```bash
source ~/Godot/4.8-stable/cf-qa-env.sh
suite=verify_player_gathering
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -QaRoot /tmp/cfo10w30 -Id q5a-$(date +%s%N) -Project '$PWD' -QuitFrames 60000 -Script res://scripts/tools/$suite.gd"
```

All accepted Linux cases require exit 0, the suite marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines in both logs. The two baseline cases ran on Q4. The baseline capture used the same starting seed and first two camera positions with `--baseline`. All other cases ran in the Q5A worktree.

| Gate | Case | Result |
| --- | --- | --- |
| `verify_player_gathering` | `q5a-before-1798038880894175747` | PLAYER GATHERING VERIFICATION PASSED (90 checks) |
| `verify_q5a --baseline` | `q5a-baseline-1798039347527197107` | Q5A GATHERING REVIEW PASSED (3 checks) |
| `verify_player_gathering` | `q5a-gather-1798045034062779268` | PLAYER GATHERING VERIFICATION PASSED (97 checks) |
| `verify_q5a` | `q5a-shots-1798044992120434945` | Q5A GATHERING REVIEW PASSED (37 checks) |
| `verify_world_economy` | `q5a-econ-1798039500303589055` | WORLD ECONOMY VERIFICATION PASSED |
| `verify_campaign_save` | `q5a-save-1798040806040180691` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `verify_campaign_ui` | `q5a-ui-1798039248977189298` | CAMPAIGN UI VERIFICATION PASSED |
| `verify_campaign_ui --large-ui` | `q5a-ui110-1798039380207117999` | CAMPAIGN UI VERIFICATION PASSED |
| `verify_opening_tutorial` | `q5a-tutorial-1798039580733259451` | OPENING TUTORIAL VERIFICATION PASSED |
| `verify_solid_props` | `q5a-props-1798045092978847329` | SOLID PROPS VERIFICATION PASSED (51 checks) |
| `verify_standing_gate` | `q5a-standing-1798040601161728607` | STANDING STONE GATE VERIFICATION PASSED |
| `verify_standing_gate` | `q5a-repeat-1798040651172280219` | STANDING STONE GATE VERIFICATION PASSED |
| `verify_world_systems` | `q5a-systems-1798039967976255478` | O7 WORLD SYSTEMS VERIFICATION PASSED (277 checks) |
| `verify_physical_combat --k1j-only` | `q5a-physical-1798040027990470013` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `verify_world_prompts` | `q5a-prompts-1798040070554599226` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `verify_custom_battles` | `q5a-custom-1798040889248826921` | VERIFICATION PASSED (182 checks) |
| `verify_wild_bands` | `q5a-wild-1798040822001326451` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `benchmark_campaign_frames --scenario=custom-1500` | `q5a-custom1500-1798040985658049939` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `benchmark_campaign_frames --scenario=chieftain-melee --k1j` | `q5a-melee-1798041019559389030` | CAMPAIGN FRAME BENCHMARK COMPLETE |

### Findings on the way to acceptance

- The outdoor pickup guard now checks the actor's location because the world can keep an inactive cave object. The boulder fixture moves roaming ferals away for pickup. Another assertion preserves their higher Interact priority.
- The economy test opens the current Tribe Hub with Tab. The scenery test counts the live solid roster and checks the flint collider. The standing-gate test originally stalled after printing its marker. It now captures the four gate stages before campaign creation, waits for post-load rendering warm-up and releases the scene explicitly.
- Binding Fiber carries zero Custom Battle points. The original gear, preset, Chieftain and army prices remain the acceptance criteria.
- World prompts reported two ObjectDB instances at shutdown. The previous Q4 run reported three. One Wild Bands run passed all 88 checks but emitted 28 null-material renderer errors.
 The repeat passed with empty stderr.

## Real-time performance

Godot 4.8 stable, Linux, RTX 3060 Ti, Forward+ Vulkan, 1600 × 900, 180 measured frames per run. Benchmarks use `-Realtime`. The melee scenario includes `--k1j`. Numbers are wall-frame milliseconds.

| Scenario | Build | Median | p95 | p99 | Max | Over 16.7 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Custom 1500 | Q4 | 4.040 | 10.121 | 14.760 | 17.278 | 1/180 |
| Custom 1500 | Q5A | 4.131 | 10.694 | 16.394 | 17.859 | 1/180 |
| Melee | Q4 | 5.244 | 11.429 | 18.661 | 48.092 | 3/180 |
| Melee | Q5A | 6.543 | 13.152 | 25.361 | 60.833 | 4/180 |
| Melee repeat | Q4 | 5.598 | 11.823 | 24.032 | 61.955 | 2/180 |
| Melee repeat | Q5A | 5.555 | 12.931 | 23.301 | 57.575 | 4/180 |

pairedq4 · q5a-pairedq4-1798041070178343383

pairedq5 · q5a-pairedq5-1798041167720468288

Custom 1500 exceeded 16.7 ms once on each build. The paired melee runs had nearly identical medians. Q5A measured 1.108 ms higher at p95 and missed the budget four times versus twice. Both builds showed a single large spike, so the desktop frame-time investigation remains open. These short samples cannot establish the cause. No Windows runtime was tested.

## Flint art revision

The outcrop uses one shared faceted mesh with uneven blue-grey cores, a weathered seam and loose fragments around its base. The seam replaces the flat chalk marker. Collision, yield and depletion rules are unchanged. The comparison gallery includes approach and strike views.
