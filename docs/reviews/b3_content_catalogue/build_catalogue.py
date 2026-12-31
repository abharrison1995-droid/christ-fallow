"""Read-only catalogue from the pinned Git tree. No Godot runtime or user save writes.
Run from any checkout containing BASE: python docs/reviews/b3_content_catalogue/build_catalogue.py
The small literal reader is deliberately fail-closed; symbolic enum/const names stay symbolic.
"""
from pathlib import Path
import subprocess, re, json, csv, collections, hashlib, argparse
BASE = "b48597257dd5cca72a25246fa881dd50c6c9dad8"
HERE = Path(__file__).resolve().parent
P=argparse.ArgumentParser();P.add_argument("--out",type=Path,default=HERE); a=P.parse_args()
OUT=a.out;OUT.mkdir(parents=True,exist_ok=True)
sources={}
def read(path):
    if path not in sources:
        raw=subprocess.check_output(["git","show",f"{BASE}:{path}"],cwd=HERE)
        sources[path]=(raw.decode("utf-8-sig"),hashlib.sha256(raw).hexdigest())
    return sources[path][0]
TOKEN=re.compile(r'\s+|#[^\n]*|&?"(?:\\.|[^"\\])*"|-?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?|[A-Za-z_][\w.]*|[\[\]{}(),:]')
class Literal:
    def __init__(self,s):self.s=s;self.i=0
    def get(self):
        while True:
            m=TOKEN.match(self.s,self.i)
            if not m: raise ValueError(f"Unexpected literal at {self.s[self.i:self.i+70]}")
            self.i=m.end();v=m.group()
            if not v.isspace() and not v.startswith("#"):return v
    def peek(self):
        i=self.i;v=self.get();self.i=i;return v
    def expect(self,v):
        t=self.get()
        if t!=v:raise ValueError(f"Expected {v}, got {t}")
    def val(self):
        t=self.get()
        if t in "[{":
            d=t=="{";end="}" if d else "]";v={} if d else []
            while self.peek()!=end:
                k=self.val()
                if d:self.expect(":");v[str(k)]=self.val()
                else:v.append(k)
                if self.peek()==",":self.get()
                elif self.peek()!=end:raise ValueError("Missing comma")
            self.expect(end);return v
        if t.startswith(('"','&"')):return json.loads(t.lstrip("&"))
        if t in ("true","false","null"):return {"true":True,"false":False,"null":None}[t]
        if re.fullmatch(r"-?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?",t):return float(t) if "." in t or "e" in t.lower() else int(t)
        if t in ("Vector2","Vector3","Color","PackedVector2Array","PackedStringArray"):
            self.expect("(");v=[]
            while self.peek()!=")":
                v.append(self.val())
                if self.peek()==",":self.get()
                else:break
            self.expect(")");return v
        return t
def const(path,name):
    s=read(path);m=re.search(r"(?m)^const\s+"+re.escape(name)+r"\s*(?::[^=\n]+)?\s*:?=\s*",s)
    if not m: raise KeyError((path,name))
    return Literal(s[m.end():]).val()
def arr(path,name):
    s=read(path);m=re.search(r"(?m)^"+name+r" = Array\[Dictionary\]\(",s)
    if not m:raise KeyError((path,name))
    return Literal(s[m.end():]).val()
def ref(path,needle):
    s=read(path);m=re.search(needle,s,re.M)
    if not m:raise AssertionError((path,needle))
    return f"{path}:{s.count(chr(10),0,m.start())+1}"
G="scripts/core/game_data.gd";W="scripts/entities/wildlife_entity.gd";R="scripts/core/regional_wildlife_catalog.gd";P="scripts/core/world_placement.gd";M="data/world/crown_ridges.tres";S="scripts/core/shrine_rules.gd";B="scripts/core/boss_mechanics.gd";C="scripts/systems/cave_expedition.gd";F="scripts/systems/opening_cavern_foes.gd";A="scripts/core/arena_rules.gd";O="scripts/systems/opening_cavern.gd";OB="scripts/systems/opening_cavern_boss.gd";H="scripts/systems/hollow_jaw_fauna.gd";WB="docs/design/worldbuilding/WORLDBUILDING_PLAN.md";SP="scripts/systems/world_spawners.gd";SE="scripts/systems/seasonal_surface.gd";GL="scripts/entities/glassfin_strikes.gd";GR="scripts/core/grand_bouts.gd";RING="scripts/core/distance_ring_rules.gd"
wild=const(G,"WILDLIFE_DATA");regions=arr(M,"regions");landmarks=arr(M,"landmarks");shrines=arr(M,"shrine_candidates");fauna=const(R,"REGION_SPECIES");region_map=const(R,"REGION_ID_TO_FOLDER");reverse={v:k for k,v in region_map.items()};names={x["id"]:x["name"] for x in regions};apex=const(P,"APEXES");habitats=const(P,"HABITATS");moves=const(B,"MOVES");arenas=const(A,"BOUT_TIERS");cave=const(C,"CAVE_ACTOR_CATALOG");foes=const(F,"ROSTER")
rows=[];checks=[]
def check(name,val):
    checks.append({"check":name,"passed":bool(val)})
    if not val:raise AssertionError(name)
def add(id,kind,name,region="",status="implemented",**kw):
    rows.append(dict(id=id,kind=kind,name=name,region=names.get(region,region),status=status,base_sha=BASE,**kw))
check("all eight regions",len(regions)==len(fauna)==len(region_map)==8)
check("one-to-one region folder mapping",set(region_map.values())==set(fauna))
check("twenty authored regional entries per region",all(len(x)==20 for x in fauna.values()))
check("160 distinct regional IDs",len({(folder,x[0]) for folder,v in fauna.items() for x in v})==160)
check("all regional base types exist",all(x[2] in wild for v in fauna.values() for x in v))
check("eight mapped apex entries resolve",len(apex)==8 and all(v[0] in wild for v in apex.values()))
check("four exterior cave landmarks",len([x for x in landmarks if x["kind"]=="cave"])==4)
check(f"{len(shrines)} unique shrine candidate IDs",len(shrines)==len({x["id"] for x in shrines}) and len(shrines)>16)
check("two shrine site styles",set(x["kind"] for x in shrines)==set(const(P,"EVENTS")))
# A location is not evidence of fixed spawn or completed gameplay.
spawns=collections.defaultdict(list)
for region,x in apex.items():spawns[x[0]].append(f"{names[region]} fixed lair {x[1]} (dry fallback <=140 m); Apex Hunt")
for reg,types in habitats.items():
    for t in types:spawns[t].append(f"{names[reg]} shrine habitat pool")
for t,r in zip(const(SE,"WINTER_TYPES"),const(SE,"WINTER_REGIONS")):spawns[t].append(f"{names[r]} winter road encounter, once/year if dry footing")
for r,pos in const(P,"TRICERATOPS_HERDS").items():spawns["TRICERATOPS"].append(f"{names[r]} herd anchor {pos}")
for t,info in const(P,"FLYER_NEST_SITES").items():spawns[t].append(f"{names[info['region']]} seeded cliff nest {info['road']}")
WL="scripts/core/world_layout.gd";txt=read(WL)
territ=Literal(re.search(r"func wildlife_territories\(\) -> Array:\s*return\s*",txt).string[re.search(r"func wildlife_territories\(\) -> Array:\s*return\s*",txt).end():]).val()
for t,at,n,*reach in territ:spawns[t].append(f"authored herd anchor {at}, {n} actors, dry-ground sampling")
spawns["GLASSFIN"].append("Siltfen Marsh, seed-dependent, dry 40–240 m from region centre and >=120 m from Bog Snapper")
for ai,card in arenas.items():
    for spec in card["opponents"]:
        if spec["kind"]=="wildlife":spawns[spec["animal_type"]].append(f"Grand Arena tier {ai} (bout opponent)")
def wild_stats(t,regional=False,tier=None):
    x=wild[t];boss=x["is_boss"] and not regional;agg=(tier=="TERRITORIAL_PREDATOR") if regional else x["aggro"]
    return dict(hp=x["hp"],damage=x["damage"],armor=x.get("armor",0),speed=x["speed"],xp=75 if boss else (10 if agg else 2),rewards=x["yield"],attacks=x.get("attack_clip","Bite"),attack_cooldown_s=x.get("attack_cooldown",1.6 if boss else 1.25),attack_windup_s=x.get("attack_windup",0.0),attack_reach_m=x.get("attack_reach",3.1 if boss else 1.9),hostility="territorial/aggro" if agg else ("flees when hit" if (tier in ("SKITTISH_PREY","AMBIENT_FAUNA") if regional else x["flee"]) else "non-aggro; may defend"),stats_raw=x)
profile_map={"CROWNED_STAG":"STAG","SHADOW_STALKER":"POUNCER","EMBERCREST_RAPTOR":"POUNCER","OCHRE_TERRORBIRD":"POUNCER","SABERTOOTH":"POUNCER","WOLF":"POUNCER","MIRE_LEVIATHAN":"HURLER","SANDJAW_TYRANNOSAURUS":"HURLER","BOG_SNAPPER":"SPITTER"}
for t,x in wild.items():
    stats=wild_stats(t);boss=x["is_boss"];special=profile_map.get(t,"HEAVY")
    st="implemented" if spawns[t] else "defined; spawn context requires review"
    if t=="GLASSFIN": stats["attacks"]="TailSweep; Stomp (explicit windows)"
    if t=="CAVE_BEAR":spawns[t].append("Hollow Jaw guardian override; animal raids tier >=9")
    add("core:"+t,"boss wildlife" if boss else "core wildlife",x["name"],status=st,location="; ".join(spawns[t]),prerequisites="seed-dependent world spawn; or named encounter",mechanics=("HP phase profile "+special+" when eligible; excludes owned creatures. " if boss and t!="GLASSFIN" else "")+"Base stats before runtime ring, enemy level, arena or shrine modifiers; hunt XP only on ordinary eligible kills.",sources=[ref(G,r'"'+t+r'": \{'),ref(W,r'^func setup'),ref(W,r'^func apply_ring_scale'),SP,P,ref(B,r'^static func profile')],**stats)
for folder,entries in fauna.items():
    tiers=[t for t in ("SKITTISH_PREY","PASSIVE_GRAZER","TERRITORIAL_PREDATOR","AMBIENT_FAUNA") if any(x[3]==t for x in entries)][:2]
    check(f"regional selection priority recorded {folder}",len(tiers)==2)
    for slug,name,t,tier in entries:
        key=folder+"/"+slug;model=f"assets/models/wildlife/regional/{key}.glb"
        check(f"registered GLB exists {key}",subprocess.run(["git","cat-file","-e",f"{BASE}:{model}"],cwd=HERE,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL).returncode==0)
        add(key,"regional wildlife",name,reverse[folder],status="implemented; eligible for normal seed pick" if tier in tiers else "staged; registered but excluded by two-pick priority",location="seeded regional dry pick, 55–230 m from centre; two picks per region",prerequisites="first two nonempty tiers selected in order prey, grazer, predator, ambient; all eight regions have prey and grazers",ecology=tier,base_type=t,mechanics="Ecology overrides aggression/flee; regional actors are not apex bosses. Regional Flight is NOT initialized, even where a model has wings. Authored model/clip availability differs from gameplay dispatch.",model=model,sources=[ref(R,r'\["'+slug+r'",'),ref(G,r'"'+t+r'": \{'),ref(W,r'^func setup'),ref(SP,r'^static func spawn_regional_fauna')],**wild_stats(t,True,tier))
for site in landmarks:
    if site["kind"]!="cave":continue
    live=site["id"]=="hollow_jaw_bone_cave"
    add(site["id"],"cave",site["name"],site["region"],"implemented (playable)" if live else "staged exterior; interior planned",location=site["at"],prerequisites="enter pilot via existing mouth and eligible commander; regional liberation gate" if live else "exterior landmark only; no playable interior identified",rewards="8 flint seam; 20 flint Painted Shrine + Chronicle; cave-kin recruitment; normal eligible wildlife harvest" if live else "not implemented",mechanics="Torch 180 fuel, 1.2/s; one 90 refill; 52 s flood cycle; bear opens return shortcut, persistent v5 expedition." if live else "compact interior explicitly planned; no invented enemies or reward",sources=[ref(M,r'"id": "'+site["id"]+'"'),C if live else WB])
add("waking_hollow","cave","The Waking Hollow","home","implemented (playable)",location="runtime mouth near camp 0; internal origin (12600, 0, 12000); return/exit near (101.52,-86.45)",prerequisites="opening/new campaign; route and tutorial checkpoints; defeat Ash Horn, claim bundle, rescue Barrius, leave",xp="level 2 milestone via top-up to next-level threshold",rewards=const(O,"LOOT"),mechanics="Opening is separate from authored exterior landmarks; seals after exit. On this pinned branch existing dialogue/costs apply; other branch work not assumed live.",sources=[O,"scripts/systems/opening_cavern_layout.gd",WL])
for id,x in foes.items():
    attack=const(H,"LION" if id=="waking_whelp" else "HYENA")
    add(id,"cave enemy",x["name"],"home",location={"cave":"The Waking Hollow","local":x["at"],"sectors":x["sectors"]},prerequisites="opening progression/room",hp=x["health"],damage=x["damage"],xp=0,rewards={},attacks=attack["clip"],attack_cooldown_s=x["cooldown"],attack_windup_s=(1+attack["windup"])/24,contact_window_s=[(1+attack["begin"])/24,(1+attack["end"])/24],mechanics="guardable named clip contact and hit stop; no hunt XP or loot; persistent defeat flag",sources=[ref(F,r'"'+id+r'": \{'),H,ref(W,r'# Arena, shrine')],stats_raw=x)
for id,x in cave.items():
    t=x["type"];profile=wild_stats(t);attack={"cave_lion_alpha":"LION","giant_bat":"BAT"}.get(id,"HYENA")
    data={k:profile[k] for k in ("damage","speed","armor","xp","rewards","attack_cooldown_s","attack_reach_m")}
    data.update(damage=x.get("damage",data["damage"]),speed=x.get("speed",data["speed"]),attack_reach_m=x.get("reach",data["attack_reach_m"]),hp=x["health"])
    if id=="cave_bear_alpha":
        data.update(attacks="Swipe + shared BEAR specials",damage=25.0,speed="2.32 chase / 1.32 return",attack_reach_m=2.12,attack_cooldown_s=2.25,attack_windup_s=16/24,contact_window_s=[19/24,22/24])
    elif id=="salamander":data.update(attacks="none in peaceful crawl route",speed=0.43,damage=0,xp=2,attack_cooldown_s="not applicable",attack_reach_m="not applicable")
    else:
        spec=const(H,attack);data.update(attacks=spec["clip"],attack_windup_s=(1+spec["windup"])/24,contact_window_s=[(1+spec["begin"])/24,(1+spec["end"])/24]);data["attack_cooldown_s"]=5.0 if id=="giant_bat" else 2.1
        if id=="giant_bat":data.update(damage=10.0,speed="special flight orbit/swoop",attack_reach_m="11 m trigger; contact sphere .70 m")
    add(id,"cave boss" if id=="cave_bear_alpha" else "cave fauna" if not x["aggro"] else "cave enemy",x["name"],"canyon",location={"cave":"Hollow Jaw","local":const("scripts/systems/hollow_jaw_layout.gd","BAT_PERCH") if id=="giant_bat" else x["at"]},prerequisites="Hollow Jaw expedition; room/line of sight",mechanics="Cave-specific actor HP and contact overrides; bear unlocks shrine; normal eligible kill rewards inherited from base except encounter exclusions. "+("Torch in Bone Hall within 9 m triggers Ward 2.2 s; no attack with lit torch." if id=="giant_bat" else ""),sources=[ref(C,r'"'+id+r'": \{'),H,"scripts/systems/hollow_jaw_bear.gd",W],stats_raw=x,**data)
add("ash_horn","cave boss","Ash Horn (armed)","home",location="Waking Hollow, Ash Horn’s Den",prerequisites="opening cache and shrine challenge",hp=const(OB,"MAX_HP"),damage="12 thrust; 8 bash (3 against guard)",xp="shared final milestone, no separate phase reward",attacks="Thrust, Shield Bash; phase 2+ shared spear/leap",attack_cooldown_s="1.5 normal gap, 1.0 enraged",attack_windup_s="0.60 thrust, 0.75 bash",mechanics="guard 0.55 s/1.7 s cooldown; stagger 2.6 s at <=30%; transforms on defeat",sources=[OB,B,O])
add("ash_horn_ascendant","cave boss","Ash Horn Ascendant","home",location="Waking Hollow den",prerequisites="armed form defeated; rise 2.4 s",hp=const(OB,"BEAST_HP"),xp="opening level milestone top-up on completed progression",rewards=const(O,"LOOT"),attacks="phase 1 slam/leap; phase 2 shockwave/charge/leap; phase 3 charge/slam/leap/shockwave",mechanics="shared phase warnings; last victory opens gate; separate loot/rescue",sources=[OB,B,O])
for x in shrines:
    add(x["id"],"shrine candidate",x["id"].replace("_"," ").title(),x["region"],"implemented, seed-selected candidate",location=x["at"],ring=x["ring"],prerequisites="chosen in 12–16 per campaign after dry/colony checks; current liberation region; eligible commander within 4.8 m; armed",xp="45,55,80,110,150 by clamped danger tier",rewards="event-dependent, see events",attacks="event assigned by selected order per kind",mechanics="3 clears maximum with 3-day dormancy; event can be possession instead if threatened; coordinates are candidates not guaranteed active",sources=[ref(M,r'"id": "'+x["id"]+'"'),P,S,"scripts/core/regional_liberation.gd"])
add("hj_painted_shrine","interior shrine","Painted Shrine","canyon",location={"cave":"Hollow Jaw","local":const("scripts/systems/hollow_jaw_layout.gd","SHRINE")},prerequisites="defeat Cave Bear Alpha, interaction <=2.6 m",rewards="20 flint once + Chronicle; return shortcut",xp="no separate explicit shrine XP",mechanics="claim and guardian defeat persist; regional liberation objective",sources=[ref(C,r'^func _claim_shrine'),"scripts/systems/hollow_jaw_layout.gd"])
add("waking_boss_altar","interior shrine","Ash Horn challenge shrine","home",location=const(O,"SHRINE"),prerequisites="opening cache, not engaged/defeated, <=3.5 m",rewards="no standalone shrine reward; final boss loot",mechanics="opening encounter trigger, not a surface rotating event",sources=[O,OB])
for key,desc,xp,reward,mech in [
("beast_onslaught","Beast Onslaught","tier XP","hide (tier<4) or obsidian, 6+4*danger","one wave, clamp(danger+1,2,5); regional HABITATS"),
("apex_hunt","Apex Hunt","tier XP","first tier gear or javelins","one regional apex; stats scale .70+.15*danger"),
("raid_waves","Raid Waves","tier XP","flint 7+5*danger","2 waves, 3 at danger>=4; 2.5 s between; odd cave raiders; clamp(danger,2,5) per wave"),
("hold_the_ritual","Hold the Ritual","tier XP","region signature resource, 3+2*danger","24+6*danger seconds, max 3 waves"),
("possession","The Horned One","0","free villager/end local pressure","Horned Demon and Shrine Worshipper; villager is non-target scenery; win by demon defeat/wounding")]:
    add("event:"+key,"shrine event",desc,"seed-selected",prerequisites="site armed + eligible leader + unlocked region",xp=xp,rewards=reward,mechanics=mech+"; 60m leash; danger=ring tier + rank-1 +1 if level>=7; threatened pressure adds danger",sources=[S,P,A])
for key,desc,mech in [
("possessed_chieftain","Possessed chieftain","camp chief scale 1.35+danger*.12; spear or class kit"),
("tainted_worker","Tainted worker","up to six living residents; 0.5 stat scale"),
("horned_demon","Horned Demon","scale 1.35+danger*.12; masked model; shrine possession leader"),
("shrine_worshipper","Shrine Worshipper","0.75 scale, index 2 javelin class"),
("cave_raider","Cave Raider","caveman brute or javelin every third; odd shrine raid wave"),
("nomad_raider","Nomad Raider","Crag Born spear or javelin every third; even wave / ritual"),
("nomad_warband","Nomad warband","3–5; first 395s after grace, breaks after 125s or half down; spear/club/sling"),
("feral_caveman","Nomadic Caveman","dynamic hostility, subdue/captive and food recruitment; not all ferals hostile"),
("rebel","Outcast rebel","former colony member, revolt; stats retained rather than fixed"),
("wild_band_hostile","Hostile wild band member","seeded band relation and professions; may become hostile or negotiable"),
("animal_raid","Animal raid pack","3–6; first 245s after grace, follow ups 490–730s; base pool expands at levels 5/9; rare alpha")]:
    add(key,"enemy archetype",desc,"variable",hp="dynamic class/lineage/level or wildlife type",xp="context-dependent: ordinary eligible human 18, leader 75; shrine/arena event exclusions",prerequisites="encounter director and hostility rules",mechanics=mech,sources=[S,"scripts/core/first_liberation.gd","scripts/core/nomadic_raid_director.gd","scripts/core/animal_raid_director.gd","scripts/core/feral_recruitment.gd","scripts/core/wild_bands.gd","scripts/entities/human_unit.gd"])
add("first_liberation","settlement encounter","First tainted camp","near first campfire",location="70–125m from camp, 32m landmark buffer; dry candidate",prerequisites="first campfire, approach warning and contact; current liberation chapter",xp=0,rewards="4 Food and surviving residents; diminish infestation pressure",mechanics="Possessed chief and up to six living workers; defeat/wound chief. This branch does not assert OR9 compatibility.",sources=["scripts/core/first_liberation.gd",S,"scripts/core/infestation.gd"])
colony_by_faction={str(x["faction"]):x for x in arr(M,"colonies")}
for k,x in const(G,"RIVAL_PRESETS").items():
    assigned=colony_by_faction.get(k,{})
    add("faction:"+k,"rival faction",x["name"],assigned.get("region","variable"),location=assigned.get("at","dynamic; no authored settled anchor"),prerequisites="faction active and hostile relationship",hp="per human unit class/lineage/level",xp="ordinary eligible warrior 18; leader 75",mechanics=x["personality_desc"],leader=x["leader_name"],stats_raw=x,sources=[ref(G,r'^const RIVAL_PRESETS'),"scripts/core/faction_registry.gd","scripts/entities/unit_stats.gd"])
add("combat_sandbox","debug encounter","Combat Test Sandbox","player settlement",prerequisites="arena master; valid config; 1–3 opponents",hp="config-dependent; exact archetypes in mechanics.json",xp="temporary practice loan; no normal enemy rewards",mechanics="Selectable humans and base wildlife types, not campaign encounters; no fabricated fixed spawn.",sources=["scripts/core/combat_sandbox.gd",A])
for k,x in arenas.items():
    add("arena:"+k,"arena encounter",x["name"],"player settlement",prerequisites="Grand Arena eligibility/tier, fighter availability",xp=x["rewards"]["xp"],rewards=x["rewards"],attacks=x["opponents"],mechanics=x["summary"]+"; bout opponents temporary and individual harvest/kill XP excluded",sources=[ref(A,r'^const BOUT_TIERS'),"scripts/core/arena_finish.gd"])
    for i,spec in enumerate(x["opponents"]):
        if spec["kind"]=="human":add(f"arena:{k}:human:{i}","arena boss" if spec.get("is_arena_champion") else "arena enemy",spec["unit_name"],"player settlement",hp=const(G,"FLINTMASK_STATS")["hp"] if spec.get("archetype")=="GameData.FLINTMASK_SCOUT" else "dynamic human stats",xp="bout reward only",attacks=spec["weapon_id"] or spec["warrior_class"],stats_raw=spec,sources=[A,G,"scripts/entities/unit_stats.gd"])
for n in range(1,11):
    cnt=const(GR,"COUNTS")[n-1]; boss_name=const(GR,"BOSSES").get(str(n))
    add(f"gauntlet_stage:{n}","arena encounter",f"Grand Arena gauntlet {n}/10"+(" — "+boss_name if boss_name else ""),"player settlement",prerequisites="Grand Arena and prior stage",xp=n*10,rewards={"xp":n*10,"train_xp":10,"champion":n==10},attacks=f"{cnt} temporary opponents; war club first or champion, spear second, dirk third",mechanics="Stage card, not independent named enemy; actual stats scale via arena.",sources=[GR,A])
for k,name in const(GR,"BOSSES").items():
    add("gauntlet:"+k,"arena boss",name,"player settlement",prerequisites="Grand Arena gauntlet stage "+k,hp="dynamic human stats",xp=10*int(k),attacks="War Club; CHAMPION phase specials",mechanics="temporary double; gauntlet rewards stage*10 XP",sources=[GR,B,A])
for id,name,at in [("deeproot_listener","Deeproot Listener",[37,.04,10]),("gloomcap_tender","Gloomcap Tender",[41,.04,11]),("gloomcap_child","Gloomcap Child",[46,.04,14])]:
    add(id,"neutral cave resident",name,"canyon",location={"cave":"Hollow Jaw","local":at},prerequisites="expedition",mechanics="Nonenemy cave-kin; adults offer food recruitment, child excluded. Included to distinguish noncombatants.",sources=[C])
for k,label in [("planned_cave_interiors","Three exterior cave interiors"),("planned_flying_ecology","Three-tier regional skies and aggressive swoop hazards"),("planned_road_ambush","Rotational chokepoint and reactive ambushes"),("planned_wild_duel","Hostile band champion duels"),("planned_apex_trophies","Unique apex trophy equipment and camp monuments"),("planned_chiefdoms","Regional chiefdoms / vice-chieftains")]:
    add(k,"planned design",label,"various","planned (design only on this baseline)",prerequisites="worldbuilding decisions and later implementation",hp="not specified",xp="not specified",mechanics="Do not treat design goals or staged model names as live encounters.",sources=[WB])
check("unique catalogue record IDs",len(rows)==len({r["id"] for r in rows}))
check("all 160 regional records present",sum(r["kind"]=="regional wildlife" for r in rows)==160)
check("all source citations resolve",all((v.split(":")[0] in sources or read(v.split(":")[0])) for r in rows for v in r.get("sources",[])))
def dump(obj,path):path.write_text(json.dumps(obj,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
dump(rows,OUT/"catalogue.json")
cols=sorted(set().union(*(r.keys() for r in rows)));cols=["id","kind","name","region","status","base_sha"]+[x for x in cols if x not in {"id","kind","name","region","status","base_sha"}]
def clean(v):return json.dumps(v,ensure_ascii=False,separators=(",",":")) if isinstance(v,(dict,list)) else v
with (OUT/"catalogue.csv").open("w",newline="",encoding="utf-8") as f:
    w=csv.DictWriter(f,fieldnames=cols);w.writeheader();w.writerows({k:clean(v) for k,v in r.items()} for r in rows)
extra={"boss_moves":moves,"boss_profiles":{k:const(B,k) for k in ("HEAVY","STAG","POUNCER","HURLER","SPITTER","BEAR","CHAMPION","ASH_HORN")},"boss_phase_thresholds":[.65,.30],"boss_recovery_s":1.15,"boss_phase_cooldowns_s":[3.1,2.4,1.7],"ring_scales":const(RING,"WILDLIFE_SCALES"),"arena_tiers":arenas,"apex_lairs":apex,"habitats":habitats,"glassfin_strikes":const(GL,"STRIKES"),"flintmask_stats":const(G,"FLINTMASK_STATS"),"human_class_definitions":const(G,"CLASS_DEFINITIONS"),"sandbox_types":const("scripts/core/combat_sandbox.gd","TYPES"),"colony_anchors":arr(M,"colonies"),"regions":regions,"source_sha256":{p:h for p,(_,h) in sorted(sources.items())}}
dump(extra,OUT/"mechanics.json")
dump({"base":BASE,"counts_by_kind":dict(sorted(collections.Counter(r["kind"] for r in rows).items())),"checks":checks,"total_checks":len(checks),"passed":sum(x["passed"] for x in checks)},OUT/"validation.json")
summary=["# Content catalogue — Christ Fallow","",f"Exact source: {BASE}. Static pinned-tree extraction, not a playthrough or a claim that all seed candidates spawn simultaneously.","",f"**{len(rows)} records**; {len(checks)}/{len(checks)} static checks. See catalogue.csv/json for full fields and mechanics.json for raw profiles.",""]
for kind,count in sorted(collections.Counter(r["kind"] for r in rows).items()):
    summary.extend([f"## {kind.title()} ({count})",""])
    for r in (r for r in rows if r["kind"]==kind):
        summary.append(f"- **{r['name']}** ({r['id']}) — {r['region'] or 'variable'}; {r['status']}. HP: {r.get('hp','—')}; XP: {r.get('xp','—')}; attack: {r.get('attacks','—')}. {'Location: '+str(r['location'])+'. ' if 'location' in r else ''}{r.get('mechanics','')} Source: {r['sources'][0]}.")
    summary.append("")
(OUT/"CATALOGUE.md").write_text("\n".join(summary).rstrip()+"\n",encoding="utf-8")
print(f"{len(rows)} records; {len(checks)}/{len(checks)} checks passed",collections.Counter(r["kind"] for r in rows))
