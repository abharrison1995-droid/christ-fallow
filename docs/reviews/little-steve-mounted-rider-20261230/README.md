# Mounted rider polish - owner visual acceptance 30 December 2026

Alex accepted the mounted rider comparison at 16:40 UK and requested publication on the existing Little Steve handoff branch for Big Steve. Review assets only: no gameplay changes, no merge into overhaul, no default mount or character changes. Original deliverable descriptions predate this approval; publication is not live-game signoff.

- Exact published artwork baseline `00523c156bde232e680bf77183fc5a41e8b3348e`; genuine overhaul-o0 ancestry verified.
- Earlier review branch handoff `124192353ef298134dae09d805185e4cd028bc4a`. This is a strict extension, not a replacement of earlier art, saddle/body-fit candidates, or LS-A3 compatibility.
- Eight exact mount GLBs, six families; all four published saddles plus all three prior candidate saddle hashes verified unchanged. Three exact adult reference rider exports share original 17-joint rest. No source animation clip, rest transform, body geometry, or eligibility changes.

## Download

[Mounted rider review prerelease](https://github.com/abharrison1995-droid/christ-fallow/releases/tag/little-steve-mounted-rider-20261230). Seven exact original files, 32,045,437 bytes total. Three independently extractable archive parts, largest 12,921,373 bytes; 163.17-second video and 13-page PDF plus editable manifest/reel index. See SHA256.csv. Exclude the superseded oversized combined evidence pack.

```powershell
git clone --single-branch --branch little-steve/wildlife-handoff https://github.com/abharrison1995-droid/christ-fallow.git christ-fallow-wildlife-review
cd christ-fallow-wildlife-review
powershell -NoProfile -ExecutionPolicy Bypass -File .\docs\reviews\little-steve-mounted-rider-20261230\Download-Packs.ps1 -Destination "$HOME\Desktop\Christ-Fallow-Mounted-Rider"
```

If already cloned, fetch and fast-forward the clean review branch, not overhaul. Downloader verifies bytes and SHA-256; never overwrites different files. Extract into a separate review workspace. Review-Pack contains standalone Godot, exact asset inputs, new Teratorn tack GLB/master, pose/seat proposals, reproduction and validation scripts; Evidence-01 and Evidence-02 hold actual closeups. Read Integration-Handoff.md for full fit contract and limitations.

## Key proposals

- Teratorn: new Body-follow seat at rest (0, 1.380523, 0.10) vs original (0, 1.25, 0.10); +13.05 cm in Y. Body-local rest coordinate approx (-0.000000029, 0.27736629, 0.47471772), not an authored marker replacement. Prior fixed hip could be 29.4 cm below back on takeoff; new seat keeps centre gap 11 cm across all sampled clips. Dedicated 1,108-triangle `saddle_flyer_teratorn.glb`. Supersedes prior Teratorn shared-fit rejection as an **opt-in** candidate, not a runtime change.
- Ochrefrill optional Body-relative seat at identical published rest point; existing plate/girth clearance still needs qualification. Other anchors unchanged. Mammoth remains bareback; Slateback remains ineligible.
- Revised per-family mounted local poses with preserved base rig and separate airborne tuck on both flyers. Tuck improved dense sampled near-wing surface fraction (Teratorn 5.08% old to 1.20% final, Azhdarchid 11.51% to 0.77%); conservative surface samples are not proof of full collision-free fit. Pre-tuck before launch, hold through flight/landing and return after wing folds; real blend/transition tests pending.
- 78 actual matched shots (2,290 frames), 10 refined air shots (277 frames), 64 base closeups, 64 adult Fen Tidal/Crag Born alternate views, 40 final air closeups. 256 actual Godot pose trace comparisons, max 0.05 mm reference/alternate bone position difference versus offline pose fit. No full collision, actual gameplay control, all-outfit/weapon clearance, camera, mount/dismount, turning or slope tests. Arms remain reference Idle; do not interfere with runtime combat.
- Big Steve owns explicit integration, real controller and collision review. Do not bulk-replace profiles or merge review branch into overhaul.

## Earlier releases
- [Regional visual and motion](../little-steve-wildlife-handoff-20261230/README.md)
- [Sunbough motion](../little-steve-sunbough-motion-20261230/README.md)
- [LS-A2 body/saddles and LS-A3 compatibility](../little-steve-mounts-compat-20261230/README.md)
