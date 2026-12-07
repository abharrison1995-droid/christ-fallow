# Hollow Jaw Phase 5 assets

| Treatment | Source | Placement |
| --- | --- | --- |
| Carried forward | Fractured crag crown, shoulder and boulder meshes from the Phase 4 landmark generator | Hollow Bark uses forest slate and moss, Stonehand uses ridge limestone and chalk, and High Throat uses frost and chert. Hollow Jaw keeps its canyon sandstone. |
| Carried forward | Regional vegetation, deadwood, scree and ground cover | Forest plants and deadwood at Hollow Bark, ridge pines and scree at Stonehand, and alpine ground cover at High Throat. |
| Carried forward | Splitstone shader, shrine wall strata, painted panels and seep patches | The descent, Bone Hall, Deep Dweller alcove, flood passage and Alpha Den extend the finish sampled in Shrine Cavern. Each strata piece is fitted to the measured rock behind it. |
| Carried forward | Cave lamps, embers, pigment and lore props | Warm light marks the approach, Bone Hall and the hearth. Cooler fills distinguish the ford and raised shelf. The shrine altar, offering and return gate remain in use. |
| Rebuilt | Lion, hyena, bat and salamander GLBs with newly authored motion | The rebuild carries forward each species' existing silhouette and materials. It adds the lion pounce, hyena snap, bat swoop and salamander crawl, along with the locomotion and reaction clips used in the [encounter sheet](HOLLOW_JAW_PHASE5_ENCOUNTERS.md). The shrine bear keeps its Phase 4 rig and swipe. |

| Added GLB | Bytes |
| --- | ---: |
| `hollow_jaw_cave_lion.glb` | 743,472 |
| `hollow_jaw_cave_hyena.glb` | 918,492 |
| `hollow_jaw_giant_bat.glb` | 150,376 |
| `hollow_jaw_cave_salamander.glb` | 152,720 |
| Total binary delta | 1,965,060 |

The four GLBs sit under `assets/models/cave/wildlife/` with their Godot import sidecars, which add another 3,759 bytes. The exterior and interior rollout adds no binary files. [Wildlife generator](../../../tools/assets/overhaul/gen_hollow_jaw_fauna.py)

## Matched review captures

Run [the capture script](../../../scripts/tools/capture_hollow_jaw_rollout.gd) from both the Phase 4 and Phase 5 checkouts with the same seeded campaign and isolated scratch data. The two runs share filenames and camera bookmarks. The exterior pairs use day and night. The interior pairs show the same locations with the torch lit and out. Both use the live first- and third-person cameras.

The High Throat pair is framed relative to each version's mouth. Phase 5 moved the entrance about 124 m southwest to a walkable shelf within Crown Peaks. The Phase 4 anchor sat on a cliff too steep for a standing approach.

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id <unique-id> -Project <checkout> `
  -QuitFrames 60000 -TimeoutSec 900 -Script res://scripts/tools/capture_hollow_jaw_rollout.gd `
  -CaseArgs @('--capture-review')
```

For Phase 5, add `--verify-material-fit` to compare the interior stone collision with its visible triangles. Add `--encounter-poses` for the player-height frames used in the encounter sheet.
