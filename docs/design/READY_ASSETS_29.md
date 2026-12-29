# Isolated asset pass, 29 December 2026

Use the published 00523c1 baseline. Capture the same adult, camera, ground and stage before and after. Keep existing IDs, footprints, save data and placement checks. No grade, price or capacity changes follow from an art filename. Never use damage as an upgrade index.

1. Verify regional and impact audio independently. Keep title, other regional pools, beds and shield reactions.
2. Compare the Weapon Bench under --bench-pilot. Exercise placement, rotation, collision, worker access, crafting, damage, save/reload, rubble and LOD. Measure the whole visible assembly including stock, props and foundation. The approved 2,000 limit covers authored stages only. Retain existing runtime limits pending an explicit assembled budget and matched frame measurements.
3. Audit the remaining settlement families before individual opt-in. Keep live crops, feed, water, lights, stock and authored dressing rules. Leave Faith disabled. Recheck tower and barracks clearance at 4.8 m and 6 m square. Isolate the three outpost companion props from all shared and opening assets.
4. Keep Grand Arena on its original model until the dedicated gate below passes. Preview demon pairs independently of encounters. Test the pine only on player harvest node pn:0 with its existing collision and stable ID.

## Grand Arena release gate

Keep ARENA_PIT separate. Preserve the 32 m floor, 43 m footprint, existing navigation ring, north and south gates, moving panels, Arena Master, war cries, pause and control ownership, Gauntlet, exhibition, practice bypass and result acknowledgement. Compare Q3a, Q3b, Q3c and Q4 plus real-time shots, including special stage 3, stage 6 boar, 9 teratorn and 10 azhdarchid. Test skip, reduced motion and uninterrupted playback, camera and pose restoration on completion, cancellation and teardown.

Both tiers need a usable throne. Reserve ChieftainSeat separately from the 16/44 gallery seats. Resolve the active stage's seat and GalleryApproachNorth/South in world space after building rotation and vertical offset. Check sight lines towards local -X. Verify physical access, sit pose and stand clearance from both approaches. During an exhibition give the intro temporary camera ownership, then return to the seated view. Prevent spectator movement and attacks while seated. Restore normal input and a safe grounded exit on stand, loss of the seat, damage, reload or teardown. Check saves from each state and an old v5 campaign. Never mount the new shell as a generic building swap.

## Wildlife held for finished art

Count all markers in the highest-detail mesh. Ordinary species have a 6,000 triangle ceiling, large mounts 8,500 and apex or boss wildlife 10,000. Use fewer for small species and reduce geometry with distance. Record saddle and combined ridden totals separately. Preserve species IDs, rigs and seat transforms. No unfinished wildlife, equipment, possession or worshipper art belongs in this pass.

## Review controls and evidence

Run `python tools/assets/verify_ready_buildings.py <flat-directory-of-34-GLBs>` against the original files from the five building pack manifests. The CSV records each family, relative tier filename and source SHA-256. The checker reuses the production stage and stock counter, applies 2,000 only to those exact files, then reports a separate estimate with all current companion prop slots occupied. The estimate exceeds 1,430 on 25 of 34 models and 2,000 on 12. Placement can omit props. Generated geometry and active contents require a scene measurement. The original prop and project caps remain in force.

Use verify_settlement_assets.gd --batch=bench, then add --bench-pilot. The upgraded asset alone peaks at 1,210 versus 656 original. All four companion props can add 1,680 triangles before terrain and UI. Generated mesh LOD is enabled on import. Do not infer a draw cost or distant LOD pass from the top-detail counts.

Use verify_q3a.gd --arena=<absolute GLB> on each staged gallery. Keep the historical 1,300 test on other inputs. The isolated Q3B, Q3C and Q4 scripts can select either --gallery-1 or --gallery-2 for the life of that verifier only. No game setting selects the new gallery. Preserve the original standing guest comparison and capture a second view with the centre lane vacant. These renders estimate seated eye height and do not demonstrate actor seating.

Both approaches are at local Y 3.420 m over the current shell at 3.005 m. The throne anchors are at 4.230 m and 4.360 m over shell height 2.962 m. The building offset moves both together. Require dedicated gallery support and a verified exit path before exposing the interaction. Tier 2 has 44 intact spectator markers and 36 damaged. Both collapsed states have no throne.

Use verify_demon_pairs.gd for the twelve preview models. Keep LAND_LEVIATHAN distinct from MIRE_LEVIATHAN. Neither this manifest nor the verifier changes Ash Horn or registers a spawn. Use verify_player_gathering.gd and verify_solid_props.gd with --pine-pilot to check the single player pine and existing harvest and collision rules.
