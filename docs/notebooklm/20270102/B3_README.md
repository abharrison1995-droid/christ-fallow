# P5 B3 catalogue refresh v2

Static catalogue of Christ Fallow at `433554d25597f90774137968ba3701326a6e9a52`. The genuine `overhaul-o0` commit `63076d15472ef99bc87475b936bdc1f862772311` is an ancestor with Git replacement objects disabled. The baseline is B3 at `b48597257dd5cca72a25246fa881dd50c6c9dad8`.

## Contents

- `NOTEBOOKLM_DIGEST.md` is the readable 293-record digest.
- `catalogue.csv` and `catalogue.json` contain the full records and pinned citations.
- `changes.csv` and `changes.json` record per-ID changes from B3. New field values live in the catalogue.
- `mechanics.json` retains the extracted source profiles and encounter tables.
- `source_manifest.json` records source SHA-256 hashes and exact scene blob hashes.
- `attack_trace_evidence.json` holds historical chase observations linked to pinned receipts and raw log hashes.
- `unknowns.csv` and `TEST_PLAN.md` describe unresolved runtime questions.
- `validation.json` records static checks, counts and the B3 extractor checks.
- `build_catalogue_v2.py` reproduces the catalogue without opening Godot.

## Results and limits

The 293 original IDs and names are preserved. All 160 regional wildlife IDs have distinct selected and original fallback scenes. The selected base policy uses 108 regional-art routes and 52 exact-surface routes. The separate 46 motion adapters include six exact-surface handoffs while active. Four snake routes have a scoped ground fit.

The ordinary two-pick route makes 69 species eligible and excludes 91 registered species. Eligibility does not guarantee a spawn. The 38 matching, 60 different and 62 absent attack candidates compare names against the source contract. They do not establish 122 broken attacks.

Historical hash-matched chase logs cover 28 species in 41 observations. They show clip selection, duration, movement and damage ticks. They do not prove the clip depicts a strike or caused a hit. The other 132 species have static attack labels in this refresh. The P1 final-selection receipt records 2,077/2,077 default checks and 963/963 full-rollback checks. These are prior results. No new Godot, GPU, playthrough or NotebookLM upload occurred.

The source clip contract and the separate motion profile have different roles. Extra raw GLB gait key times are reported as source key times. They are not asserted to be imported animation durations. A regional Swim or Takeoff clip does not initialize a native flight or swimming controller.

## Rebuild

Python 3 and Git are required. Use a repository containing the pinned commit and `overhaul-o0`. The output directory must be outside the candidate checkout.

```bash
python3 build_catalogue_v2.py --repo /path/to/repository --out /path/to/new-output
```

The default rebuild uses the bundled trace evidence and checks its hashes against the pinned receipt documents. To re-extract that evidence from the historical raw logs, add `--qa-root /path/to/cf-qa-new-31`. The raw logs are not bundled. The extractor reads and hashes Git blobs and writes only to the output directory and a temporary directory.

A rebuild from the bundled evidence was compared byte-for-byte with the generated catalogue files. An independent pass checked CSV/JSON agreement, source citations and hashes, scene hashes and counts. No candidate files were edited or committed.
