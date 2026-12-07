# Job 2 owner review — overworld audit

The Phase 6R R0 audit is ready for owner review. Its keep, rework and remove recommendations are **draft**, and the matrix awaits your decision on every row before R1–R4 begin. The matrix and capture script are currently uncommitted in this checkout. [Audit matrix](../design/6R_AUDIT_MATRIX.md) · [V1 plan](../design/GATHERING_AND_6R.md#phase-6r)

## Inspect and decide

Compare matching first- and third-person PNGs across the season folders. Start with winter camp, the Crown Peaks snowfield, and the woolly rhino. Record keep, rework or remove in the Owner column of each matrix row. All captures: `%TEMP%\cfo10w30\j2-aud-full2\cap` · Winter camp: `%TEMP%\cfo10w30\j2-aud-full2\cap\winter\settlement-camp0-third-person.png` · Snowfield: `%TEMP%\cfo10w30\j2-aud-full2\cap\winter\snowfield-line-crown-peaks-first-person.png` · Woolly rhino: `%TEMP%\cfo10w30\j2-aud-full2\cap\winter\winter-woolly-rhinoceros-third-person.png` · [Audit matrix](../design/6R_AUDIT_MATRIX.md#matrix)

| Inspect | Draft recommendation and decision requested |
| --- | --- |
| Camp and gather site through the seasons | Rework foliage. Do broadleaf trees need autumn and winter changes, and how strong should those changes be? |
| Crown Peaks snowline, snowfield, Splitstone and Embercrest | **Owner decision:** Rework visibility at the Crown Peaks snowline and snowfield. The amount of white makes both hard to see. Still decide whether to lower the snowline, widen the snow biome, add valley frost, or keep snow coverage where it is. |
| Winter mammoth and woolly rhino | Keep the mammoth model and rework its bare-ground spawn. Rework the rhino spawn, which is steep and overlaps a boulder. Decide whether snow should reach the mammoth or the mammoth should move. |
| Camp-to-ridge deer route and flyer | Draft keep for dressing, saddle and flyer fit. Check the deer rider visually. Strap fit needs a closer sample before a confident saddle verdict. The flyer sample is grounded. |
| Camp role gear | Inconclusive. Request a close role lineup before deciding on layering. |
| Ground cues and region sound | Draft keep for footsteps and ambience. Decide whether spring birds and summer insects should play high on snowy Crown Peaks. |

Use the capture log to see which footstep cues and ambience beds were active, and the station notes for locations. Audio feel still needs a listen in-game. Capture log: `%TEMP%\cfo10w30\j2-aud-full2\cap\audit_log.csv` · Station notes: `%TEMP%\cfo10w30\j2-aud-full2\cap\matrix_evidence.md`

## Evidence and limits

The reference case `j2-aud-full2` exited 0 and recorded its completion marker for 78 images at 12 stations. It uses seed 17394, 13:00 and clear weather, all four seasons and both views, with 30 warm-up and 90 measured frames per capture. Winter wildlife and the spring flyer are seasonal exceptions. The camp continues working between captures. Night, storms, other seeds and close gear fit remain unverified by this pass. The frame figures provide a baseline for the next pass on the same development PC. Reference console: `%TEMP%\cfo10w30\j2-aud-full2\console.log` · [Audit matrix](../design/6R_AUDIT_MATRIX.md#limits-of-this-pass)

Follow-up farming and crop-job runs passed. The separate mounted gate failure was the intermittent large-mount stall, fixed in `51af373` and `2fb9179`. The captures and QA logs live in local scratch on the development PC and are not committed. QA run log: `%TEMP%\cfo10w30\results.log`
