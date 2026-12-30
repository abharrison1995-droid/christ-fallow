# LS-A2 / LS-A3 - Mount fit, saddle audit/refits and regional animation compatibility

30 December 2026 | Review-only handoff authorized by Alex at 16:13 UK.

**No active gameplay changes, no merge into overhaul, no default asset or mount switch.** The earlier wildlife asset and Sunbough motion releases remain immutable. These independent artifacts are published for Big Steve to download and review.

- Pinned source: `00523c156bde232e680bf77183fc5a41e8b3348e` (published overhaul; genuine overhaul-o0 ancestry verified).
- Assignment: `ec6462440b87caa4e0df70c5578444f533c81610`.
- Owner accepted Azhdarchid, Ironfrill and Redshield isolated body-fit proposals at 15:43 UK; requested publication of the subsequent saddle candidates and A3 report at 16:13. These are review/opt-in candidates, not a live-game signoff.

## Download

[Mount and compatibility review-only prerelease](https://github.com/abharrison1995-droid/christ-fallow/releases/tag/little-steve-mounts-compat-20261230). All 17 files (27,406,674 bytes) include 4 independently extractable ZIPs, 3 review PDFs, 2 MP4s and supporting metadata. Largest file 11,219,601 bytes. `SHA256.csv` gives every exact original file, byte count and SHA-256.

```powershell
# New clone of the review branch, or fetch and fast-forward an existing clean review clone.
git clone --single-branch --branch little-steve/wildlife-handoff https://github.com/abharrison1995-droid/christ-fallow.git christ-fallow-wildlife-review
cd christ-fallow-wildlife-review
powershell -NoProfile -ExecutionPolicy Bypass -File .\docs\reviews\little-steve-mounts-compat-20261230\Download-Packs.ps1 -Destination "$HOME\Desktop\Christ-Fallow-Mounts-Compat"
```

The downloader uses release assets and verifies exact sizes and SHA-256. It will not overwrite different existing files. Extract into an isolated review folder, not the active checkout.

## LS-A2 mount body and saddle scopes

- Mount audit: 112 current/historical poses and 6 seat probes, 1,800 sampled body poses. Azhdarchid fixed seat floated above the back; Ironfrill/Redshield source running/charge posture penetrated ground and seat. No blanket body redesign.
- Owner-accepted body fit: Azhdarchid GLB byte-identical with proposed Body-relative seat metadata; Ironfrill and Redshield body geometry, skeleton, markers, and all original clips preserved; four additive grounded named clips each. 64 actual imported clip instances, 17,056 bone poses, no failures or sampled seams. Review reel and precise manifest supplied.
- Saddle audit: seven relevant body GLBs and four existing saddle hashes exact. Published deer (472 tris), tusked boar (728 tris) retained. New isolated rigid tack: Azhdarchid-specific (1,108 tris); low-profile Ironfrill/Redshield shared saddle (1,060 tris); separately contoured Ochrefrill saddle (1,060 tris). Editable Blender masters and standalone Godot preview included. 26 baseline shots, 16 final refit shots, 22 closeups, 10 shared-fit probe shots, 14 isolated tack views; 338 sampled contour poses. No seat offsets or body changes in saddle phase.
- **Teratorn** shared Azhdarchid tack rejected: fixed seat moves relative to back (centre roof across Flap -3.9 to +23.9 cm relative to tack origin; hip +8 cm). Keep its existing tack provisionally; require a separate owner-approved seat fit. Do not change Teratorn automatically. Ochrefrill fixed-seat and plate/strap overlap remain open. Wide quadruped rider legs and Azhdarchid wing/outfit clearance need real controller/IK tests.
- No Slateback Boar mount, mammoth bareback, no new mount eligibility, no authored damage/AI. Validate live terrain, mount/dismount/turn/air/landing, dressed riders, weapon/FP camera, perf and actual motion before integrating.

## LS-A3 compatibility audit (read-only)

70 regional animals, 424 preserved + 282 added = 706 named clips. 280 exact imported name sets matched against prior actual Godot logs; 70 final GLB LOD0 SHAs checked. 134 local gait estimates attempted, 131 usable. Source alphabetical first-nonblacklisted selector would change for 27 species: 20 non-strikes and 7 newly possible defensive/special clips. Existing attack path only; no claim passive wildlife currently attack. Propose explicit named species/behavior mapping and safe fallback before enabling new clips; do not change aggression, world movement or damage timing. Grounded stride at unit scale often diverges from inherited controller speed (66 walk / 50 run estimates outside existing scaling bounds). Exact source and proposal matrices supplied; begin isolated Corsac Fox / Steppe Bison pilot only after integration review. No live game tests or game implementation.

## Earlier releases, unchanged

- [Original wildlife art and animation handoff](../little-steve-wildlife-handoff-20261230/README.md): 70 visual species, 50 regional motion sets.
- [Sunbough animation handoff](../little-steve-sunbough-motion-20261230/README.md): 20 species, 93 added clips, 117 retained.

Big Steve owns integration sequencing. Do not substitute these review assets into production by default or merge this branch.

## Follow-up: owner-accepted mounted rider polish
[Mounted rider polish handoff](../little-steve-mounted-rider-20261230/README.md) provides the dedicated Teratorn opt-in seat/tack and eight-model riding pose review, following this audit. The prerequisite separate seat decision was approved for isolated fitting and visual review. No earlier release assets were modified, and all live qualification gates remain.
