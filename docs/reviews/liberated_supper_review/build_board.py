from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
q=Path(sys.argv[1]); out=Path(sys.argv[2])
im=Image.new("RGB",(1540,1010),"#202722");d=ImageDraw.Draw(im)
fontdir=Path("C:/Windows/Fonts")
def f(n,b=False):return ImageFont.truetype(str(fontdir/("segoeuib.ttf" if b else "segoeui.ttf")),n)
d.text((32,22),"CHRIST FALLOW  /  THE FIRST EVENING AFTER LIBERATION",font=f(36,True),fill="#e8d3a4")
d.text((34,76),"Actual authored camp and native dusk routines | isolated engine evidence",font=f(23),fill="#abbab0")
items=[
 ("liberatedsupper_02authored","neutral-before.jpg","01  Existing rebuilt hearth, same three survivors"),
 ("liberatedsupper_02authored","neutral-supper.jpg","02  First observed dusk - eat/chat at native fire"),
 ("liberatedsupper_03cold","neutral-supper.jpg","03  Cold Continue - same survivor lanes, same hearth"),
 ("liberatedsupper_04owned","owned-supper.jpg","04  Independent ordinary tribe - native meal and ration")]
for i,(case,name,caption) in enumerate(items):
 x=30+(i%2)*755;y=120+(i//2)*420
 shot=Image.open(q/case/"cap"/name).convert("RGB").resize((725,408))
 im.paste(shot,(x,y))
 d.rectangle((x,y+365,x+725,y+408),fill="#29332c")
 d.text((x+9,y+371),caption,font=f(20,True),fill="#e9e6d8")
d.text((35,970),"Neutral survivors: 17/17 + 17/17 cold, visual only. Native owned meal: 13/13, exact once 6 Food ration (all owners 34/13/6).",font=f(19),fill="#ded3b6")
im.save(out,quality=90,optimize=True)
