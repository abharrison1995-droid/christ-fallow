from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
q=Path(sys.argv[1]);out=Path(sys.argv[2]);cold=sys.argv[3]
im=Image.new("RGB",(1500,1360),"#202722");d=ImageDraw.Draw(im)
fonts=Path("C:/Windows/Fonts")
def f(n,b=False):return ImageFont.truetype(str(fonts/("segoeuib.ttf" if b else "segoeui.ttf")),n)
d.text((30,22),"CHRIST FALLOW  /  THREE FIGHTING GROUNDS",font=f(40,True),fill="#e8d3a4")
d.text((32,78),"Native defence geometry and actual route clearance • dotted routes are review annotations only",font=f(22),fill="#abbab0")
items=[
 ("capital-overview.jpg","01  Capital - original ring, 114 native wall sections"),
 ("capital-gate1.jpg","02  Capital - 56.2m / 51.2m gate routes; 12 walls blocked"),
 ("town-overview.jpg","03  Minor town - rotated original gate, no relocation"),
 ("town-gate1.jpg","04  Town - verified 42m narrow-to-open route"),
 ("tribal-overview.jpg","05  Tribal camp - three open radial approaches"),
 ("tribal-close.jpg","06  Tribe - open hearth, 18.5-18.7m clear approaches")]
for i,(name,caption) in enumerate(items):
 x=30+(i%2)*740;y=122+(i//2)*394
 shot=Image.open(q/"earthrootgrounds_03final"/"cap"/name).convert("RGB").resize((710,399))
 im.paste(shot,(x,y))
 d.rectangle((x,y+350,x+710,y+388),fill="#29332c")
 d.text((x+9,y+357),caption,font=f(19,True),fill="#e9e6d8")
d.text((32,1320),f"34/34 final native routes/shape tests • {cold} actual cold layout • no new balance or combat rules • live battles still separate.",font=f(19),fill="#ded3b6")
im.save(out,quality=90,optimize=True)
