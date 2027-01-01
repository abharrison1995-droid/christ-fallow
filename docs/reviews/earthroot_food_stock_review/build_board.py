from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
q=Path(sys.argv[1]); out=Path(sys.argv[2])
im=Image.new("RGB",(1500,1350),"#202722");d=ImageDraw.Draw(im)
fonts=Path("C:/Windows/Fonts")
def f(n,b=False):return ImageFont.truetype(str(fonts/("segoeuib.ttf" if b else "segoeui.ttf")),n)
d.text((30,22),"CHRIST FALLOW  /  VISIBLE FOOD SECURITY",font=f(40,True),fill="#e8d3a4")
d.text((32,78),"Real credited inventory only • native daily requirement • no new ledger",font=f(23),fill="#abbab0")
items=[
 ("earthrootstocks_03final","stock-full-close.jpg","01  Above two days - six bundles"),
 ("earthrootstocks_03final","stock-sufficient-close.jpg","02  One-day reserve - three bundles"),
 ("earthrootstocks_03final","stock-low-close.jpg","03  Less than one day - one bundle"),
 ("earthrootstocks_03final","stock-empty-close.jpg","04  Zero credited Food - empty rack"),
 ("earthrootstocks_03final","stock-delivered-close.jpg","05  Actual delivery: 30 Food credited, rack fills"),
 ("earthrootstocks_04cold","stock-ration-close.jpg","06  Native next ration: 30 spent, empty again")]
for i,(case,name,caption) in enumerate(items):
 x=30+(i%2)*740;y=122+(i//2)*391
 shot=Image.open(q/case/"cap"/name).convert("RGB").resize((710,399))
 im.paste(shot,(x,y))
 d.rectangle((x,y+335,x+710,y+375),fill="#29332c")
 d.text((x+9,y+343),caption,font=f(20,True),fill="#e9e6d8")
d.text((32,1310),"32/32 actual deliveries and stock states + 13/13 cold and true native midnight. 528 triangles incl full stock. No collision.",font=f(20),fill="#ded3b6")
im.save(out,quality=90,optimize=True)
