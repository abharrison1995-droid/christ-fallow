# OR7A · Kou-ugh and the first tainted camp

Found the first Campfire on the Waking Hollow story path. Once a valid site is selected and the player leaves build mode, Kou-ugh warns the chieftain about the nearby camp. The descriptive caption is temporary direction pending owner dialogue. Escape, the pause binding and Skip scene use the existing HollowStory handoff. Reduced motion holds the second shot still.

Six workers move between the hearth and local workstations. The possessed chieftain makes inspection rounds. The camp uses the existing roster setting, work clips, props and arm loads. These are site-local routines. They do not transfer resources, spawn workers for the player's faction or change army or personal party membership. The work clock and pending introduction are optional v5 fields. Old reported camps do not replay the warning.

The original OR7 raid remains available through Interact during this interim step. The civilian presentation clears before the existing encounter actors spawn. Withdrawing restores the activity at the site. This is a temporary handoff until individual residents take part in the fight.

## Decisions to carry forward

* First contact will be triggered by proximity. Keep the owner's exact exchange, pauses and pre-attack lesson for OR7B.
* The six workers and possessed chieftain are the starting population. Casualties will be dynamic. The example of three worker deaths sets no quota. Guarantee at least one recoverable worker in the first camp so the survivor can speak from the ground.
* Preserve the owner's exact survivor line for OR7C. The living survivors form the rebuilding settlement. Do not count the same person as both a casualty and a resident. Rebuilding and regional progression remain later work.

The owner's survivor line for the later scene is preserved here.

> FUARK... shady horned man offers you dinolager you say no.. thank you kind sir. We'll rebuild this place in your name, you need any help at all, give me a UGH, ok?

## Verification

Run `scripts/tools/verify_first_liberation.gd` with isolated empty application data in both default and `--normal-roster` modes. The inherited rescue test covers the report camera, pause, saved interruption and restoration. The camp checks follow an entire shift, then test the existing encounter, withdrawal, leader succession and saved liberation.
