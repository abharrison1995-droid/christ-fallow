# Asset briefs · 15 Dec 2026

These are requests to the asset agent, following the owner's K1 answers of 15 Dec ([physical combat spec](PHYSICAL_COMBAT.md)). Deliver each one as a hashed pack outside the checkout, as before. Don't edit `.gd` or `.tscn` files in the game. Build against `overhaul` at `4c0b8f9` or later.

## A10 · Getting up after a knockdown

**Owner decision:** every body in a fight is physical, and a big enough hit knocks it down. A fallen fighter then gets up by itself. Today the rig has falls and deaths (`death_fall_forward`, `death_fall_back`, `downed_crawl`, `lie_down`) but nothing that stands back up.

**What the game does with them:** the physical body comes to rest wherever it fell. The game then blends the bones from that pose into the clip's first frame over about 0.25 s. It plays the clip as the target pose for the body's joint drives, so the body follows the clip while still reacting to hits. The game picks the clip from the way the chest faces.

| Clip | Starts | Ends | Length | Loops |
|---|---|---|---|---|
| `GetUpFaceUp` | Lying on the back, hips on the ground, arms and legs relaxed and spread a little | Standing on the first frame of the rig's `Idle` clip | 1.2–1.6 s | No |
| `GetUpFaceDown` | Lying on the front, hips on the ground, head turned to one side, arms beside the chest | The same `Idle` frame | 1.2–1.6 s | No |

**Keep:**
- The 17-joint rig, its bone names and its rest pose, the same as the A3r2 clips. Deliver one container GLB, `getup_clips.glb`, with the two clips named exactly as above, so `extract_village_clips.gd` can take it with a new set.
- **In place:** no root motion. The hips start on the ground and end at standing height, over the spot where they lay.
- **Plain starting frames:** no crossed limbs or arms trapped under the body. The blend comes from a ragdoll pose, so a neutral start blends best.
- **Weight on the hands and knees:** at least one hand or knee touches the ground until the hips are above it. Without that support, the physical body falls over while it follows the clip.
- **A held weapon:** the right hand stays a grip, closed, the whole way through. The weapon stays in it.

**Evidence to include:**
- The clip lengths and key frame times.
- A contact sheet of each clip with frames every 0.2 s, side and front, at gameplay scale, beside an adult tribesman standing in `Idle`.
- The first frame of each clip, overlaid on a frame of `death_fall_back` or `death_fall_forward` held at its end, to show how far the blend has to travel.

The game side extracts both clips into `moves/village/`, adds `GET_UP_FACE_UP` and `GET_UP_FACE_DOWN` to the clip table and checks them in K1d (knockdowns, deaths and getting up). Nothing is installed until the owner approves the review.
