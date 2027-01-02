# Round 2 · Source manifest and receipt index

**Read-only object source** — `C:/Users/Typhoon v1/Desktop/christ-fallow-whole-day-q1` at `617daf66d0e872fca05439a53baed5856817b13b`, supplied as the published `little-steve/whole-day-consolidated-handoff`. Dot supplied remote verification. No remote access was attempted. Local git show, log and diff reads used pinned history. Original review `b343e3b97f76c599a167a6d42cc02dcc7e1aee19`, runtime `9237286cbacf901b555dadb74c756a23c5708eda`, overhaul `00523c156bde232e680bf77183fc5a41e8b3348e`. All were present in local history. No access assumed to Big Steve’s refactor. G1R is outside this tree and was not requalified.

**Documents** — AGENTS.md and `docs/reviews/whole_day_20270102/` containing FINAL_HANDOVER.md, FINAL_DISPOSITIONS.md, FINAL_DISPOSITIONS.csv, FINAL_BRANCH_REGISTER.csv, HELPER_RATIONS_JOURNEYS.md and all reports below. Source citations use the handoff tree. Exact tested revisions below come from individual command.txt receipts, expanded against reachable history. A batch head and a tested revision may differ.

**Script review** — scoped diffs and targeted source sections, not a line-by-line audit of the whole game. Paths below omit scripts/ and .gd. Additional verifier entry points appear in the receipt table. An entry point listed from a command does not imply every line of that verifier was read.

```
Q3_FEEDBACK.md, Q4_PEN.md, S1_SMITH_RECOVERY.md, S2_TOOL_RECOVERY.md and P1_RETURN.md command blocks
core/army_upkeep_review
core/campaign_save
core/chieftain_inventory
core/food_forecast_review
core/game_state
core/gathering_rules
core/housing_system
core/hunt_review_coordinator
core/hunt_save_envelope
core/husbandry_review_coordinator
core/modular_pen_review
core/overhaul_navigation
core/party_gear_review
core/personal_party_orders
core/personal_party_review
core/raid_diplomatic_status_review
core/smith_order_review
core/travelling_groups
core/valley_navigation
core/worker_tool_review
entities/player_interaction
systems/faction_controller
tools/capital_civic_eligibility
tools/measure_first_founding_native_route
tools/verify_accessible_return
tools/verify_civic_party_exclusion
tools/verify_consent_input
tools/verify_earthroot_fighting_grounds
tools/verify_earthroot_network_continue
tools/verify_modular_pen_repair
tools/verify_modular_pen_review
tools/verify_pack_receipt_hud
tools/verify_party_blocked_return
tools/verify_raid_route_retry
tools/verify_ration_clarity
tools/verify_smith_station_recovery
tools/verify_tool_depot_recovery
tools/verify_worker_tool_review
ui/drawers/build_drawer
ui/drawers/colony_drawer
ui/drawers/colony_drawer_herds
ui/drawers/party_drawer
ui/drawers/weapon_bench
ui/hud_controller
ui/hud_panels
ui/unit_inspector
ui/world_map_overlay
ui/world_prompts_overlay
```

**QA root** — `C:/Users/Typhoon v1/AppData/Local/Temp/cfo10w30/`. The sandbox TEMP alias did not resolve to the game runner directory. The local user Temp directory did. Reviewed console.log, command.txt, stderr.log size and exit.txt at the case paths below, with selected line inspection and a startup godot.log check. No saves opened. Six cap/ PNG previews were inspected in memory, from s5tools-on03/s5-tool-quote, q4pen-on02/q4-preview-large, q9receipt-on01/q9-pack-first-1280, q6gather-424242-guide03/o4-gather-conflict-Rhea, e4ration-on02/e4-ration-clarity and q7access-on02/q7-map-range. Prefix each case with dayreview-. No new game or graphics run.

## Cumulative register

The registered heads occur in ascending order on the pinned history. Each assertion subtotal was reconciled against selected console footers or PASS lines. The four Q6 route_finished events are counted separately.

|Batch|Report|Registered SHA|Assertions|Routes|
|---|---|---|---:|---:|
|Q1|Q1_MAP.md|`f99d7570fae7e0c8be632cc37b3f4bf65c5f008f`|374|0|
|Q2|Q2_PARTY.md|`47c04578922448b287bd9aefef7a3ab0d0144319`|165|0|
|Q3|Q3_FEEDBACK.md|`a83c739d5b82ffc0bd7fd3b4b9fb57815038ff01`|213|0|
|Q4|Q4_PEN.md|`51c353c3ec486382caa0cc66a609c249691ac39e`|60|0|
|S1|S1_SMITH_RECOVERY.md|`997e37350308ed8933acf8ffb9faadf5204e3297`|129|0|
|S2|S2_TOOL_RECOVERY.md|`cc7d076ba475337827a76c2468026a8a855742e1`|86|0|
|P1|P1_RETURN.md|`75ba90c42a7d5eda17da509f807997389d186337`|128|0|
|P2|P2_CIVIC_ELIGIBILITY.md|`88fa967c6666eacbdb8736295272da7c67bcccd3`|42|0|
|R1|R1_RAID_ROUTES.md|`15fe91c5a771b25e215374a095a671eb21c231e8`|161|0|
|E1|E1_HEARTH_RECOVERY.md|`2b0e1b46d79eb7a7466e00161143b3beed1d974d`|80|0|
|E2|E2_HAUL_APPROACH.md|`bcec720b99003a43c3ca12713aab3dc37346297e`|50|0|
|E3|E3_HEARTH_APPROACH.md|`a50ac653e680530457c4ee2f2959d2ffdbb1b4a1`|53|0|
|M1|M1_PEN_CLEARANCE.md|`6f5e244eab68afe64cc04db6f3110360c30bfa27`|56|0|
|M2|M2_BUSY_PEN.md|`7b60a81b02bd7b982feff3a5eaa37f2382b8b19b`|47|0|
|S3|S3_PEN_REPAIR.md|`32062113f9afe27337b75574d6b6c31745ddb44e`|110|0|
|S4|S4_CRAFT_QUOTES.md|`2024fe09a0e4a7d8f23320f493f5a8fd9c26644d`|89|0|
|Q5|Q5_PARTY_ROSTER.md|`bbaa6891ec9160f7940675b90f106389448f0e38`|140|0|
|Q6|Q6_GATHER_CONFLICT.md|`1fb030e042eaa45bc3fc555d30879a1acc37a93e`|0|4|
|E4|E4_RATION_CLARITY.md|`343d31ba4cb688818b8b7b17d23909f6d0023240`|63|0|
|Q7|Q7_ACCESSIBLE_RETURN.md|`a3ed1ad3fa0183972b039b08d98c1c50bc66f137`|83|0|
|Q8|Q8_CONSENT_INPUT.md|`b7746ce2406c49c3c64a93bc4242ee5ee2f96757`|28|0|
|H1|H1_NATIVE_JOURNEYS.md|`e813c819331fe55e807e666d5c255854dfd8b69d`|58|0|
|R2|R2_RAID_STATUS.md|`61b258fda3fed36238fb870e1140ba52ebc71b34`|72|0|
|S5|S5_TOOL_SERVICE_CLARITY.md|`752ac7b9bc01ec89c744783cd5df9b96237b4f7b`|50|0|
|Q9|Q9_PACK_RECEIPTS.md|`9237286cbacf901b555dadb74c756a23c5708eda`|79|0|

## Selected receipts

All 83 console SHA-256 values match their report. Command evidence is marked **hash** when the command file hash appears in the batch report, **text** for matching whitespace-normalized Q1 text, **local** where the published command block was unusable. Hashes below are local command.txt hashes. Source paths in command options are replaced by FIXTURE. Refer to the individual command for its actual disposable input. Switches are game and verifier arguments after the output directory, not a command to rerun. All selected runs recorded dirty=0, exit 0 and empty stderr. The audit does not authenticate external publication or the contents of saved worlds.

### Q1 · Q1_MAP.md

- **dayreview-q1-opening02** · 253 · text · `res://scripts/tools/verify_first_liberation.gd`  
  Tested `98635552438602e2c8eb4c611443fc9ef2af3199`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --army-upkeep-review --opening-shield-lesson-review --opening-transition-review --opening-contextual-lessons-review --opening-wayfinding-review --normal-roster --whole-day-interaction-review`  
  Command SHA-256 `7C9B6FD176FF07D56FBC425F9EC049C6CAAD8E89DF6B1409CE0F69B703212027`
- **dayreview-q1map-off02** · 58 · text · `res://scripts/tools/verify_settlement_map_hover.gd`  
  Tested `98635552438602e2c8eb4c611443fc9ef2af3199`  
  Options `--opening-wayfinding-review --large-ui`  
  Command SHA-256 `9F3299C58C277F8FF1953807BB5FF4B893B04A744F88472142B75AB14CBEA857`
- **dayreview-q1map-on02** · 63 · text · `res://scripts/tools/verify_settlement_map_hover.gd`  
  Tested `98635552438602e2c8eb4c611443fc9ef2af3199`  
  Options `--whole-day-interaction-review --opening-wayfinding-review --large-ui`  
  Command SHA-256 `CCB51EB75541D38578A67C5A2C17AAA96361E4EB15A9640873B0F8AAECE31EA5`

### Q2 · Q2_PARTY.md

- **dayreview-q2party-default03** · 58 · local · `res://scripts/tools/verify_personal_party_orders.gd`  
  Tested `984b77847468312868ea0bbc8895d258d8ae5ef1`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --army-upkeep-review --opening-shield-lesson-review --opening-transition-review --opening-contextual-lessons-review --opening-wayfinding-review --personal-party-roster-review --named-party-companions-review --personal-party-orders-review --household-homes --whole-day-interaction-review`  
  Command SHA-256 `A5EAD820C2FD36E4779B48E1D95AA0E2152859FD1EF2A9B4D95F3E4DA0441207`
- **dayreview-q2party-off03** · 49 · local · `res://scripts/tools/verify_personal_party_orders.gd`  
  Tested `984b77847468312868ea0bbc8895d258d8ae5ef1`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --army-upkeep-review --opening-shield-lesson-review --opening-transition-review --opening-contextual-lessons-review --opening-wayfinding-review --personal-party-roster-review --named-party-companions-review --personal-party-orders-review --household-homes --normal-roster`  
  Command SHA-256 `1AA98E74B3C6FBA729A4402EEA682EFBE88FFDE7FD4999DC0761A59D2F263BA6`
- **dayreview-q2party-on03** · 58 · local · `res://scripts/tools/verify_personal_party_orders.gd`  
  Tested `984b77847468312868ea0bbc8895d258d8ae5ef1`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --army-upkeep-review --opening-shield-lesson-review --opening-transition-review --opening-contextual-lessons-review --opening-wayfinding-review --personal-party-roster-review --named-party-companions-review --personal-party-orders-review --household-homes --normal-roster --whole-day-interaction-review`  
  Command SHA-256 `6C48B3F241C2E84015A91D238A9ED9D04838E99D31C7472301036B01E12263DC`

### Q3 · Q3_FEEDBACK.md

- **dayreview-q3map-off01** · 58 · local · `res://scripts/tools/verify_settlement_map_hover.gd`  
  Tested `6fbdfe832b43ccd008586e14e4128fdc4702dbc3`  
  Options `--opening-wayfinding-review --large-ui`  
  Command SHA-256 `BA4699B1409904AE9B18EEE9E5E5E2D1E0A8646E07794D67948A384DB8ECB56C`
- **dayreview-q3map-on01** · 65 · local · `res://scripts/tools/verify_settlement_map_hover.gd`  
  Tested `6fbdfe832b43ccd008586e14e4128fdc4702dbc3`  
  Options `--whole-day-interaction-review --opening-wayfinding-review --large-ui`  
  Command SHA-256 `E0527BEC9DF2E7DC44BA3C2100D62ACDC632E78248AB7C7310FB0744BAD23047`
- **dayreview-q3pack-off01** · 44 · local · `res://scripts/tools/verify_physical_inventory_review.gd`  
  Tested `6fbdfe832b43ccd008586e14e4128fdc4702dbc3`  
  Options `--physical-inventory-review`  
  Command SHA-256 `89C0A9156F947FB68892BBCF6B5FA882A291BD2B9541418C2C923DC066581D5A`
- **dayreview-q3pack-on01** · 46 · local · `res://scripts/tools/verify_physical_inventory_review.gd`  
  Tested `6fbdfe832b43ccd008586e14e4128fdc4702dbc3`  
  Options `--physical-inventory-review --whole-day-interaction-review`  
  Command SHA-256 `2D973DE80730C10D49D2B126B220D8A4C9BEADC581A73292360BC1A81DC1A471`

### Q4 · Q4_PEN.md

- **dayreview-q4pen-off02** · 24 · local · `res://scripts/tools/verify_modular_pen_expansion.gd`  
  Tested `385c38b9a1460c1ae3ff3b126e51d9bcb2e8c39b`  
  Options `--modular-pen-review --normal-roster`  
  Command SHA-256 `7E7B32D1D4731F3D0BC9E3C3E21C904FA6900AAFE6E985558058116028DC5695`
- **dayreview-q4pen-on02** · 36 · local · `res://scripts/tools/verify_modular_pen_expansion.gd`  
  Tested `385c38b9a1460c1ae3ff3b126e51d9bcb2e8c39b`  
  Options `--modular-pen-review --normal-roster --whole-day-interaction-review`  
  Command SHA-256 `AC73EA6BCF3260482AA9FB38AC1FDF67850F926B84DAB6E9F75285C97DBA27FD`

### S1 · S1_SMITH_RECOVERY.md

- **dayreview-s1smith-default01** · 31 · local · `res://scripts/tools/verify_smith_station_recovery.gd`  
  Tested `3b675e456905ae279cfd80a196e595691be041bd`  
  Options `--physical-inventory-review --smith-order-review --whole-day-custody-review`  
  Command SHA-256 `BEB749FE46A5DC780C2C30AD169FD18DBBE45DF4739B5B3293ECB7E693C89DFF`
- **dayreview-s1smith-prior-off01** · 23 · local · `res://scripts/tools/verify_smith_order_review.gd`  
  Tested `3b675e456905ae279cfd80a196e595691be041bd`  
  Options `--physical-inventory-review --smith-order-review`  
  Command SHA-256 `3E6B690D815FB9E3A9BDFE91442EE111ECB412D90F9D7F2C3E232BE2B3112423`
- **dayreview-s1smith-prior-on01** · 23 · local · `res://scripts/tools/verify_smith_order_review.gd`  
  Tested `3b675e456905ae279cfd80a196e595691be041bd`  
  Options `--physical-inventory-review --smith-order-review --whole-day-custody-review`  
  Command SHA-256 `B8C8C63EB9048339EC05B80FD0A2BF141DF4D993113DD4E7EDA16554486E19E9`
- **dayreview-s1smith-recovery01** · 31 · local · `res://scripts/tools/verify_smith_station_recovery.gd`  
  Tested `3b675e456905ae279cfd80a196e595691be041bd`  
  Options `--physical-inventory-review --smith-order-review --whole-day-custody-review --normal-roster`  
  Command SHA-256 `FF849A1DF5E3A4E46FB095E56AF474C7C096FA7BA727DDAA6CBC609149E3164F`
- **dayreview-s1smith-tools01** · 21 · local · `res://scripts/tools/verify_worker_tool_review.gd`  
  Tested `3b675e456905ae279cfd80a196e595691be041bd`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --whole-day-custody-review`  
  Command SHA-256 `9D7969D0369947553A14D455750E645603A7878BFFCE25097D397E0455A90A97`

### S2 · S2_TOOL_RECOVERY.md

- **dayreview-s2tool-default02** · 22 · local · `res://scripts/tools/verify_tool_depot_recovery.gd`  
  Tested `87f5569d784e98384007503a1ae9e19dc98f1f2e`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --whole-day-custody-review --personal-party-roster-review`  
  Command SHA-256 `D47423F9B5FB987DFBA660E8D9782045CF40E3AA2C80E14DECDD72E334714500`
- **dayreview-s2tool-prior-off02** · 21 · local · `res://scripts/tools/verify_worker_tool_review.gd`  
  Tested `87f5569d784e98384007503a1ae9e19dc98f1f2e`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review`  
  Command SHA-256 `28391EACCD5266686C8883C637E10554A1682077CA1F2092260B4558BBA9F597`
- **dayreview-s2tool-prior-on02** · 21 · local · `res://scripts/tools/verify_worker_tool_review.gd`  
  Tested `87f5569d784e98384007503a1ae9e19dc98f1f2e`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --whole-day-custody-review`  
  Command SHA-256 `AAD20197AA60013B5F092417908C06E819426A884224139AF60D2D48E1F80E2C`
- **dayreview-s2tool-recovery02** · 22 · local · `res://scripts/tools/verify_tool_depot_recovery.gd`  
  Tested `87f5569d784e98384007503a1ae9e19dc98f1f2e`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --whole-day-custody-review --personal-party-roster-review --normal-roster`  
  Command SHA-256 `80BBCB808CC5E56125347965172D41FAFC869BDE099364AB26F70033D4AD2850`

### P1 · P1_RETURN.md

- **dayreview-p1blocked-default01** · 19 · local · `res://scripts/tools/verify_party_blocked_return.gd`  
  Tested `88456959dd784178de1c547b19d0bb51133c41a9`  
  Options `--personal-party-roster-review --personal-party-orders-review --household-homes --whole-day-party-recovery-review`  
  Command SHA-256 `883627117D36A1D8E545BADA1EC24F12A3F7335C8952FEF316C117728157EA64`
- **dayreview-p1blocked-return01** · 19 · local · `res://scripts/tools/verify_party_blocked_return.gd`  
  Tested `88456959dd784178de1c547b19d0bb51133c41a9`  
  Options `--personal-party-roster-review --personal-party-orders-review --household-homes --whole-day-party-recovery-review --normal-roster`  
  Command SHA-256 `3955557FBF13976A41345328A752B3C674A2E15C7DD0FD9F5274AEBBEBAE0FF3`
- **dayreview-p1prior-off01** · 45 · local · `res://scripts/tools/verify_personal_party_review.gd`  
  Tested `88456959dd784178de1c547b19d0bb51133c41a9`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --army-upkeep-review --opening-shield-lesson-review --opening-transition-review --opening-contextual-lessons-review --opening-wayfinding-review --household-homes --personal-party-roster-review --normal-roster`  
  Command SHA-256 `EC5E996D749C1638F21D1303A381E1D58C17BA6C40D6C5BCEF8D5035F2A11CA9`
- **dayreview-p1prior-on01** · 45 · local · `res://scripts/tools/verify_personal_party_review.gd`  
  Tested `88456959dd784178de1c547b19d0bb51133c41a9`  
  Options `--physical-inventory-review --smith-order-review --worker-tools-review --army-upkeep-review --opening-shield-lesson-review --opening-transition-review --opening-contextual-lessons-review --opening-wayfinding-review --household-homes --personal-party-roster-review --normal-roster --whole-day-party-recovery-review --whole-day-custody-review`  
  Command SHA-256 `D2B7051FF5D783B7A8743ED0223A602136DB67C39D85A07657058ABE5875C6DF`

### P2 · P2_CIVIC_ELIGIBILITY.md

- **dayreview-p2civic-default01** · 21 · hash · `res://scripts/tools/verify_civic_party_exclusion.gd`  
  Tested `f60bfb0228188b56ee7ae5e95a376f6f648a96ec`  
  Options `--physical-inventory-review --smith-order-review --personal-party-roster-review --whole-day-party-recovery-review --household-homes`  
  Command SHA-256 `14105EB985040736EC84E3CD24DAAA3879BD4FED91C39D076B21144A371DBF6B`
- **dayreview-p2civic-on01** · 21 · hash · `res://scripts/tools/verify_civic_party_exclusion.gd`  
  Tested `f60bfb0228188b56ee7ae5e95a376f6f648a96ec`  
  Options `--physical-inventory-review --smith-order-review --personal-party-roster-review --whole-day-party-recovery-review --household-homes --normal-roster`  
  Command SHA-256 `9BDB94D58E6F731A29AED1B9C06C177E9B215C8B165318335B14224C2D052637`

### R1 · R1_RAID_ROUTES.md

- **dayreview-r1route-cold04** · 22 · hash · `res://scripts/tools/verify_raid_route_retry.gd`  
  Tested `815a4e8800ae0331e67d87f72055c6386083421d`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-two-camps-review --earthroot-empty-raid-review --whole-day-raid-route-review --raid-native-cold=1 --raid-cold-source=FIXTURE`  
  Command SHA-256 `B15B5753759B1C5A05B0B062BA9A45D606BF4B3E6A78BE6E693AB96B011C9195`
- **dayreview-r1route-on02** · 48 · hash · `res://scripts/tools/verify_raid_route_retry.gd`  
  Tested `b806f5536ef671f204a700c2cbf8b7452d22b0d0`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-two-camps-review --earthroot-empty-raid-review --whole-day-raid-route-review --raid-cold-source=FIXTURE`  
  Command SHA-256 `3F527AD9D6F450AF75F2766820CB8C680244A4C902D92BD9C181E7D99B392AEC`
- **dayreview-r1route-truce03** · 48 · hash · `res://scripts/tools/verify_raid_route_retry.gd`  
  Tested `0a708b77460725a9ab4f8316f1bea8d2c114abdc`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-two-camps-review --earthroot-empty-raid-review --raid-cold-source=FIXTURE --whole-day-raid-route-review --raid-held-truce=1`  
  Command SHA-256 `49F2B1D21057F93B1866BF0C1B240DE7E61A384FFDA3CAB29F9A37FFB6DC43C9`
- **earthrootraidcamps_dayreview-r1route-off03** · 43 · hash · `res://scripts/tools/verify_raid_route_retry.gd`  
  Tested `0a708b77460725a9ab4f8316f1bea8d2c114abdc`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-two-camps-review --earthroot-empty-raid-review --raid-cold-source=FIXTURE`  
  Command SHA-256 `F39EB14ABDE8914CB217C9E070150E4B9C6251A7CC27368AC43F23BC2328DB6F`

### E1 · E1_HEARTH_RECOVERY.md

- **dayreview-e1hearth-cold03** · 21 · hash · `res://scripts/tools/verify_hearth_recovery.gd`  
  Tested `3efe3eecfd8107749de14fb0fb3cb6c7f2a6cb70`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --whole-day-hearth-recovery-review --hunt-resume=cold-missing --source-save=FIXTURE`  
  Command SHA-256 `DD6E2FA0E9AE922F2E9E3E158D26C83E4E07F137A1DAE468B269FC11F9C21884`
- **dayreview-e1hearth-on02** · 21 · hash · `res://scripts/tools/verify_hearth_recovery.gd`  
  Tested `c058e6b147d75754be98227c49f12fd1184a8762`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --whole-day-hearth-recovery-review --hunt-resume=active --source-save=FIXTURE`  
  Command SHA-256 `361226ED0DA673F5FA21E835F577644278B2211D1DEAE3F1F72926E2EB763DFC`
- **dayreview-e1hearth-prior-off03** · 14 · hash · `res://scripts/tools/verify_earthroot_hunt_review.gd`  
  Tested `3efe3eecfd8107749de14fb0fb3cb6c7f2a6cb70`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --hunt-resume=active --source-save=FIXTURE`  
  Command SHA-256 `CEBF15AB4ED0A9186548187E9CA27CFE9891D5D8A6ACC7E649F8A1924DDEC665`
- **dayreview-e1hearth-prior-on03** · 14 · hash · `res://scripts/tools/verify_earthroot_hunt_review.gd`  
  Tested `3efe3eecfd8107749de14fb0fb3cb6c7f2a6cb70`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --whole-day-hearth-recovery-review --hunt-resume=active --source-save=FIXTURE`  
  Command SHA-256 `1E4B503A2E81B6DE4F077E214F20DCFC2BDE6825263ADBF40926AC7CF6579952`
- **earthroothunt_dayreview-e1held03** · 10 · hash · `res://scripts/tools/verify_hearth_recovery.gd`  
  Tested `3efe3eecfd8107749de14fb0fb3cb6c7f2a6cb70`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --whole-day-hearth-recovery-review --hunt-resume=hold --source-save=FIXTURE`  
  Command SHA-256 `F422F27065810FB1BA52DC2D29A4FEB1EF0839D6D44D3D15BA515EACD7DF6C66`

### E2 · E2_HAUL_APPROACH.md

- **dayreview-e2haul-alt03** · 20 · hash · `res://scripts/tools/verify_haul_approach_review.gd`  
  Tested `b9d5336cd1b322d01a7b78fa99201e96da7f7661`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-recoverable-hunt-review --earthroot-broken-haul-review --whole-day-hearth-recovery-review --whole-day-haul-route-review --recoverable-cold=pre --alternate-worker=232 --source-save=FIXTURE`  
  Command SHA-256 `158C78BE44612F4200169831759946ADAA121F0B8B7CD21DCFD60899D04DE1DB`
- **dayreview-e2haul-prior-off02** · 15 · hash · `res://scripts/tools/verify_earthroot_broken_haul.gd`  
  Tested `5d416b4c8f66edfdf279d2700e7142e5c40cf1d1`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-recoverable-hunt-review --earthroot-broken-haul-review --recoverable-cold=pre --broken-haul-cold --broken-haul-replacement=232 --source-save=FIXTURE`  
  Command SHA-256 `8CCABF396A53673461E51B194BAEA5238E1A387329278B5E988E7978504A41EE`
- **dayreview-e2haul-prior-on02** · 15 · hash · `res://scripts/tools/verify_earthroot_broken_haul.gd`  
  Tested `5d416b4c8f66edfdf279d2700e7142e5c40cf1d1`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-recoverable-hunt-review --earthroot-broken-haul-review --recoverable-cold=pre --broken-haul-cold --broken-haul-replacement=232 --source-save=FIXTURE --whole-day-haul-route-review --whole-day-hearth-recovery-review`  
  Command SHA-256 `B271B404994982FF978E3D8AB851C1CB30656E4D59A27F469F1E849DC5844601`

### E3 · E3_HEARTH_APPROACH.md

- **dayreview-e3pen-cold03** · 15 · hash · `res://scripts/tools/verify_hearth_route_review.gd`  
  Tested `ca6ca67b0a82aa7504d1aa264b8aaf175cdea807`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --modular-pen-review --whole-day-hearth-recovery-review --whole-day-hearth-route-review --hunt-resume=two-hearth-cold --source-save=FIXTURE`  
  Command SHA-256 `352B927B4577AFA9DFDE22CF30F89FF9D187B475F1CBDECF650A75197780EC8F`
- **dayreview-e3pen-prior-off02** · 14 · hash · `res://scripts/tools/verify_earthroot_hunt_review.gd`  
  Tested `b5946670c8362eaabc66079334857ce2b81dfaf0`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --modular-pen-review --whole-day-hearth-recovery-review --hunt-resume=active --source-save=FIXTURE`  
  Command SHA-256 `2EB6EA394EE344C8EEB26FDEA86B87440AC59A5BC8FF99ADCC636A4C13D55A50`
- **dayreview-e3pen-prior-on02** · 14 · hash · `res://scripts/tools/verify_earthroot_hunt_review.gd`  
  Tested `b5946670c8362eaabc66079334857ce2b81dfaf0`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --modular-pen-review --whole-day-hearth-recovery-review --whole-day-hearth-route-review --hunt-resume=active --source-save=FIXTURE`  
  Command SHA-256 `74D44CD157AD70155B4312D4A94C9275CC5C2E031A6D841FCE9FBE18544E95A5`
- **earthroothunt_dayreview-e3pen-hold02** · 10 · hash · `res://scripts/tools/verify_hearth_route_review.gd`  
  Tested `b5946670c8362eaabc66079334857ce2b81dfaf0`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --modular-pen-review --whole-day-hearth-recovery-review --whole-day-hearth-route-review --hunt-resume=hold --source-save=FIXTURE`  
  Command SHA-256 `94385646468B526BE232AC2F11EC0DF44633C30AC1BBCE39E5F64626CF3DBCF8`

### M1 · M1_PEN_CLEARANCE.md

- **dayreview-m1pen-clear-off02** · 28 · hash · `res://scripts/tools/verify_pen_mount_clearance.gd`  
  Tested `7a899620735b12ff90929de02cd963e3546a9a02`  
  Options `--modular-pen-review --normal-roster`  
  Command SHA-256 `CF04702A8701A5D90FF7C865C0A71815DBE568F3B72EF9EAFB96D576A3A2A1ED`
- **dayreview-m1pen-clear-on02** · 28 · hash · `res://scripts/tools/verify_pen_mount_clearance.gd`  
  Tested `7a899620735b12ff90929de02cd963e3546a9a02`  
  Options `--modular-pen-review --whole-day-pen-clearance-review --normal-roster`  
  Command SHA-256 `39CC6B297CB2C30BF204DF570E48CEF02047311CAF55DD447BEC3AAF5C75896D`

### M2 · M2_BUSY_PEN.md

- **dayreview-m2busy-on01** · 47 · hash · `res://scripts/tools/verify_modular_pen_review.gd`  
  Tested `9c06acaa9c120c5e0d11f6b77016d6bddb3bea1b`  
  Options `--modular-pen-review --whole-day-pen-clearance-review --whole-day-busy-pen-review --normal-roster`  
  Command SHA-256 `7434BA5A4C8D986362E08D88626FCEF543C162987F09359F4F57784AF1E35083`

### S3 · S3_PEN_REPAIR.md

- **dayreview-s3penrepair-army01** · 32 · hash · `res://scripts/tools/verify_army_upkeep_review.gd`  
  Tested `f4850647fc1bdf614b4dfd864ef0ca7c094913d7`  
  Options `--modular-pen-review --army-upkeep-review --whole-day-pen-repair-review`  
  Command SHA-256 `DF9F41561A6DC4B7799D4E91EF9B93889AC1C0552D92A690E38FA1F27B71C0CB`
- **dayreview-s3penrepair-default01** · 26 · hash · `res://scripts/tools/verify_modular_pen_repair.gd`  
  Tested `f4850647fc1bdf614b4dfd864ef0ca7c094913d7`  
  Options `--modular-pen-review --army-upkeep-review --whole-day-pen-repair-review`  
  Command SHA-256 `6B1A5789DB62723C2118CB2EF26A98F44AB468BAA5DF9A88E6ABF2BE0367DFB7`
- **dayreview-s3penrepair-off01** · 26 · hash · `res://scripts/tools/verify_modular_pen_repair.gd`  
  Tested `f4850647fc1bdf614b4dfd864ef0ca7c094913d7`  
  Options `--modular-pen-review --army-upkeep-review --normal-roster`  
  Command SHA-256 `C44EDE9007A2E80EFCA1E983D0A66C1A80CFB5568F059264BC64BB9E71FDC0BC`
- **dayreview-s3penrepair-on01** · 26 · hash · `res://scripts/tools/verify_modular_pen_repair.gd`  
  Tested `f4850647fc1bdf614b4dfd864ef0ca7c094913d7`  
  Options `--modular-pen-review --army-upkeep-review --whole-day-pen-repair-review --normal-roster`  
  Command SHA-256 `97B55754F2067479D4D2C69047FDF5A16571ABE489619BDAA2EDE6FE2A9D9C49`

### S4 · S4_CRAFT_QUOTES.md

- **dayreview-s4craft-default01** · 25 · hash · `res://scripts/tools/verify_craft_delivery_quote.gd`  
  Tested `ade1818946bde82d9cb35fb08937c76ca51dd326`  
  Options `--smith-order-review --whole-day-craft-quote-review`  
  Command SHA-256 `CE5DAC65D8874DF2F1B5E1686F02AFF7F07342DA0A586AF2B0957BFF079DE3D4`
- **dayreview-s4craft-off01** · 22 · hash · `res://scripts/tools/verify_craft_delivery_quote.gd`  
  Tested `ade1818946bde82d9cb35fb08937c76ca51dd326`  
  Options `--smith-order-review --normal-roster`  
  Command SHA-256 `AC798F6EF1ED063804FFC01454D6A538659ADCD99A90FB9D28CADBB4D4DDB962`
- **dayreview-s4craft-on01** · 25 · hash · `res://scripts/tools/verify_craft_delivery_quote.gd`  
  Tested `ade1818946bde82d9cb35fb08937c76ca51dd326`  
  Options `--smith-order-review --whole-day-craft-quote-review --normal-roster`  
  Command SHA-256 `7ED6787EEEF49D80558D0520070A268DEAF01F8EA5EDBF919CA3D31BBD4FBE76`
- **dayreview-s4craft-smith-ui01** · 17 · hash · `res://scripts/tools/verify_smith_order_ui.gd`  
  Tested `ade1818946bde82d9cb35fb08937c76ca51dd326`  
  Options `--smith-order-review --whole-day-craft-quote-review --normal-roster`  
  Command SHA-256 `6B9FBA9DA8636C974A0B288FBA7B54C7F8AFE61E232ADE940C8811DDEAC8BA56`

### Q5 · Q5_PARTY_ROSTER.md

- **dayreview-q5roster-off01** · 8 · hash · `res://scripts/tools/verify_party_roster_link.gd`  
  Tested `759bc427558b365e62ec0d43fece25cda614c929`  
  Options `--personal-party-roster-review --household-homes --normal-roster`  
  Command SHA-256 `D5CD74065BAE978AF3ECDEF964332A5C43813FCA8308B7C98058B36FD9203E45`
- **dayreview-q5roster-p1on03** · 26 · hash · `res://scripts/tools/verify_party_roster_link.gd`  
  Tested `759bc427558b365e62ec0d43fece25cda614c929`  
  Options `--normal-roster --personal-party-roster-review --household-homes --whole-day-party-roster-review`  
  Command SHA-256 `DAA5216AE2E7E50403FB4252A3858C44CE9679CC4D90A5AAFEA181CA9E6E5CB4`
- **dayreview-q5roster-p2on01** · 26 · hash · `res://scripts/tools/verify_party_roster_link.gd`  
  Tested `759bc427558b365e62ec0d43fece25cda614c929`  
  Options `--personal-party-roster-review --household-homes --whole-day-party-roster-review --named-party-companions-review`  
  Command SHA-256 `33CEF64AA4CE55A976DAC004018DF27BC736AED6A5601C52213687EBAB3F12EC`
- **dayreview-q5roster-p3on01** · 26 · hash · `res://scripts/tools/verify_party_roster_link.gd`  
  Tested `759bc427558b365e62ec0d43fece25cda614c929`  
  Options `--personal-party-roster-review --household-homes --whole-day-party-roster-review --personal-party-orders-review --normal-roster`  
  Command SHA-256 `9EE3B44E443A8D19BB0D9AE91439CD7A4929D4AD613E7DBBE4E919D78B571F42`
- **dayreview-q5roster-p4off03** · 27 · hash · `res://scripts/tools/verify_party_roster_link.gd`  
  Tested `72f60c9ce316aa834f65b0780402a2a2552c1008`  
  Options `--personal-party-roster-review --household-homes --personal-party-orders-review --personal-party-equipment-review --normal-roster`  
  Command SHA-256 `A8D9A60356FC3E781D3E9040FFEFABBD66251E58360F8BD4E52281AD1199E030`
- **dayreview-q5roster-p4on03** · 27 · hash · `res://scripts/tools/verify_party_roster_link.gd`  
  Tested `72f60c9ce316aa834f65b0780402a2a2552c1008`  
  Options `--personal-party-roster-review --household-homes --personal-party-orders-review --personal-party-equipment-review --normal-roster --whole-day-party-roster-review`  
  Command SHA-256 `8D3F87D5D5470897374FF4113D56051739838427EAA11920E6FDE6687C7E0B64`

### Q6 · Q6_GATHER_CONFLICT.md

- **dayreview-q6gather-424242-guide03** · one route · hash · `res://scripts/tools/measure_first_founding_native_route.gd`  
  Tested `8e555c59305222db7f975ef6f0ad3d6dbaad0357`  
  Options `--normal-roster --physical-inventory-review --whole-day-gather-conflict-review --minutes=10 --route-only --seed=424242 --opening-wayfinding-review --o4-guide-visual-check`  
  Command SHA-256 `210FF1B86ECD6AE9196023070E74ED0C124A4D118809B6161A0DC8A63E1DF082`
- **dayreview-q6gather-424242-noguide03** · one route · hash · `res://scripts/tools/measure_first_founding_native_route.gd`  
  Tested `8e555c59305222db7f975ef6f0ad3d6dbaad0357`  
  Options `--normal-roster --physical-inventory-review --whole-day-gather-conflict-review --minutes=10 --route-only --seed=424242`  
  Command SHA-256 `E36AD0C1C665EB640056BA3D4488F932F1548E9585466BE3D43556ED3ED5B438`
- **dayreview-q6gather-424243-noguide02** · one route · hash · `res://scripts/tools/measure_first_founding_native_route.gd`  
  Tested `b78716bea33aa278ed025ffc9716120df5765d80`  
  Options `--normal-roster --physical-inventory-review --whole-day-gather-conflict-review --minutes=10 --route-only --seed=424243`  
  Command SHA-256 `39A3A3DAEEB6A59637A874F69F4B5E897C432D39839F5A187A2AA4580D622783`
- **dayreview-q6gather-424244-noguide02** · one route · hash · `res://scripts/tools/measure_first_founding_native_route.gd`  
  Tested `b78716bea33aa278ed025ffc9716120df5765d80`  
  Options `--normal-roster --physical-inventory-review --whole-day-gather-conflict-review --minutes=10 --route-only --seed=424244`  
  Command SHA-256 `487ECEDCD9B5B994989E8F0999C906937993AFA05858663C6E9EEBAF187B3BE5`

### E4 · E4_RATION_CLARITY.md

- **dayreview-e4ration-default02** · 21 · hash · `res://scripts/tools/verify_ration_clarity.gd`  
  Tested `1fc03b9899b256e6923a4189ef51878d8666a861`  
  Options `--whole-day-ration-clarity-review`  
  Command SHA-256 `8541919D5260CFB596ED15E811B6FB36F1E522E443F506C45E8D37F43F3AC9D1`
- **dayreview-e4ration-off02** · 21 · hash · `res://scripts/tools/verify_ration_clarity.gd`  
  Tested `1fc03b9899b256e6923a4189ef51878d8666a861`  
  Options `--deer-saddle-custody-review --boar-saddle-custody-review --normal-roster`  
  Command SHA-256 `0BCF95F7EACA56DBD2C223B2388A9C1561DB077DCAA3471BC2A1634CAB4C45B7`
- **dayreview-e4ration-on02** · 21 · hash · `res://scripts/tools/verify_ration_clarity.gd`  
  Tested `1fc03b9899b256e6923a4189ef51878d8666a861`  
  Options `--deer-saddle-custody-review --boar-saddle-custody-review --normal-roster --whole-day-ration-clarity-review`  
  Command SHA-256 `F9A1822A1EA6815345267FCEA275CFA736C9E875BF341A26A828C1342D0EED6C`

### Q7 · Q7_ACCESSIBLE_RETURN.md

- **dayreview-q7access-death01** · 26 · hash · `res://scripts/tools/verify_accessible_return.gd`  
  Tested `7140f1035be527dbef64027f2650e93b5c7cc22d`  
  Options `--normal-roster --household-homes --personal-party-roster-review --whole-day-party-roster-review --personal-party-equipment-review --personal-party-orders-review --whole-day-accessible-return-review`  
  Command SHA-256 `C5C6207DE307C29A736AE981F0488C5AD9E1769985E45B9870F3BE1ABFEB5634`
- **dayreview-q7access-off02** · 11 · hash · `res://scripts/tools/verify_accessible_return.gd`  
  Tested `7c58bd0f8590ad5b3b66c6ca0caa0c3b055e78ea`  
  Options `--household-homes --personal-party-roster-review --whole-day-party-roster-review --normal-roster --personal-party-equipment-review --personal-party-orders-review`  
  Command SHA-256 `222CD236DF073BA66CA079C48948FF42C9C10C1DAE7EC19EB12B9EAF075ACA7A`
- **dayreview-q7access-on02** · 23 · hash · `res://scripts/tools/verify_accessible_return.gd`  
  Tested `7c58bd0f8590ad5b3b66c6ca0caa0c3b055e78ea`  
  Options `--household-homes --personal-party-roster-review --whole-day-party-roster-review --normal-roster --personal-party-equipment-review --personal-party-orders-review --whole-day-accessible-return-review`  
  Command SHA-256 `EC9A14899747DBCB36B23CC0A00F4DF14849A83262D7721369A0E5F1C5E3CF87`
- **dayreview-q7access-p1on02** · 23 · hash · `res://scripts/tools/verify_accessible_return.gd`  
  Tested `7c58bd0f8590ad5b3b66c6ca0caa0c3b055e78ea`  
  Options `--household-homes --personal-party-roster-review --whole-day-party-roster-review --whole-day-accessible-return-review`  
  Command SHA-256 `AE7511ABF6F11334FD234D678FA73D07A4FCF99104C6B858121ECDC99F8FFFBC`

### Q8 · Q8_CONSENT_INPUT.md

- **dayreview-q8consent-default01** · 14 · hash · `res://scripts/tools/verify_consent_input.gd`  
  Tested `942cb2e420016033d0f3ec747ab0c424f3f06573`  
  Options `--opening-transition-review --opening-contextual-lessons-review`  
  Command SHA-256 `8BA1D1E279B97C89E677CD29C12A2BAA0F60E3C5E8D7EE33549E7DD2B7319804`
- **dayreview-q8consent-on01** · 14 · hash · `res://scripts/tools/verify_consent_input.gd`  
  Tested `942cb2e420016033d0f3ec747ab0c424f3f06573`  
  Options `--normal-roster --opening-transition-review --opening-contextual-lessons-review`  
  Command SHA-256 `79C852F3E1C3EF8100B0CC68726BFA6FEEA68F3A407427A17D70514A42B78976`

### H1 · H1_NATIVE_JOURNEYS.md

- **dayreview-h1-gates01** · 30 · hash · `res://scripts/tools/verify_earthroot_fighting_grounds.gd`  
  Tested `868bbe14787350d464581b264c24ea2b8ee56412`  
  Options `--earthroot-settlement-network --earthroot-fighting-grounds-review --grounds-cold --whole-day-native-gate-review --source-save=FIXTURE --ring-source=FIXTURE`  
  Command SHA-256 `7B902D80DDD22A9744DF6053D0757DEEC1A7E37671AE977ED0188C2A4E15BD5F`
- **dayreview-h1-homes01** · 28 · hash · `res://scripts/tools/verify_earthroot_network_continue.gd`  
  Tested `868bbe14787350d464581b264c24ea2b8ee56412`  
  Options `--earthroot-settlement-network --network-postgrowth-sleep=1 --source-save=FIXTURE`  
  Command SHA-256 `30E4B76D648EBBF30E473763F34D231742F59708787A3D8C37D5A869CE620DE8`

### R2 · R2_RAID_STATUS.md

- **dayreview-r2-politycold01** · 25 · hash · `res://scripts/tools/verify_earthroot_polity.gd`  
  Tested `656d227aae423db5a905af43287ea2ee3aec4349`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-two-camps-review --earthroot-polity-review --raid-cold-source=FIXTURE --polity-case=cold`  
  Command SHA-256 `6E99CB01A6523100D72CA134D64BA315CE24389A1F44DB6B6BC20DA89E412AB5`
- **dayreview-r2-polityind02** · 22 · hash · `res://scripts/tools/verify_earthroot_polity.gd`  
  Tested `a9f651df4dfa3394562c482359cc79d156574e5b`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-two-camps-review --earthroot-polity-review --raid-cold-source=FIXTURE --polity-case=independent`  
  Command SHA-256 `C84E8AD73A582B0E854B4B951220F5D7D373F7BD5DEB8F46C16D5A7B54BBBD23`
- **dayreview-r2-stranded02** · 25 · hash · `res://scripts/tools/verify_earthroot_raid_recovery_stranded.gd`  
  Tested `a9f651df4dfa3394562c482359cc79d156574e5b`  
  Options `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-two-camps-review --earthroot-empty-raid-review --earthroot-raid-loot-review --earthroot-raid-loot-recovery --raid-cold-source=FIXTURE`  
  Command SHA-256 `A4F040241D00C9D488BF8DB1B5CA649ABD0268A0525FF00BE4D221BBD0C4B6B4`

### S5 · S5_TOOL_SERVICE_CLARITY.md

- **dayreview-s5tools-off03** · 21 · hash · `res://scripts/tools/verify_worker_tool_review.gd`  
  Tested `7d3e39ff3cdf25e9345938c72a942ee5510b084a`  
  Options `--normal-roster --worker-tools-review --smith-order-review`  
  Command SHA-256 `CA4CE8A0CBEC5B9F9FF07D419859FDB72422ADD2C852BC648D6410F02B9E61A3`
- **dayreview-s5tools-on03** · 29 · hash · `res://scripts/tools/verify_worker_tool_review.gd`  
  Tested `7d3e39ff3cdf25e9345938c72a942ee5510b084a`  
  Options `--normal-roster --worker-tools-review --smith-order-review --whole-day-tool-service-clarity-review`  
  Command SHA-256 `90A809F03D0985718E1458BEFD0CE218D49730BA723D606E9B82F237C004EEA8`

### Q9 · Q9_PACK_RECEIPTS.md

- **dayreview-q9receipt-default01** · 27 · hash · `res://scripts/tools/verify_pack_receipt_hud.gd`  
  Tested `7bdcf085426a8ad1daa0e362050f82d69bcce354`  
  Options `--physical-inventory-review --whole-day-pack-receipt-review`  
  Command SHA-256 `F5D72DCD0C48A90E694D9FD91475554A4B92DA586E53643CAAD380B8D97869A2`
- **dayreview-q9receipt-off01** · 25 · hash · `res://scripts/tools/verify_pack_receipt_hud.gd`  
  Tested `7bdcf085426a8ad1daa0e362050f82d69bcce354`  
  Options `--normal-roster --physical-inventory-review`  
  Command SHA-256 `F582D547263D154CCC82720F524709DE075F10C5D3F92895FFBE77B44A595598`
- **dayreview-q9receipt-on01** · 27 · hash · `res://scripts/tools/verify_pack_receipt_hud.gd`  
  Tested `7bdcf085426a8ad1daa0e362050f82d69bcce354`  
  Options `--normal-roster --physical-inventory-review --whole-day-pack-receipt-review`  
  Command SHA-256 `1F39058ED3A428BE95780E2D2D8DD27108796F70C22D60149E1C34B1064A95A0`

## Other screened runs

These 30 folders are excluded from the arithmetic, including earlier clean attempts, incomplete or failed runs and repeat controls. Exit and stderr alone do not determine gameplay success.

|Case|Exit|stderr bytes|
|---|---:|---:|
|dayreview-e1hearth-on01|1|0|
|dayreview-e2haul-on01|1|0|
|dayreview-e2haul-on02|1|0|
|dayreview-e3pen-cold02|1|0|
|dayreview-e4ration-on01|0|0|
|dayreview-m1pen-busy-native02|1|381|
|dayreview-m1pen-clear-on01|1|2748|
|dayreview-m2busy-default-off01|1|326|
|dayreview-q1map-on01|0|0|
|dayreview-q2party-off02|0|0|
|dayreview-q2party-on01|1|2282|
|dayreview-q2party-on02|0|0|
|dayreview-q4pen-on01|0|0|
|dayreview-q5roster-p1on01|0|147545|
|dayreview-q5roster-p1on02|1|377|
|dayreview-q5roster-p4off02|0|0|
|dayreview-q5roster-p4on01|1|390|
|dayreview-q5roster-p4on02|1|390|
|dayreview-q6gather-424242-guide02|1|0|
|dayreview-q6gather-424242-noguide02|1|0|
|dayreview-q6gather-424242-on01|-1|0|
|dayreview-q7access-on01|0|0|
|dayreview-r1route-cold03|1|0|
|dayreview-r1route-on01|1|0|
|dayreview-r2-polityind01|-1073740940|0|
|dayreview-r2-stranded01|0|0|
|dayreview-s2tool-recovery01|1|394|
|dayreview-s5tools-on01|1|0|
|dayreview-s5tools-on02|0|0|
|earthroothunt_dayreview-e3pen-hold01|0|383|
