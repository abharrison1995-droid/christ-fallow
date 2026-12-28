# Christ Fallow — Stone Age 3D Civilization & Tactical Combat (Godot 4)

Awaken enlightened in a primeval Stone Age valley. Choose your tribal bloodline, gather wandering men and women, light your first Campfire, construct a living village, craft Stone Age weaponry, worship a Patron Deity, negotiate or war with rival AI tribes, capture and enlighten feral Nomadic Cavemen, and hunt prehistoric megafauna to unite the valley.

## The Waking Hollow in the development build

Choose **Awaken at the Waking Hollow**. Press **E** at the mouth and read the controls. Near the low passage, take the spears and shield separately with **E** or the guide button. The four spears include the one in hand. Recover gold-bound spears with **E**. The hide target is optional. Crouch beneath the lip, raise the shield as the lion coils and counter after the pounce. Follow the red coals to the painted shrine. Approach and interact when ready to fight.

Defeat the masked Ash Horn and keep your distance while he transforms. Dodge the marked ground and counter as the Ascendant recovers. Take the bundle and offer **3 Food** to Barrius of Ugh beyond the gate. You can return to him until you leave. Once outside, **Hide** closes the guide without changing your decision or the extra night earned by defeating Ash Horn.

After leaving, the menu guide pauses play. Use **B** to build your first Campfire wherever you choose. The lessons show your current shortcuts. **Enter**, **Escape** or **Continue** resumes play.

## Protect the settlement

After your first Campfire, open the map with **M**. **Track shrine** (**T**) sets a waypoint. **Patrol** (**H** on the map) spends four Food if six will remain. Leave a fit adult other than the Chieftain within 75 metres of a completed Campfire to cover three nights. Away from the map, **H** still sounds the Warhorn.

A staffed watch lowers pressure. At full pressure each unprotected shrine can cost two surplus Food a night. Approach the shrine and press **E** to challenge the masked demon. Its worshipper throws javelins. Defeating the demon frees the villager and stops that shrine’s raids permanently. The original shrine trial remains available.

## How to Open & Play

For the Windows x64 release candidate (`O16-rc1`), extract the archive, keep `ChristFallow.exe` and `ChristFallow.pck` together, and run `ChristFallow.exe`. Choose **Start → New Game**, press `F9` to save, and choose **Continue** to return to the campaign. [Release status and handoff](docs/HANDOFF.md#resume-development)

> **Cross-device & CLI setup:** See [Continuing on another device](docs/HANDOFF.md#continuing-on-another-device) for full PowerShell/Bash environment variables, verification commands, and the repository document directory.

1. Install **Godot Engine 4.8** (Standard GDScript console/editor; optionally **Blender 4.5 LTS** if regenerating `.glb` assets).
2. On a **fresh checkout**, run one headless import pass before launching Forward+ tests or opening the project:
   ```powershell
   $godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:USERPROFILE 'Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe' }
   & $godot --headless --editor --path . --import
   ```
3. Run directly from `project.godot` (`& $godot --path .` or **Import** `project.godot` in the Godot Project Manager and press **Run Project (`F5`)**).
4. The source checkout includes the game assets and their `.import` metadata. Place Windows release artifacts outside this checkout. [Windows export commands](docs/archive/pre-v1/ROADMAP.md#10c-4-windows-release-candidate)
5. On the title screen, choose **Start**, then **New Game** to set up your tribe or **Continue** to resume your campaign save.

## Custom Battle

From **Start → Custom Battle**, set a shared budget (600 by default, up to 3,000). Each army gets one free basic Chieftain and up to 30 warriors. Pick a Chieftain tier and use **+** and **−** on the preset rows. **Clear** starts a manual army, **Random Fill** replaces that side, and **Reroll** tries another optimal army. Lowering the cap clears sides that would overspend. Tab between controls and press Enter to activate.

- **Player vs CPU** puts you in command. Use the regular combat controls below, **Z** for first person, **G** then **1–5** for orders, or open the World Map and press **R** before clicking walkable ground to rally a squad.
- Select the mode button to switch to **CPU vs CPU** and watch both armies from above.
- The first Chieftain to fall loses. If both fall together, the battle ends in a draw. Results include both Chieftains and count enemy fighters downed as KOs. Press **Enter** on **Rematch** to fight again with the same armies, seed and mode. The fight can play out differently. Go back to the builder with both armies intact or return to the title. **Esc** pauses a live battle. Building and campaign drawers are unavailable. Battles never replace your campaign save.

### Grand Arena introductions

At the red gate, press **E** to speak to the Arena Master. Choose the Gauntlet to fight alone or Exhibition to participate or spectate. With at least four eligible tribespeople, **Exhibition → Spectate → Squad exhibition** fields two teams. Six available fighters give you 3v3, otherwise it’s 2v2. Both leads step forward for the introductions.

**Esc** or **Space** skips straight to the fight. Reduced Motion shows the two names from a fixed camera. Combat Test Sandbox always starts immediately.

### Combat Test Sandbox

Open **Start → Custom Battle → Combat Test Sandbox** for a standalone session, or speak to the **Arena Master** at the Grand Arena’s red gate and choose reply **4**. Arrive on foot. Practice uses the same physical combat controls as a regular bout.

Choose the Chieftain’s equipment and an optional ground mount. Set each opponent’s type and level, then choose equipment for human opponents. **+ Add** copies the current opponent so you can change just one setting. Choose **Foe 1–3** to edit a slot and **Remove** to drop it. Two-handed weapons disable the off-hand slot.

After the final hit, the camera pulls back to show the fall. The ring stays live under the result buttons. Winners can walk with WASD and damage is disabled. In a campaign select **Leave arena** to settle the result and return outside.

The title route offers **Rematch** and **Back to Builder**. In a campaign, use **Tribe → Arena → Forfeit bout** to leave early. Practice awards no XP. The game returns loaned gear and mounts when the bout ends. Saving, loading and sleeping are unavailable during practice. The rest of the campaign continues to run.

## Controls
| Action | Key / Input |
| :--- | :--- |
| Move Leader | `W` `A` `S` `D` / Arrow Keys |
| Sprint / Gallop | `Shift` (Hold) |
| Jump / Double Jump / Plunge | `Space` / `Space` again in the air / release `LMB` in the air with an equipped melee weapon or fists |
| Dodge Roll | `C` (hold a movement key to choose the roll direction) |
| Stealth Crouch (Ambush Stalk) | `Ctrl` (Toggle) — lowers wildlife detection radius and grants a `1.45×` ambush first-strike bonus |
| Mouse Look / Settlement Cursor | Move the mouse in first person. Press `J` in third person for combat look. Press `J` again for the cursor. |
| Camera Orbit / Zoom | Right-drag with the settlement cursor, or scroll to zoom in either view. |
| Target lock | On foot press `V` to lock or release in either view. Middle-click also works unless your kit uses it to aim a shot. Scroll while locked to switch between visible opponents. Release your punch to let the camera follow again. |
| First-person field of view | Adjust between 70° and 100° in Settings → Display. The default is 84°. |
| First-Person POV Toggle | `Z` or the HUD POV button. Scroll up at close zoom to enter and scroll down to exit. |
| Physical melee | In mouse look, hold left mouse or `U` for the left arm and right mouse or `O` for the weapon arm. Move to swing. With a spear, draw straight back and push forward to thrust. Pull diagonally to lower your aim. Hold `T` for a dedicated thrust line. Release to stop. |
| Bare fists | Hold left or right mouse to raise that fist. Push the mouse forward to jab, pull back to retract, or draw outward and sweep across to hook. Release to lower the hand. |
| Grip and block | Move an arm, shield or weapon into the blow. Hold both buttons with a free offhand for a heavy haft. On a long spear, pull all the way back while holding thrust to shorten your grip. Release thrust to regain reach. |
| Weapon Bench | Craft spears, clubs, paired knives or cleavers. Hover over Craft for length, mass and grip. Equip from the Armory. Each mouse button controls one knife. Drive a point forward to stab or sweep edge-first to slash. A flat blade or a sideways spear deals reduced blunt damage. |
| Grab / Kick / Inspect | Hold `Q` to grab with the left hand. Hold `E` to grab with the right when no interaction is offered. `X` kicks. `I` inspects. |
| Gamepad on foot | Left stick moves. Right stick looks or steers held arms. LT and RT hold arms, LB and RB grab, and holding the right stick button selects thrust. A jumps, B rolls, X interacts and Y kicks. D-pad up throws and down switches view. |
| Bow | Hold left mouse to draw and release to shoot. On foot, middle mouse or the rebindable `Y` also draws. Right-click cancels. |
| Ammunition | Carry four spears or javelins in total, including the one in hand. The number above the Chieftain strip includes your spares. Move close to a gold-bound fallen spear and press `E` on foot to recover one. At zero you fight with your fists until you recover a shaft, gather loose sticks or switch weapons. |
| Stones | The sling and quick pebble throws share twelve stones. Gather loose stones for four more. Changing gear keeps your supplies. Arena bouts and practice provide a fresh loan and return your campaign supplies afterwards. |
| Javelin | Equip a spear or javelin. On foot, hold middle mouse or `Y`, pull the mouse back, drive it forward and release during the sweep. Right-click cancels. `F` still quick-throws a javelin or a pebble depending on equipment. |
| Sling | On foot, hold left mouse, middle mouse or `Y` and circle the mouse. Release at **Release now**. Speed builds power and early or late releases veer off aim. Right-click cancels. |
| Divine Blessing | `N` when Faith is enabled |
| Recruit Wanderers / Harvest Resource / Help Build / Sleep | `E` (Recruit, harvest, assist construction, or press near a Sleeping Hut / Campfire when drowsy to sleep until dawn) |
| Chop, mine and gather | Swing with the right mouse button at a blazed tree, chalk-marked boulder or flint outcrop. Each tool strike or third punch releases a piece. Tap `E` or gamepad X for one piece, or hold for nearby pieces within 3 m. Trees and boulders return after 36 game hours and flint after 72. Gather blue-flowered flax by hand for Fiber every 24 game hours. Ochre-staked resources belong to workers. |
| Begin or skip a festival ceremony | Press `E` at the home Campfire or Sacred Totem, or choose **Begin Ceremony** on the HUD. Press `Esc` or `Space` to skip and claim the blessing. |
| Base Building Menu (3D Blueprints) | `B` (`T` to rotate, Left-Click to place, `Shift` + Left-Click to keep placing, `Esc`/RMB cancel) |
| Chieftain’s Pack | `K` or `Tab` → Pack. Toggle **Keep finds** to carry personal harvests and loot. By default they go to the tribe. |
| Pack actions | Take up to five resources or one piece of gear from stores. Select a stack to split, eat Food (+8 HP), equip, deposit or drop outdoors. Recover a bundle with `E` within 3 m. **Deposit all** sends everything to tribal stores, including at a Storage Mound. |
| Unified Tribe Menu (Colony, Pack, Armory & Crafting, Perks, Diplomacy, Warband) | `Tab` (`Tab` or `Esc` to close) |
| Select Warband Squad | With Orders closed, `1` All, `2` Spearmen, `3` Knife-Raiders, `4` Archers, `5` Club Brutes, `6` Javelineers, `7` Riders, `8` Slingers (all customizable in **Settings → Controls**) |
| Tactical Orders | Press `G`, then `1` Follow, `2` Hold, `3` Charge, `4` Retreat, or `5` Guard Base. `Esc` dismisses the strip. |
| Fire at Will | `F5` |
| Emergency Civilian Warhorn | `H` |
| Pause / Quick Save / Quick Load | `P` or `Esc` / `F9` / `F10` |
| World Map | `M` or click Valley Radar. Right-drag to pan, scroll to zoom, and left-click to set a waypoint. |
| Rally a warband squad | Select with `1`–`8`, open the World Map, choose **Rally Squad**, and click walkable ground. |
| Custom Keybindings & Audio Sliders | Title or Pause → **Settings** → **Controls** (interactive key rebinding + Reset Defaults) & **Audio** |
| Send a scout | Open the World Map, press `F` or choose **Scout**, and click any point. |
| Negotiate with a rival leader | Approach their nameplate and press `E`. |
| Open Grand Arena | Press `E` at the Arena Master by the red gate or open Tribe → Arena nearby. |
| Tame, mount, or dismount | Build an Animal Pen, then press `E` near a wild Deer, Tusked Boar, Woolly Mammoth, or Triceratops to offer Food. Press `E` near a trained adult to mount, then `E` again to dismount. |
| Audio Volume Sliders | Title or Pause → **Settings** → **Audio** (`Master`, `Music`, `SFX`, `Title Ambience`) |

## Core Systems Implemented
- **6 Playable Races + Feral Cave-Kin**: Tall Folk (*Goliath*), Small Folk (*Swift-Kin*), Lean Folk (*Stalker*), Hardy Folk (*Crag-Born*), Ash-Born (*Ember-Kin*), Fen-Tidal (*Mire-Folk*), and *Feral Cave-Kin* with distinct anatomical models, racial features, combat/gathering stats, and articulated damage, attack & death animations.
- **Crown Ridges**. The 6 km world has eight regions, seven river fords, four distant rivals, and gathering supplies near each settlement. Awakening starts with fog of war on by default. The full-screen World Map and local Valley Radar show discoveries, the Awakening objective, and waypoints. Crown Ridges campaigns use v5 saves.
- **Optional Map Fog of War**. Choose it in Awakening or toggle it during play under **Pause → Settings → Display**. Title Settings sets the default for new campaigns. Your leader, tribespeople, and completed Watchtowers reveal camp, cave, and ford locations on both maps. Discoveries persist across saves, and you can place a waypoint before scouting its destination.
- **Tribal Diplomacy**. Visit a named leader to offer gifts, negotiate peace, or propose an alliance. Peace protects both tribes through two day changes. Tributaries send food and flint from their own stockpiles each day.
- **Farming & Herds**. Build a Crop Field or Animal Pen from the Settlement tab in `B`. Assign a Farmer in `C` → Workforce or Roster to plant, tend, harvest, and haul Food. Workforce shows what workers are doing or waiting for. Fields & Herds shows crop growth, the assigned Farmer, blocked approaches, pen capacity, and trained mounts. Tamed animals return to their pen, where fed pairs can breed. Harvest surplus livestock from Fields & Herds.
- **River Fishing**. Choose River Fish Weir under `B` → Settlement and place it across a riverbank clear of the fords. Assign a Forager in `C` → Workforce or Roster. One Forager at a time collects fish from dry land and hauls the catch to storage.
- **Valley Landmarks**. Antler Beacons mark the river fords. Approach the Obsidian Cache in Embercrest Badlands and press `E` to recover 16 Flint once per campaign. Saves remember whether you collected it.
- **Mounts**. Two pen feedings train an adult to ride. The chieftain unlocks Deer at Tribal Level 7, Tusked Boar at 9, Woolly Mammoth at 11 and Triceratops at 12. Their mounted speeds are 58%, 32%, 15% and 25% above walking speed, respectively. Save and load keep the rider mounted. Woolly Mammoth and Triceratops climb at most 30°, wade to 1.2 m and go around Stone Gates. In the saddle the chieftain can swing, throw javelins and shoot. Hold `Shift` to gallop at 1.40 times the riding speed until the Gallop bar empties. Rolling, jumping and the blessing need the chieftain on foot.
- **Flight**. The Sky Roost (Tribal Level 13) houses four flyers tamed at their nests, and two Roost feedings train one to carry a rider. The chieftain flies the teratorn at Level 13 and the azhdarchid pterosaur at Level 14. `Space` takes off from open dry ground. In the air `WASD` picks a heading, `Space` climbs, `Shift` descends and `E` lands. `Z`, the POV button and the scroll wheel change the view. A flyer stays 12 to 50 m above the ground, glides when no key is held, and comes down by itself when its Flight bar is empty or it is badly hurt. The chieftain sees 150 m from the air and cannot attack or build there.
- **Scouts**. Assign a Rank II Archer or Javelineer to a trained teratorn in Colony → Fields & Herds, two per tribe. After 600 s of drill at the Sky Roost they answer Scout orders. A scout flies straight to the point, circles it for 20 s and flies home, landing to rest when the bird tires. A bird below half HP turns back. Tamed mounts without a rider heal at their pen or Roost over one day.
- **Rival cavalry**. Rivals with a pen, spare Food and the level gain at most one trained mount a day for 12 Food, under the same bond rules and caps as your tribe. Their riders drill at the Barracks, charge through enemies and ride on raids. Assimilating a tribe brings in its herd, and razing it loses the herd.
- **Riders**. In Colony (`C`) → Fields & Herds, assign a Rank III Spearman or Javelineer to a trained Deer, Tusked Boar or Triceratops. A tribe bonds at most four Triceratops. The warrior needs one day of daylight riding drill at a Barracks, given under Guard or Retreat, and then collects the mount from its pen each morning. At dusk the animal returns to the pen. Each trained mount costs a midnight ration. A mount that misses two rations refuses riders until a pen feeding. Press `7` to select Riders, who leave their class squad while bonded. They follow in a wedge 8 m behind the chieftain and hold or rally in a wedge. On Charge they ride through their target, wheel and charge again.
- **Tribal Leveling, Perks & Skills (`K`)**. Earn XP from recruiting, building, harvesting, crafting, hunting, taming, tech tiers, and alliances to advance from Level 1 to 14. Spend Skill Points across three branches (*Masonry & Settlement*, *Chieftain & Lineage Might*, and *Kinship & Warband Mastery* — 12 multi-rank perks) to unlock advanced buildings (`Storage Mound`, `Crop Field`, `Animal Pen`, `Healing Shack`, `Stone Gate`, `Watchtower`, `Training Hall`), hire Nomad Villagers in `C` Colony, train warriors past Rank V up to Rank VIII, and strengthen leader and tribe stats. Settled rival tribes also level up and unlock personality-aligned perks.
- **Early-Game Peace Buffer, Awakening Guide, Feral Recruitment (O17) & Villager Self-Defense**. The 20-minute Peace Buffer holds back cave spawns and autonomous rival raids. The five-step Awakening tutorial starts the Chieftain solo with a 3D objective beacon, directional ground pointer, `[E]` and `[LMB] Place Here` proximity prompts, HUD highlights, and Valley Radar pulse. Roaming **feral tribesfolk** hold their ground and can be recruited by offering Food (`[E]`) or subdued in combat, healed at a Healing Shack/Campfire, and kept captive & fed until their resistance breaks and they join. Cornered unarmed villagers can fight back with bare-hand punches.
- **Tactical Combat Overhaul (O18)**. Melee and ranged troops fight with active directional blocking, parrying & guard breaks, tactical engagement slots and footwork/spacing, small stun/daze chances with anti-stunlock protection, and back-line ranged firing lanes with lateral skirmishing inside the 25 m fidelity radius.
- **The Living Tribe (O14)**. A 6-band daily cycle runs on the 1,200 s clock with `02:00` player exhaustion (a soft cap: half harvest yield, half stamina refill and no XP until you rest, with nothing refused) and physical Sleeping Hut / Campfire sleep transitions (`[E]`), provenance-tagged daily accounting (`DailyReport`), leak-free `ActivityRegistry` work leases, explicit dwelling bed slots (`HousingSystem`), deterministic villager traits & needs (`NPCBrain`), sparse evening social bonds (`SocialSystem`), and physical work & off-duty relaxation animations across home and settled rival tribes.
- **Elder Shamans**. At Tribal Level 7 with at least 60 Faith and a completed Sacred Totem, select an Elder aged 50 or older in **Colony → Households** or the **Unit Inspector**, then choose **Consecrate as Shaman**. One Elder holds the office at a time. Their blessing restores nearby allies, gathers Faith at the hearth, and strengthens festival rewards.
- **Seasonal Festivals**. Gathering of the Bones (Spring Day 4), Harvest Festival (Autumn Day 4), and Winter Mass (Winter Day 4) recur every 16 days. From dawn to dawn, workers gather for food and rest while defenders respond to raids. The ceremony is optional. A Shaman leads when available, with the Chieftain or another adult hosting otherwise. The rites grant Ancestor Favor for combat courage and XP, Abundant Feast for recovery and improved crop yield and upkeep, or Solstice Warmth for household bonds and reduced fatigue. Each completed rite appears in the Chronicle.
- **The Living Valley (O15)**. Dynamic `FactionRegistry` & `SettlementRegistry` support **Disband** (selective survivor recruitment and persistent non-sinking ruins with one-time salvage) vs. **Establish Vassal**, configurable production-% tribute (`5–50%`), `0–100` vassal loyalty & telegraphed rebellions, nomadic resettlement of abandoned ruins, dynamic AI vassalage/alliances, bounded `WorldHistory`, and endless post-victory sandbox play.
- **The Living Wilderness (O16)**. Skittish prey species flee on detection unless stalked with `Ctrl` Stealth Crouch (`1.45×` ambush first-strike bonus), passive grazers browse peacefully and retaliate only when provoked, seasonal shifts (`Spring` / `Summer` / `Autumn` / `Winter`) drive regional herd migrations and Fish Weir yields.
- **Strictly Stone Age Economy, Crafting & Custom Loadouts**: Gather Food, Wood, Stone, Flint, Hide, Bone, Fiber and Obsidian. Craft Spears, Flint Knives, Hunting Bows, Bone War-Clubs, five grades of Javelins, three Slings, Obsidian Cleavers, and Hide/Bone/Pelt/Obsidian Armor across 3 Stone Age quality tiers (*Crude Wood/Stone → Knapped Flint → Obsidian & Carved Bone*), and assign custom weapons and armor directly to your Chieftain (`C` → Crafting) and individual Tribesfolk (`UnitInspector`) with matching 3rd-person and 1st-person gear visuals.
- **Command-Zoom Combat**. Look for a single mint streak when a bow fires, a double gold streak when a javelin is thrown, and an orange ring where a Club Brute or Obsidian Cleaver lands a hit. Reduced Motion keeps impact rings and swing arcs still as they fade.
- **Combat Readouts**. Damage popups identify hit type and body zone. Wound icons appear over injured units, in the Inspector and Colony roster, and beside the chieftain's stamina meter. Choose Off, Reduced, or Full under Settings → Display → Gore. Reduced Motion also keeps blood spurts still as they fade.
- **Weapon Knockback**. Some weapons can push human targets back and stagger them for 0.4 seconds. The Crafting tab and Unit Inspector show each weapon's base knockback chance. A target's lineage can reduce the chance and force. Valk-Tor adds 10 percentage points to spears and javelins and increases the push when they knock a target back.
- **Stone Age SFX & Dynamic Music**: Synthesized Stone Age combat, gathering, building, wildlife, warhorn, and UI sound effects with 3D spatial attenuation and throttling, paired with adaptive background music that transitions across Title ambience, Day, Night, Combat, and Grand Arena bouts, configurable via **Settings → Audio**.
- **Grand Arena**. Unlock at Tribal Level 8 in Build → Defences. Reserve 43 m of level ground for the 32 m fighting floor, stands and gates. Older saves refund the small arena’s materials so you can choose a clear site.
- **Day / Dusk / Night Schedule**: Colonists physically gather/build/craft by day, eat and heal around the Campfire at dusk, and sleep/reproduce inside Sleeping Huts at night while Watchtowers guard against raiders.
- **4 Simulated Rival Tribes + Nomadic Cavemen**: *Crag-Goliaths* (Warlord AI), *Sun-Stalkers* (Zealot AI), *Swift-Fang Clan* (Opportunist AI), *Earth-Root Tribe* (Guardian AI), and feral *Nomadic Cavemen* raiding from wilderness bone-caves who can be captured and enlightened.
- **4-Stage Building Destruction & Hostile-Only Combat Health Bars**. Completed buildings show damage at 66% HP, become critical at 33%, and collapse at 0%. Critical buildings emit smoke and embers. Ruins lose collision. Completed building health bars appear after hostile damage, and blueprints display construction progress.
- **Blender Assets & PSX Skinned Shaders**. All seven lineages have imported 17-bone rigs, with two men, two women, a boy, and a girl per lineage. Shared kits cover combat, work, leadership, and Cave-Kin nomads. Enlightened captives retain their lineage. Eighteen buildings (including the Outpost, River Fish Weir, Grand Arena, and 6-lineage Sky Roost) and thirteen wildlife species (including regional Ochrefrill/Redshield/Ironfrill Triceratops, Azhdarchid Pterosaur, and Teratorn) use imported models. The Grand Arena has four imported damage stages and two locking gates. Launch with `--procedural-roster` for procedural roster models or `--skinned-tribesman-trial` for the original imported player leader trial rig. [Asset catalog](tools/assets/CATALOG.md)
- **Prehistoric Wildlife & Megafauna**. Deer, Tusked Boars, Slateback Boars, Reedjaws, Dire Wolves, Sabertooth Tigers, Woolly Mammoths, Giant Cave Bears, and regional Triceratops variants (Ochrefrill, Redshield in Badlands/Canyon, Ironfrill in Ridges/Peaks) inhabit the valley. Azhdarchids nest in the Crown Peaks and Teratorns along the Splitstone Canyon cliffs. Regional apexes inhabit each region's fixed lair, and Sandjaw Tyrannosaurus is available in the Combat Test Sandbox.

## Project guides

- [Engineering handoff and next task](docs/HANDOFF.md#resume-development) · [Cross-device setup](docs/HANDOFF.md#continuing-on-another-device)
- [Agent guide and codebase map](AGENTS.md)
- [V1 queue](docs/V1_QUEUE.md) · [Verification commands and gates](docs/VERIFICATION.md)
- [Pre-V1 plans and feature records](docs/archive/pre-v1/), including the [roadmap](docs/archive/pre-v1/ROADMAP.md), [current features](docs/archive/pre-v1/CURRENT_FEATURES.md) and [overhaul plan](docs/archive/pre-v1/OVERHAUL_PLAN.md)
- [Refactor patterns](docs/REFACTOR.md) and [implemented gameplay](docs/archive/pre-v1/FUTURE.md)
- [Campaign performance review](docs/PERFORMANCE.md) and [performance handover](docs/archive/pre-v1/PERFORMANCE_HANDOVER.md)
- [Asset pipeline](tools/assets/README.md), [asset rollout](tools/assets/OVERHAUL.md), and [asset catalog](tools/assets/CATALOG.md)
- [Staged wildcard prototypes](tools/assets/examples/WILDCARD.md) and [dinosaur lineup](tools/assets/examples/DINOSAURS.md)
