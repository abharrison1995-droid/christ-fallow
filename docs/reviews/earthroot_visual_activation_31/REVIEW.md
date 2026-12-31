# Earthroot Highlands base visuals

Branch `codex/earthroot-visual-activation-31` starts at
`c510e158f0c4c052ff5f9643fd10a6c0c5c179cb`. The five batches are independently
committed. This review changes only Earthroot visual selection and the review harness. No source assets,
combat values, motion controllers, saves, dialogue, or audio are changed.

## Evidence and scope

`source_audit.json` records all twenty original and reviewed GLB hashes,
import sidecar hashes, raw clips, imported clip durations, triangle counts,
and the prior review checkpoint. `audit_sources.py` checks the tracked
dependencies, embedded resources, exact manifest hashes and independent
wildlife disposition hashes. Runtime verification compares imported source
clip names and durations to the original scene. The per-batch receipts
record actual runner exits, check counts, failure lines and log hashes.
Full logs and captures remain in
`/mnt/616343e7-ef3d-4c86-afc1-b7e3e82b4369/cf-earthroot-activation-evidence-31`.

The pre-existing contact overlay remains available in normal gameplay with
the new base selected. The independent `--legacy-wildlife-contact` flag disables
that overlay for base-only comparisons. `--legacy-regional-visual-art` restores
the prior base selection while retaining the existing contact policy. Instance-local marker translations preserve marker shapes,
bones and damage rules. Imported study clips are filtered to the original
source contract.

## Batch 1

| Route | Disposition | Candidate visible triangles | Source attack |
| --- | --- | ---: | --- |
| irish_elk | Held | 4,674 | AntlerGore, 0.900 s |
| saiga | Held | 5,774 | Existing Bite fallback, no authored attack |
| plains_zebra | Held | 4,524 | Existing Bite fallback, no authored attack |
| european_mouflon | Held | 5,900 | HeadButt, 0.767 s |

All paths and hashes are in `source_audit.json`. Irish Elk retained walk
foreleg and stopped hindleg impact/skin failures after measured calibration.
Zebra retained a walking right-foreleg impact-time skin failure after the
diagonal search. Both retain their original base and existing contact
behavior. The first trial exposed the pre-existing overlay on Zebra and
Mouflon, so its measurements for those routes were discarded and repeated
against the actual base rig. The initial batch 1 implementation temporarily
bypassed this overlay. Batch 2 restores the prior contact policy and adds
coexistence checks.

Saiga and Mouflon initially passed the default base gate. The subsequent
normal-contact coexistence check found two walking limb impact/skin failures
for Mouflon. A new base-only gate also reproduced Saiga's stopped hindleg
failure. Both base selections were held in batch 2. All four passed ground
travel and stop checks. The raw legacy visual gate recorded 44 baseline
failures across four routes. Same-save cold Continue passed 19 checks per
mode. See `batch1-receipts.json` and `batch12-correction-receipts.json`.


## Batch 2

| Route | Disposition | Candidate visible triangles | Source attack |
| --- | --- | ---: | --- |
| steppe_bison | Held | 5,164 | Attack, 0.967 s |
| wild_yak | Held | 4,902 | Attack, 0.967 s |
| toxodon | Default base | 4,480 | Attack, 0.900 s |
| titanohyrax | Default base | 4,366 | Bite, 0.700 s |

Bison passed the fitted base gate but retained a walking hindleg impact/skin
failure with the normal contact overlay. Yak retained idle and stopped
hindleg failures after diagonal fitting. Their prior contact policy remains
unchanged. Toxodon and Titanohyrax passed the normal-contact live gate,
including real projectile, shaft, melee and chase checks. Their damage
ticks were 105 in the controlled encounter. The raw legacy gate has baseline
failures recorded in `batch2-receipts.json`.

This batch corrects the initial batch 1 overlay bypass. No gameplay contact
policy is changed in the resulting tree. Normal near/far switching, hit
recovery and death passed for the retained bases, and their rollback
transitions passed. Cold Continue with the final selections passed for both
batches. The failed combined checks and subsequent receipts are in
`batch12-correction-receipts.json`. Integrate this correction with batch 1.

## Batch 3

| Route | Disposition | Candidate visible triangles | Source attack |
| --- | --- | ---: | --- |
| iguanodon | Default base | 4,336 | Attack, 0.900 s |
| pachycephalosaurus | Default base | 4,568 | HeadButt, 0.833 s |
| ankylosaurus | Default base | 4,844 | FrontRam, 0.900 s |
| styracosaurus | Default base | 5,624 | HornCharge, 0.967 s |

All four passed the base-only and normal-contact live gates. Near/far
switching, hit recovery, death fall, real projectile and melee contacts,
and chase damage were checked with the prior contact policy intact.

The normal movement check includes the configured grounded clip names.
The initial movement probe omitted Pachycephalosaurus's
`Walk_Grounded` clip and failed. The corrected probe passed all four.
Rollback transitions and both cold Continue modes passed. The raw legacy
visual gate retained its baseline failures. See `batch3-receipts.json`.

## Batch 4

| Route | Disposition | Candidate visible triangles | Source attack |
| --- | --- | ---: | --- |
| paraceratherium | Default base | 4,402 | Attack, 1.100 s |
| diplodocus | Default base | 4,654 | Attack, 1.100 s |
| homotherium | Default base | 4,806 | Bite, 0.767 s |
| albertosaurus | Default base | 5,382 | Bite, 0.833 s |

All four passed base-only and normal-contact live gates. The controlled
encounter retained the existing attack clocks and damage ticks. Rollback,
movement and cold Continue results are recorded in `batch4-receipts.json`.

## Batch 5

| Route | Disposition | Candidate visible triangles | Source attack |
| --- | --- | ---: | --- |
| corsac_fox | Default base | 4,230 | Bite, 0.700 s |
| common_kestrel | Held | 2,528 | Existing Bite fallback, no authored attack |
| great_bustard | Held | 2,842 | Existing Bite fallback, no authored attack |
| european_ground_squirrel | Default base | 3,124 | Existing Bite fallback, no authored attack |

Fox and Squirrel passed the base-only and normal-contact live gates.
Kestrel and Bustard had repeated body and hind-marker overlap or impact
failures. Their base selections remain held. The seven-pose body search
scored 3/7 for Kestrel and 0/7 for Bustard, and the live candidate gate
recorded 41 failures across the two birds. Their `Legs_FL/FR` semantic
markers attach to Wing.L/R, and `Legs_HL/HR` attach to Hind.L/R.
All four used the existing regional ground controller. Separate paused
source previews confirmed Kestrel Takeoff and Hover and Bustard Takeoff
and Display change bones. These clips are not live flight. No flight
controller or attack was added.

## Combined review

The final default and legacy runs each passed 347 checks. The matched
uncapped Vulkan trials sampled 180 frames after 45 warmup frames per
scenario, with the normal contact policy retained in both modes. The
40-actor mixed scene measured 2.568 ms p50 and 8.509 ms p95 with the new
bases, versus 2.899 ms p50 and 9.860 ms p95 with the prior bases.

Across 37 matched scenarios the median p95 change was +2.2%, and 26
scenarios had a higher p95. The largest increase was +22.4% for one
European Ground Squirrel. These are single paired trials on a shared
machine and are sensitive to frame-time noise. Repeat controlled
measurements before drawing conclusions about individual routes.

The default and legacy capture runs each passed 111 checks. The review
contact sheet compares the mounted bases with contact overlays disabled.
Normal contact coexistence and rollback were tested separately.
See `final-receipts.json` and `perf-comparison.json` for the exact runs
and per-scenario timings.
