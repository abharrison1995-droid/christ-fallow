# Wildlife contact-aware movement rollout - accepted for review handoff, 30 December 2026

Alex requested publication at 17:59 UK after review. This is a cumulative extension of the existing review-only branch, **not a production game patch; do not merge it into overhaul.** Exact published source baseline 00523c156bde232e680bf77183fc5a41e8b3348e, overhaul-o0 ancestry verified; prior review tip fbf611e7e431915cf60bed7547e6bb22ed6707d2. No source GLB edits, authored clip changes, movement speed changes, game script or attack/AI changes.

## Download
[Regional wildlife movement rollout review prerelease](https://github.com/abharrison1995-droid/christ-fallow/releases/tag/little-steve-wildlife-rollout-20261230).

Eleven exact local release files (five independently extractable ZIP parts below 20 MB, the 57-second video, 20-page review PDF and four mapping/manifest/index/checksum files). ZIPs consist of one source/preview core and four regional model archives (62 byte-identical published LOD0 GLBs, eight deferred birds retained in earlier packs). The complete transfer was extracted and re-imported in a clean standalone Godot workspace; four representative A/B runs passed again.

Clone or fetch and fast-forward the existing separate review branch, not overhaul:

    git clone --single-branch --branch little-steve/wildlife-handoff https://github.com/abharrison1995-droid/christ-fallow.git christ-fallow-wildlife-review
    cd christ-fallow-wildlife-review
    powershell -NoProfile -ExecutionPolicy Bypass -File .\docs\reviews\little-steve-wildlife-rollout-20261230\Download-Packs.ps1 -Destination "$HOME\Desktop\Christ-Fallow-Wildlife-Rollout"

SHA256.csv verifies every release file; never overwrites a different file. Extract all five ZIPs into the same isolated preview folder. Read Integration-Handoff.md for script entrypoints, applicability, limitations and integration order. Earlier releases remain unchanged.

## Verified outcomes
- 70 exact release GLB hashes checked; 62 tested in Godot 4.8, four terrains / 248 paired routes / 496 final runs / 1,735,680 bone-derived sole rows, root paths identical. 51 numeric passes (40 quads, 11 experimental bipeds), 11 held, 8 avian deferred. 124 actual Forward+ render traces byte-identical to selected headless traces.
- Replaced forecast-path stance anchors with a causal prototype based on current transform/velocity/heading plus persistent state. Actual separate CharacterBody3D rolling-terrain tests passed on Fox, Bison, Cougar, Plains Zebra, Allosaurus and American Mastodon, 960 floor ticks per run, 95,203 candidate ray hits, zero misses, worst moving-stage p95 marker drift 0.000256 m/s; zero A/B root delta. Simple capsule/smooth terrain only, not production creature physics.
- Speed envelope diagnostics on 11 held: 7 pass at 65%, 9 at 45%; Chuckwalla and Megalania still held. No source speed changed. Keep original motion for all 11 until separately approved.
- 16 explicit named head-attack visual studies, 8 proxy passes, 8 holds. Non-colliding target plane; not real weapon/horn/tooth contact or combat timing. No automatic clip binding. Holds remain holds even when visual preview appears to overlap plane. All 70 previous GLBs and named clips are unchanged.

## Big Steve
Start with controlled fox and bison in real Fallow terrain, old-vs-new toggle, authoritative controller root/velocity and real terrain queries; do not graft entire SceneTree harness into runtime. Validate actual animation state transitions, full skinned mesh clearance, LOD/teleport/spawn and measured performance. Use qualification.json as evaluation list, not a switch-all default. Expand by family, keep every hold/defer untouched. All biped profiles remain experimental until balance/clearance reviews. Disable overlay for special/airborne/attack/ragdoll states until separately qualified. All gameplay, attacks and wildlife AI remain in Big Steve's ownership.

## Earlier releases
- [Regional art and motion](../little-steve-wildlife-handoff-20261230/README.md)
- [Sunbough motion](../little-steve-sunbough-motion-20261230/README.md)
- [Mounts and compatibility](../little-steve-mounts-compat-20261230/README.md)
- [Mounted rider polish](../little-steve-mounted-rider-20261230/README.md)
