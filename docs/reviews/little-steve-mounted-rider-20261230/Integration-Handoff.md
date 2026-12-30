# Christ Fallow | mounted rider polish (review only)
Source: pinned overhaul 00523c156bde232e680bf77183fc5a41e8b3348e. Previous handoff branch 124192353ef298134dae09d805185e4cd028bc4a. Eight exact body GLBs; three exact adult reference rider inputs; all previous saddle exports unchanged. No game edits, no push. Stop for visual approval.

## Proposed mount profile
- Teratorn: published fixed rest seat (0, 1.25, 0.10) becomes opt-in Body-relative rest seat (0, 1.38052322934737, 0.10). Proposed glTF Body-local coordinate approx (-0.000000029, 0.27736629, 0.47471772) from exact original rest transform, NOT a new source marker or unconditional gameplay change. Verified source clip center hip-back clearance -29.4cm worst takeoff -> constant +11cm in 13 samples per named clip. Dedicated saddle_flyer_teratorn.glb 1,108 tris; origin hip minus 0.08m along seat up, new editable Blender master.
- Ochrefrill: optional Body-follow at same published rest seat (0,1.82,0.22), glTF local [0,.64,.22]. It keeps rest geometry/saddle; actual fixed-seat slope and armour clearance still a gate.
- All others same accepted/published rest seats; retain deer/boar original tack, previously published Azhdarchid, Iron/Red and Ochre-specific review candidates. Mammoth bareback. No Slateback eligibility.
- Per-species grounded riding parameters and separate Azhdarchid/Teratorn airborne tuck are in final manifest. In preview, hip remains anchored while candidate rider has limited Body-follow tilt: 42% pitch, 55% roll, capped at 12 deg, yaw follows pose. Pose profile is local and applies only to mounted reference pose. Existing engine uses upper flex 67, knee -84, yaw spread; new angles preserve exact rest & skeleton. No animation source clips mutated. Candidate toe steer rotates toward rest +/-12 deg yaw by at most 28 deg; no forced ankle snap in live state.
- Air tuck uses forward raised knees, moderate flex, and slight forward spine/chest lean; apply pre-tuck before first wing stroke, hold through flight and landing, release only after wings fold. This is a proposed transition plan, not a tested live state machine. Real arm/weapon animation must remain controller-owned.

## Evidence and limit
Read the PDF/reel and manifest together. Prior base and final 78 matched actual clips (2,290 frames), 10 refined air shots (277), 64 close-ups + 64 alternate-rider views + 40 final aerial close-ups. All 256 actual Godot joint traces agree with offline reference within 0.05mm. 507 seat contour samples for each state, 156 pose samples per state for base fit, 35 dense aerial samples per flyer per state. Conservative torso outer-envelope leg proxy (>3 cm): Iron/Red 85.9% -> 3.3%, boar 50.4% -> 0.0%, mammoth 67.1% -> 0.4%, Teratorn 57.6% -> 5.0% for general pose. Teratorn dense wing-surface sample proximity <25mm: old 5.08%, initial raised static 26.81%, final tuck 1.20%; Azh 11.51% -> 0.77%. This is NOT full triangle intersection or collision proof. Some close/overlap poses remain. Alternates exact Fen Tidal Braided & Crag Born Broad 17-joint rest. Broader outfits, weapon carry, actual player/controller, transitions, mount/dismount, terrain, aim and camera/FP still require live qualification. No new damage, timing, or eligibility changes.

## Run actual preview
Extract into separate folder, never live game. Godot 4.8 Forward+:
```powershell
$root=(Get-Location).Path
$godot='path-to-Godot_v4.8-stable_win64_console.exe'
& $godot --headless --path "$root\preview" --editor --import --quit
New-Item -ItemType Directory -Force "$root\capture"|Out-Null
& $godot --path "$root\preview" --rendering-method forward_plus --rendering-driver vulkan --resolution 960x540 --script res://rider_review.gd -- "--plan=$root\baseline\rider-plan.json" "--out=$root\capture" "--fps=18"
```
The rider-plan is the matched initial grounded-profile pass including static flyer pose. To view final airborne version use air-plan.json; final reel uses the 10 refined air after shots in place of corresponding static after shots. close-plan, alternate-plan and air-close-plan use different output folders.
Source modeling: Blender 4.5 LTS with sources/refit_teratorn.py reads validation/teratorn-fit-contour.json and teratorn-girth.json; saves editable master + GLB. To re-derive Python fit use NumPy/SciPy: seat_metrics.py, teratorn_tack_inputs.py, fit_rider_v2.py, copy validation/rider-fit-metrics.json to rider-fit-metrics-v2.json, fit_rider.py teratorn, flight_fit.py, make_rider_plan.py, alt_plan.py and flight_plan.py. The renderer final source is editable. Exact asset provenance preparation / validation uses the pinned source checkout; the preview works from only the extracted assets. Generated manifest and reviewed source/pose parameters included, no integration.
