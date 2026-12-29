# OR7C | Survivors of the first tainted camp

Local branch `little-steve/or7c` based directly on approved OR7B `80713bfc292f9a30390e1644e034c0dc3219ee29`. No LS patch integration. OR7D regional gates remain separate.

## What to review

Follow Kou-ugh’s report to the working camp. The camera confrontation and paused clip still precede combat. The lesson identifies this group as possessed, distinguishes willing worshippers and demons, and explains the last-worker rule. Defeating the possessed chieftain ends the encounter. Targeting the chief first can save all six.

The six work lanes have fixed identities `first_liberation:0` through `first_liberation:5`. Their bits in the optional v5 living mask clear at the existing HumanUnit death boundary. A retry reconstructs opponents from surviving lanes only. On a fatal strike against the final worker, the site intercepts death before loot, ragdoll or death bookkeeping. The worker leaves combat, loses collision and targeting, and is represented by a seated shelter rig. The shelter flag also excludes that worker from later attacks. Nobody recorded dead returns. Contact detection, swing momentum, damage calculations and controls remain unchanged.

The tainted dressing clears on victory. The first surviving lane speaks from the ground. The camera holds for reduced motion. There are two caption timings with Alex’s wording.

> FUARK... shady horned man offers you dinolager you say no.. thank you kind sir. We'll rebuild this place in your name, you need any help at all, give me a UGH, ok?

An interrupted speech resumes from the first caption. Finishing or skipping releases the independent crew. The reward and local infestation pressure change once on victory. Older secured sites without survivor data keep their original cleared appearance and never grant another reward.

## Implementation choices and limits

- This first site has its own stock and stable civilian rigs. It does not create a competing faction, squad, personal followers or a second set of player workers. Player role assignment and building over the site's reserved space are blocked.
- The provisional plan goes from bare ground to Campfire, Storage Mound and Forager & Hunter Lodge. The local schedule uses 11-second abstract trips, shared colony load quantities and the actual GameData resource costs. Supplies come from the surrounding area abstractly. Trips do not deplete player harvest nodes.
- Real neutral BuildingEntity blueprints use advance_construction, lineage work speed, live worker reach of 3.2 m and standard construction milestones. The resulting 72 local XP stays separate from player progression. Outside 64 m the saved headcount does the work and civilian visuals stream out. The site owns the serialized buildings and protects them from damage. This phase ends at three completed structures. Population growth, trade, additional orders and regional progression remain outside this review.
- A reload can restart a worker’s walk. Saved stock, construction progress, completed stages and identities persist. The site derives local XP from completed stages. No combat HP checkpointing. No changes to voice, title, approved audio or default roster.

## Verification route

Use Godot 4.8 with a fresh isolated profile for each case. The handoff includes commands, scratch harnesses and console logs. New Game and the creator run through the title. The verifier uses teleports for travel, live interaction and building inputs, scripted damage and explicit save calls. It checks the Campfire, warning, camp activity, tutorial, first attack, withdrawal, leader death, retry, partial and final losses, F10 and cold Continue, survivor speech, independent rebuilding, worker separation and one-time awards.

The rendered review is a silent gameplay excerpt. Travel to the approach is staged, the previously reviewed OR7B confrontation is cut for length and lethal damage is injected into three workers and the chief. The speech runs at normal speed. A separate review camera shows rebuilding with eight extra 1/30-second site updates per frame, approximately 9× speed. No full manual battle, hardware controller, large crowd or regional campaign qualification. The inherited shield-block issue is unchanged.
