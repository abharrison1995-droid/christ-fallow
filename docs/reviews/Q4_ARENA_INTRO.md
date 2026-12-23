# Q4 · Grand Arena introductions

## Play

At the red gate, press E and select the Gauntlet or a friendly exhibition. Spectate offers a squad exhibition when at least four eligible tribespeople are available. The first four or six eligible adults alternate between teams A and B. Their first two names identify the leads. Team B uses the existing sparring doubles. The real rivals keep their allegiance. Solo Gauntlet opponents and rewards are unchanged. Practice starts immediately from both sandbox routes.

The opening wide view shows the two leads in front. The camera passes each team as its lead gives a war cry. Supporters cheer, animals roar, and the closing wide shot brings the gates down. Esc and Space end the presentation. Reduced Motion uses two short, static announcements without a flight or camera pan.

| Stage | Lead | Entrance |
| --- | --- | --- |
| 3 | Flint Jaw | Gate run and salute |
| 6 | Ridge Breaker | Tusked boar, stop and dismount |
| 9 | Sky Talon | Teratorn landing and dismount |
| 10 | The Last Horn | Banking Azhdarchid approach and longer name reveal |

## Boundaries

The Arena Master launches an already validated bout. The introduction pauses the simulation, hides the gameplay HUD and world markers, and borrows the actors for presentation. The gates are physically locked when the bout is created. The panels animate during the paused scene. The ride is a visual model with no wildlife entity, rider record or save ID. A single finish path handles normal completion, skip, forfeit and world teardown. Saves are refused while the presentation owns the actors. The final shot and the live bout use the same formation.

The introduction makes spacing and the first moment of player control visible. The physical combat hand drive, contacts, stamina and follow-through remain unchanged. The rider uses the existing saddle dimensions and seated rig with a scripted step off. The camera cuts to the solo pose as the temporary mount clears. Existing game assets and sound cues are used. Audio production work stays separate.

## Reproduce on Linux

```bash
source ~/Godot/4.8-stable/cf-qa-env.sh
W="$HOME/Desktop/christ-fallow-wt/q4"
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -Id q4-$(date +%s%N) -Project '$W' -QuitFrames 60000 -Script res://scripts/tools/verify_q4.gd"
```

The lab uses the same GPU lock with a separate RAM-backed QA root. Logs and selected captures are copied to `~/Desktop/cf-lab-59175f992d/q4/`. Use `-CaseArgs @('--large-ui')` to check 110% and `-CaseArgs @('--film')` for silent 30 fps capture sequences. The verifier enters through the actual dialogue using the keyboard and a reply button. It checks squad ordering, the hold on the bout clock, both lead poses, the four bosses, input restoration, reduced motion and teardown.

## Performance and regressions

Both realtime samples used `benchmark_campaign_frames.gd` through the runner with `-Realtime`, 180 samples, and the same Linux GPU. Q3C is the earlier comparison. These scenarios measure ongoing gameplay outside the introduction. They do not measure cinematic frame pacing.

| Scenario | Build | Median ms | p95 ms | p99 ms | Max ms | Frames over 16.7 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| `--scenario=custom-1500` | Q3C | 4.522 | 11.128 | 16.653 | 18.347 | 1 |
| Custom 1500 | Q4 | 4.040 | 10.121 | 14.760 | 17.278 | 1 |
| `--scenario=chieftain-melee --k1j` | Q3C | 6.214 | 12.266 | 23.988 | 53.886 | 3 |
| First-person melee | Q4 | 5.244 | 11.429 | 18.661 | 48.092 | 3 |

The two samples had the same count above budget as Q3C. Isolated slow frames remain. The melee case registered a hit. Both cases completed before the follow-up change to remove defeated squad doubles mid-bout.

The first visual review caught opaque hit-zone meshes on the boar and Azhdarchid. These markers now stay hidden and the verifier checks them. The live formation also matches the introduction. The squad check knocks out one double after handoff and verifies its two partners remain in the fight. A camera cut clears the temporary mount after dismount. The ground entrance clip ends at the Space skip and the final boss clip shows the full return to the wide view.

The Linux regression cases used the same runner, 60,000-frame cap and isolated application data. Every accepted case required exit 0, its pass or benchmark marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in either log. The only nonempty stderr among the accepted regression cases was the world prompts shutdown warning about three ObjectDB instances. A similar warning appeared in Q3C.

| Regression suite | Result |
| --- | --- |
| `verify_q3b`, `verify_arena_trials` | 86 and 129 checks passed |
| `verify_q3c` | 89 checks passed at each of 100% and 110% |
| `verify_physical_combat --k1j-only` | 26 checks passed |
| `verify_world_prompts`, `verify_campaign_save` | 63 and 423 checks passed |
| `verify_campaign_ui` | Passed at 100% and 110% |
| `verify_custom_battles` | 182 checks passed |

The Grand Arena and default sandbox runs were repeated after the squad cleanup change. The Q4 fixture uses six adults for the squad, checks Esc during the stage 9 dismount, uses Space for stages 3 and 6, and allows the squad and final boss introductions to finish normally. It also checks forfeit and ending a campaign mid-introduction. The four-person menu variant uses the same alternating roster logic and was not played separately.

The final Q4 runs passed 101 checks each at 1280×720, 1600×900 and 1920×1080, with both 100% and 110% UI scale at every size. The lab gallery contains 18 rendered frames per combination plus three silent review clips. No Windows runtime testing was performed.
