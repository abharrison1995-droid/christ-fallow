# Crown Ridges — Worldbuilding & Map Mechanics Plan

> **Status:** Design locked (read-only planning phase, Dec 2026). Baseline maps and worksheets generated at `cb8eb45` on `overhaul`; packaged for cross-device handoff at `59175f9`.
> **No gameplay code has been changed for this phase yet.**

## Contents of this folder

- `crown_ridges_worldbuilding_atlas.html` — Interactive 6 × 6 km Crown Ridges atlas with toggleable layers and pin / polyline / radius-zone annotation editor (note: browser edits live in `localStorage`; export to JSON to commit/share).
- `crown_ridges_clean_base.{svg,png}` — Clean high-res base map with grid for external sketching.
- `crown_ridges_full_reference.{svg,png}` — Full reference map with authored and seed-3012 runtime layers overlaid.
- `crown_ridges_placeholder_locations.md` — Review worksheet listing all placeholder regions, colonies, outposts, barriers, crossings, 48 landmarks, 5 caves + rooms, 13 roads, 36 shrine candidates, and fixed encounter/nest anchors.
- `in_game_names_catalogue.md` — Categorized inventory of every player-facing name currently in game (lineages, tribes, NPCs, roles/classes, buildings, gear, resources, deferred gods/tenets, perks, events, and all 160 regional + core/boss/cave wildlife species).
- `tools/` — Map generation scripts & survey snapshot (`survey.gd`, `survey.json`, `build_atlas.py`, `render_and_verify.cjs`, plus `.gdignore` so Godot ignores the standalone script).

---

## Locked Design Decisions

### 1. Unsigned Tribespeople in the Wild
- **Discovery cues:** Purely in-world cues visible from afar (no magic map dots). Decoupled long-range beacons driven from camp/hermit records (450–700 m):
  - Thin pale rising smoke for wary/friendly bands; heavier dark bonfire smoke + perimeter poles for hostile bands; subtle thin wisp for hermit shacks; cold ash when empty/abandoned.
  - Distant warm night fireglow beyond the current 90 m point-light cutoff.
  - Close-in roadside breadcrumbs (60–120 m): painted stones, drying racks, tracks, directional camp audio.
- **Five unsigned archetypes:**
  1. **Wild Bands** (existing 48 regional camps, 6 per region).
  2. **Poor Basic Wild Roamers** (solo/pairs off-road actively foraging, hunting, and gathering for themselves).
  3. **Travelling Road Wanderers** (1–3 units moving physically between zones along roads via `TravellingGroups`).
  4. **Wilderness Rescue Encounters** (save an unsigned person being mauled by beasts, bandits, or hostile tribesmen).
  5. **Remote Hermits** (hand-placed shacks in remote spots; require specific deeds/items for custom-authored rewards or recruitment — decided per hermit).
- **Recruitment depth:**
  - **Inspectable specialties / traits** + level display on wild tribespeople.
  - **Context-aware & level-scaled offerings** (better/higher-level recruits cost more; hooks into a planned Enemy/NPC Level Scaling phase that scales HP and damage).
  - **1v1 Champion Duels** inside hostile bands' existing 20–32 m warning ring; winning earns the band's respect / peaceful recruitment.
- **Post-recruitment & captive logistics:**
  - Peaceful recruits **join the player's party** if space allows, or **trek home vulnerably on foot** when dismissed / no room — with a **live map progress marker** so the player can rush to rescue them if assaulted.
  - **Stationary Mammoth-Bone Prison** (camp building built from arched mammoth ribs & tusks, with an **attached side bay harbouring an extra Mammoth mount**) unlocks taking captives post-fight and winning them over.
  - **Mobile Mammoth Cage** (late-game / higher-level mount upgrade on a tamed Mammoth) for far-flung raids.
  - **Physical captive marches:** Conscious captives have **bound hands** and follow on foot; incapacitated captives must be **carried or placed on the back of a mount**. Surviving hostile bandmates or rival tribesmen can **raid/assault the player column** on the way home to free captives.
  - **Shaman Shack (friendlies only):** Upgraded with **visible beds**. Injured friendlies **limp/crawl to a free bed** if able; incapacitated friendlies must be **physically carried** to a bed.

### 2. Inter-Zone Traffic, Mobile Nomadic Bases & Route Ambushes
- **Life-like regional traffic density:** Busy heartland/shore areas with regular neutrals and caravans; contested frontier passes; sparse, atmospheric, hostile-heavy outer wilds.
- **Main vs. Alternate/Bypass roads:**
  - **Main roads:** heavier human traffic (patrols, guarded supply convoys, bandit tolls).
  - **Alternate / bypass roads:** quieter from tribes, higher predator and hostile wild-band ambush risk.
- **On-the-spot road choices:** Pay toll, intimidate (stronger warband), road-barter with neutral caravans, or fight.
- **Physical marches & Mobile Nomadic Bases:**
  - Settled tribes march raids/patrols physically from their home settlements (interceptable en route).
  - **Nomadic Tribes** have their own **mobile camp style that packs up and relocates every few days** (plus solo/duo roaming nomads), marching raids from wherever they are currently camped.
- **Route ambushes:** Rotational chokepoint ambush pockets (fords, passes, Splitstone Mouth, narrows) + reactive ambushes (captive-rescue cutoffs, predator stalking, jumps on solo recruits), telegraphed by fair in-world tells (circling scavengers, flushed bird flocks, staged bait/ashes, ridge lookouts).

### 3. Flying Wildlife Overhead
- **Full 3-tier skies** (reusing existing promoted regional bird/pterosaur GLBs):
  1. **Ambient biome-matched flocks & soarers** with ground shadows, dusk/night owls, weather roosting, and seasonal migrations.
  2. **Diegetic "Sky Radar":** circling scavengers over ambushes, carcasses, tar traps, and downed recruits; flushed flocks rising from moving threats.
  3. **Huntable** with bows/javelins/slings **and aggressive swoop hazards** from large territorial flyers.
- **Wild flyer taming:** Wild Teratorns and Azhdarchids patrol overhead and are tamed by **tracking them back to their cliff nest/roost**.
- **Mid-late game airspace:** Territorial aggressive giant flyers contest outer-region skies when flying on a mount.

### 4. Regional Chiefdoms & Vice-Chieftains
- Each region hosts **multiple Chiefdoms** that dynamically **ally, ignore, or conquer each other** differently every playthrough.
- Each Chiefdom has **1 High Chief** at its capital; secondary settlements each have a named **Vice-Chieftain** who runs day-to-day life and defends that settlement locally.
- Architecture builds on `SettlementRegistry` (`settlement_id` decoupled from `owner_faction_id`) and `ColonySimulation` (extended from 1-to-1 to 1-to-many settlements per faction, lifting `MAX_ACTIVE_SETTLED_FACTIONS`).

### 5. Locations, Campcraft & Sequencing
- **Rename & hook pass first:** Use `crown_ridges_placeholder_locations.md` + `in_game_names_catalogue.md` + annotated atlas to replace placeholder names and assign hooks to all 48 landmarks.
- **Compact playable interiors** for the 3 unused cave mouths: `Hollow Bark Cave` (Sunbough Forest), `Stonehand Cave` (Earthroot Highlands), and `High Throat Bone Cave` (Crown Peaks).
- **Expedition campcraft & cold hazard:** Portable travel campfires/bivouacs, player-built trail cairns, and Crown Peaks cold exposure.
- **Late phase (after renames & worldbuilding):** Unique **Apex Trophy gear & camp monuments**, expanded **160-species regional fauna pockets**, and the **Explorer's / Hunter's Discovery Ledger**.
