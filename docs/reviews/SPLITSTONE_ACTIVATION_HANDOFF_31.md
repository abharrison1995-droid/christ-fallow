# Little Steve — P1 Splitstone Canyon visual activation

Alex has authorized you to take the twenty Splitstone Canyon wildlife visual routes on the second PC, in parallel with Big Steve (Peaks, Badlands, Marsh, Eden) and Luna (Sunbough Forest). Do this personally as Dot. This is an isolated review task, not a production promotion.

## Start here

- Fetch `big-steve/splitstone-activation-handoff-31` from origin. Its parent is Big Steve's exact isolated candidate `a9386a453dee632dee1d3fd8e68ad9c502141d9d`. Verify the actual fetched tip and strict ancestry from the genuine annotated `overhaul-o0` tag.
- Create a separate worktree and local branch `little-steve/splitstone-visual-activation-31` from the fetched handover. Keep your existing capital, wildlife and overhaul work intact. No direct overhaul edit, merge, force push, or source deletion. The handover contains other routes in pending qualification; do not change or promote them.
- Read AGENTS.md, docs/VERIFICATION.md, docs/V1_PHASED_EXECUTION.md, docs/V1_CURRENT.md, docs/reviews/visual_wildlife_activation_31/ACTIVATION_LEDGER.csv, the scoped Earthroot/Reedwater review code and docs. The single source-of-truth ledger is Big Steve's candidate; edit only Splitstone rows in your own copy or provide a separate CSV. Earthroot 12 remain pending independent qualification.
- Use `scripts/tools/regional30.json`, `scripts/core/regional_visual_contracts.json`, `scripts/entities/wildlife_contact_profiles.json` and the prior wildlife motion rollout evidence to identify exact approved higher-detail source paths, hashes, skeletons, clip durations and marker geometry. Don't create another model when the approved one exists.

## Twenty routes, prioritized in groups

1. desert_bighorn_sheep, macrauchenia, coelophysis, kentrosaurus
2. therizinosaurus, amargasaurus, cougar, cave_hyena
3. golden_jackal, daeodon, arctodus, dilophosaurus
4. acrocanthosaurus, megalania, ringtail, rock_hyrax
5. leptictidium, chuckwalla, bearded_vulture, canyon_wren

All use the `splitstone_canyon/` prefix. Prioritize straightforward qualifying assets; isolate stubborn fit issues rather than holding up the entire batch. Use measured local marker offsets, not arbitrary hitbox inflation. Reuse the existing regional visual selector and source motion contract. No changes to global wildlife mechanics, hit/damage values, movement policies, attack clocks, save schema, or Little Steve's approved contact overlay. Existing near/far overlay policy must be retained. Hold unresolved routes on their prior base with exact reasons; diagnostic opt-in only if safe.

## Efficient qualification

- Verify visible replacement path/hash, original semantic hit zones and authored clips; test actual live melee and projectiles including intentional misses, shaft attachment, walking/stopped/idle poses, chase/attack, hit and death. Preserve original attack timing and damage.
- Test base-only and normal contact coexistence where the species has a qualified overlay. Test actual far base, near overlay switches, hit recovery, death; don't disable qualified movement to make visual tests pass. Never claim real flight from paused source clip previews. Use the grounded controller and explicitly report unsupported bird mechanics.
- Reuse the exact established Earthroot/Reedwater harness in scoped copies. Run grouped cohorts (up to 4–8 live animals per run depending on frame budget); use shared Vulkan runner `tools/run-case.ps1` and disposable app data, correct Godot path, 60,000 frame limit. **An exit code of 0 alone is not a pass; require the explicit final test summary, exact covered routes and zero relevant failures.** If the cap truncates a case, split it. No new wide duplicate baseline suite if an exact matched source/test receipt already exists; compare any new failing test to the legacy route.
- Batch combined cold Continue and legacy rollback for the admitted routes, and run one representative matched performance regression. On your weaker device report measured relative results and exact configuration, not a main-PC FPS promise. Test actual gameplay contact for each admitted route; provide raw receipts and SHA256s so Big Steve can audit instead of duplicating all tests. Avoid unnecessary captures or huge caches; preserve evidence.
- Commit each qualified scoped batch, with review markdown and machine-readable disposition. Push the review branch after each completed batch, no need to wait for Alex or Big Steve. Keep all held routes explicit. At the end publish one comparison sheet using the **new** models and an exact final SHA, counts by route, any regressions/holds, source hashes and test receipts. Big Steve will verify and integrate scoped qualified work into his isolated candidate.

Do not touch unrelated regional routes, capital work, campaign flow, title/audio or physical combat. Continue autonomously through all twenty, then report any holds and available fixes. No production promotion.
