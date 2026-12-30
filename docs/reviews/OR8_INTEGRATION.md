# OR8 opening integration review

**Verdict** — Suitable for integration review. A continuous earned clear remains unverified. Keep the input-only attempt and the staged continuation separate.

OR8 starts at OR7D 0c75f34405ead806f27c21550e39e8a0aaa859e6. The cumulative opening work descends from published overhaul 00523c156bde232e680bf77183fc5a41e8b3348e. LS1–5 are separate. OR8 changes the regional verifier and this review only. No runtime, art, title, audio, controls, roster-default or schema changes in this stage.

## What the player can reach

- The uninterrupted normal-roster recording begins after the title and creator. Real game input events take the chieftain through the prologue, Kou-ugh, seven lesson cards, the low passage and gallery to the Ash Horn confrontation. It passes enemies without proving each encounter. The scripted close-range thrusts did not lower masked HP from 180. At the end of the bounded input sequence the chieftain had 75.78 HP. The camera stayed at yaw zero on the approach despite mouse events. Review capture and targeting with a human on the main PC before drawing a conclusion about contact. No combat changes were justified by this attempt.
- A separate normal-speed take stages damage to both forms and selected travel, including the approach to Barrius. It shows the transformation, exit cue, free rescue, decline and return at zero Food, then movement toward the exit. The forward camera loses sight of followers. Logged local Z positions at the three samples progress from −48.4 to −61.4 for the chieftain, −44.7 to −57.6 for Kou-ugh and −43.5 to −56.9 for Barrius. Interact transfers the party outside.
- The same staged take uses the Build shortcut and placement UI. A valid first Campfire completes on placement for 8 Wood and 6 Stone. There is no timed Campfire construction phase. The warning precedes the approach, confrontation and paused lesson. Injected lethal hits on three workers and their chief lead to the survivor speech and three residents starting work. The verifier checks longer rebuilding separately.

## Regression coverage

Run Godot 4.8 with a fresh isolated profile per case. See the integration archive for commands, harness sources, timestamps and raw text logs. The regional verifier uses the real title and creator, staged positioning, forced damage and selected synthetic site completions. World seeds and resulting assertion counts vary.

- The expanded regional suite checks both party IDs, role restrictions and lesson history at title Continue after founding and after liberation. It also covers refusal, retry, save validation, one-time rewards, variable survivors, independent construction, reload, inaccessible objectives, map tracking and regional unlocks. Default and --normal-roster use different objective orders.
- A separate default-roster run exported isolated copies at these boundaries. Two new engine processes pressed Continue. The same site at (170.6982, 139.8084, −72.72029) returned as reported and free respectively. Food was 0 then 9, XP 34 both times. Both story IDs persisted outside the workforce. No repeat lesson, reward or restart of a liberated camp. The snapshots stay in scratch.
- All nine tutorial Ogg Theora loops decoded at 640×360, 30 fps, without audio streams. Each has a WebP fallback. The recordings use Dummy audio. Audio quality and hardware controller behavior remain unverified.
- Historical OR3 and OR4 matched checks failed the valley projectile shield assertion at verify_boss_mechanics.gd line 170. The archive separates those historical failures from OR8 results. Do not count the scripted Ash Horn contact limitation as the same issue.

## Local measurements and evidence

| OR8 case | Result |
|---|---|
| Regional default, including scratch snapshot exports | 327 checks, seven populated regions |
| Regional opt-in, reverse within-region order | 332 checks, seven populated regions |
| Fresh processes for founding and liberation | 6 and 7 checks |
| Legacy, Skip, F9/F10 and valley | 49 checks |
| Hollow lessons, movement, protected recovery | 63 checks |
| Rendered input attempt | 20 initialization checks only, no earned clear |
| Rendered assisted route | 44 checks, see CHAPTERS.md |
| Matched OR7D and OR8 cave | 21 checks each |
| Infestation | 66 checks |
| Rendered lesson accessibility | 35 checks at 640×360, including focus, 0.9/1.1 UI scale, J rebind, pause, replay, synthetic controller Back, frozen combat and reduced-motion still. Crouch card and nearby lion staged |

Same desktop, Godot 4.8 Forward+ Vulkan, normal roster, 960×540 window, vsync disabled, fixed 30 simulation steps per second, Dummy audio, no capture. After the party card, sample 240 consecutive wall-clock frame intervals from the same cave coordinates. OR7D median 19.493 ms, p95 21.518 ms. OR8 median 19.823 ms, p95 21.928 ms. One pair with independently generated worlds and identical runtime code gives a local consistency check only. No main-PC, crowd or release performance claim.

The staged and aggregate binary gates cover this tree. Assets are 238.37 MB of 300 MB. The 200 MB release target remains outstanding. No release packaging.

## Integration

Check the cumulative patch against the exact published base in a separate clean review checkout. It includes the prior opening stages. Do not apply the individual OR patches on top. If the target has moved, review overlapping files before integration. Use proof/ancestry.txt, proof/patch-test.txt and the file manifest to verify provenance. The two recordings, chapter index, scratch harnesses and log files are review evidence only. No generated saves, raw frame dumps or caches belong in the project.
