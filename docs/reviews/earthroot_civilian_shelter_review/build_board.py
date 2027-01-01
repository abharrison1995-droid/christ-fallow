from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
q=Path(sys.argv[1]); out=Path(sys.argv[2])
im=Image.new("RGB",(1540,1010),"#202722");d=ImageDraw.Draw(im)
fontdir=Path("C:/Windows/Fonts")
def f(n,b=False):return ImageFont.truetype(str(fontdir/("segoeuib.ttf" if b else "segoeui.ttf")),n)
d.text((32,22),"CHRIST FALLOW  /  CIVILIANS DURING AN ATTACK",font=f(37,True),fill="#e8d3a4")
d.text((34,76),"One real prepared-food carrier | original native threat and physical cargo",font=f(23),fill="#abbab0")
items=[
 ("earthrootshelter_03final","shelter-drop-close.jpg","01  Native threat: same prepared bundle dropped"),
 ("earthrootshelter_03final","shelter-arrived-close.jpg","02  Carrier reaches accessible hut exterior"),
 ("earthrootshelter_03final","shelter-delivered.jpg","03  Threat withdrawn; resumption and real delivery"),
 ("earthrootshelter_04cold","shelter-cold.jpg","04  Mid-interruption Continue: original cargo credited")]
for i,(case,name,caption) in enumerate(items):
 x=30+(i%2)*755;y=120+(i//2)*420
 shot=Image.open(q/case/"cap"/name).convert("RGB").resize((725,408))
 im.paste(shot,(x,y))
 d.rectangle((x,y+365,x+725,y+408),fill="#29332c")
 d.text((x+9,y+371),caption,font=f(20,True),fill="#e9e6d8")
d.text((35,970),"18/18 native pilot + 10/10 mid-drop cold. Actual 30 Food / 10 Hide / 7.5 Bone exactly once. QA staged enemy departure.",font=f(19),fill="#ded3b6")
im.save(out,quality=90,optimize=True)
