# Little Steve | wildlife review handoff — 30 December 2026

**Review only. No game assets, scripts, imports or defaults were changed. Do not merge this branch into overhaul.**

- Artwork source baseline: `00523c156bde232e680bf77183fc5a41e8b3348e` (`overhaul`, genuine `overhaul-o0` ancestry verified).
- Assignment instruction tip: `87750a9050c62b0bae98b0b907102fdedc26e02c` (`big-steve/remaining-art`).
- OR9 and B4 gameplay work remain on their separate branches; this is not a gameplay integration branch.

## Get the actual files

The original 29 ZIPs and supporting review files are downloadable from the dedicated **art-only prerelease** [Little Steve wildlife handoff](https://github.com/abharrison1995-droid/christ-fallow/releases/tag/little-steve-wildlife-20261230). The branch holds manifests and a checksum-verifying downloader so 406 MB of review artifacts do not bloat ordinary Git history. Each archive is independently extractable and under 20 MB (largest 19,044,949 bytes).

```powershell
git clone --single-branch --branch little-steve/wildlife-handoff https://github.com/abharrison1995-droid/christ-fallow.git christ-fallow-wildlife-review
cd christ-fallow-wildlife-review
powershell -NoProfile -ExecutionPolicy Bypass -File .\docs\reviews\little-steve-wildlife-handoff-20261230\Download-Packs.ps1 -Destination "$HOME\Desktop\Christ-Fallow-Wildlife-Packs"
```

`SHA256.csv` lists all 73 files and their exact sizes and SHA-256. The downloader restores the original review directory structure to the destination, verifies each file, and skips already verified files. No GitHub login is necessary for the public repo. Existing different files are not overwritten. Do not extract archives directly into the production checkout.

## Contents

| Directory | Scope | Parts |
|---|---|---:|
| `sunbough` | Separate earlier Sunbough Forest art pack: 20 species, original/LOD0/LOD1/LOD2, Blender masters, sources, review boards & manifest. | 5 |
| `regional-visuals/earthroot_highlands` | 20 new models, all LODs, editable masters and published-original references. | 5 |
| `regional-visuals/splitstone_canyon` | 20 new models, all LODs, editable masters and published-original references. | 5 |
| `regional-visuals/crown_peaks` | Only Little Steve's 10 assigned Crown Peaks paths. | 3 |
| `regional-motion` | Final motion candidates for the above 50, new named clips appended to unchanged revised geometry/rig/markers and all three LODs; 10 model packs plus one source/preview archive. The 20 Sunbough models retain their original clips; they are not part of the 189-new-clip pass. | 11 |

Read the visual consolidated PDF and manifests under `regional-visuals` (50 species). The separate 70-page motion PDF and 7m20s actual Godot comparison reel are under `regional-motion`. Final motion coverage: 189 newly authored clips, 307 original clips preserved; 1,795 actual imported clip instances, 439,491 sampled bone transforms, zero failures and zero sampled loop seams. The 49 additional grounded gait candidates address recurring source lift/penetration. No live gameplay, contact/terrain/AI, controller blending, mount/saddle fit or performance qualification has been claimed. Single-joint bird wings limit full spread; validate flight separately. Use named clip mappings, not an arbitrary special animation. No other regions, core or cave wildlife, mounts/saddles or Big Steve-owned Crown paths were changed.

## Integration review

Review before promoting. Preserve current game baseline and confirm any candidate asset matches the intended filename and catalogue entry. Keep visual-only packs and motion-enhanced variants separate for A/B review; do not overwrite original versions or copy all LOD variants into production paths indiscriminately. The motion pack's source ZIP includes the standalone preview and reproducible authoring scripts. Follow the detailed `regional-motion/Christ-Fallow-Wildlife-Motion-Handoff.md`, manifest, coverage matrix and reel index. Confirm latest actual game branch and live import settings, contacts, terrain, controller speed, clip loop flags, target performance and binary budget before any integration. Coordinate any shared mount and saddle decisions independently; no new mount/saddle assets included.

## Subsequent review-only handoffs (30 December)

- [LS-A1 Sunbough motion (owner accepted)](../little-steve-sunbough-motion-20261230/README.md): verified 12-file release with 93 new and 117 original clips.
- [LS-A2 mount and saddle fit review / LS-A3 compatibility](../little-steve-mounts-compat-20261230/README.md): verified 17-file release with body-fit candidates, tack audit/refits, review reels, and 70-species explicit clip/speed/selector compatibility matrix. Follow each isolated preview and integration gate; no automatic asset promotion.

- [Mounted rider polish (owner accepted)](../little-steve-mounted-rider-20261230/README.md): eight models, dedicated Teratorn seat/tack, grounded rider profiles and refined airborne tuck, actual Godot proof and editable preview.

## Later movement rollout
- [Regional wildlife contact-aware movement rollout](../little-steve-wildlife-rollout-20261230/README.md) — causal standalone preview, 51 numerical candidates, 11 holds, eight deferred avian rigs; no game integration.
