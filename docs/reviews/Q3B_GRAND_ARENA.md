# Q3B · Grand Arena gameplay review

## Play the build

Reach Tribal Level 8 and open Build with B. Select Defences → Grand Arena → Place. Use T to rotate and click to place on a clear, level site. The model needs 43 m across. The red tusked gate marks the entrance where the Arena Master stands. Use Interact or the nearby Tribe → Arena action. Dialogue accepts clicks, number keys and Esc. The Arena drawer offers Forfeit during a match.

- **Gauntlet** starts the next solo stage. Opponent counts are 1, 2, 1, 2, 3, 1, 2, 3, 1 and 1. Flint Jaw, Ridge Breaker, Sky Talon and The Last Horn are working names for stages 3, 6, 9 and 10. Wins advance the ladder. A loss or forfeit keeps the stage. Winning the final grants champion status and opens another run.
- **Exhibition · Participate** matches the Chieftain against an eligible adult or an available tamed mount. **Exhibition · Spectate** lets the player select a tribesman and an opponent. The first fighter goes to the ring and can be knocked out. A temporary double represents the opponent. The original stays in the settlement. Human doubles copy the name, lineage, gender, class, level, primary weapon, armour and ranks. Animal doubles use the species and Arena scaling. Friendly bouts give 2 morale on completion and 8 training XP on victory to the first fighter.
- The 32 m floor has a 15 m centre leash and two independently modelled gates. Both lock during a bout. A damaged venue suspends play until repaired. The Arena Master is a stationary greeter attached to the building. The gallery, crowd choreography, squad introductions and animated boss arrivals remain presentation work. The separate combat sandbox is Q3C.

## Implementation and boundaries

The approved GLB is unchanged. Godot embeds its textures in the imported scene. Visible triangle counts are 1,269 intact, 1,233 damaged, 1,042 critical and 760 rubble. The master is a separate character. The new footprint uses a level-site tolerance of 0.30 m from centre at terrain samples. Initial tuning uses 48 wood, 60 stone, 16 bone and 4 heartwood, 20 seconds of build work and 1,040 base HP. Legacy Trial Arenas retain the old ID, size, tiers, rewards and leash.

The v5 optional integer `gauntlet_stage` accepts 1 through 10 and defaults to 1. The current match, temporary rivals and gate locks are transient. Mid-bout saves place the participant at their return point. The combat drive still derives impact from held movement, momentum and contact. The test sends a two-handed cleaver drag across multiple physics frames. The ladder test simulates wins by setting opponent HP to zero, so stage difficulty and the full run still need playtesting.

## Verification

Use the shared Linux QA runner with one Vulkan process at a time. The review folder is `~/Desktop/cf-lab-59175f992d/q3b-arena/`. Commands and logs are stored there outside Git.

```bash
source ~/Godot/4.8-stable/cf-qa-env.sh
W="$HOME/Desktop/christ-fallow-wt/q3b-arena"
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -Id q3b-$(date +%s%N) -Project '$W' -QuitFrames 60000 -Script res://scripts/tools/verify_q3b.gd"
python3 tools/assets/verify_settlement_triangles.py --building assets/models/buildings/grand_arena_stages.glb
```

The same runner passed `verify_arena_trials.gd` (144 checks), `verify_campaign_save.gd` (423), `verify_campaign_ui.gd` at default scale and with `--large-ui`, `verify_physical_combat.gd --k1j-only` (26) and `verify_world_prompts.gd` (63). The prompts suite reported three ObjectDB instances at exit. Older runs also reported one to three, including the two earlier slice C prompt runs with three. The cause remains unconfirmed.

### Realtime checks

Run `benchmark_campaign_frames.gd` with `-Realtime` and `-CaseArgs @('--scenario=custom-1500')` or `-CaseArgs @('--scenario=chieftain-melee','--k1j')`. Each Linux Forward+ run sampled 180 frames at 1600 × 900. Durations are in milliseconds. The previous column uses the [Q2 review](Q2_RANGED_AI.md). These scenarios check broader performance and do not measure a populated Grand Arena.

| Scenario | Q2 p95 | Q3B median | Q3B p95 | Q3B p99 | Q3B peak | Over 16.7 ms |
|---|---:|---:|---:|---:|---:|---:|
| Custom 1500 | 11.249 | 4.207 | 11.486 | 14.800 | 15.262 | 0/180 |
| K1j first person | 12.763 | 5.141 | 11.956 | 23.931 | 55.409 | 3/180 |

K1j recorded one hit for 13.74 damage. The small p95 differences in these single runs do not demonstrate a sustained performance change.

### Grand Arena acceptance

`verify_q3b.gd` passed 86 checks. It exercised B → Defences → Place → T → left click, construction, both rotated portal sweeps with gates open and closed, E → Arena Master, numbered replies and button actions, physical cleaver contact, all ten stage transitions, the leash, friendly knockouts, spectating, damage interruption, repair, v5 malformed and missing fields, warm and cold reload, and demolition. It captured the building, dialogue, duel and spectator camera. The command and capture index is in the review folder. All nine accepted runs exited 0, printed their explicit markers and had no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines in either console or stderr.
