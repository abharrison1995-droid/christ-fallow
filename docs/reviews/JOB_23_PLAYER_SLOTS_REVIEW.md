# Job 23 · Solo player slots and commanders

Local branch on Job 21 `5da7906f8dde383ff02d46c3b7f54033b9049c87`. Published overhaul was still `87b6bb76cd38a30ee8bc8daab8dab072fbe1c4cd` before work began. The current V1 queue and PLAYTESTS explicitly separate the N1 solo harness from the open N0 internet test.

## Scope

The Chieftain fills slot 1, including after succession. Slot 2 binds an adult faction-zero warrior by unit ID. A Preferences helper creates a client token on demand. Only its digest, name and unit ID go to faction zero, under the JSON key `player_slots["2"]`. The host reserves the guest from succession and job reassignment. Old v5 saves default to slot 1. No version bump.

Each commander uses the same combat command implementation with independent selection, order, fire setting, formation cache and Rally membership. Foot and riding followers use their commander's position. A map Rally still goes to the clicked point. Militia stays with the host. Transfer in the Inspector or Colony Roster releases the old Rally and starts Follow under the new commander. The controls stay hidden until a guest is registered. In the solo harness both contexts run locally and the buttons are exercised through their pressed signals.

## Linux gates

Godot 4.3 stable headless in fresh QA directories under `scratch/j23`. Fixed 60 Hz for the slot and save gates and the scratch Rally diagnostic. The title round trip used a 180 fps ceiling. The first development slot check and first save check overlapped briefly as headless processes. The final gate runs were sequential.

| Case | Suffix | Exit | Marker or finding | Flagged lines |
|---|---|---:|---|---:|
| campaign_save | L0Hw | 0 | CAMPAIGN SAVE VERIFICATION PASSED (410 checks) | 0 |
| player_slots | aVN9 | 0 | PLAYER SLOTS VERIFICATION PASSED (35 checks, 0 failed) | 0 |
| warband_rally (diagnostic) | DD7X | 1 | 20 passes, failed squad movement, no pass marker | 1 |
| custom_battles | KoPX | 0 | VERIFICATION PASSED (163 checks) | 0 |

Flagged lines include FAIL, SCRIPT ERROR, Parse Error and Failed to load script. Dummy mesh nulls and shutdown leaks appear in the headless logs. The same Rally movement assertion failed intermittently on published overhaul and on Job 20. The diagnostic omits rendered pixel checks and post-draw waits. Run the stock gate on Windows. The solo harness checks independent markers and cancellation, plus actual Follow steering.

## Open work

- This step does not connect clients. No replication, reconnection or live client authentication was tested. No network or Steam changes. A guest in the harness remains a local warrior on Hold until remote input is implemented. A missing guest keeps the reserved identity. Death, respawn and the case where no eligible host successor survives still require co-op rules.
- N2 must route world actions, per-actor interiors and remote input. N0 still needs two actual internet connections. Windows Forward+, rendered UI and controller feel remain unverified.
- Linux whitespace and staged text budget checks replace the unavailable Windows PowerShell check. No binary assets or geometry changed. The historical overhaul-o0 ref is absent.
