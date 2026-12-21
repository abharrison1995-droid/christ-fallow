# Combat phase 6 — Helmet silhouettes

The Bone Helm has a low crown of split bone staves and two bound, upswept tusks. The Obsidian Helm has a stepped dark shell and a single swept ridge of five knapped flakes. Both sit above the eyes and flare behind the head for tied hair. The Hide Hood stays as the tier-one reference, including its low fit.

**Combat north star.** A player lining up a mouse-driven swing can distinguish the two defenders by outline and judge whether a shallow blow is likely to glance. The new shapes are visual only. Momentum, follow-through, head coverage, resistance, equipment IDs and saves are unchanged.

## Reproduce

- Run Blender 4.5 LTS with `--background --factory-startup --python-exit-code 1 --python tools/assets/overhaul/gen_post_track_d_gear.py -- --out-dir scratch/p6/build --helms-only`, then `python tools/assets/overhaul/verify_o0_contracts.py --dir scratch/p6/build/gear`. Both rigid GLBs passed and match the promoted files byte for byte. Bone uses 1,056 triangles and Obsidian uses 632 of the 1,800 allowed per item.
- Use the Windows runner from AGENTS.md for each case, with the project root, 60,000 frames and a fresh ID. Run `-Script res://scripts/tools/verify_helmet_art.gd` before and after import. The verifier equips each head ID on identical adult Crag-Born spearmen, checks the Head attachment and mesh budget, and records 31 views per run.
- Run `-Script res://scripts/tools/verify_physical_combat.gd -CaseArgs @('--movie-k1g')`. Hold RMB, draw back with the mouse, sweep across the live Tier A wearer and hold for 40 ticks after contact to check for a second hit. The review legend reports a glance or HP lost. There is no new button or hotkey.

## Matched strikes

The original K1g marks failed 11 of 57 checks on phase 5 with the **old** helmets (`cfp6-baseline`). Phase 4 narrowed the Stone Spear, reducing body contact padding from 28.6 to 25 mm. The old grazing sweeps could miss. Moving the sparring marks 4 mm closer restored the shallow comparisons but left the steeper Obsidian strike glancing (`cfp6-probe1`). The second probe passed 57/57 on the old meshes. The verifier now uses those marks for both helmets in each pair, with the same mouse deltas, expected bands, glance assertions and direct strike.

| Stone Spear sweep | Old mark | Revised mark | HP lost with either set of meshes |
| --- | ---: | ---: | --- |
| Light | 1.750 m | 1.746 m | Hide 13.54, Bone glanced for 0 |
| Shallow heavy | 1.757 m | 1.753 m | Bone 34.16, Obsidian glanced for 0 |
| Steeper heavy | 1.755 m | 1.744 m | Bone 34.16, Obsidian 31.40 |
| Direct heavy | 1.560 m | 1.560 m | Obsidian 29.78 |

The production verifier passed 57/57 (`cfp6-strikes1`). All seven contact records matched the old-mesh probe exactly, including stop normals, Head, HAFT, band, glance count and HP loss. No repeated hits while held. The same renderer material warnings and shutdown leak messages were present in the phase 5 baseline.

## Visual review

`cfp6-before1` and `cfp6-after1` passed. In `scratch/p6/`, see `distance.png` and `detail.png` for the same adult front, profile and rear. Bone reads widest from the front and rear. The Obsidian ridge is clearest in profile. The eye line is open on both. The flared nape cleared the twin knots that showed through an early version. See `idle.png` and `fit.png` for broad, cropped, braided and twin-knots wearers. Walk and attack are sampled poses at 42% of the clip, so this checks visible fit at those poses only.

A scratch copy of the verifier added frame readback after contact (`cfp6-strikes2`, 57/57, identical contact records). The three pairs in `scratch/p6/strikes.png` show the HUD glance and rounded damage feedback. The red hit flash obscures the helmet on damaging hits. The direct strike is in `scratch/p6/strikes2/strike-direct.png`. Both art runs and both final strike runs exited 0 with pass markers and no FAIL, SCRIPT ERROR or Parse Error lines across console and stderr.
