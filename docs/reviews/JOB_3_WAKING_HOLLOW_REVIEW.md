# Job 3 owner review — Waking Hollow rooms 1–4

Phase 2 is built and ready for your playtest of the opening lessons. The earlier Phase 1 owner playtest accepted the layout and flow on 6 December 2026. Your assessment of the new gathering, combat and weapon lessons is still needed. [Opening design](../design/OPENING_CAVERN_DESIGN.md#phase-2-as-built)

## Start and play

Run the project, choose **Start → New Game**, then choose the default **Awaken at the Waking Hollow**. Follow the opening card to the cave mouth and enter. The valley clock and Peace Buffer remain held until emergence. The ground arrow and contextual card help with the route. [Opening design](../design/OPENING_CAVERN_DESIGN.md#2-the-opening) · [Controls](../../README.md#controls)

Default controls are WASD to move, Ctrl to crouch, left mouse to attack, hold X to guard, F to throw a pebble or javelin, E to interact and Z to change view. The contextual action button also performs available interactions. Bindings can be changed in Settings, and the prompts reflect the active bindings. [Controls](../../README.md#controls) · [Preferences](../../scripts/ui/preferences.gd)

1. **Room 1 — Waking Hollow.** At the embers, collect cave forage, the flint nodule and deadwood using E or the card action button. Watch the gather feedback and harvest progress. [Phase 2 details](../design/OPENING_CAVERN_DESIGN.md#phase-2-as-built)
2. **Room 2 — Crawl Run and Whelp Nook.** Crouch under the low lip. Meet the hyena whelp, try a pebble throw and hold guard toward it, then use fists. Notice its attack warning and whether the contact reads clearly. [Phase 2 details](../design/OPENING_CAVERN_DESIGN.md#phase-2-as-built)
3. **Room 3 — Fallen Hunter.** Interact with the remains to take and equip the Stone Spear and Wood Shield. Throw the spear at the hide target with F and observe the feedback. [Phase 2 details](../design/OPENING_CAVERN_DESIGN.md#phase-2-as-built)
4. **Room 4 — Trial Gallery.** Face the two hyenas approaching from opposite sides. Try movement, guard and the spear, and look across the chasm toward the captive. Check whether the lesson and onward route are clear. [Phase 2 details](../design/OPENING_CAVERN_DESIGN.md#phase-2-as-built)

Try both views and use the card button as well as E during the route. If needed, Pause offers **Return to Last Checkpoint**. F9 saves and F10 loads with default bindings. Use a throwaway profile and campaign if trying them, because the normal campaign save uses a single save path. The card also offers a confirmed Skip. [Opening design](../design/OPENING_CAVERN_DESIGN.md#phase-1-as-built) · [Preferences](../../scripts/ui/preferences.gd)

## Acceptance and feedback

Please decide whether rooms 1–4 teach the intended actions clearly enough to proceed. Note the room and view for any issue, and share feedback on these points. [Opening design](../design/OPENING_CAVERN_DESIGN.md#3-route)

- Are the route, crouch lip, objectives and interaction prompts easy to understand?
- Do the whelp and gallery encounters feel readable and fair, including guard and strike contact?
- Are taking the gear and hitting the hide target clear and satisfying?
- Does the pacing support a new player, and where would you change it?

## What the evidence covers

Commit `7f41d45` contains Phase 2. The `j3j2-opening_cavern` run exited 0 with 128 checks and no failure, script-error or parse-error markers. It exercises the room gathers by button and key, pebble, guard and fists against the whelp, taking the gear, hitting the target, the gallery foes, checkpoint, skip, and warm and cold saves. Earlier `j3b-opening_cavern` and `j3r-opening_cavern` also passed 128 checks. [Verifier](../../scripts/tools/verify_opening_cavern.gd) · Reference console: `%TEMP%\cfo10w30\j3j2-opening_cavern\console.log`

Those passing runs produced console evidence only. The route above is ready for a manual review of how the lessons read and feel in play. [Verifier](../../scripts/tools/verify_opening_cavern.gd)

Bone-Tooth and the captive remain stand-ins. The finished boss and loot belong to Phase 3. Captive dialogue and voice, hiring, command instruction, Level 2 integration and guide changes belong to Phase 4. Art and dressing follow in Phase 5, with end-to-end integration and owner playtest in Phase 6. The current stand-in experience should be judged with those limits in mind. [Delivery phases](../design/OPENING_CAVERN_DESIGN.md#delivery-phases)
