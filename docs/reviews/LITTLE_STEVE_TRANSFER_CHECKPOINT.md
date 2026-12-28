# Little Steve development transfer — 28 December 2026

This is an owner-requested development checkpoint for the second device, not a shipping or production sign-off. It is based on local P7A commit 003c2cb4a9e44790944b67dc8f3fd4f0f7244b84 plus the completed Chief agent combat-view pilot changes from its isolated review worktree. The separate P2/P7/P8 review edits, world-map naming drafts and unfinished character roles are not arbitrarily merged.

## What is available
- Chief combat-view work: adjustable first-person FOV (84° default, 70–100°), V / middle mouse target lock, scroll target selection, visible arena finish and 2.4-second result delay. Includes the isolated prior thumb/combat-feel code carried in that worktree. The experimental thumb mesh and physical K1j drive remain opt-in via user args `--thumb-pilot --k1j`; do not mistake the ordinary launch for that pilot.
- 24 reviewed high-detail adult character models are in `assets/pilot/roster_review/`, with source .blend, exact GLB and manifest hashes. This folder is deliberately ignored by Godot: the live roster is unchanged. The remaining 18 roles and eventual full integration are separate future work.

## Chief agent's completed isolated Linux Forward+ evidence
Read and copied the recorded pass markers and paired logs before publication. These are prior agent runs on the same pilot code, not newly rerun by this checkpoint. Exit 0 and no FAIL, SCRIPT ERROR or Parse Error found in paired console/stderr for these named runs:
- sandbox QA 91; standard view 47; large UI view 47; Grand Arena 122; K1j physical combat 26; first-person POV pass; arena trials 141; arena introduction 103; controls/menu safety 128; pilot smoke 12 and K1j 26.
- Camera finish verifier uses injected final damage to isolate the camera/physics/menu sequence. Physical combat suite tests contact separately. Subjective owner review and Windows parity remain open.

## Second-device work (Little Steve)
Clone overhaul, check `AGENTS.md` and this document; use dedicated worktrees and preserve unrelated work. After final integrated roster checkpoint, prioritise locomotion/guard and physical jab/hook/uppercut readability, inspect actual NPC melee (wind-up, committed swing, contact/follow-through/recovery) and hit reactions, matched identical mouse path at two speeds, arm visibility, and weapon transitions. Work in small deterministic trials and offline headless tests on the weaker PC. Main PC owns final 30v30 and 1,500-fighter performance qualification. Avoid changing the same systems as the Chief or Asset Integration agents. Separate job commits/patches; no arbitrary merge of experimental assets.

## Transfer validation
- Independently compared staged pilot files against the Chief review worktree; all normalized Git blobs match.
- Recounted every staged candidate character GLB and verified SHA-256 of GLB/source pairs. Every base model is within 8,500 triangles, 17 joints and 14 clips.
- Staged and whole-tree binary budget checks passed (243.36 MiB asset tree, temporary 300 MiB cap).
- Fresh isolated Godot 4.8 headless editor import and title launch exited 0, no script or parse errors. These are transfer smoke checks, not a full campaign or fresh Vulkan/Windows/performance certification.
