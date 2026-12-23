# Christ Fallow — Complete In-Game Names Catalogue (Categorized)

> **Source snapshot:** `overhaul` at `cb8eb45`. Every player-facing name currently authored across [game_data.gd](../../../scripts/core/game_data.gd), [faction_registry.gd](../../../scripts/core/faction_registry.gd), [generations_system.gd](../../../scripts/core/generations_system.gd), [unit_look.gd](../../../scripts/entities/unit_look.gd), [perk_system.gd](../../../scripts/core/perk_system.gd), [arena_rules.gd](../../../scripts/core/arena_rules.gd), [festival_system.gd](../../../scripts/core/festival_system.gd), [shrine_rules.gd](../../../scripts/core/shrine_rules.gd), [regional_wildlife_catalog.gd](../../../scripts/core/regional_wildlife_catalog.gd), and cave scripts.

---

## 1. Races / Lineages (8)

| Enum Key | Full In-Game Name | Short Name | Playable? | Native Region | Current Identity |
|---|---|---|---|---|---|
| `GOLIATH` | **Tall Folk (Goliath)** | Goliath | Yes | Embercrest Badlands | Towering heavy-boned melee giants |
| `SWIFT_KIN` | **Small Folk (Swift-Kin)** | Swift-Kin | Yes | Reedwater Shore | Nimble, fast-sprinting, quick-breeding scouts |
| `STALKER` | **Lean Folk (Stalker)** | Stalker | Yes | Sunbough Forest | Tall, sinewy bow & hunting trackers |
| `CRAG_BORN` | **Hardy Folk (Crag-Born)** | Crag-Born | Yes | Earthroot Highlands | Broad-shouldered stone-workers & builders |
| `ASH_WALKER` | **Ash-Born (Ember-Kin)** | Ash-Born | Yes | Splitstone Canyon | Wiry pale-ash highland mystics; blade & bow |
| `FEN_TIDAL` | **Fen-Tidal (Mire-Folk)** | Fen-Tidal | Yes | Siltfen Marsh | Agile fin-crested marsh & river foragers |
| `PEAKSMEN` | **Peaksmen** | Peaksmen | Yes | Crown Peaks | Cold-hardy high-pass hunters |
| `CAVEMAN` | **Feral Caveman (Cave-Kin)** | Cave-Kin | No | Caves / Nomads | Un-enlightened hunched bone-cave marauders |

---

## 2. Tribes, Factions, Leaders & Titles

### Player Defaults (Create Your Chieftain)
- **Default Chieftain Name:** `Enoch` · **Leader Title:** `Chieftain` (`◆`)
- **Default Tribe Name:** `Fallow Chosen`
- **Start Buttons:** `Awaken at the Waking Hollow` · `Awaken in the Valley`

### Preset Factions & Rivals
| ID | Tribe / Faction Name | Leader Name | Leader Title | Personality | Lineage | Specialty |
|---|---|---|---|---|---|---|
| `1` | **Crag-Goliaths** | Brog the Mountain | `▲ Mountain Warlord` | Warlord | Goliath | Spearman |
| `2` | **Sun-Stalkers** | Syra Dawn-Eye | `☀ Dawn Seer` | Zealot | Stalker | Archer |
| `3` | **Swift-Fang Clan** | Skrit Quick-Blade | `✦ Fang Chief` | Opportunist | Swift-Kin | Knife-Raider |
| `4` | **Earth-Root Tribe** | Thoran Stone-Hand | `⬟ Earth Warden` | Guardian | Crag-Born | Spearman |
| `5` | **Nomadic Cavemen** | Feral Pack | — | Feral Raiders | Cave-Kin | Club Brute |
| `6` | **The Outcast Rebels** | Rebel Outcast | `◇ Outcast Chief` | Rebel Defector | Crag-Born | Spearman |
| `-5` | **Nomadic Raiders!** *(alert)* | — | — | Temporary Warband | Regional / Mixed | Mixed |

### Emergent Dynamic Factions (`FactionRegistry`)
- **Emergent Tribe Names (12):** `Ashen Ridge Kin`, `Flintbrook Clan`, `Redstone Walkers`, `Sunken Hearth Tribe`, `Mammothbone Folk`, `Highcrag Freeholds`, `Reedwater Band`, `Obsidian Steppe Kin`, `Stormhollow Clan`, `Cindervale Tribe`, `Basalt Wardens`, `Mosscliff Gatherers`
- **Emergent Leader Names (10):** `Kaelen`, `Tora`, `Merek`, `Sora`, `Bram`, `Nessa`, `Orin`, `Vela`, `Durn`, `Hala` *(Title: `Founder`)*
- **Emergent Personality Labels:** `Settler Guardians`, `Ruin Rebuilders`, `Pilgrim Seekers`, `Ambitious Claimants`

---

## 3. Named Characters, Special Foes & Villager Name Pools

### Named Cave NPCs & Special Archetypes
- **The Waking Hollow:** `Brok` (captive companion), `Bone-Tooth` (`Alpha of the Hollow`), `Fallen Hunter` (corpse/cache)
- **Hollow Jaw Bone Cave:** `Deeproot Listener`, `Gloomcap Tender`, `Gloomcap Child`
- **Special Raider / Enemy Names:** `Flintmask Scout`, `Cave Raider`, `Nomad Raider`
- **Trial Arena Named Opponents:** `Bone-Cave Brute`, `Flintmask Scout`, `Goliath Grand Champion`, `Sun-Stalker Elite`, `Ash-Walker Elite`

### Generated Villager Name Pools
- **Male First Names (16):** `Abel`, `Kael`, `Toren`, `Milo`, `Jorah`, `Bram`, `Oren`, `Dagan`, `Soren`, `Ronan`, `Caleb`, `Garr`, `Varn`, `Lukas`, `Halen`, `Tarn`
- **Female First Names (16):** `Mara`, `Lyra`, `Sela`, `Nora`, `Talia`, `Bryn`, `Kira`, `Elowen`, `Veya`, `Rhea`, `Yara`, `Hana`, `Orla`, `Mina`, `Sora`, `Daria`
- **Caveman Names (8):** `Grug`, `Ugg`, `Bork`, `Krag`, `Zug`, `Thok`, `Morg`, `Ruk`

---

## 4. Roles, Warrior Classes, Orders & Social Terms

- **Unit Roles (9):** `Forager`, `Hunter`, `Woodcutter`, `Stoneknapper`, `Builder/Crafter`, `Shaman`, `Barracks Trainee`, `Warrior`, `Farmer`
- **Warrior Classes (6):** `Spearman`, `Knife-Raider`, `Archer`, `Club Brute`, `Javelineer`, `Slinger` *(+ Squad filter `Riders`, Leader class `Tribal Warchief`)*
- **Squad Orders (5):** `Follow Me`, `Hold Position`, `Charge!`, `Retreat to Camp`, `Guard Base`
- **Life Stages (3):** `Child`, `Adult`, `Elder`
- **Social Tiers (6):** `Stranger`, `Acquaintance`, `Friend`, `Close Friend`, `Partner`, `Rival`
- **Diplomatic States (4):** `Neutral`, `Allied`, `At War`, `Tributary`

---

## 5. Character Creator, Attire & Outfit Names

- **Body Presets (4):** `Broad (M)`, `Cropped (M)`, `Braided (F)`, `Twin Knots (F)`
- **Voices (3):** `Voice A`, `Voice B`, `Voice C`
- **Skin Tones (5):** `Pale`, `Light`, `Natural`, `Deep`, `Dark`
- **Face Paints (5):** `Bare`, `Ochre Mask`, `Ash Brow`, `Charcoal Jaw`, `Clay Split`
- **Tribal Starter Attires (3):** `Hearth Ochre`, `Ash Grey`, `Moss Wrap`
- **Curated Regional Outfits (10 internal/display IDs):** `cinder_veil`, `deep_delve`, `ember_brand`, `foam_line`, `frost_mane`, `magma_scar`, `thorn_weave`, `tidecaller`, `deeproot`, `gloomcap`
- **Regional Outfit Kits (32 kit IDs):**
  - *Baseline (Home):* `river_clay`, `meadow_hide`, `split_antler`, `hearth_weave`
  - *Crag-Born:* `flint_clasp`, `fleece_wrap`, `ochre_seam`, `stone_beads`
  - *Goliath:* `obsidian_cord`, `red_hide`, `tusk_toggle`, `ash_dust`
  - *Swift-Kin:* `rush_weave`, `shell_cord`, `mud_stripe`, `net_stitch`
  - *Stalker:* `barkwrap`, `leaf_fringe`, `sun_ochre`, `feather_stitch`
  - *Ash-Walker:* `ochre_lines`, `chert_flakes`, `rim_cloak`, `ember_beads`
  - *Fen-Tidal:* `reed_cloak`, `shell_scale`, `bog_hide`, `silt_paint`
  - *Peaksmen / Caveman:* `grey_pelt`, `bone_toggles`, `wind_wrap`, `white_stitch`

---

## 6. Buildings (19)

| Unlock Lv | Key | Current Display Name |
|---|---|---|
| 1 | `CAMPFIRE` | **Tribal Campfire** |
| 1 | `SLEEPING_HUT` | **Sleeping Hut** |
| 1 | `FORAGER_LODGE` | **Forager & Hunter Lodge** |
| 1 | `STORAGE_PIT` | **Storage Mound** |
| 1 | `WEAPON_BENCH` | **Weapon Bench** |
| 1 | `CRAFTING_PIT` | **Crafting Pit** |
| 1 | `PALISADE_WALL` | **Palisade** |
| 1 | `SHAMAN_SHACK` | **Healing Shack** |
| 2 | `CROP_FIELD` | **Crop Field** |
| 2 | `RIVER_FISH_WEIR` | **River Fish Weir** |
| 3 | `SACRED_TOTEM` | **Sacred Totem** |
| 4 | `WEAPON_RACK` | **Gear Rack** |
| 5 | `BARRACKS` | **Training Hall** |
| 5 | `ANIMAL_PEN` | **Animal Pen** |
| 5 | `OUTPOST` | **Outpost** |
| 6 | `WATCHTOWER` | **Watchtower** |
| 7 | `STANDING_STONE_GATE` | **Stone Gate** |
| 8 | `ARENA_PIT` | **Trial Arena** |
| 13 | `SKY_ROOST` | **Sky Roost** |

---

## 7. Weapons, Armor & Equipment (6 Slots)

- **Gear Tech Tiers (3):**
  - `Tier I: Crude Wood & River Stone`
  - `Tier II: Knapped Flint & Cured Hide`
  - `Tier III: Obsidian Edge & Carved Bone`
- **Weapons (12):** `Fists`, `Wooden Club`, `Chieftain Great-Spear`, `Stone Spear`, `Flint Dirk Pair` *(recipe: `Flint Knife / Dirk`)*, `Hunting Bow`, `Bone War-Club`, `Deep Shiv`, `Gloom Club`, `Barbed Javelin`, `Rawhide Sling`, `Obsidian Cleaver`
- **Chest Armor (5):** `Unarmored`, `Cured Hide Tunic`, `Bone & Hide Guard`, `Trophy Pelt Mantle`, `Obsidian Bone Plate`
- **Off-hand (5):** `None`, `Cave Torch (loaned)`, `Wood Shield`, `Hide Buckler`, `Bone Shield`
- **Helmet (4):** `None`, `Hide Hood`, `Bone Helm`, `Obsidian Helm`
- **Legs (4):** `None`, `Hide Leggings`, `Bone Greaves`, `Obsidian Greaves`
- **Foot Wraps (4):** `None`, `Hide Wraps`, `Pelt Boots`, `Ridge Striders`

---

## 8. Resources

- **Core Stockpile (7):** `Food`, `Wood`, `Stone`, `Flint`, `Hide`, `Bone`, `Faith` *(currently hidden/deferred via `FAITH_ENABLED = false`)*
- **Regional Signature Resources (8):** `River Clay` *(home)*, `Heartwood` *(forest)*, `Fish and Reeds` *(shore)*, `Highland Stone` *(ridge)*, `Obsidian` *(badlands)*, `Red Ochre` *(canyon)*, `Chert` *(peaks)*, `Bog Iron` *(marsh)*
- **Waking Hollow Pickups (3):** `Cave forage`, `Flint nodule`, `Deadwood`

---

## 9. Patron Gods & Tenets *(Currently Deferred — `FAITH_ENABLED = false`)*

### Patron Gods (5 + Unawakened)
| Key | Name | Title | Blessing Name |
|---|---|---|---|
| `NONE` | **Unawakened Spirit** | No Patron Deity | Leader's Rally |
| `SOL_KAR` | **Sol-Kar** | Sun & Hearth God | Solar Radiance |
| `GAIA_MAR` | **Gaia-Mar** | Earth & Fallow Mother | Fallow Renewal |
| `FEN_ROR` | **Fen-Ror** | Beast & Hunt Spirit | Pack Frenzy |
| `VALK_TOR` | **Valk-Tor** | Storm & Sky God | Sky-Bolt Strike |
| `KRAG_UL` | **Krag-Ul** | Ancestor & Stone Spirit | Stone Bulwark |

### Tenets (6 — 3 Opposing Pairs)
- `Peaceful Offering` ↔ `Blood Sacrifice`
- `Kinship of Tribes` ↔ `Sacred Conquest`
- `Ancestral Stone` ↔ `Wild Harmony`

---

## 10. Perks, Events, Festivals, Seasons & Weather

- **Perk Branches (3):** `Masonry & Settlement`, `Chieftain & Lineage Might`, `Kinship & Warband Mastery`
- **Perks (13):**
  - *Masonry:* `Master Builders`, `Stone-Bound Foundations`, `Great Lodges & Hearthcraft`, `Masterwork Defences`
  - *Might:* `Primal Vigor`, `Warlord's Edge`, `Swift Stride & Harvest Hands`, `Divine Conduit`
  - *Kinship:* `Call of the Hearth`, `Seasoned Bloodlines`, `Barracks Drillmasters`, `Battle-Hardened Veterans`, `Warrior Lords`
- **Trial Arena Bout Tiers (5):** `Beasts of the Scrub`, `Bone-Cave Raiders`, `Apex Megafauna`, `Rival Grand Champions`, `Titan of the Valley`
- **Shrine Events (4):** `Beast Onslaught`, `Apex Hunt`, `Raid Waves`, `Hold the Ritual` *(at `Bone Shrine` or `Ritual Site`)*
- **Annual Festivals (3):**
  - Day 4: `Gathering of the Bones` *(buff: `Ancestor Favor`)*
  - Day 12: `Harvest Festival` *(buff: `Abundant Feast`)*
  - Day 16: `Winter Mass` *(buff: `Solstice Warmth`)*
- **Seasons (4):** `Spring`, `Summer`, `Autumn`, `Winter`
- **Weather (4):** `Clear`, `Overcast`, `Rain`, `Storm`

---

## 11. Wildlife & Creatures

### Core Overworld Wildlife, Mounts & Bosses (25)
- **Standard & Mountable Fauna (13):** `Stag / Deer`, `Tusked Boar`, `Slateback Boar`, `Reedjaw`, `Dire Wolf`, `Sabertooth Tiger`, `Woolly Mammoth`, `Winter Mammoth Alpha`, `Woolly Rhinoceros`, `Triceratops`, `Azhdarchid Pterosaur`, `Teratorn`, `Giant Cave Bear`
- **Regional Apexes (8):** `Crowned Stag` *(home)*, `Shadow Stalker` *(forest)*, `Mire Leviathan` *(shore)*, `Iron Aurochs` *(ridge)*, `Embercrest Velociraptor` *(badlands)*, `Ochre Terrorbird` *(canyon)*, `Frost Megacerops` *(peaks)*, `Bog Snapper` *(marsh)*
- **Special Territorial / Arena Bosses (2):** `Glassfin` *(Siltfen Marsh)*, `Sandjaw Tyrannosaurus` *(Trial Arena Tier 5)*
- **Cave Fauna (11 named entries):**
  - *Waking Hollow:* `Hyena Whelp`, `Gallery Hyena`
  - *Hollow Jaw:* `Blind Cave Salamander`, `Giant Cave Bat`, `Cave Lion Alpha`, `Den Hyena`, `Cave Bear Alpha`, `Passage Hyena`, `Bone Hall Hyena`, `Bank Hyena`, `Den Scavenger`

### Regional Wildlife Catalogue (All 160 Promoted Regional Species)

| Region | Skittish Prey | Passive Grazers | Territorial Predators | Ambient Fauna |
|---|---|---|---|---|
| **Awakening Valley** (20) | Wapiti Elk, Western Horse, Stockoceros, Dryosaurus, Hypsilophodon, Orodromeus, Struthiomimus | Maiasaura, Ground Sloth, Glyptotherium, Psittacosaurus | Red Fox | Barn Owl, Grey Partridge, Valley Hare, Giant Hare, Giant Marmot, Hedgehog, Harvest Mouse, Grass Snake |
| **Sunbough Forest** (20) | Roe Deer, Heterodontosaurus, Sinosauropteryx | Sivatherium, Chalicotherium, Forest Mastodon, Fernback Brachiosaurus, Mossplate Stegosaurus, Gigantopithecus | Brown Bear, Forest Lynx, Bear-Dog, Forest Allosaurus | Forest Badger, Pine Marten, Red Squirrel, Canopy Monkey, Microraptor, Tawny Owl, Wild Turkey |
| **Reedwater Shore** (20) | Oryctodromeus, Anzu | Reedbank Parasaurolophus, Scelidosaurus, Giant Beaver, Stupendemys | Baryonyx, Champsosaurus | River Otter, Painted Turtle, Kingfisher, Shore Loon, Crested Grebe, Osprey, Archaeopteryx, Pterodaustro, Rhamphorhynchus, Lake Sturgeon, Northern Pike, Knightia |
| **Earthroot Highlands** (20) | Irish Elk, Steppe Saiga, Highland Zebra, Highland Mouflon | Steppe Bison, Wild Yak, Toxodon, Titanohyrax, Iguanodon, Pachycephalosaurus, Ankylosaurus, Styracosaurus, Paraceratherium, Highland Diplodocus | Scimitar Cat, Albertosaurus, Corsac Fox | Highland Kestrel, Great Bustard, Ground Squirrel |
| **Splitstone Canyon** (20) | Canyon Bighorn, Macrauchenia, Coelophysis | Kentrosaurus, Therizinosaurus, Amargasaurus | Canyon Cougar, Cave Hyena, Canyon Jackal, Daeodon, Short-Faced Bear, Dilophosaurus, Acrocanthosaurus, Megalania | Bearded Vulture, Canyon Wren, Ringtail, Rock Hyrax, Leptictidium, Chuckwalla |
| **Crown Peaks** (20) | Siberian Ibex, Himalayan Tahr, Mountain Goat, Broad-Fronted Moose, Leaellynasaura | Helmeted Muskox, Woolly Rhinoceros, Edmontosaurus, Pachyrhinosaurus, Scolosaurus | Snow Leopard, Cave Lion, Mountain Wolverine, Cryolophosaurus, Nanuqsaurus | Golden Eagle, Alpine Chough, Rock Ptarmigan, Giant Pika, Alpine Marmot |
| **Embercrest Badlands** (20) | Badlands Pronghorn, Camelops, Oviraptor | Collared Peccary, Protoceratops, Doedicurus, Uintatherium | Badlands Coyote, Hyaenodon, Inostrancevia, Fasolasuchus, Utahraptor, Ceratosaurus, Carnotaurus | Blackcrown, Roadrunner, Desert Tortoise, Gila Monster, Sidewinder, Horned Lizard |
| **Siltfen Marsh** (20) | Marsh Capybara, Corythosaurus | Ouranosaurus, Moeritherium, Diprotodon, Nigersaurus | Fishing Cat, Austroraptor, Suchomimus, Spinosaurus, Deinosuchus, Titanoboa, Koolasuchus | Beelzebufo, Snapping Turtle, Cottonmouth, Alligator Gar, Great Blue Heron, Roseate Spoonbill, Marsh Shoebill |
