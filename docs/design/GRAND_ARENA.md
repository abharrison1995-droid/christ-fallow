# Grand Arena · Solo V1

The owner approved the Q3A model. [Q3B gameplay review](../reviews/Q3B_GRAND_ARENA.md) covers promotion and current gameplay. The fitting procedure below remains available for future art revisions.

## Decisions and review boundaries

The owner approved a fighting floor larger than the previous 24–30 m proposal. The Q3A fitting model uses **32 m of clear diameter** inside a 24-sided ring. The largest outer radius is 21.5 m at the entrance ramps. The two terraces, open sky, opposed tusk portals and covered Arena Master’s gallery keep the centre clear. The first review compares this scale against the Trial Arena with the same adult Crag-Born and camera.

- **Q3A** stages the architecture, intact collision shell, independently closing gates, damage states and rendered fitting views for approval. The generator and the preview are reproducible. The GLB stays in the external review folder until promotion.
- **Q3B** integrates placement, the Arena Master and non-lethal bouts. The Gauntlet is the Chieftain’s single-player challenge. Exhibitions remain a separate mode for tribesfolk, the Chieftain and tamed mounts. Players can take part or spectate.
- **[Q3C](../reviews/Q3C_COMBAT_SANDBOX.md)** adds a separate Combat Test Sandbox through Arena Master reply 4 and Start → Custom Battle. People can select opponents, mounts and equipment without modifying campaign saves.
- **[Q4](../reviews/Q4_ARENA_INTRO.md)** presents the squad lineups and boss entrances. Spectate offers a squad match when at least four eligible adults are available. The roster alternates between the two sides. The two leads start 6 m from centre, with up to two supporters each at 9 m.

## Chieftain’s Gauntlet

The initial ladder has ten stages. The proposed opponents and difficulty are tuning starting points. The four boss positions are fixed for this pass.

| Stage | Encounter | Entrance direction |
|---|---|---|
| 1 | 1v1, basic melee | Opposite gate |
| 2 | 1v2, light pair | Staggered walk-in |
| 3 | Boss 1 | Gate opens on a solo warrior, weapon salute |
| 4 | 1v2, mixed reaches | Split approach |
| 5 | 1v3, light squad | Lead ahead of two flankers |
| 6 | Boss 2 | Ground mount enters and stops before the centre |
| 7 | 1v2, experienced pair | Paired entrance |
| 8 | 1v3, veteran squad | Lead ahead of the formation |
| 9 | Boss 3 | Flying arrival, landing and dismount |
| 10 | Final boss | Signature aerial entrance and extended name reveal |

Each boss gets an individual beat. For flying entrances, hold combat and use a reserved central landing area. Frame the descent, touchdown and dismount. Have the boss pose under their overhead name. Clear the mount and release control only once positions and the floor are safe. Keep launch, staged movement and dismount separate from weapon simulation. The player’s physical swings still depend on hand motion, timing, impact speed and follow-through. Skipping must arrive at the same ready state with no lingering rider, camera or input override. Final boss names, rewards and persistence rules still need design.

## Squad staging

Use the local gate axis (south +Z, north −Z). Position the two leads 6 m from centre on their respective halves and the supporting lines 9 m from centre. The fitting scene uses six warriors behind each lead on 1.9 m centres. The wide view looks across the line of engagement. Give each tribe a close pass with its designated tribesman in front, name, colours and emblem visible. Let each lead salute or roar. Return to the two-sided wide shot as the gates close, then hand control to the participant or spectator. Support reduced motion and Esc/Space skip through the same teardown path.

## Promotion and safety checks

Q3C retires the small arena. All play and active test scenes use the Grand Arena with a 21.5 m placement radius and 15 m combat limit. Save v5 validates old plots and returns their construction materials instead of expanding them into neighbouring buildings. Historical fitting comparisons below describe the earlier model.

The intact shell has a walkable floor, 22 wall sectors, two ramped passages and independent barriers. Doors have a nominal 4 m clear width and 3.78 m height. The covered platform sits on the +X side. Before promotion, test actual swept movement and AI routing at both portals, including larger creatures, a rotated build, damage and teardown. Size ground mounts against their physical envelopes. Keep oversized creatures out of a passage that cannot clear them. Verify terrain support, vegetation clearance, an unblocked route to the Arena Master, spectator access, and demolition with actors inside. Update the command camera and containment together with the new footprint. Verify non-lethal resolution and both the Build button and B shortcut through placement, rotation, construction, inspection and reload.

## Q3A fitting review · 23 December 2026

Build in the dedicated worktree. Set `L` to a scratch directory outside the repo and `W` to the worktree. Use a unique case ID for each invocation.

```bash
blender -b -t 3 --factory-startup --python-exit-code 1 --python tools/assets/generate_grand_arena.py -- --out-dir "$L"
python3 tools/assets/verify_settlement_triangles.py --building "$L/grand_arena.glb"
source ~/Godot/4.8-stable/cf-qa-env.sh
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -Id q3a-$(date +%s%N) -Project '$W' -QuitFrames 60000 -Script res://scripts/tools/verify_q3a.gd -CaseArgs @('--arena=$L/grand_arena.glb')"
```

| Visible state | Trial Arena | Grand Arena |
|---|---:|---:|
| Intact | 1,228 | 1,269 |
| Damaged | 1,124 | 1,233 |
| Critical | 620 | 1,042 |
| Rubble | 600 | 760 |

The count includes all built-in dressing and gates. The fitting verifier uses a temporary collision layer to test the intact shell independently of hidden characters. The rays sample the perimeter at a height of one metre, the centre floor and the open sky above the landing mark. They do not exercise AI movement or prove that a mounted character can pass.

The Linux review folder is `~/Desktop/cf-lab-59175f992d/q3a-grand-arena/`. Open `index.html` for 14 full-resolution stills. The following cases use the same runner and frame limit with the script and case arguments changed.

- `verify_arena_trials.gd` passed 144 checks on the existing Trial Arena, including temporary challenger cleanup and save exclusion.
- `verify_o5e_arena_controls.gd` completed 36 bouts with its pass marker. All rows recorded zero swings, 34 timed out and two ended in knockouts. The old test sends press, motion and release in one step and samples `combat.active()` immediately. Its completion checks cannot establish physical attack effectiveness. Add a multi-frame drag and contact check in the live arena before accepting player control in Q3B.
- `verify_physical_combat.gd --k1j-only` passed 26 checks, including chest rotation, stepping speed and slow placement below damage threshold. This is a separate physical combat fixture.
- `verify_q3a.gd` passed the four geometry budgets, floor height, 96 radial probes, independent gate opening, overhead clearance and all 14 captures. All four final cases exited zero with their expected markers and no failure, script error or parse error lines in either log. Tested with Godot 4.8 Forward+ Vulkan on Linux.
