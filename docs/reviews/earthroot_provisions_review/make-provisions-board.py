from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import sys
src=Path(sys.argv[1]); out=Path(sys.argv[2])
canvas=Image.new("RGB",(1800,1280),"#23231f"); d=ImageDraw.Draw(canvas)
reg=r"C:\Windows\Fonts\segoeui.ttf"; bold=r"C:\Windows\Fonts\segoeuib.ttf"
def f(n,b=False):return ImageFont.truetype(bold if b else reg,n)
d.text((52,35),"CHRIST FALLOW  |  EARTHROOT PROVISIONS",font=f(35,True),fill="#eee4ca")
d.text((52,87),"F1 | Protect supper • isolated native Godot review",font=f(25),fill="#d8c7a0")
for name,x,y,title,sub in [
("breed-denied.jpg",52,151,"01  OPTIONAL BREED DEFERRED","49 available · 40 forecast · 10 optional cost"),
("breed-allowed.jpg",916,151,"02  PAID NATIVE BIRTH","60 available · 10 native charge · one new young"),
("native-offer.jpg",52,735,"03  FAILED TAME, REAL COST","166 → 158 Food · native rejected roll"),
]:
 im=Image.open(src/name).convert("RGB"); im.thumbnail((832,468)); canvas.paste(im,(x,y+59));d.text((x,y),title,font=f(23,True),fill="#f1ead8");d.text((x,y+29),sub,font=f(19),fill="#b9a987")
d.rounded_rectangle((916,735,1748,1262),radius=12,fill="#34362e")
d.text((950,770),"NATIVE RATION RESERVE",font=f(26,True),fill="#efdcb2")
lines=[("38 → 40","Forecast includes one actual travelling resident"),("56 → 54","Offer refused during actual approach"),("158 → 118","Midnight: 34 resident Food + 6 mount Food"),("35/35","Native F1 scenario assertions passed")]
yy=833
for a,b in lines:
 d.text((950,yy),a,font=f(27,True),fill="#e4b77f");d.text((950,yy+37),b,font=f(21),fill="#ece6d7");yy+=101
canvas.save(out,quality=92)
