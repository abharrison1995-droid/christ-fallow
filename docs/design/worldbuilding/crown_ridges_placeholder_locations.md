# Crown Ridges — Placeholder Names & Locations Review Worksheet

> **Source snapshot:** `overhaul` at `cb8eb45` · Authored geography from [crown_ridges.tres](../../../data/world/crown_ridges.tres), [world_layout.gd](../../../scripts/core/world_layout.gd), [world_placement.gd](../../../scripts/core/world_placement.gd), and [world_sites.gd](../../../scripts/systems/world_sites.gd).
>
> **Map coordinates:** 6,000 × 6,000 m (`X: -3000..+3000`, `Z: -3000..+3000`), north up (decreasing Z = north).
> **Progression rings** (centered on Awakening Area `(110, -90)`): **Home** `≤ 1,000 m` · **Middle** `1,000–2,300 m` · **Outer** `> 2,300 m`.

---

## 1. World & Regions (8)

- **World Name:** `Crown Ridges` (`id: crown_ridges`)
- **Awakening Area:** `Rect2(-190, -390, 600, 600)` (centered at `110, -90`)

| # | ID | Current Name | Biome | Center (X, Z) | Signature Resource | Native Wild Lineage | Rename / Worldbuilding Notes |
|---|---|---|---|---|---|---|---|
| 1 | `home` | **Awakening Valley** | `valley` | `(110, -90)` | River Clay | Player lineage (baseline kits) | |
| 2 | `forest` | **Sunbough Forest** | `forest` | `(-1610, -590)` | Heartwood | Stalker | |
| 3 | `shore` | **Reedwater Shore** | `shore` | `(1840, 280)` | Fish and Reeds | Swift-Kin | |
| 4 | `ridge` | **Earthroot Highlands** | `highlands` | `(320, -2730)` | Flint and Stone | Crag-Born | |
| 5 | `badlands` | **Embercrest Badlands** | `volcanic` | `(-610, 2510)` | Obsidian | Goliath | |
| 6 | `canyon` | **Splitstone Canyon** | `canyon` | `(950, 1480)` | Red Ochre | Ash-Walker | |
| 7 | `peaks` | **Crown Peaks** | `mountain` | `(-1100, -1530)` | Chert | Peaksmen | |
| 8 | `marsh` | **Siltfen Marsh** | `marsh` | `(1770, 1175)` | Bog Iron | Fen-Tidal | |

---

## 2. Current Authored Settlements / Colonies (5)

| # | ID | Current Name | Faction | Region | Ring | Location (X, Z) | Rename / Chiefdom Notes |
|---|---|---|---|---|---|---|---|
| 1 | `home` | **Awakening Camp** | `0` (Player anchor) | Awakening Valley | Home | `(110, -90)` | Founding anchor (player may found elsewhere) |
| 2 | `forest` | **Sun-Stalkers** | `2` | Sunbough Forest | Middle | `(-1610, -590)` | |
| 3 | `shore` | **Swift-Fang Clan** | `3` | Reedwater Shore | Middle | `(1840, 280)` | |
| 4 | `ridge` | **Earth-Root Tribe** | `4` | Earthroot Highlands | Outer | `(320, -2730)` | |
| 5 | `badlands` | **Crag-Goliaths** | `1` | Embercrest Badlands | Outer | `(-610, 2510)` | |

> [!NOTE]
> `canyon`, `peaks`, and `marsh` currently have **no** authored starting colonies (`WILD_REGIONS`), making them prime real estate for new regional Chiefdoms, moving Nomadic Tribe camps, and Hermit Shacks.

---

## 3. Authored Outpost Sites (7)

| # | ID | Current Name | Region | Resource | Location (X, Z) | Rename / Notes |
|---|---|---|---|---|---|---|
| 1 | `forest_outpost` | **heartwood outpost site** | Sunbough Forest | Heartwood | `(-1470, -52)` | |
| 2 | `shore_outpost` | **fish and reeds outpost site** | Reedwater Shore | Fish and Reeds | `(1450, -1035)` | |
| 3 | `ridge_outpost` | **flint and stone outpost site** | Earthroot Highlands | Flint and Stone | `(1066, -1795)` | |
| 4 | `badlands_outpost` | **obsidian outpost site** | Embercrest Badlands | Obsidian | `(-1114, 2095)` | |
| 5 | `canyon_outpost` | **red ochre outpost site** | Splitstone Canyon | Red Ochre | `(774, 1750)` | |
| 6 | `peaks_outpost` | **chert outpost site** | Crown Peaks | Chert | `(-675, -2006)` | |
| 7 | `marsh_outpost` | **bog iron outpost site** | Siltfen Marsh | Bog Iron | `(1759, 779)` | |

---

## 4. Major Geography Barriers & Waterways (6)

| # | ID | Current Name | Kind | Anchor / Span (X, Z) | Dimensions / Notes | Rename / Notes |
|---|---|---|---|---|---|---|
| 1 | `fallow_river` | **Fallow River** | `river` | `(-920, -3000)` → `(-1000, 3000)` | 56 m wide (`half_width 28 m`), 19 m shallows; 7 fords | |
| 2 | `lake` | **Lake Reedwater** | `lake` | Anchor `(1980, 80)` | Large eastern lake in Reedwater Shore | |
| 3 | `crown_wall` | **Crown Escarpment** | `ridge` | `(-1150, -1500)` → `(1700, -1700)` | 164 m wide ridge barrier; 3 passes | |
| 4 | `splitstone_wall` | **Splitstone Gorge** | `canyon` | `(1100, 730)` → `(1640, 1760)` | 146 m wide gorge separating Canyon & Marsh; 1 mouth | |
| 5 | `lava_pool` | **Ashmouth Lava Pool** | `lava` | Anchor `(-485, 2850)` | Volcanic crater pool in Embercrest Badlands | |
| 6 | `lava_run` | **Ashmouth Lava Run** | `lava` | `(-485, 2850)` → `(-345, 3025)` | 48 m wide lava flow south of Ashmouth | |

---

## 5. Authored Crossings & Bottlenecks (11)

| # | ID | Current Name | Barrier | Kind | Location (X, Z) | Radius | Rename / Ambush & Traffic Notes |
|---|---|---|---|---|---|---|---|
| 1 | `ford_01` | **Antler Ford 1** | Fallow River | `ford` (beacon) | `(-232.0, -36.5)` | 50.4 m | Main west crossing from Awakening Valley |
| 2 | `ford_02` | **Antler Ford 2** | Fallow River | `ford` (beacon) | `(-382.2, -673.7)` | 63.1 m | Northern alternate to Sunbough |
| 3 | `ford_03` | **Antler Ford 3** | Fallow River | `ford` (beacon) | `(-263.9, 200.5)` | 63.9 m | Southwest valley crossing |
| 4 | `ford_04` | **Antler Ford 4** | Fallow River | `ford` (beacon) | `(-712.7, 2031.4)` | 81.2 m | Badlands north approach |
| 5 | `ford_05` | **Antler Ford 5** | Fallow River | `ford` (beacon) | `(-792.9, 2301.7)` | 55.4 m | Deep Badlands river ford |
| 6 | `ford_06` | **Antler Ford 6** | Fallow River | `ford` (beacon) | `(-764.6, -2064.6)` | 53.3 m | High Peaks–Highlands rim ford |
| 7 | `ford_07` | **Antler Ford 7** | Fallow River | `ford` (beacon) | `(-305.7, 511.1)` | 52.0 m | Forest–Shore southern bypass ford |
| 8 | `pass_01` | **Crown Pass 1** | Crown Escarpment | `pass` | `(-166.2, -1343.9)` | 110.7 m | Main north pass (Home → Peaks/Highlands) |
| 9 | `pass_02` | **Crown Pass 2** | Crown Escarpment | `pass` | `(772.4, -1667.8)` | 104.2 m | Alternate northeast pass (Home → Highlands) |
| 10 | `pass_03` | **Crown Pass 3** | Crown Escarpment | `pass` | `(1336.9, -1570.2)` | 128.5 m | Eastern rim pass (Highlands ↔ Shore) |
| 11 | `canyon_mouth_01` | **Splitstone Mouth 1** | Splitstone Gorge | `canyon_mouth` | `(1300.9, 1193.7)` | 113.2 m | Gorge bottleneck (Marsh ↔ Canyon) |

---

## 6. All 48 Authored Landmarks (6 per Region)

> **Current mechanical hook key:**
> - **Vista:** reveals 240 m fog-of-war radius within 24 m.
> - **Spring:** heals 6 HP/s within 7 m.
> - **Tar (`effect: tar`):** slows movement to 52% + deals 2.5 DPS within 8 m.
> - **Cache (`obsidian_cache`):** interactive flint/stone/obsidian cache.
> - **Cave:** exterior cave mouth (only `Hollow Jaw Bone Cave` has a playable interior today).
> - **Visual only:** currently no gameplay hook (`stones`, `tree`, `cliff`, `bones`, `falls`, `lake`, `mountain`, `volcano`, `apex`).

### Awakening Valley (`home`)
| # | ID | Current Name | Kind | Sig? | Location (X, Z) | Current Hook | Rename / Proposed Hook |
|---|---|---|---|---|---|---|---|
| 1 | `first_hearth_stones` | **First Hearth Stones** | `stones` | ★ | `(514, -91)` | Visual only | |
| 2 | `valley_crown_vista` | **Valley Crown Vista** | `vista` | — | `(436, -222)` | Fog reveal (240 m) | |
| 3 | `twin_alder_stand` | **Twin Alder Stand** | `tree` | — | `(814, -309)` | Visual only | |
| 4 | `ochre_wall` | **Ochre Wall** | `cliff` | — | `(-743, 178)` | Visual only | |
| 5 | `hearthspring` | **Hearthspring** | `spring` | — | `(-533, 576)` | Heal 6 HP/s | |
| 6 | `fallow_rib_cage` | **Fallow Rib Cage** | `bones` | — | `(-34, -265)` | Visual only | |

### Sunbough Forest (`forest`)
| # | ID | Current Name | Kind | Sig? | Location (X, Z) | Current Hook | Rename / Proposed Hook |
|---|---|---|---|---|---|---|---|
| 7 | `dawnroot` | **Dawnroot** | `tree` | ★ | `(-1520, -351)` | Visual only | |
| 8 | `sunfall_clearing` | **Sunfall Clearing** | `vista` | — | `(-1029, 84)` | Fog reveal (240 m) | |
| 9 | `the_split_trunk` | **The Split Trunk** | `tree` | — | `(-880, -425)` | Visual only | |
| 10 | `amber_steps` | **Amber Steps** | `stones` | — | `(-1473, -859)` | Visual only | |
| 11 | `hollow_bark_cave` | **Hollow Bark Cave** | `cave` | — | `(-1518, 673)` | Cave mouth (exterior only; Faction 5 fallback) | |
| 12 | `deercall_falls` | **Deercall Falls** | `falls` | — | `(-1621, -159)` | Visual only | |

### Reedwater Shore (`shore`)
| # | ID | Current Name | Kind | Sig? | Location (X, Z) | Current Hook | Rename / Proposed Hook |
|---|---|---|---|---|---|---|---|
| 13 | `reed_mirror` | **Reed Mirror** | `lake` | ★ | `(1921, 102)` | Visual only | |
| 14 | `whitehook_bluff` | **Whitehook Bluff** | `cliff` | — | `(1420, 279)` | Visual only | |
| 15 | `netters_stones` | **Netter's Stones** | `stones` | — | `(1726, -399)` | Visual only | |
| 16 | `heron_lookout` | **Heron Lookout** | `vista` | — | `(1606, 587)` | Fog reveal (240 m) | |
| 17 | `driftbone_bank` | **Driftbone Bank** | `bones` | — | `(1562, -885)` | Visual only | |
| 18 | `ripple_spring` | **Ripple Spring** | `spring` | — | `(1694, -229)` | Heal 6 HP/s | |

### Earthroot Highlands (`ridge`)
| # | ID | Current Name | Kind | Sig? | Location (X, Z) | Current Hook | Rename / Proposed Hook |
|---|---|---|---|---|---|---|---|
| 19 | `grand_flint_crown` | **Grand Flint Crown** | `stones` | ★ | `(867, -2382)` | Visual only | |
| 20 | `wind-torn_ledge` | **Wind-Torn Ledge** | `vista` | — | `(785, -2238)` | Fog reveal (240 m) | |
| 21 | `split_cairn` | **Split Cairn** | `stones` | — | `(1332, -1504)` | Visual only | |
| 22 | `clouddrip_falls` | **Clouddrip Falls** | `falls` | — | `(-328, -2247)` | Visual only | |
| 23 | `stonehand_cave` | **Stonehand Cave** | `cave` | — | `(-113, -2681)` | Cave mouth (exterior only) | |
| 24 | `goatback_lookout` | **Goatback Lookout** | `vista` | — | `(112, -2258)` | Fog reveal (240 m) | |

### Embercrest Badlands (`badlands`)
| # | ID | Current Name | Kind | Sig? | Location (X, Z) | Current Hook | Rename / Proposed Hook |
|---|---|---|---|---|---|---|---|
| 25 | `ashmouth_volcano` | **Ashmouth Volcano** | `volcano` | ★ | `(-506, 2645)` | Visual only | |
| 26 | `obsidian_cache` | **Obsidian Cache** | `cache` | — | `(-806, 2020)` | Interactive cache (16 Flint, 1 Stone / obsidian hook) | |
| 27 | `embercrests_lair` | **Embercrest's Lair** | `apex` | — | `(-333, 2813)` | Embercrest Velociraptor lair marker | |
| 28 | `red_glass_knoll` | **Red Glass Knoll** | `cliff` | — | `(-145, 1891)` | Visual only | |
| 29 | `sulphur_wells` | **Sulphur Wells** | `spring` | — | `(-1276, 1756)` | Heal 6 HP/s | |
| 30 | `scorched_rib_field` | **Scorched Rib Field** | `bones` | — | `(-381, 2219)` | Visual only | |

### Splitstone Canyon (`canyon`)
| # | ID | Current Name | Kind | Sig? | Location (X, Z) | Current Hook | Rename / Proposed Hook |
|---|---|---|---|---|---|---|---|
| 31 | `the_splitstone_arch` | **The Splitstone Arch** | `stones` | ★ | `(1116, 1281)` | Visual only | |
| 32 | `hollow_jaw_bone_cave` | **Hollow Jaw Bone Cave** | `cave` | — | `(604, 1972)` | **Playable interior** (Cave Expedition) | |
| 33 | `painted_wall` | **Painted Wall** | `cliff` | — | `(577, 1691)` | Visual only | |
| 34 | `whisper_bend` | **Whisper Bend** | `vista` | — | `(820, 793)` | Fog reveal (240 m) | |
| 35 | `dryfall_basin` | **Dryfall Basin** | `falls` | — | `(190, 984)` | Visual only | |
| 36 | `vultures_perch` | **Vulture's Perch** | `vista` | — | `(226, 1184)` | Fog reveal (240 m) | |

### Crown Peaks (`peaks`)
| # | ID | Current Name | Kind | Sig? | Location (X, Z) | Current Hook | Rename / Proposed Hook |
|---|---|---|---|---|---|---|---|
| 37 | `the_crown_teeth` | **The Crown Teeth** | `mountain` | ★ | `(-1015, -2078)` | Visual only | |
| 38 | `the_watchers_cairn` | **The Watcher's Cairn** | `stones` | — | `(-109, -1709)` | Visual only | |
| 39 | `high_throat_bone_cave` | **High Throat Bone Cave** | `cave` | — | `(-980, -1812)` | Cave mouth (exterior only) | |
| 40 | `sky_ladder` | **Sky Ladder** | `cliff` | — | `(-883, -2118)` | Visual only | |
| 41 | `rime_spring` | **Rime Spring** | `spring` | — | `(-649, -2244)` | Heal 6 HP/s | |
| 42 | `eagles_saddle_vista` | **Eagle's Saddle Vista** | `vista` | — | `(-133, -1446)` | Fog reveal (240 m) | |

### Siltfen Marsh (`marsh`)
| # | ID | Current Name | Kind | Sig? | Location (X, Z) | Current Hook | Rename / Proposed Hook |
|---|---|---|---|---|---|---|---|
| 43 | `black_reed_isle` | **Black Reed Isle** | `tree` | ★ | `(1511, 990)` | Visual only | |
| 44 | `tusk_sink` | **Tusk Sink** | `bones` | — | `(1299, 942)` | Tar hazard (52% speed, 2.5 DPS) | |
| 45 | `the_low_mist` | **The Low Mist** | `vista` | — | `(1568, 713)` | Fog reveal (240 m) | |
| 46 | `peat_window` | **Peat Window** | `cliff` | — | `(1467, 855)` | Visual only | |
| 47 | `warm_mud_spring` | **Warm Mud Spring** | `spring` | — | `(1335, 1148)` | Heal 6 HP/s | |
| 48 | `siltfen_standing_stone` | **Siltfen Standing Stone** | `stones` | — | `(1610, 871)` | Visual only | |

---

## 7. Caves & Interior Room Names

### Exterior Cave Mouths (5 Total)
| # | Current Name | Region | Location (X, Z) | Interior Status | Rename / Plan |
|---|---|---|---|---|---|
| 1 | **The Waking Hollow** | Awakening Valley | Runtime near Camp 0 (Seed 3012 mouth: `105.83, -79.82`, exit: `101.52, -86.45`) | **Playable** (Opening cavern; seals after exit) | |
| 2 | **Hollow Jaw Bone Cave** | Splitstone Canyon | `(604, 1972)` | **Playable** (Expedition dungeon) | |
| 3 | **Hollow Bark Cave** | Sunbough Forest | `(-1518, 673)` | Exterior only *(planned compact interior)* | |
| 4 | **Stonehand Cave** | Earthroot Highlands | `(-113, -2681)` | Exterior only *(planned compact interior)* | |
| 5 | **High Throat Bone Cave** | Crown Peaks | `(-980, -1812)` | Exterior only *(planned compact interior)* | |

### Named Interior Rooms
- **The Waking Hollow (7 main rooms / 17 sectors):** `Mouth Tunnel`, `Waking Hollow`, `Crawl Run`, `Low Lip`, `Nook Entry`, `Whelp Nook`, `Hunter Passage`, `Fallen Hunter`, `Gallery Approach`, `Trial Gallery`, `Chasm South`, `Chasm North`, `Den Approach`, `Bone-Tooth's Den`, `Gate Passage`, `Captive Pen`, `Exit Slope`.
- **Hollow Jaw Bone Cave (21 sectors):** `Threshold`, `Entrance Bend`, `Lower Descent`, `Hall Approach`, `Bone Hall`, `Alcove Passage`, `Deep Dweller Alcove`, `South Bank`, `Squeeze`, `Squeeze Outlet`, `Ford Inlet`, `Ford Pool`, `Ford Outlet`, `Shelf Ascent`, `Raised Shelf`, `Shelf Descent`, `North Bank`, `Alpha Den`, `Shrine Passage`, `Shrine Cavern`, `Return Passage`.

---

## 8. Fixed Encounter Anchors, Nests, Herds & Special Sites

### Regional Apex Lairs (8) + Glassfin
| Region | Current Creature | Location (X, Z) | Home Range | Rename / Notes |
|---|---|---|---|---|
| Awakening Valley | **Crowned Stag** | `(740, 355)` | 65 m | |
| Sunbough Forest | **Shadow Stalker** | `(-1830, -1070)` | 72 m | |
| Reedwater Shore | **Mire Leviathan** | `(1700, -570)` | 56 m | |
| Earthroot Highlands | **Iron Aurochs** | `(530, -2330)` | 68 m | |
| Embercrest Badlands | **Embercrest Velociraptor** | `(-333, 2813)` | 63 m | |
| Splitstone Canyon | **Ochre Terrorbird** | `(615, 1810)` | 78 m | |
| Crown Peaks | **Frost Megacerops** | `(-1350, -1510)` | 62 m | |
| Siltfen Marsh | **Bog Snapper** | `(1488, 1060)` | 47 m | |
| Siltfen Marsh | **Glassfin** | Seeded dry lair ≥120 m from Bog Snapper (`30 m` territory) | 30 m | New in Job 33 |

### Mount Herds & Flyer Nests
| Site Type | Species | Region | Anchor (X, Z) | Notes |
|---|---|---|---|---|
| Triceratops Herd (×3) | **Triceratops** | Embercrest Badlands | `(-385.88, 2105.50)` | |
| Triceratops Herd (×3) | **Triceratops** | Earthroot Highlands | `(672, -2410)` | |
| Flyer Nest #1 | **Azhdarchid Pterosaur** | Crown Peaks | `(-1059.99, -1818.68)` | Rim road near High Throat |
| Flyer Nest #2 | **Azhdarchid Pterosaur** | Crown Peaks | `(-815.06, -2028.97)` | Rim road near Sky Ladder |
| Flyer Nest #3 | **Teratorn** | Splitstone Canyon | `(673.89, 1733.13)` | Rim road near Painted Wall |
| Flyer Nest #4 | **Teratorn** | Splitstone Canyon | `(1241.94, 1263.50)` | Rim road near Splitstone Gorge |

### Job 30 First Route Anchors (Awakening Valley)
- **Exit (`ROUTE_EXIT`):** `(101.52, -86.45)`
- **First Camp (`ROUTE_CAMP`):** `(110.0, -90.0)`
- **Wildlife View (`ROUTE_WILDLIFE_VIEW`):** `(119.0, -68.0)` · **Camp Boar Meadow (`ROUTE_MEADOW`):** `(126.0, -61.0)` (7 m reach)
- **East Raider Lane (`ROUTE_RAIDER_LANE`):** `(141.0, -84.0)`

### Authored Seasonal Gathering Deposits (8)
| ID | Current Display Name | Region | Availability | Payout |
|---|---|---|---|---|
| `ember_berries` | **Ember Berries** | Embercrest Badlands | Autumn | Food |
| `frostcap` | **Frostcap** | Crown Peaks | Winter | Food |
| `fairy_ring` | **Fairy Ring** | Sunbough Forest | Spring | Food |
| `fly_agaric` | **Fly Agaric** | Sunbough Forest | Autumn | Decorative / none |
| `landmark_flint_outcrop` | **Flint Outcrop** | Earthroot Highlands | Year-round | Flint |
| `clay_pit` | **Clay Pit** | Siltfen Marsh | Year-round | River Clay |
| `ochre_seam` | **Ochre Seam** | Splitstone Canyon | Year-round | Red Ochre |
| `salt_pan` | **Salt Pan** | Reedwater Shore | Year-round | Stone |

---

## 9. Authored Roads (13) & Shrine Candidates (36)

### Authored Roads (13)
| # | Route ID | Kind | Connects | Route POIs | Rename / Traffic & Ambush Role |
|---|---|---|---|---|---|
| 1 | `home_forest_main` | `main` | Awakening Valley ↔ Sunbough Forest | 5 | |
| 2 | `home_forest_alternate` | `alternate` | Awakening Valley ↔ Sunbough Forest | 0 | |
| 3 | `home_shore_main` | `main` | Awakening Valley ↔ Reedwater Shore | 5 | |
| 4 | `home_shore_alternate` | `alternate` | Awakening Valley ↔ Reedwater Shore | 0 | |
| 5 | `home_ridge_main` | `main` | Awakening Valley ↔ Earthroot Highlands | 8 | |
| 6 | `home_ridge_alternate` | `alternate` | Awakening Valley ↔ Earthroot Highlands | 0 | |
| 7 | `home_badlands_main` | `main` | Awakening Valley ↔ Embercrest Badlands | 8 | |
| 8 | `home_badlands_alternate` | `alternate` | Awakening Valley ↔ Embercrest Badlands | 0 | |
| 9 | `ridge_shore_rim` | `rim` | Earthroot Highlands ↔ Reedwater Shore | 10 | |
| 10 | `shore_badlands_rim` | `rim` | Reedwater Shore ↔ Embercrest Badlands | 10 | |
| 11 | `badlands_forest_rim` | `rim` | Embercrest Badlands ↔ Sunbough Forest | 10 | |
| 12 | `forest_ridge_rim` | `rim` | Sunbough Forest ↔ Earthroot Highlands | 9 | |
| 13 | `forest_shore_bypass` | `bypass` | Sunbough Forest ↔ Reedwater Shore (south) | 12 | |

### Shrine Candidates (36 Total — 12–16 Active per Seed)
*(Generic IDs only right now; shown in-game as `Bone Shrine` or `Ritual Site`.)*
- **Awakening Valley (2):** `home_shrine_01` bone `(284, 646)`, `home_shrine_02` ritual `(933, -43)`
- **Sunbough Forest (3):** `forest_shrine_01` bone `(-1191, -439)`, `forest_shrine_02` ritual `(-1683, 34)`, `forest_shrine_03` bone `(-1177, -73)`
- **Reedwater Shore (3):** `shore_shrine_01` bone `(1811, -75)`, `shore_shrine_02` ritual `(1863, 649)`, `shore_shrine_03` bone `(1235, -80)`
- **Earthroot Highlands (3):** `ridge_shrine_01` bone `(1098, -2073)`, `ridge_shrine_02` ritual `(1232, -1708)`, `ridge_shrine_03` bone `(270, -2065)`
- **Embercrest Badlands (3):** `badlands_shrine_01` bone `(-915, 2271)`, `badlands_shrine_02` ritual `(-31, 2205)`, `badlands_shrine_03` bone `(-199, 1685)`
- **Splitstone Canyon (6):** `canyon_shrine_01` bone `(-15, 1222)`, `canyon_shrine_02` ritual `(1042, 1469)`, `canyon_shrine_03` bone `(-143, 1452)`, `canyon_shrine_04` ritual `(397, 1824)`, `canyon_shrine_05` bone `(743, 1531)`, `canyon_shrine_06` ritual `(125, 1363)`
- **Crown Peaks (6):** `peaks_shrine_01` bone `(-1259, -1467)`, `peaks_shrine_02` ritual `(-277, -1233)`, `peaks_shrine_03` bone `(-1480, -1425)`, `peaks_shrine_04` ritual `(-1209, -1283)`, `peaks_shrine_05` bone `(-1497, -1195)`, `peaks_shrine_06` ritual `(-1070, -1678)`
- **Siltfen Marsh (6):** `marsh_shrine_01` bone `(1568, 1172)`, `marsh_shrine_02` ritual `(2704, 867)`, `marsh_shrine_03` bone `(2136, 1693)`, `marsh_shrine_04` ritual `(1781, 2144)`, `marsh_shrine_05` bone `(2429, 1777)`, `marsh_shrine_06` ritual `(2222, 1173)`
