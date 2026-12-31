from pathlib import Path
import os,sys,json,re,math,subprocess,collections,io
from PIL import Image,ImageDraw,ImageFont
import imageio_ffmpeg
R=Path(os.environ["TEMP"])/"cfo10w30"
O=Path.home()/"Desktop/christ-fallow-wildlife-staged-rollout/regional-capital-handoff";O.mkdir(exist_ok=True)
sys.path.insert(0,str(O.parent/"pdf-deps"))
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import A4,landscape
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import ImageReader
from reportlab.pdfbase.pdfmetrics import stringWidth
names={"home":"Awakening Valley","forest":"Sunbough Forest","shore":"Reedwater Shore","ridge":"Earthroot Highlands","badlands":"Embercrest Badlands","canyon":"Splitstone Canyon","peaks":"Crown Peaks","marsh":"Siltfen Marsh"}
mappingfile=O/"selected-runs.json";mapping=json.loads(mappingfile.read_text(encoding="utf-8-sig")) if mappingfile.exists() else {k:"regcapital_"+k for k in names}
font="C:/Windows/Fonts/segoeui.ttf";bold="C:/Windows/Fonts/segoeuib.ttf"
f=lambda n:ImageFont.truetype(font,n)
b=lambda n:ImageFont.truetype(bold,n)
def vec(v):
    if isinstance(v,(list,tuple)):return [float(x) for x in v]
    return [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?",str(v))]
def localpts(v,a):
    if isinstance(v,str):vals=[vec(t) for t in re.findall(r'\([^()]+\)',v)]
    else:vals=[vec(t) for t in v]
    return [(t[0]-a[0],t[2]-a[2]) for t in vals if len(t)>=3]
def loads(key):
    run=R/mapping[key]
    d=json.loads((run/"cap/capital-results.json").read_text(encoding="utf-8"))
    log=(run/"console.log").read_text(encoding="utf-8-sig")
    err=(run/"stderr.log").read_text(encoding="utf-8-sig")
    receipt=re.search(r"REGIONAL CAPITAL "+key+r" checks=(\d+) failures=(\d+)",log)
    assert receipt,(key,"missing end receipt")
    assert int(receipt.group(1))==d["checks"] and int(receipt.group(2))==d["failures"]
    assert not re.search(r"SCRIPT ERROR|Parse Error",log+err),(key,"runtime error")
    files=sorted((run/"cap").glob("city-*.jpg"))
    assert len(files)==180,(key,len(files))
    return d,files,log
Z={"housing":"#81916f","chief":"#b98b4f","social":"#c48c54","healing":"#7093a2","training":"#ab7461","industry":"#b29b76","food":"#9caf7d","ritual":"#b58c70","entry":"#96887c","watch":"#80767f"}
A={"chief_residence_stages.glb":"Chief","tribal_tavern_stages.glb":"Tavern","tribal_forge_workshop_stages.glb":"Forge","regional_rally_point_stages.glb":"Rally","worksite_loading_bay.glb":"Load","mammoth_skull_fountain.glb":"Fountain","training_target.glb":"Target","training_dummy.glb":"Dummy","lumber_log_stack.glb":"Timber","lumber_cutting_rest.glb":"Rest","quarry_face_flint.glb":"Quarry","quarry_sorted_stone.glb":"Stone"}
T={"TREE":"#355e37","STONE":"#6d7580","FLINT":"#455068","BERRY_BUSH":"#af5b5d"}
def diagram(key,d):
    city=d["city"];p=city["profile"];a=vec(city["anchor"])
    lane=localpts(city["through_lane"]["points"],a)
    rows=city["buildings"];art=city["art"]["placed"];fixtures=city["fixtures"]
    xs=[x["x"] for x in rows+art+fixtures]+[x for x,z in lane];zs=[x["z"] for x in rows+art+fixtures]+[z for x,z in lane]
    extent=max(40,abs(min(xs)),abs(max(xs)),abs(min(zs)),abs(max(zs)))+7
    dim=1000;img=Image.new("RGB",(dim,dim),"#eee5d1");draw=ImageDraw.Draw(img)
    draw.rectangle((0,0,dim,74),fill="#1b2823")
    draw.text((20,14),p["title"],font=b(27),fill="#f5eee0")
    draw.text((20,47),names[key]+"  •  actual fitted centres",font=f(15),fill="#d8c297")
    cx,cy=500,475;scale=390/extent
    def at(x,z):return cx+x*scale,cy+z*scale
    for i in range(-int(extent)//10*10,int(extent)+1,10):
        x,y=at(i,i)
        draw.line((x,90,x,856),fill="#d8cdb7",width=1)
        draw.line((98,y,902,y),fill="#d8cdb7",width=1)
    if len(lane)>1:draw.line([at(x,z) for x,z in lane],fill="#ad8237",width=11,joint="curve")
    for x in rows:
        u,v=at(x["x"],x["z"]);r=max(13.0,x["radius"]*scale)
        draw.rounded_rectangle((u-r,v-r,u+r,v+r),radius=5,fill=Z.get(x["zone"],"#a49f90"),outline="#344438",width=2)
        label=x["id"].replace("hut_","H").replace("chief_house","hut C").replace("food_lodge","lodge").replace("training","train").replace("storage","store").replace("field_","field ")
        draw.text((u,v),label,font=b(14),anchor="mm",fill="#1b2823")
    for x in art:
        u,v=at(x["x"],x["z"]);r=max(13.0,x["radius"]*scale)
        draw.rounded_rectangle((u-r,v-r,u+r,v+r),radius=3,fill="#f6eedb",outline="#7a4e39",width=3)
        draw.text((u,v),A.get(x["asset"],x["asset"].split("_")[0]),font=b(14),anchor="mm",fill="#80513d")
        # Show existing approach marker without claiming it is an AI target.
        pos=x.get("markers",{}).get("Approach_0")
        if pos:
            xx,zz=at(pos[0],pos[2]);draw.ellipse((xx-4,zz-4,xx+4,zz+4),fill="#286679")
    for x in fixtures:
        u,v=at(x["x"],x["z"])
        draw.ellipse((u-7,v-7,u+7,v+7),fill=T[x["type"]],outline="#17271c")
    draw.text((32,95),"N ↑",font=b(18),fill="#2a392e")
    draw.line((32,850,32+10*scale,850),fill="#23372b",width=3);draw.text((32+5*scale,858),"10 m",font=f(15),anchor="mt",fill="#23372b")
    draw.rectangle((0,890,dim,dim),fill="#f6eedb")
    draw.text((20,902),"Solid marks: actual gameplay buildings   •   Outline: review-only civic art",font=f(17),fill="#24352a")
    draw.text((20,930),"Gold: verified dry continuous leg   •   Blue dots: authored approaches (not AI stations)",font=f(16),fill="#24352a")
    draw.text((20,956),"Small coloured dots: actual gathering fixtures   •   No permanent map location",font=f(16),fill="#24352a")
    img.save(O/f"{key}-layout.png")
    return O/f"{key}-layout.png"
data={}
for key in names:
    d,files,log=loads(key);data[key]=(d,files,log);diagram(key,d)
print("regional checks",sum(d["checks"]-d["failures"] for d,_,_ in data.values()),"/",sum(d["checks"] for d,_,_ in data.values()))
# Consolidated PDF; snapshots must be exact actual game frames, not generated art.
W,H=landscape(A4);pdf=O/"Christ-Fallow-Eight-Regional-Capitals-Review.pdf"
C=canvas.Canvas(str(pdf),pagesize=(W,H),pageCompression=1);C.setTitle("Christ Fallow — Eight Regional Capital Concepts")
bg=HexColor("#19251e");cream=HexColor("#f1e8d3");ink=HexColor("#203125");muted=HexColor("#526858");gold=HexColor("#bd965d")
page=0
def text(x,y,s,size=10,face="Helvetica",color=ink):
    C.setFillColor(color);C.setFont(face,size);C.drawString(x,y,str(s))
def block(x,y,s,width,size=10,leading=13,face="Helvetica",color=ink):
    line=""
    for word in str(s).split():
        test=(line+" "+word).strip()
        if line and stringWidth(test,face,size)>width:
            text(x,y,line,size,face,color);y-=leading;line=word
        else:line=test
    if line:text(x,y,line,size,face,color);y-=leading
    return y
def header(title,sub):
    global page;page+=1
    C.setFillColor(cream);C.rect(0,0,W,H,fill=1,stroke=0)
    C.setFillColor(bg);C.rect(0,H-74,W,74,fill=1,stroke=0)
    text(26,H-21,"CHRIST FALLOW  /  REGIONAL CAPITAL CONCEPTS",9,"Helvetica-Bold",gold)
    text(26,H-46,title,23,"Helvetica-Bold",cream)
    text(26,H-63,sub,9,"Helvetica",cream)
    C.setStrokeColor(HexColor("#cfc7b2"));C.line(26,24,W-26,24)
    text(26,11,"ISOLATED GODOT 4.8 REVIEW  |  NO CAMPAIGN PLACEMENT / CANON / INTEGRATION",7,"Helvetica-Bold",muted)
    text(W-45,11,f"{page:02d}",8,"Helvetica-Bold",muted)
def imagefile(path,x,y,w,h):
    im=Image.open(path).convert("RGB");im.thumbnail((800,800));buffer=io.BytesIO();im.save(buffer,format="JPEG",quality=86 if str(path).endswith(".png") else 78,optimize=True);buffer.seek(0);C.drawImage(ImageReader(buffer),x,y,w,h)
header("Eight distinct regional capital concepts","Provisional art and native settlement function; no new tribe names or permanent sites")
for i,(key,name) in enumerate(names.items()):
    d,files,_=data[key];x=27+(i%4)*199;y=H-120-(i//4)*207
    text(x,y,name,12,"Helvetica-Bold")
    text(x,y-16,d["city"]["profile"]["title"],9,color=muted)
    imagefile(files[60],x,y-129,188,106)
    c=d["city"];status="QUALIFIED" if not d["failures"] else "HELD"
    text(x,y-144,f'{status} | {len(c["buildings"])} functional buildings',8,"Helvetica-Bold")
    text(x,y-157,f'30 residents • {len(c["art"]["placed"])} staged art models',8,color=muted)
text(27,40,"Base 34547dccfee39771fe501626e6e3ebf48e7df778 • approved capital art ancestor 86ed08494e0eefb5229f4c2327cf850c536e63c9",7,color=muted)
C.showPage()
for key,name in names.items():
    d,files,_=data[key];c=d["city"];pr=c["profile"];status="CONDITIONAL GO" if not d["failures"] else "HOLD / diagnostic only"
    header(name+" — "+pr["title"],pr["identity"]+"  |  "+status)
    imagefile(O/f"{key}-layout.png",25,115,391,391)
    text(440,507,"DAY / LIVE WORK (captured through actual game camera)",9,"Helvetica-Bold")
    imagefile(files[60],461,308,330,186)
    text(440,297,"DUSK / STAGED CLOCK BAND, LIVE NPC ROUTINES",9,"Helvetica-Bold")
    imagefile(files[150],466,110,320,180)
    y=98;y=block(25,y,pr["motif"]+". 30 starting residents, "+str(len(c["buildings"]))+" gameplay buildings, "+str(len(c["art"]["placed"]))+" exact visual-only art models; "+str(c["art"]["markers_verified"])+" markers verified.",790,10,13)
    p=d["participants"];y=block(25,y,"Actual delivered loads: "+", ".join(f"{k} {v:g}" for k,v in d["deliveries"].items())+"; native gatherers "+str(len(p["gather"]))+", social activity "+str(len(p["social"]))+", training "+str(len(p["train"]))+", rally "+str(len(p["rally"]))+". Dry connected leg "+f'{c["through_lane"]["length"]:.1f}m'+f". {d['checks']-d['failures']}/{d['checks']} checks.",790,9,12)
    C.showPage()
header("Qualification & integration boundaries","Actual runtime checks; Big Steve owns later independent integration")
y=H-106
text(27,y,"REGION",9,"Helvetica-Bold");text(236,y,"BUILDINGS / DECOR",9,"Helvetica-Bold");text(395,y,"DRY LEG",9,"Helvetica-Bold");text(500,y,"MARKERS",9,"Helvetica-Bold");text(618,y,"CHECKS",9,"Helvetica-Bold");text(710,y,"DECISION",9,"Helvetica-Bold");y-=18
for key,name in names.items():
    d,_,_=data[key];c=d["city"];text(27,y,name,10);text(236,y,f'{len(c["buildings"])} / {len(c["art"]["placed"])}',10);text(395,y,f'{c["through_lane"]["length"]:.1f}m',10);text(500,y,c["art"]["markers_verified"],10);text(618,y,f'{d["checks"]-d["failures"]}/{d["checks"]}',10);text(710,y,"HOLD" if d["failures"] else "COND GO",9,"Helvetica-Bold");y-=22
y-=15
for note in [
"These are concepts, not new canonical capital names or locations. Fixed tribes come from actual four rival anchors; Canyon, Peaks and Marsh use the native WildBands lineages, no invented clan affiliations.",
"Real functional chief bed and hearth/crafting/training proxies remain. Staged chief-house, tavern, forge, rally and worksite props match the inherited 86ed084 art hash/marker contract and are visual-only: their approach markers, collision and AI integration are not claimed as live stations.",
"Only the verified drawn dry lane is a continuous nav-tested leg, not a global road network; other painted paths can have terrain/footprint gaps. No claims of improved pathfinding or better main-PC performance. Eight local combat-free preview routes; full day/night and 30/45/60 performance were separately qualified in 34547dc.",
"Exact per-region result JSON, scripts, route/marker positions, actual screenshot frames and branch handover in evidence. Dawn/evening clip is staged time bands with real NPC routines. No live map placement, damage, saves, new asset binaries, merge or push to overhaul."]:
    y=block(27,y,note,W-54,10,13);y-=8
C.showPage();C.save()
print(pdf,pdf.stat().st_size,page)
# Native silent 48-second showcase, both camera views every region.
exe=imageio_ffmpeg.get_ffmpeg_exe();target=O/"Christ-Fallow-Eight-Regional-Capitals-Showcase.mp4"
cmd=[exe,"-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s","960x612","-r","30","-i","-","-an","-c:v","libx264","-pix_fmt","yuv420p","-crf","27","-movflags","+faststart",str(target)]
p=subprocess.Popen(cmd,stdin=subprocess.PIPE);total=0
for key,name in names.items():
    d,files,_=data[key];pr=d["city"]["profile"]
    for i,file in enumerate(files):
        fr=Image.new("RGB",(960,612),"#19251e");fd=ImageDraw.Draw(fr)
        fd.text((12,6),name+"  /  "+pr["title"],font=b(24),fill="#f5eee0")
        fd.text((12,39),pr["identity"],font=f(15),fill="#dcc79d")
        fd.text((948,42),"DAY / LIVE AI" if i<120 else "STAGED DUSK / LIVE AI",font=f(14),fill="#dcc79d",anchor="rt")
        fr.paste(Image.open(file).convert("RGB").resize((960,540),Image.Resampling.LANCZOS),(0,72))
        p.stdin.write(fr.tobytes());total+=1
p.stdin.close();assert p.wait()==0
subprocess.run([exe,"-v","error","-i",str(target),"-f","null","-"],check=True)
if target.stat().st_size>4700000:
    reduced=target.with_name("compressed-review.mp4")
    subprocess.run([exe,"-v","error","-y","-i",str(target),"-vf","scale=800:510","-c:v","libx264","-b:v","650k","-maxrate","800k","-bufsize","1200k","-an","-movflags","+faststart",str(reduced)],check=True)
    reduced.replace(target);subprocess.run([exe,"-v","error","-i",str(target),"-f","null","-"],check=True)
print(total,total/30,target.stat().st_size)
