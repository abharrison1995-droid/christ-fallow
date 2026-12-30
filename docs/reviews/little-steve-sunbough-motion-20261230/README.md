# LS-A1 — Sunbough animation handoff, owner visual acceptance 30 December 2026

Alex approved the delivered Sunbough motion review at 15:33 UK and asked Little Steve to publish the packs for Big Steve. Approval is for these isolated visual candidates; live integration and fitting are separate. No active game files or runtime behavior changed. Do not merge this review branch into overhaul.

- Source base `00523c156bde232e680bf77183fc5a41e8b3348e`, genuine tag ancestry verified.
- Assignment commit `ec6462440b87caa4e0df70c5578444f533c81610` (this branch fast-forwarded to Big Steve's instruction).
- Exact approved source: 20 Sunbough mesh LOD families; 60 source GLBs SHA-256 matched against original Sunbough visual manifest. 93 new clips, 117 preserved, 33 grounded idle/walk/run alternatives. Actual Godot 4.8 747 clip instances / 183,703 sampled bone poses; zero failures and sampled loop seams. 163 labelled shots, 4,298 frames, 3m58.8s actual Standalone Forward+ reel.
- Five four-model ZIPs and a source/preview ZIP, 36-page PDF, MP4, full manifest, coverage and reel index. The original art release and the 50 previous wildlife motion candidates are untouched. The original archive headers mark review candidates; Alex's later visual acceptance is recorded here, not a gameplay approval.

## Download from the separate review-only prerelease
[Sunbough motion files](https://github.com/abharrison1995-droid/christ-fallow/releases/tag/little-steve-sunbough-motion-20261230). `SHA256.csv` lists 12 original files and sizes/hashes. The downloader restores exact copies to a separate directory, skips verified copies, does not overwrite differing files.

```powershell
# Fresh clone if not already cloned. Otherwise fetch/fast-forward only on the review branch.
git clone --single-branch --branch little-steve/wildlife-handoff https://github.com/abharrison1995-droid/christ-fallow.git christ-fallow-wildlife-review
cd christ-fallow-wildlife-review
powershell -NoProfile -ExecutionPolicy Bypass -File .\docs\reviews\little-steve-sunbough-motion-20261230\Download-Packs.ps1 -Destination "$HOME\Desktop\Christ-Fallow-Sunbough-Motion"
```

Extract into isolated preview, never directly into production. Read the LS-A1 handoff, review PDF, coverage/motion manifest and choose explicit clip names; preserve existing original clips and loop flags. Validate live controller speed, target contact, terrain, wing/tail clearance, transitions and performance before promoting. No motion timing or damage event authored, local pose only. Big Steve owns integration. LS-A2 mount audit is independent and not part of this approval or release.
