"""Read-only source-contract audit. This is not a native encounter test."""
from pathlib import Path
import hashlib,json,sys
root=Path(sys.argv[1])
checks=[
("independent three-owner fixture","scripts/tools/earthroot_settlement_network.gd","owners = [0, town_owner, tribe_owner]","Native capital/town/tribal layout is independent owner demo only"),
("actual fixture tiers","scripts/tools/earthroot_settlement_network.gd","var populations := [30, 12, 6]","Existing native test population, not a conquest trial"),
("settlement site lookup","scripts/core/settlement_registry.gd","func site_for_faction(fid: int) -> String:","Returns first owner site; unsuitable multisite title arbitration"),
("single physical store","scripts/core/raid_loot_review.gd","if pits.size()!=1:return null","Current loot proof assumes one intact real pit per owner"),
("site stock scope","scripts/tools/food_stock_review.gd","if ownersites.size()!=1","Stock UI and reserve authority require one active site"),
("dynamic owners scope","scripts/core/raid_review_rules.gd","home>=7 and target>=7","Player not in R2+ exact review pair"),
("offscreen excluded","scripts/core/raid_review_rules.gd","state.colony_simulation.is_simplified(home) or state.colony_simulation.is_simplified(target)","Abstract simulation cannot certify physical contact or custody"),
("current native settlement trigger","scripts/core/diplomacy_conquest_rules.gd","if not ((not has_camp and not has_totem) or leader == null or wiped_out):","Native collapse/succession remains separate from loot"),
("native succession","scripts/core/diplomacy_conquest_rules.gd","ensure_rival_leader(state, target_faction_id)","Actual native chief restoration may happen before collapse"),
("native third party collapse","scripts/core/diplomacy_conquest_rules.gd","mark_faction_eliminated_by_third_party(state, target_faction_id, attacker_faction_id)","No general title transfer here"),
("native political scope","scripts/core/earthroot_polity_review.gd",'return "site_conquest_authority_unproven"',"Explicit R5 no-go for title transfer"),
("native tribe allegiance","scripts/entities/human_unit.gd","original_faction_id = new_faction_id","Conversion destructively overwrites original identity"),
("native wound preservation hazard","scripts/entities/human_unit.gd","is_wounded = false","Conversion must not simulate office"),
("player parley account","scripts/core/raid_parley_rules.gd","state.spend_resources(0, {key: amount})","Player-specific tribute exchange remains unchanged"),
("player tribute destination","scripts/core/diplomacy_conquest_rules.gd",'var dest: Vector3 = state.factions[0]["camp_position"]',"Existing fiscal dispatch is not dynamic-overlord routing"),
("existing three-owner evidence","docs/reviews/earthroot_settlement_network/REVIEW.md","108/108 selected coexistence + cold save checks","Inherited qualification, not new encounter evidence"),
("nomination gate","scripts/core/earthroot_polity_review.gd",'r.candidate=id;r.decision="awaiting_jurisdiction"',"Foreign deputy nomination not appointment"),
]
rows=[]
for label,path,needle,consequence in checks:
 data=(root/path).read_bytes();lines=data.decode("utf-8-sig").splitlines()
 matches=[i+1 for i,line in enumerate(lines) if needle in line]
 assert matches,(label,path,needle)
 # For conversion, inspect below its method so a generic initializer cannot certify it.
 if label=="native wound preservation hazard":
  start=next(i+1 for i,line in enumerate(lines) if "func convert_to_faction(" in line)
  matches=[i for i in matches if start<i<start+30];assert matches
 rows.append(dict(check=label,path=path,line=matches[0],text=lines[matches[0]-1].strip(),sha256=hashlib.sha256(data).hexdigest(),consequence=consequence))
print(json.dumps({"kind":"read_only_source_contract_audit","checks":len(rows),"no_native_encounters_added":True,"rows":rows},indent=2))
