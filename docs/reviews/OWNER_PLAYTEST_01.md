# Christ Fallow · First playtest notes

24 December 2026 · Owner feedback on `0a50da3` · Sessions 2–4, 10, 11 and 16

**Playtesting paused.** The [demonic infestation plan](../design/DEMONIC_INFESTATION.md) connects Ash Horn, Barrius of Ugh, cave and surface shrines, and tribal survival. The Chieftain must defeat demons and build a thriving society to prevent demon worship and possession spreading across the realm.

**Direction for the next pass.** Rebuild the Waking Hollow around a shrine, a two-form boss and the first follower. Give the player time to learn how to move, pick up equipment, aim and defend before asking them to fight Ash Horn. Outside the cave, make a last stand dangerous even when the Chieftain can throw spears.

This records requested changes. The follower dialogue and name are approved. The encounter order around the first animal, tuning values and implementation ideas below are drafts. No gameplay changes or session approvals are implied.

## 1. The Waking Hollow

The whole opening needs new staging, pacing and teaching. Replace Bone-Tooth as the opening boss. Keep the choice of where to found the first settlement.

### Arrive at the cave mouth

Give the player a reason to enter before showing the first objective. Suggested opening text follows.

> Something stirs beneath the stone. You try to turn away, but your feet carry you closer. Whatever called you here is still waiting.

**Objective — Enter the cave.** Frame the entrance so the next step is clear. The feeling of being drawn inside is a story beat. Whether movement is physically restricted remains undecided.

### Learn the controls

Once inside, pause the action. Show the current bindings for movement, jumping, double jumping and crouching. With default controls these are **WASD**, **Space**, **Space again** and **Ctrl**. Give the player a safe place to try them.

Teach **E** to interact and collect items. Guide the player to a small cache and let them pick up their first spears and shield. Show separate progress for the spears and shield. Complete the objective only when both have been collected.

### Meet a better first animal

The first creature was hard to identify, attacked poorly and died too easily. The current encounter is the **Hyena Whelp** in Whelp Nook. Replace or substantially redesign its appearance and behaviour. The new species is open.

Suggested placement is just beyond the cache. Give it a readable approach, a committed attack and a recovery that lets the player answer. The player should have a reason to raise the shield and aim the spear. Judge it by whether it teaches that exchange. Extra health alone will not fix the encounter.

### Follow the sound and activate the shrine

A sound deeper in the cave changes the objective to **Investigate the sound**. Give players with muted audio the same objective and a visible clue. Let them approach the shrine and deliberately activate it. **That interaction releases Ash Horn.** Walking into the room alone should leave the shrine dormant.

### Defeat Ash Horn twice

| Beat | What the player sees | Progress |
| --- | --- | --- |
| Ash Horn | A recognisably human tribesman with a horned skull mask, already touched by something demonic. | Defeat the upright form. Keep the exit sealed. |
| Transformation | The fallen tribesman rises as a much larger winged demon. Keep the change in view so the player recognises the same enemy. | Continue the same encounter. No victory or reward yet. |
| Ash Horn Ascendant | The larger beast challenges the player a second time. | Only the second defeat clears the opening and reveals the route to the captive. Award the victory once. |

The wings are part of the supplied design. Sustained flight, attack patterns and exact scale are open. Check ceiling height, wingspan, camera clearance and space to dodge before settling the arena layout.

### Free and feed Barrius of Ugh

Beyond the newly opened passage, find the tribesman Ash Horn held captive. Release him. He understands only part of what happened. Keep his account personal and uncertain.

> I saw what came out of that shrine. Some of our people have turned to the deep forces. They’re trying to command things no one should control. I don’t know how they do it.
>
> I want to help you. But I haven’t eaten in days. Have you anything to spare?

Give him food, then have him join as the first follower. Make sure a new player can find food here even if they used their supplies earlier. His name is **Barrius of Ugh**.

> There’ll be others who want no part of this. Find a place you trust and light a fire. We can build there. I’ll come with you.

**Objective — Found a settlement wherever you choose.** Let the player choose any valid site. Pause once more to introduce the main in-game menu and its submenus. Show where to find **B → Build**, the Campfire, **Tab → Tribe**, **K → Pack** and follower orders. Confirm whether “start menu” also means the pause menu. Resume with the settlement objective visible.

## 2. Physical combat and equipment

### Fists

> “It doesn't feel like we're doing distinct jabs or hooks.”

Punches are hard to initiate and the hands feel too low. Raise the ready guard while keeping the opponent visible. A forward mouse push should produce a direct jab. Drawing out and sweeping across should deliver a recognisable hook around the guard. Check both hands in both camera views.

Use Half Sword as the reference for physical control. A slow movement should place the hand, a fast movement should drive a strike, and the shoulder and torso should carry the follow-through. Compare the paths and points of contact on the same target. The player should be able to choose the punch by movement alone.

### Spear and other weapons

> “We're just sort of flailing with the spear and the spear isn't really being aimed at anybody.”

The current arm-led motion feels too wild. Having to add a separate thrust input during the swing makes the spear awkward. Prototype a **tip-led spear** first. Let the mouse aim the point, draw back along the shaft and propel it forward along the chosen line. Let the hands and body follow. Make a basic thrust possible without holding **T**.

Treat the proposed track as guidance. Preserve glancing hits, misses, changes of direction, momentum and solid stops against shields, bodies and walls. Test a deliberate torso thrust, a last-second aim correction and a missed thrust. Review flailing on clubs and other weapons separately before extending spear guidance to them.

### Shield

Keep the shield design. Adjust the hand, wrist and finger placement around the grip. Check the hand from the front and side at rest, while guarding and while thrusting with the other hand.

## 3. Followers and enemy behaviour

**Follower stopping.** Following on the move feels good. On stopping, the follower sometimes snaps back and forth before settling. Preserve the current following distance and travel behaviour. Smooth the final turn and avoid repeated reversals. Test straight stops, corners and stopping after a quick change of direction.

**Last survivor in a group battle.** Reproduce the fight after all friendly units fall. Enemies collect in front of the Chieftain, step forward and back in a loop and fail to attack. The player can keep throwing spears without pressure. This is the most urgent AI problem reported.

For the next test, leave the Chieftain alone against a large group, first standing still and then retreating. Nearby enemies should commit to attacks while others find space, flank or support. Watch for endless hesitation and simultaneous pile-ons. Repeat with throwing disabled so an ammunition limit cannot hide the underlying AI problem.

## 4. Limited ammunition and the combat HUD

- **Spears and javelins.** End unlimited throwing. Show spare spears on the back. Try a small carrying limit and make the total unambiguous. A starting proposal is four total, one in hand and three on the back. Compare with three total before choosing.
- **Recovery.** Let the player pick up eligible fallen spears. Each recovered weapon should restore one and disappear from the ground. Decide whether enemy throws are eligible. Distinguish recoverable weapons from cosmetic debris.
- **Sling.** Track remaining stones and display the count. Decide the starting supply and how stones are replenished.
- **Weapon display.** Put a compact equipped-weapon indicator in the bottom right, directly above the Chieftain strip. Show the weapon and count for ammunition users. Show only the equipped item for a club or another melee-only weapon. The club replaces the spoken sword example.
- **Coverage.** Use the same display in normal campaign exploration and combat. Check Custom Battles, the Arena and practice as well. Keep it readable at 720p, 900p and 1080p at both UI scales.

With a four-spear limit, the display would read **Spear ×4 → throw → Spear ×3 → recover → Spear ×4**. A cancelled throw spends nothing. At zero, neither the aimed throw nor quick throw should create free ammunition. Switching weapons must not replenish supplies.

## 5. Walking and foliage sounds

> “Steps need to be less intrusive.”

Walking through vegetation is irritating and repetitive. Bring footfalls back into the surroundings. Compare grass, brush and bare ground over a sustained walk, including transitions, stopping and restarting. Check volume, repeated variants and overlapping sounds. Preserve the ability to hear attacks, dialogue and changes of surface. Address this before continuing playtests.

## 6. Suggested order for the fix pass

1. Start with the movement audio comparison. Reproduce the last-survivor stall. Test higher fists, jab and hook paths, spear aiming and the shield grip in controlled practice.
2. Add ammunition limits, recovery and the weapon display together. Smooth follower stopping and retest the last stand.
3. Build the cave route around the tested controls. Fit both Ash Horn forms, then test the full journey from the cave mouth to a player-chosen Campfire. Follow with a surface shrine and a settlement response to the infestation.
4. Check pause and resume, remapped controls, muted audio, optional tutorial skip and legacy Save v5. Reload around shrine activation, the transformation, victory and recruitment. Look for duplicate bosses, rewards or followers and blocked exits.

## Supplied boss assets

The owner supplied `Christ_Fallow_Ash_Horn_Both_Stages.zip`. Keep the two GLBs, rigs and animation libraries separate.

| Form | GLB | Supplied animation clips |
| --- | --- | --- |
| Ash Horn | `01_Ash_Horn/AshHorn_Tribal_Demon.glb` | Idle_Breathe, Roar |
| Ascendant | `02_Ash_Horn_Ascendant/AshHorn_Ascendant.glb` | Idle_Breathe, Flight_Flap, Ascendant_Roar |

The pack includes editable Blender sources, previews and Godot import logs. The supplied logs cover import and clip playback. Combat locomotion, attacks, transformation, collision, AI, balance and in-game verification remain outstanding. Shrine activation is part of the story and leaves the deferred Faith system hidden.
