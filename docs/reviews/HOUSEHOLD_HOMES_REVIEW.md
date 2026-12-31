# Household ownership and contextual inspection: isolated review

Base: `6347e5e449a1c6c1dacf99bb12266545eb18eab4` (capital polish). Branch: `little-steve/household-homes`.
Candidate only: `--household-homes`; no ordinary campaign switch, no merge to overhaul.
Godot 4.8 Forward+ native fixtures, same local Windows device, isolated QA APPDATA.

## Implemented

- Stable native hut position and bed-slot claims retained through ordinary nightly routines and save/Continue. Physically dry navigation-checked exterior resting anchors, at least 2.15 m separation within each hut; invalid claims repaired, duplicate legacy claim resolved deterministically. Existing nonfamily reservations cannot be gratuitously evicted by family regrouping.
- Actual partner/dependent family co-location where valid capacity exists; native birth and relocation on destroyed hut. Reserve vacant capacity and additional actual domicile buildings in the model fixtures.
- Context-only actual aimed constructed dwelling ray (5.5 m), short 180 ms dwell; real occupancy, names, levels, professions, relationships, live rig portraits. Existing E opens focused native household drawer; keyboard return, no new mode or screen clutter. Existing high-priority interaction, combat/target-lock, build/modal and tutorial paths preserved. Normal and 1.1 scale native rendered, FP and TP.
- Opt-in home capital family district: established capital plan, native homes and existing wall/gate/tower/paving/role systems. No changes to live map or normal game balance.
- Existing approved native hut art is solid: residents rest at outdoor assigned places, not inside enterable structures. No simulated interior.

## Receipts

| Run | Pass | Failed | Result |
|---|---:|---:|---|
| household_native_30_01 | 18 | 0 | exit 0 |
| household_native_30_02 | 34 | 1 | exit 1 |
| household_native_45_01 | 18 | 0 | exit 0 |
| household_native_60_01 | 18 | 0 | exit 0 |
| household_cold_continue_01 | 20 | 0 | exit 0 |
| household_regional_home_01 | 36 | 0 | exit 0 |
| household_default_k1i | 77 | 0 | exit 0 |
| household_default_k1j | 26 | 0 | exit 0 |
| household_lifecycle_01 | 16 | 0 | exit 0 |

The earlier 30-resident UI assertion is retained: 34/35, large-scale bounds/dwell check failed; visible capture alone did not qualify it. Revised compact design and transformed viewport assertion passed in the fresh title Continue receipt. Earlier recordings are preserved, not counted as an unqualified 35/35.

## Population and capacity

- 30 initial, 31 actual unique claims, 20 houses; night 1 26/26 in 13 s, night 2 26/26 in 16 s; min separation 2.46 m. Stable exact reachable resting target both nights.
- 45 initial, 45 actual unique claims, 28 houses; night 1 38/38 in 30 s, night 2 38/38 in 19 s; min separation 2.46 m. Stable exact reachable resting target both nights.
- 60 initial, 60 actual unique claims, 35 houses; night 1 51/51 in 18 s, night 2 51/51 in 18 s; min separation 2.46 m. Stable exact reachable resting target both nights.
- Cold title Continue: 31 exact reservations, 69 usable rest places and 7 vacant usable homes; third night 26/26 actual eligible civilians/child (11 s).
- Home capital: 8 + 10 = 18 native homes, 64 usable rest places, 30 unique claims and six paired households. 320 connected paving cells, 48 connected approaches, 442 native paving edges, two traversable gate spans, two towers and 110 wall pieces, no gaps. Native gather/haul, training, rally, craft and social routines passed.
- Native recruitment/death lifecycle fixture: 16/16; exact prior save loaded, new owner assigned, native death releases its slot and does not evict other residents. The death probe invokes the native death routine, not a new combat simulation.
- No-flag legacy K1i 77/77 and K1j 26/26 passed.

## Reproduce

Use an isolated `run-case.ps1` QA fixture with existing GPU lock; never point at actual user APPDATA:
- `res://scripts/tools/verify_household_homes.gd -- --household-homes --population=30 --ui=1 --load=1`; 45 and 60 population without UI replay.
- `res://scripts/tools/verify_household_continue.gd -- --household-homes --source-save=<isolated 30_02 generated save> --expected=<30_02 household-results.json>`; optional `--lifecycle=1` for recruit/death.
- `res://scripts/tools/regional_capital_preview.gd -- --household-homes --region=home --fortify=1 --defence-tier=2`.
- Original `verify_physical_combat.gd` with `--k1i-only` and `--k1j-only`, no household flag.

## Integration verdict: CONDITIONAL GO

Share this isolated review branch for Big Steve to qualify. Restore and preserve the live map, normal gameplay, existing physical combat and population rules. Deliberate family formation and healing/guard duty remain separate; player/chief and duty warriors are not ordered by this optional civilian night routine. The other seven expanded regional plans are not qualified; extend only after equivalent actual native layout/nav checks. Actual interior art/door collision, larger gameplay performance, gamepad input, naturally occurring full settlement shortage, more diverse campaign seeds and long-term population/settlement changes need further qualification. Existing HUD/interaction tests do not claim no-flag every legacy UI path, and no permanent map placement is approved.

Exact source hashes and receipt SHA-256 values: [HOUSEHOLD_HOMES_MANIFEST.json](HOUSEHOLD_HOMES_MANIFEST.json).
