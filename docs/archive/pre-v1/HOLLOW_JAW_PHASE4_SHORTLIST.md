# Hollow Jaw Phase 4 asset shortlist

This shortlist covers the Phase 4 art and wildlife sample for owner review. It lists each piece in the sample, marks what Phase 4 carries forward and what it newly authors, and gives the review captures. Every newly authored mesh comes from a Blender 4.5 generator through the existing GLB pipeline (`.\tools\assets\run_blender.ps1 <generator> --out-dir <folder>`) and is committed with its import sidecar. [Follow-up plan](HOLLOW_JAW_PLAYTEST_FOLLOWUP.md#phase-4--art-and-wildlife-sample)

## Review pieces

| Piece | Status | Asset or source | Notes |
| --- | --- | --- | --- |
| Fractured Splitstone wall and floor junction | Carried forward, extended | `ShrineVault` and `ShrineFloor` ([layout](../../../scripts/systems/hollow_jaw_layout.gd), [Splitstone shader](../../../scripts/shaders/splitstone_cave.gdshader)); `shrine_splitstone_ledge.glb` | The new strata courses and seep pools sit on the existing ribbed wall, damp floor and fallen ledges. |
| Painted shrine face | Carried forward | `assets/models/cave/shrine/shrine_altar.glb` (143 KB) | The mammoth hunt, pigment rows and offering shelf are unchanged. The collider is now two courses that follow the leaning painted face. |
| Open and sealed return arch | Carried forward | `assets/models/cave/shrine/shrine_return_gate.glb` (73 KB) | The removable `Seal`, ochre markers and the return light are unchanged. |
| Guardian at player height | Rebuilt | `assets/models/cave/wildlife/hollow_jaw_brown_bear.glb` (853 KB, +31 KB) · [generator](../../../tools/assets/overhaul/gen_hollow_jaw_bear.py) | The rig and hit hulls are carried forward. The swipe is newly authored, and the flinch and death clips are new. |

## Newly authored

| Asset | Size | Generator | Use |
| --- | --- | --- | --- |
| `environment/hollow_jaw_crag_crown.glb` | 81 KB | [gen_hollow_jaw_landmark.py](../../../tools/assets/overhaul/gen_hollow_jaw_landmark.py) | A 7.8 m fractured crag behind the mouth that lifts the silhouette 3.5 m over the lintel. |
| `environment/hollow_jaw_crag_shoulder.glb` | 45 KB | Same | Two leaning rock shoulders that widen the mouth to a 15.9 m silhouette. |
| `environment/hollow_jaw_boulder_cluster.glb` | 36 KB | Same | Approach boulders that bed into the canyon slope. |
| `cave/shrine/shrine_wall_strata.glb` | 49 KB | [gen_hollow_jaw_shrine.py](../../../tools/assets/overhaul/gen_hollow_jaw_shrine.py) | Two flat-fronted fractured strata courses, placed on six walls above head height. |
| `cave/shrine/shrine_painted_panel.glb` | 55 KB | Same | Hand stencils, an aurochs and pigment rows, placed at the approach and on the north wall. |
| `cave/shrine/shrine_wet_patch.glb` | 4 KB | Same | Seep pools in the damp east, using the new *Standing seep water* (roughness 0.07) and *Damp silt rim* materials. |
| Bear `Swipe` (36 frames), `Hit` (10 frames) and `Death` (20 frames) clips | Inside the bear GLB | [gen_hollow_jaw_bear.py](../../../tools/assets/overhaul/gen_hollow_jaw_bear.py) | A rear-up windup, contact across frames 18–21, a heavy recovery, a flinch, and a roll onto the flank. |

Phase 4 adds about 300 KB of binaries: 161 KB of landmark rock, 108 KB of shrine dressing, and 31 KB of bear motion.

## Carried forward

- **Lamps:** the ember pits and their fire lights, the vault, rim, guardian and approach fills, the glow fungus, and the return light. The viewmodel torch now matches the world torch: 1.75 energy over 9.5 m.
- **Pigments:** the shrine palette (crushed ochre, iron oxide wash, chalk and ash) is reused unchanged on the new painted panels. The landmark uses the canyon regional palette: sandstone shade, ochre seam and sandstone bright.
- **Dressing:** the stalagmites, ochre seam, cave-in debris and lore props are unchanged. Around the exterior approach, the scree and wind turf reuse `rock_canyon_sandstone_chips`, `rock_highlands_flint_scree` and `flora_highlands_wind_turf`, and the pines reuse `windbent_pine`. The mouth shoulders keep the `rock_canyon_layered_ochre` regional skin.

## Fitting rules

- **Cave mouth:** a dark void box fills the whole gap between the shoulders, from below the ground to just behind the lintel. It sits behind the rock faces, so their edges hide its corners. Sight lines from the approach land on the void or the mouth rock and never pass through. The opening's collider is unchanged. [WorldSites](../../../scripts/systems/world_sites.gd)
- **Exterior:** each landmark rock stands on the lowest ground under its footprint, buried 0.35 m. It stretches up to 2.3 times on steep sides, so the crag and shoulders keep 1 m showing above their uphill edges and the boulders keep 0.5 m. Box colliders reach the ground. The walking lane, the threshold under the opening and the return spot stay clear. The opening stays in view from the trail at standing and crouched eye heights. Each rock also carries a camera-only convex hull on physics layer 4, so the overworld third-person boom stops in front of the visible stone. [WorldSites](../../../scripts/systems/world_sites.gd)
- **Shrine:** strata and panels are placed against the measured wall surface. Each face stands proud of the most protruding wall point behind it, and each back stays buried behind the most recessed one. Strata colliders start 2.7 m up. The guardian's floor stays open within 4.5 m, and the approach, altar and return lanes stay clear. [Cave expedition](../../../scripts/systems/cave_expedition.gd)

## Review captures

The Playtest B kit holds the shrine-approach save, the chamber captures (lit and unlit in both views, the guardian silhouette, the strata and seep pools, both painted panels, and the lit return passage) and the bear pose sheet. The sheet shows idle, walk, windup, contact, recovery, flinch, death and the settled stance, taken in first person at 35° and 90°. The landmark approach and threshold captures come from the threshold verifier. [Shrine encounter verifier](../../../scripts/tools/verify_shrine_encounter.gd) · [Threshold verifier](../../../scripts/tools/verify_cave_threshold.gd)
