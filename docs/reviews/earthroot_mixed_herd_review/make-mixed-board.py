from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys,json
src=Path(sys.argv[1]);out=Path(sys.argv[2])
c=Image.new("RGB",(1800,1280),"#24231e");d=ImageDraw.Draw(c)
def f(n,b=False):return ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf" if b else r"C:\Windows\Fonts\segoeui.ttf",n)
d.text((52,31),"CHRIST FALLOW  |  MIXED HERD MANAGEMENT",font=f(35,True),fill="#f2e6cd")
d.text((52,80),"F4  •  native mixed capture, preferred breeding and explicit surplus",font=f(24),fill="#cbbd9c")
for name,x,y,title,sub in [
("capture-3-arrived.jpg",52,145,"01  MIXED CAPTURE","Native deer ID 3 arrived; real 8 Food offer"),
("mixed-preview.jpg",916,145,"02  FULL PEN, NATURAL MATURITY","Six native animals; select only genuinely eligible surplus"),
("mixed-retained.jpg",52,735,"03  SAME SPECIES STOCK RETAINED","Boar ID 6 processed; two boars and three deer stay"),
]:
 im=Image.open(src/name).convert("RGB");im.thumbnail((832,468));c.paste(im,(x,y+57));d.text((x,y),title,font=f(22,True),fill="#f2e6cd");d.text((x,y+29),sub,font=f(18),fill="#c9b998")
d.rounded_rectangle((916,735,1748,1262),radius=12,fill="#34362d")
d.text((952,771),"EXPLICIT SURPLUS PREVIEW",font=f(26,True),fill="#edd6a9")
j=json.loads((src/"mixed-results.json").read_text())
obs=j["observed"][-1]["surplus_preview"]
y=835
for kind in ["BOAR","DEER"]:
 v=obs[kind];d.text((952,y),kind,font=f(23,True),fill="#e6bd83")
 d.text((952,y+34),"Retain: "+", ".join(map(str,v["retain"]))+"   |   Eligible surplus: "+str(v["selected"]),font=f(22),fill="#eee6d5")
 y+=100
d.text((952,1050),"Native births: ID 5 deer, then ID 6 boar",font=f(21),fill="#eee6d5")
d.text((952,1095),"Juveniles, bonded and ridden animals protected",font=f(20),fill="#eee6d5")
d.text((952,1140),"One native payout: 30 Food / 10 Hide / 7.5 Bone",font=f(20),fill="#eee6d5")
d.text((952,1190),"Review data only • no player UI / default switch",font=f(19),fill="#c8b998")
c.save(out,quality=92)
