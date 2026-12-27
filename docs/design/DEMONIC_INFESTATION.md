# Demonic infestation · Campaign plan

24 December 2026 · Owner direction · Playtest sign-off paused

## The campaign premise

Tribespeople across the realm are turning to the deep forces. Some worship demons. Others are possessed. Shrines in caves and across the open world give the infestation a foothold. The Chieftain must conquer these shrines, defeat their demons and build a thriving tribal society capable of resisting the spread.

The Waking Hollow is the first encounter with a realm-wide threat. **Ash Horn shows the player what possession can look like. Barrius of Ugh gives them a reason to build a home.** The choice of where to settle remains with the player.

## What the player learns in the Hollow

1. A pull towards the cave introduces the mystery. Teach movement, gathering and defence before the first dangerous encounter. Replace or redesign the unconvincing first animal.
2. A sound draws the player deeper. Let them activate the shrine deliberately. The first defeat transforms Ash Horn from a demon-like tribesman into Ash Horn Ascendant. The second defeat breaks the shrine’s hold and opens the passage. Present one victory.
3. The player frees **Barrius of Ugh**, the captive beyond the opening. He recognises the danger without claiming to understand it. Keep the approved dialogue below.
4. Feed Barrius. He joins as the first companion and proposes founding a settlement. Show the paused menu lesson, then let the player choose a valid Campfire site.

> I saw what came out of that shrine. Some of our people have turned to the deep forces. They’re trying to command things no one should control. I don’t know how they do it.
>
> I want to help you. But I haven’t eaten in days. Have you anything to spare?

After he eats, he asks the Chieftain to act.

> There’ll be others who want no part of this. Find a place you trust and light a fire. We can build there. I’ll come with you.

Use **Barrius of Ugh** consistently in the introduction, subtitles, nameplate, roster, Inspector, objectives and follower orders. Audit the existing voice take for conflicting names. Keep stable IDs, recruitment history and any player-assigned names intact on load. The older build calls him Brok. The new name is settled.

## How settlement and shrine conquest could work together

The campaign purpose above is settled. The following is a proposed first playable example. Tune it before committing to realm-wide numbers.

- **Discover.** After the first Campfire, a scout reports unusual activity near a surface shrine. Show the affected place, what is happening and one action the player can take. Use the map and a short report so the warning survives missed dialogue.
- **Prepare.** A food surplus lets the tribe provision a patrol while the Chieftain leads a shrine expedition. A staffed patrol could buy time for nearby families. Let a small tribe recover from a setback before pressure escalates.
- **Confront.** A shrine may have willing worshippers, possessed victims and a demon. Give those roles distinct behaviour and visual cues. A possessed tribesperson might be freed when the demon falls. Decide rescue rules before assigning permanent casualties.
- **Conquer.** Defeating the demon should visibly change the site and reduce the local threat. Show a concrete outcome, such as a patrol returning safely or a nearby family recovering. Record the change on the map, in the next report and in the save.
- **Sustain.** Revisit the region and compare it with an uncontrolled one. A healthy tribe should have a lasting advantage. Test whether the player can explain how a settlement decision protected people and why another shrine still matters.

**Decisions still open.** Can a conquered shrine return? How does danger travel between regions? Can every victim be saved? What constitutes victory across the realm? The opening transformation does not require every demon to have two forms.

## P7 review build · 26 December

[The first playable example](../reviews/P7_INFESTATION.md) selects an untouched shrine in each of the two nearest eligible regions. The first Campfire starts the reports. Defeating Ash Horn and leaving normally buys one night. A patrol is a settlement duty checked at midnight. A fit adult within 75 m of a Campfire covers the watch while the Chieftain is away. The possessed villager is a protected encounter character who returns home when freed. Existing colonists keep their identities. The second site remains dangerous until liberated independently.

For this example, conquest lasts for the campaign. Local pressure grows independently. Realm-wide transmission, recurrence, permanent casualties and the victory condition remain open.

## Before owner playtesting resumes

1. **Movement audio.** Isolate the irritating sound on a repeated walk through grass, dense foliage and bare dirt. Compare walking, crouching, sprinting, stopping and changing terrain. Listen with and without a nearby follower. Identify whether the repeated sound comes from ground contact, foliage, ambience or overlapping playback.
2. **Combat and followers.** Address the last-survivor AI stall, raised guard and distinct punches, tip-led spear prototype, shield grip, finite ammunition, weapon HUD and follower settling in the [first feedback report](../reviews/OWNER_PLAYTEST_01.md).
3. **Opening and campaign connection.** Build the two-form encounter and Barrius’s rescue. Demonstrate one cave shrine, one surface shrine and a meaningful settlement response. Check the same world state after save and reload. These are proposed acceptance checks for the first implementation, not completed tests.
4. **Review before resuming.** Compare matched walking clips at the same master and effects settings. The steps should be unobtrusive over a sustained walk, surfaces still recognisable and nearby dialogue, wildlife and attack warnings clear. Check first person and third person. Present the revised opening and campaign example for review before resuming the remaining sessions.

## Implementation boundaries

- The current `ShrineRules` stores event, clear count and readiness. It allows three clears with a three-day cooldown between them. Preserve old event progress. Define conquest and infestation explicitly before mapping any older site to the new rules. Existing encounters can coexist with demon sites.
- Keep the deferred player Faith system hidden. Worship and possession describe the threat. No player Faith currency, blessings or Faith UI are required.
- Validate optional Save v5 fields before changing live state. Legacy campaigns must load without retroactive possession, duplicate companions, forced opening replays or lost shrine rewards. Keep the valley start viable. Test mid-transition reloads, paused time and the opening world hold. Exclude Custom Battles, Arena practice and isolated tests from campaign spread.
- Inspect the on-foot timer in `player_controller.gd`, surface selection in `terrain_footsteps.gd`, cave overrides, variant selection and the mix in `sound_manager.gd`. Audition the five existing grass variants for loud outliers. Compare reduced gain, less obvious repeats and softer foliage transients. Leave unrelated SFX levels alone. Keep the movement mix change separately reviewable from the wider Job 38 pass.
