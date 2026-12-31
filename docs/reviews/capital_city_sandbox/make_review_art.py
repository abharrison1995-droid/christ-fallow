from pathlib import Path
import os,sys,json,re,math,subprocess
from PIL import Image,ImageDraw,ImageFont
import imageio_ffmpeg
R=Path(os.environ["TEMP"])/"cfo10w30"
O=Path.home()/"Desktop/christ-fallow-wildlife-staged-rollout/capital-handoff";O.mkdir(exist_ok=True)
def load(id):
    return json.loads((R/id/"cap"/"capital-results.json").read_text(encoding="utf-8"))
def vec(v):
    if isinstance(v,list):return v
    return [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?",str(v))]
d=load("capital_bench30")
records=d["city"]["buildings"];fixtures=d["city"]["fixtures"]
origin=vec(next(x for x in records if x["id"]=="hearth")["pos"])
hearth=next(x for x in records if x["id"]=="hearth")
centre=(origin[0]-hearth["x"],origin[2]-hearth["z"])
rally=vec(d["city"]["rally"])
W,H=1340,950
im=Image.new("RGB",(W,H),"#eae1cd");draw=ImageDraw.Draw(im)
font="C:/Windows/Fonts/segoeui.ttf";bold="C:/Windows/Fonts/segoeuib.ttf"
f=lambda n:ImageFont.truetype(font,n)
b=lambda n:ImageFont.truetype(bold,n)
draw.rectangle((0,0,W,100),fill="#1b2823")
draw.text((30,19),"CHRIST FALLOW  /  CAPITAL SANDBOX",font=b(18),fill="#d8c297")
draw.text((28,43),"Awakening Valley • developed settlement test layout",font=b(32),fill="#f5eee0")
# exact plotted centres from engine. Lines illustrate preview path axes; not navigation routes.
scale=10;cx=460;cy=500
def at(x,z):return cx+x*scale,cy+z*scale
for i in range(-40,41,10):
    x,y=at(i,i)
    draw.line((x,130,x,865),fill="#d8cbb5",width=1)
    draw.line((70,y,850,y),fill="#d8cbb5",width=1)
draw.line((*at(-36,0),*at(36,0)),fill="#a48665",width=14)
draw.line((*at(0,-36),*at(0,36)),fill="#a48665",width=14)
C={"housing":"#879779","chief residence proxy":"#b38e54","social hearth / tavern proxy":"#bf8051","healing":"#758f9e","training":"#a46e60","industry":"#b49a6d","industry depot":"#9d8a6c","food":"#8daa78","food depot":"#8b9d7f","ritual landmark":"#b68f6f"}
for row in records:
    x,y=at(row["x"],row["z"]);radius=max(13,row["radius"]*scale)
    draw.rounded_rectangle((x-radius,y-radius,x+radius,y+radius),radius=6,fill=C[row["zone"]],outline="#344438",width=2)
    text=row["id"].replace("hut_","H")
    draw.text((x,y),text,font=b(13),anchor="mm",fill="#18261d")
for row in fixtures:
    x,y=at(row["x"],row["z"])
    col={"TREE":"#355e37","STONE":"#6d7580","FLINT":"#455068","BERRY_BUSH":"#af5b5d"}[row["type"]]
    draw.ellipse((x-9,y-9,x+9,y+9),fill=col,outline="#26352a",width=1)
if len(rally)==3:
    x,y=at(rally[0]-centre[0],rally[2]-centre[1]);draw.ellipse((x-34,y-34,x+34,y+34),outline="#236e7c",width=4);draw.text((x,y),"RALLY",font=b(13),anchor="mm",fill="#174b56")
draw.line((100,850,200,850),fill="#24352a",width=3);draw.text((150,855),"10 m",font=f(14),anchor="mt",fill="#24352a")
draw.text((78,137),"N ↑",font=b(17),fill="#24352a")
draw.rectangle((878,130,1313,880),fill="#f7f0e2",outline="#c7bba5",width=2)
draw.text((900,151),"PROGRAMME",font=b(22),fill="#28382b")
dy=196
for name,col in C.items():
    draw.rounded_rectangle((900,dy+3,927,dy+25),radius=3,fill=col,outline="#344438")
    draw.text((940,dy),name.title(),font=f(18),fill="#28382b");dy+=39
draw.text((900,dy+5),"• 15 huts = 60 nominal beds",font=f(18),fill="#28382b");dy+=43
draw.text((900,dy),"• 10 real resource-node fixtures",font=f(18),fill="#28382b");dy+=37
draw.text((900,dy),"• Chief house / tavern are proxies",font=f(18),fill="#28382b");dy+=37
draw.text((900,dy),"• Same buildings for 30 / 45 / 60",font=f(18),fill="#28382b")
for i,(label,col) in enumerate([("Tree","#355e37"),("Stone","#6d7580"),("Flint","#455068"),("Berry","#af5b5d")]):
    x=903+101*i;draw.ellipse((x,851,x+12,863),fill=col);draw.text((x+17,846),label,font=f(14),fill="#28382b")
draw.rectangle((0,900,W,H),fill="#1b2823");draw.text((28,915),"Actual Godot placed building centres • visual path axes, not pathfinding claims • no permanent campaign location",font=f(17),fill="#f5ecda")
im.save(O/"Christ-Fallow-Capital-Sandbox-Layout.png")
exe=imageio_ffmpeg.get_ffmpeg_exe()
target=O/"Christ-Fallow-Capital-Sandbox-Showcase.mp4"
cmd=[exe,"-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s","960x586","-r","30","-i","-","-an","-c:v","libx264","-pix_fmt","yuv420p","-crf","26","-movflags","+faststart",str(target)]
p=subprocess.Popen(cmd,stdin=subprocess.PIPE)
parts=[("capital_bench30","30 residents • starting capital","day"),("capital_bench45","45 residents • matched layout","day"),("capital_bench60","60 residents • matched layout","day"),("capital_preview30","Day • active work & gathering","day"),("capital_preview30","Evening • hearth & recreation","evening"),("capital_preview30","Night • bed and sleep schedule","night")]
count=0
for case,title,prefix in parts:
    files=sorted((R/case/"cap").glob(prefix+"-*.jpg"))
    assert len(files)==180,(case,prefix,len(files))
    for i,file in enumerate(files):
        frame=Image.new("RGB",(960,586),"#1b2823");fd=ImageDraw.Draw(frame)
        fd.text((12,10),title,font=b(22),fill="#f3dfb9")
        fd.text((948,14),"STAGED CLOCK BAND / LIVE AI" if case=="capital_preview30" else "MATCHED BENCHMARK",font=f(14),fill="#cbbf9d",anchor="rt")
        frame.paste(Image.open(file).convert("RGB").resize((960,540),Image.Resampling.LANCZOS),(0,46))
        p.stdin.write(frame.tobytes());count+=1
p.stdin.close();assert p.wait()==0
subprocess.run([exe,"-v","error","-i",str(target),"-f","null","-"],check=True)
print(count,count/30,target.stat().st_size)
