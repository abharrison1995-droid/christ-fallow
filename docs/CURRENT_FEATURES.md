# Christ Fallow feature inventory and overhaul brief

The live gameplay baseline is local checkpoint `0b6be6a`, with Windows RC2 built from `507f335`. The overhaul is in discovery. The five default-settings 1600×900 Vulkan release checks remain open. [Release status](ROADMAP.md#10c-4-rc2-template-and-renderer-qualification)

## Current features

| System | What players can do today |
| --- | --- |
| Campaign and opening | Start, Continue, or load a campaign from the title. Name the chieftain and tribe, choose one of six playable lineages, and opt into fog. The five-step Awakening Guide covers recruitment, founding, work, construction, and combat. The 210-second Peace Buffer holds back autonomous raids while rivals develop. [Opening guide](FUTURE.md#playable-opening-tutorial) |
| Valley and exploration | Settle a 760 × 760 m valley with four rival camps, bone caves, five fords, and prehistoric wildlife. Pan and zoom the World Map, set waypoints, and read the Valley Radar. Optional fog persists discoveries. Antler Beacons mark a ford, and the Obsidian Cache grants 16 Flint once. [World map](FUTURE.md#larger-valley-and-accessible-world-map) · [Landmarks](ROADMAP.md#10c-2-wildcard-landmarks) |
| Settlement and workforce | Place, rotate, and help build blueprints. Assign gathering, hunting, logging, stoneknapping, construction and crafting, shaman duties, farming, training, and warrior roles. Colony shows jobs, blocked routes, and cargo. Villagers work by day, gather at the hearth at dusk, and sleep and reproduce at night. [Colony jobs](FUTURE.md#10a-2-colony-job-visibility--crop-reservations) |
| Buildings and navigation | Build housing, storage, crafting, healing, faith, farming, training, and defensive structures. Finished buildings have four damage stages. Stone gate piers block movement while their gap stays open. Workers and warriors route around solid buildings and across fords. [Live buildings](../tools/assets/CATALOG.md#live-assets-by-type) · [Navigation](ROADMAP.md#phase-1-simulation-performance--navigation-foundation) |
| Food, herds, and travel | Plant and tend crops, fish at the River Fish Weir, and haul food into storage. Tame Deer, Tusked Boars, and Woolly Mammoths. Pens support feeding, breeding, and surplus harvest. Trained adults can be ridden and restore their rider on load. [Fields and herds](FUTURE.md#taming-farming-and-mounts) · [River fishing](FUTURE.md#10a-4-river-fish-weir-promotion) |
| Chieftain combat | Move, sprint, dash, orbit the camera, or switch to first person. Cleave, shoot an equipped bow, throw javelins, and invoke a patron blessing. Equipment changes combat stats and appears on the model and in the first-person view. [Current inputs](../README.md#controls) · [First-person audit](ROADMAP.md#first-person-pov-stabilization) |
| Warband and defence | Select all warriors or one of five classes. Give Follow, Hold, Charge, Retreat, or Guard Base orders. Set Fire at Will globally, mobilise eligible civilians with the Warhorn, or rally the selected squad from the World Map. Watchtowers and cornered villagers defend the settlement. [Rally](FUTURE.md#10a-1-warband-rally-marker) · [Warband commands](../scripts/systems/combat_command_system.gd) |
| Faith, diplomacy, and conquest | Choose a patron and tenets, build faith structures, and use blessings. Meet named rival leaders to give gifts, negotiate peace, or form alliances. Truces block attacks through two day changes. Conquest can create a tributary, and tribal succession replaces fallen leaders. Rescue wounded units and enlighten captives. [Faith controls](../README.md#controls) · [Diplomacy and conquest](FUTURE.md#tribal-leaders-and-diplomacy) |
| Progression and equipment | Advance the tribe through 12 levels and spend points in three perk branches. Fund three gear tiers at the Crafting Pit, make equipment, and assign weapons and armour through Colony or the Unit Inspector. Warriors earn individual melee and ranged ranks. [Levelling baseline](#levelling-baseline) |
| Encounters and Blood-Pit Arena | Hunt valley wildlife, face cave raiders and Embercrest in the expanded valley, or enter five Arena tiers. Play the Chieftain’s Trial or spectate a Warband Exhibition. Sandjaw is the Tier V opponent. Bouts support knockout recovery, champion bonuses, XP, and gear rewards. [Dinosaur encounters](ROADMAP.md#10c-1-dinosaur-encounters) · [Arena](ROADMAP.md#10c-3-blood-pit-arena) |
| Presentation and accessibility | Seven live lineage rosters use skinned models, including non-playable Cave-Kin. The game uses PSX-style rendering, directional combat cues, positional effects, and adaptive music. Settings include UI scale, Reduced Motion, and volume controls. [Asset catalogue](../tools/assets/CATALOG.md) · [Combat and audio cues](FUTURE.md#10a-3-large-battle-command-zoom-readability) |
| Saves and campaign controls | Save and load with F9 and F10 or the Pause menu. Version 4 saves preserve the valley layout, discovery, colony, and command state. Versions 1–3 load on the classic 380 m map. Return to Title clears the active campaign before a new session mounts. [Campaign flow](../AGENTS.md#runtime-flow) · [Save verifier](../scripts/tools/verify_campaign_save.gd) |

## Overhaul discovery

Use `/grillme` with the project owner once per topic, in the order below. Record the owner's decisions, their reasons, and any unresolved questions after each interview. Use the four interviews to write the formal implementation plan before starting implementation. The Map UI interview is complete. The World and Environment interview comes next, then Progression and Settlement, then Combat. [Map UI decisions](#map-ui-interview-decisions) · [Interview handoff](HANDOFF.md#next-design-session)

| Order | Topic | Direction agreed |
| --- | --- | --- |
| 1 | [Map UI](#map-ui) | Give the World Map and Valley Radar a stronger visual identity and make the new terrain easy to read. |
| 2 | [World and environment](#world-and-environment) | Put significantly more wilderness and varied terrain between tribal colonies. |
| 3 | [Progression and settlement](#progression-and-settlement) | Make levels hard-earned and large armies hard to raise and sustain. Move mounts and the intended buildings into the mid-to-late game. |
| 4 | [Combat](#physics-driven-combat-and-visible-damage) | Explore physics-driven swings and visible differences between blunt and sharp damage alongside the controls and HUD work. |

### Map UI

The full-screen World Map and the Valley Radar should make the land between settlements worth looking at. Discuss map style, terrain and landmark detail, how much information the Radar should carry, and what stays readable at different zooms and UI scales. Use familiar tasks as the comparison cases. A player should be able to find a route, distinguish an explored from an unexplored area, and tell a waypoint from a squad rally. Account for Fog of War, pan and zoom, objectives, and the map's visual relationship with the world overhaul. [World Map](../scripts/ui/world_map_overlay.gd) · [Valley Radar](../scripts/ui/minimap_widget.gd) · [Fog verifier](../scripts/tools/verify_map_fog.gd)

#### Map UI interview decisions

Interview complete. Rounds 1 and 2 were confirmed by the owner on 23 November 2026. Round 3 and the closing question were confirmed on 24 November 2026. These are design decisions, not implemented behaviour.

**Baseline.** The live World Map draws a flat terrain rectangle, a grid, and a straight river. Explored fords, bone caves, and camps, visible boss wildlife, the Awakening objective, the leader, the waypoint, and the rally appear as labelled diamonds. It omits player buildings, Antler Beacons, the Obsidian Cache, and routes. The Valley Radar is about 212 px, north-up, and always projects the whole valley. It adds building footprints, unit dots, raid pulses, and the guide ring. The waypoint exists only on the map and Radar. The simulation keeps running while the map is open.

| # | Decision | Reason |
| --- | --- | --- |
| 1 | **Route planning is the first job of the World Map.** On opening, the player should see where they are, what lies between them and a destination, and which crossing or pass gets them there. Settlements and landmarks are the anchors between which routes are read. Rally is a secondary mode built on the same reading. | Route reading is the shared basis of scouting, travel, and warband orders. |
| 2 | **The map is an in-world tribal artefact that remains geographically accurate.** Ochre and charcoal on hide, with hatched slopes, painted water, and pictogram landmarks, are generated from the layout and terrain data rather than painted by hand. Functional overlays (leader, waypoint, rally, squads) keep crisp shapes on top. | Gives the map its own identity while staying correct when the world overhaul changes the geography. |
| 3 | **The Valley Radar becomes a leader-centred, north-up local view** (about 120–150 m radius), with edge arrows for off-radar waypoints and rallies. Only the World Map shows the whole valley. | Whole-valley projection won't scale to a much larger world. The Radar answers "what is around me now". |
| 4 | **Waypoint and rally have different meanings and shapes.** The waypoint is the player's personal navigation aid. It appears in the 3D world, at the Radar edge, and with a distance readout. Rally remains a warband order with its own shape, colour, and regrouping or arrived state. | Waypoint means "where I'm going" and rally means "where they're going". Shape, not only colour, keeps them distinct. |
| 5 | **Fog has three readable states.** Unexplored sectors are blank hide. Explored sectors out of sight show terrain and structures as last seen, without live units. Sectors in sight show live contacts. Rival camps show their last-known state rather than live data. | The player should only see what the tribe could know. |
| 6 | **The World Map stays live while open.** An on-map alert appears when the chieftain or the camp is under attack. | Rally is a combat tool, so pausing would undermine it. The alert covers the cost of a full-screen view. |
| 7 | **Map decisions are written against terrain categories**: forest, mountain or ridge, canyon, lake or river, volcano or lava, and passes and crossings. | The World and Environment interview can reshape the land without reopening Map UI decisions. |

| 8 | **A live route line follows the waypoint.** The World Map draws the chieftain's navigable path through fords and passes, with distance and estimated travel time on foot or mounted, depending on whether the chieftain is riding. Stretches across unexplored ground are drawn dotted and straight, labelled as unknown ground. | Serves route planning without revealing terrain the tribe hasn't seen. |
| 9 | **There is one personal waypoint.** Chains, pins, and map notes stay out of this overhaul. | Keeps the interaction simple. Revisit if playtests show a need. |
| 10 | **Detail depends on zoom, in three bands.** *Valley* shows regions, settlements, major landmarks, and crossings. *District* adds structures, squad tokens, minor landmarks, and fords. *Close* adds building footprints and individual hostile contacts. Settlement names are always labelled. Lesser features are labelled from District zoom or on hover. Text size follows UI scale. | Keeps the far view clean and the close view useful. |
| 11 | **The World Map shows tokens, not crowds.** It shows the player's buildings and one token per warband squad with its current order. Hostile groups in sight appear as tokens with a heading arrow. Wildlife appears only for bosses and owned herds. Individual villagers are not shown, and individual units appear only at Close zoom. | Groups and orders are what route and rally decisions need. |
| 12 | **Last-known camp records persist in saves.** Each rival camp records the day it was last seen, its structures at that time, and a rough strength band (Small, Medium, or Large war camp). Older saves start with no records, and each record fills on first sight. | Scouting knowledge should survive reloads. |
| 13 | **The Radar shows only nearby and urgent signals.** These are simplified, higher-contrast terrain in the hide palette, the player's buildings, friendly and hostile unit dots, raid and attack pulses, and the nearest ford or pass. Edge arrows with distance point to the waypoint, rally, Awakening objective, and home camp. Rival camp tags and caves appear only inside the radius. | Matches the Radar's local role. Distant destinations become edge arrows. |
| 14 | **Four alerts on the open map.** Alerts fire when the chieftain takes damage, a hostile force enters the camp area, a building is damaged, or the rallying squad engages. Each alert shows a pulsing marker and an edge banner, and clicking the banner centres the map on it. The map does not pause. | Covers the risk of keeping a full-screen map open in a live campaign. |
| 15 | **The waypoint is a tall ochre smoke column in the world.** It is visible from a distance, has a compass or HUD distance tag (including in first person), and clears automatically when the chieftain comes within about 6 m. | Lets the player follow the waypoint without reopening the map. |
| 16 | **The map opens centred on the chieftain at the last-used zoom.** A recentre button and key return to the chieftain. | The current position is the start of every route. |

| 17 | **The map orders only squad selection and rally.** Clicking a squad token or pressing `1–6` with the map open selects that squad. Rally keeps its two steps: arm **Rally Squad**, then click walkable ground. Every other order stays in the dock and on the F-keys. | Keeps one route per command while letting the player rally without closing the map. |
| 18 | **The map gets keyboard controls.** WASD or the arrow keys pan, `+`/`−` or `Q`/`E` zoom, `Space` recentres on the chieftain, `Backspace` clears the waypoint, and `R` arms or disarms Rally. M, Esc, P, F9, F10, Tab, and K keep their live behaviour. | Only waypoint and rally placement still need the pointer. Today the map has no keyboard pan, zoom, or rally. |
| 19 | **The footer has a collapsible legend.** It explains the three fog states and the waypoint, rally, route, and unknown-ground shapes, plus the pictograms at the current zoom. It starts expanded, and `Preferences` remembers if it is collapsed. The campaign save does not store this. | Teaches the new vocabulary without a permanent cost in screen space. |
| 20 | **The Radar has two ranges and scales with the UI.** A small frame toggle switches between about 80 m and 150 m. A plain click on the Radar still opens the World Map. | Covers both close skirmishes and travel. |
| 21 | **Named landmarks and notable buildings get pictograms.** The set covers fords, passes, bone caves, Antler Beacons, the Obsidian Cache (shown as spent once claimed), rival camps, and the home camp. Notable buildings are the Arena, Watchtowers, the Shaman Shack, and the River Fish Weir. Other buildings appear as footprints at District and Close zoom. New features from the World and Environment interview join the set. | Landmarks anchor route reading, and footprints keep the settlement legible without clutter. |
| 22 | **A rival camp hover card links to Diplomacy.** Hovering or focusing a camp shows its tribe name, diplomatic state (including truce days left and tributary status), day last seen, and strength band. **Open in Diplomacy** jumps to that tribe's existing card. The map adds no diplomacy actions of its own. | Makes the map an entry point to diplomacy without duplicating it. |
| 23 | **Fog off means full live knowledge.** Everything is shown live, no shroud is drawn, the three-state key is hidden, and last-known records stay idle. | Matches what the fog setting promises. |
| 24 | **Reduced Motion keeps every signal static.** Alert pulses become solid rings with a text badge, and the smoke column becomes a still pillar. The rally regrouping animation becomes a labelled state. | Information must not depend on motion. |
| 25 | **Three timed player tasks define "done".** (1) Find a route to a named camp across a ford. (2) Tell explored ground from unexplored, and last-known information from live. (3) Tell a waypoint from a rally at a glance. Run each at 90% and 110% UI scale and at 1280×720, 1600×900, and 1920×810. Check them in [the fog verifier](../scripts/tools/verify_map_fog.gd), [the rally verifier](../scripts/tools/verify_warband_rally.gd), and one manual playthrough. | These are the brief's comparison tasks, turned into acceptance tests. |

| 26 | **The tribe stays watchable during Arena bouts.** The Radar stays visible during a Chieftain's Trial or Warband Exhibition, combatants get a distinct marker inside the ring, and the World Map can still be opened. Only the camp-attacked and building-damaged alerts fire. Rally can't be armed while the chieftain is in a Trial but works while spectating an Exhibition. | Raids stay visible during a bout, and bout fighters can't be pulled out of the ring. |

**Interview complete.** On 24 November 2026 the owner confirmed that these 26 decisions match their intent. Treat the Map UI as settled design input for the formal implementation plan. Integrate the pictogram set and terrain rendering with the outcome of the World and Environment interview. Readability at both UI scale endpoints and the common resolutions remains a requirement for every item.

### World and environment

Tribal colonies should feel distant and distinct, with large uninterrupted stretches of wilderness between them. Explore extensive forests, mountains, canyons, lakes, volcanoes, and lava pools. Establish desired travel times between colonies, whether colony count also changes, and how regions, settlements, resources, and routes should be distributed. Decide where these features shape travel and where they are scenery. Discuss which crossings, passes, and routes need to work for trade, scouting, workers, and raids. Establish how existing campaigns load alongside a new geography before choosing layout or save changes. [Current layouts](../scripts/core/world_layout.gd) · [World generation](../scripts/systems/world_generator.gd) · [Navigation](../scripts/core/valley_navigation.gd)

### Progression and settlement

Levels should take sustained effort to earn. Review XP pacing, perk choices, and individual training alongside the systems that let a tribe grow. Decide which basic buildings the opening needs, which buildings move into the mid-to-late game, and how the player works toward each. Decide when taming, breeding, basic livestock use, and riding unlock, including whether food herds should be available before mounts. Discuss what limits army growth in practice, such as recruitment, training, equipment, housing, or Food upkeep, and how any limits affect rivals. Set example milestones for a starting settlement, the first mount, a small warband, and a large army before setting thresholds. [Live levelling baseline](#levelling-baseline) · [Farming and husbandry](FUTURE.md#taming-farming-and-mounts)

### Physics-driven combat and visible damage

Use *Half Sword* as a reference for the feel of physics-driven swings and weapon contact. Define Christ Fallow's own input and combat behaviour for those goals. A club hit should read as a bruise. Sharp weapons should show blood and distinguish a slash from a stab. Discuss what the player actively controls, how the same action reads in first person and at command zoom, and whether the physics scope covers the chieftain, NPCs, or both. Decide how armour, damage feedback, wounds, and any lasting gameplay effects relate. Include the existing controls comparison and define an Arena or duel scenario for early testing. Agree on visual intensity, save behaviour for any persistent wounds, and a performance target for large battles. [Controls and HUD proposals](#combat-controls-and-hud-overhaul) · [Combat rules](../scripts/entities/unit_combat_ai.gd) · [Combat effects](../scripts/core/combat_vfx.gd)

## Combat controls and HUD overhaul

The first comparison should answer whether better feedback alone makes the warband readable during a fight, and whether a new action layout earns its relearning cost. Use the same HUD and gameplay rules in both prototypes so the controls are the comparison variable.

### Live controls and friction

| Action | Current behaviour |
| --- | --- |
| Leader movement and view | WASD or arrows move, Shift sprints, and Space dashes. Right-drag orbits or looks. Z, the HUD POV button, and close zoom switch POV. |
| Attack and inspect | Left click inspects a friendly or wounded target first in third person. In first person it tries a cleave or bow shot first and can inspect when the attack path is clear. An equipped bow fires on left click. |
| Javelin and interaction | F or a short right click throws a javelin. The right button also rotates the camera and cancels placement in build mode. Q invokes the blessing. E handles nearby interactions, including dismounting. |
| Select and command | 1–6 select All, Spearmen, Knife-Raiders, Archers, Club Brutes, and Javelineers. F1 Follow, F2 Hold, F3 Charge, F4 Retreat, and F6 Guard Base have matching HUD buttons. F5 toggles Fire at Will and H toggles the Warhorn. Tab opens Tribal Command. |
| Map orders | M or Valley Radar opens the World Map. A click sets a waypoint in normal map mode. Select **Rally Squad** first to issue a rally to walkable ground. |

The bottom dock gives health, the contextual action hint, POV, six squad selectors, five orders, and two toggles equal space in both camera modes. Its counts come from roster roles. The command system separately filters unavailable fighters and can include eligible Warhorn militia. This can make a displayed count differ from the number that receives an order. The order highlight also follows the last order issued anywhere, even when the current selection has different orders or nobody received it. [Leader inputs](../scripts/entities/player_controller.gd) · [HUD and count updates](../scripts/ui/hud_panels.gd) · [Order state](../scripts/systems/combat_command_system.gd)

### Shared HUD proposal

| Surface | Proposed information and behaviour |
| --- | --- |
| Leader and reticle | Keep HP, current weapon or attack, javelin and blessing availability, and the contextual interaction visible. In first person keep the aiming area clear. Explain a blocked action at the point of input, such as “Dismount to throw” or “Javelin recharging”. |
| Squad and orders | Put the selected group, eligible count, and current order together. Show **Mixed** when members have different orders and **No available warriors** when the selection is empty. Use the same eligibility and order data for the bottom dock and Tribal Command. |
| Command feedback | Confirm intent and recipients, for example “Guard Base · 3 warriors”. Show a rally as a live destination with available or regrouping state. Distinguish waypoint, Hold near the chieftain, and Rally on the map. |
| Tribe-wide toggles | Give Fire at Will and Warhorn their own labelled on/off states. Use text and shape as well as colour. Keep important status readable in Reduced Motion and at both UI scale endpoints. |

### Binding alternatives to prototype

| | A. Keep live bindings | B. Try an opt-in combat layout |
| --- | --- | --- |
| Core interaction | Keep the live left- and right-click context rules. Reuse the HUD feedback to explain which action is available. | Left click attacks in combat. `I` inspects the pointer or reticle target. Right-drag is camera-only in field play and `F` is the javelin input. Build placement and cancellation keep their current controls in build mode. |
| Warband | Keep the direct F-key orders and matching HUD buttons. | Tap `G` for a compact command strip. While it is open, `1–5` choose Follow, Hold, Charge, Retreat, or Guard Base. The strip closes on selection or Esc. Outside the strip `1–6` select squads. Fire at Will, Warhorn, and map rally keep their respective routes in this trial. |
| Trade-off to measure | Familiar one-key orders and quick mouse gestures. Check whether the existing click ambiguity persists despite clearer feedback. | Dedicated attack, inspect, and look inputs. Check whether the extra key prompt slows emergency Retreat or makes rotating the camera during command selection harder. |

Run both layouts through the same encounter at command zoom and in first person. Include a nearby friendly while fighting, a bow and javelin swap, Retreat and Guard Base on a mixed squad, map Rally across a ford, Fire at Will and Warhorn, an active truce, and a return from the Arena. Record time and inputs to reach the intended action, wrong actions, order recipient accuracy, and whether a player can read the outcome without opening another drawer. Choose the layout after comparing those results.

Use one action route per command and one binding source for HUD hints and Settings. Verify that pause, drawers, map modes, and build mode own their inputs, and that opening one cancels an in-progress camera gesture. Exercise keyboard and mouse paths at 90% and 110% UI scale, 1280×720, 1600×900, and 1920×810. Include mounts, succession, warm and cold load, and empty or recovering squads. [Campaign UI verifier](../scripts/tools/verify_campaign_ui.gd) · [First-person verifier](../scripts/tools/verify_first_person_pov.gd) · [Rally verifier](../scripts/tools/verify_warband_rally.gd) · [Combat cues verifier](../scripts/tools/verify_audio_system.gd)

## Levelling baseline

Three systems advance separately in play. **Tribal Level** unlocks points and gates. **Gear Tier** controls recipes and is bought with resources at a completed Crafting Pit. **Warrior ranks** improve individual combat stats. Raising either gear tier also awards 80 Tribal XP. All three are persisted. [Progression rules](../scripts/core/perk_system.gd) · [Gear tiers](../scripts/systems/faction_controller.gd) · [Save validation](../scripts/core/campaign_save.gd)

### Tribal XP and pacing

| Rule | Current value |
| --- | --- |
| Start and cap | Level 1, 0 XP, 0 Skill Points. Level 12 caps progression and clears overflow XP. |
| Curve | `80 + 55 × (current level − 1)` XP to the next level. Total XP from a fresh start to reach levels 2, 3, 4, 5, 6, 7, and 12 is 80, 215, 405, 650, 950, 1,305, and 3,905 respectively. |
| Level reward | One Skill Point and up to 30 HP of healing for the live leader per level. The player gets a level-up log message, popup, and sound. The top HUD and Perks drawer show their progress. |
| Settlement XP | Recruit a wanderer or hire a nomad 20, finish a building 20–60 based on build time, resource drop-off 4, crop harvest 12, crafted gear 15, birth or coming of age 25 each, and gear tier advancement 80. |
| Encounters and diplomacy XP | Ordinary human kill 18, human leader kill 75, ordinary wildlife hunt 20, boss wildlife hunt 75, tame 40, enlightened captive 35, alliance 100, and Arena victories 45–150 by tier. |
| Rival progression | Settled rivals earn 55 daily development XP and can earn XP from their own actions. They auto-spend points using personality priorities. Nomadic Cavemen are excluded from faction XP awards. |

The opening’s three recruits supply 60 of the first 80 XP. Every qualifying generic resource drop-off earns the same 4 XP. The live award function accepts a reason string and currently gives no per-source breakdown in the HUD. Measure the time and source mix to Levels 2, 3, 4, and 6 across the guided opening, a settlement-first opening, and a combat-first opening. Capture the same milestones for rivals, including relative power at first contact and after the Peace Buffer. Set pacing targets from that evidence before editing the curve. [XP application](../scripts/core/game_state.gd) · [Rival day changes](../scripts/core/diplomacy_conquest_rules.gd) · [Worker XP sources](../scripts/entities/unit_ai_routines.gd)

### Perks and building gates

Each perk rank costs one point. A normal campaign earns 11 points against 29 purchasable ranks. Perks marked Level 1 first become affordable at Level 2. Each listed prerequisite needs rank 1. [Perk definitions and lock logic](../scripts/core/perk_system.gd)

| Branch | Perk | Minimum level | Ranks | Prerequisite |
| --- | --- | ---: | ---: | --- |
| Masonry | Master Builders | 1 | 3 | — |
| Masonry | Stone-Bound Foundations | 2 | 3 | Master Builders |
| Masonry | Great Lodges & Hearthcraft | 3 | 2 | Master Builders |
| Masonry | Masterwork Defences | 4 | 2 | Stone-Bound Foundations |
| Might | Primal Vigor | 1 | 3 | — |
| Might | Warlord’s Edge | 2 | 3 | Primal Vigor |
| Might | Swift Stride & Harvest Hands | 3 | 2 | Primal Vigor |
| Might | Divine Conduit | 5 | 1 | Warlord’s Edge |
| Kinship | Call of the Hearth | 1 | 3 | — |
| Kinship | Seasoned Bloodlines | 2 | 3 | Call of the Hearth |
| Kinship | Barracks Drillmasters | 2 | 3 | Call of the Hearth |
| Kinship | Battle-Hardened Veterans | 4 | 1 | Barracks Drillmasters |

| Earliest affordable from a fresh campaign | Gates reached by a dedicated path |
| --- | --- |
| Level 2 | Storage Mound and Crop Field through Master Builders. Call of the Hearth is a different opening choice and enables hiring nomads. |
| Level 3 | Healing Shack and Standing-Stone Gate through Foundations, or Animal Pen through Great Lodges, or Tribal Barracks and Blood-Pit Arena through Drillmasters. Each route uses both available points. |
| Level 4 | Lookout Watchtower through Masterwork Defences after Master Builders and Foundations. |
| Level 7 | All eight gated buildings can be unlocked with six points spent on the required perks. Construction materials and time still apply. |

The Barracks and Healing Shack have a nominal Level 2 gate. Their two-point chains make Level 3 the first affordable unlock in a fresh campaign. Review whether farms, healing, herds, and training should compete for early points to this degree, and whether the combat and economy bonuses bundled into Might are pulling players toward the same branch. Prototype a visible next unlock and prerequisite path in both Build and Perks. Compare the existing trade-offs with a design that grants selected settlement basics by level and leaves the perk branches to specialise them. Evaluate the effect on rival auto-spending and load existing v4 and legacy saves before selecting either policy. [Perks drawer](../scripts/ui/drawers/perks_drawer.gd) · [Building rules](../scripts/core/perk_system.gd) · [Save defaults](../scripts/core/campaign_save.gd)

### Individual warrior training

| Rule | Current value |
| --- | --- |
| Barracks | Trainees and eligible idle warriors can train at a constructed Barracks. Training within range grants 4 base XP every 3.5 simulation seconds. Barracks Drillmasters allows idle sparring. |
| Rank gain | Each 20 Training XP advances one of two tracks. Archers fill Ranged first. Other classes fill Melee first, then switch tracks after hitting the first cap. |
| Drillmasters | The three ranks multiply Training XP by 1.5×, 2×, and 2.5× and raise the cap per track from V to VI, VII, and VIII. The multiplier is applied centrally and also affects Arena and combat Training XP. |
| Other sources | Battle-Hardened Veterans awards 2.5 base Training XP at combat attack execution and can auto-equip stockpile gear on assignment. Warband Arena victory supplies 20–85 base Training XP by tier. Seasoned Bloodlines can give eligible recruits starting ranks. |
| Stat effects | Each Melee rank adds 10 base HP before later bonuses and adds 10 percentage points to the melee damage rank multiplier. Each Ranged rank adds 10 percentage points to the ranged damage rank multiplier. |

Check how long each class takes to reach a useful rank through Barracks, battle, and Arena. Pay special attention to Javelineers, whose attack mixes melee and ranged stats while training advances melee first. Check projectile misses under Battle-Hardened Veterans. Training XP is awarded on attack execution, before projectile impact. The shared rank-up message currently says “trained at the Barracks” for any source using that helper. Show both ranks, the next threshold, the current cap, and the actual source of a rank gain in the proposed Inspector and Colony views. [Training routine](../scripts/entities/unit_ai_routines.gd) · [Combat execution](../scripts/entities/unit_combat_ai.gd) · [Rank stat calculation](../scripts/entities/unit_stats.gd) · [Arena rewards](../scripts/core/arena_rules.gd)

## Evaluation after discovery

Carry the following checks into the formal plan after the four interviews. Set map and travel benchmarks from the agreed objectives before evaluating new layouts.

1. **Capture the baseline.** Record the two camera views, empty and mixed squads, and repeatable opening-to-Level-6 checkpoints for the three play styles. Log Tribal XP by source, actual unlock time and resources, and warrior rank gains by class.
2. **Compare the combat layouts.** Prototype the shared HUD and both input layouts. Decide from the guard, retreat, look, inspect, and rally playtests. Keep perk values and combat damage fixed for this comparison.
3. **Compare progression changes.** Use one change at a time for XP pacing, perk and building gates, and warrior training. Verify late-game point budgets, rival threat, tech-tier and equipment gates, and save compatibility. [Levelling verifier](../scripts/tools/verify_perks_leveling.gd) · [Save verifier](../scripts/tools/verify_campaign_save.gd) · [Equipment verifier](../scripts/tools/verify_equipment_system.gd) · [Arena verifier](../scripts/tools/verify_arena_trials.gd)

The current baseline was checked with the documented Godot 4.3 Forward+ launcher at 1280×720. Campaign UI with `--large-ui` passed with a clean log. Perks and Leveling passed twice. The first run logged eight native null-material errors, and the repeat was clean. Neither run measures campaign XP pacing. [PowerShell verification commands](ROADMAP.md#verification-gate-commands-windows-powershell)
