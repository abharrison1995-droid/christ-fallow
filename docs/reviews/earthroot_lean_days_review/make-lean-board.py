from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
src=Path(sys.argv[1]);out=Path(sys.argv[2]);c=Image.new("RGB",(1800,1060),"#25241f");d=ImageDraw.Draw(c)
def f(n,b=False):return ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf" if b else r"C:\Windows\Fonts\segoeui.ttf",n)
d.text((52,30),"CHRIST FALLOW  |  TWO LEAN DAYS",font=f(35,True),fill="#f1e5cb")
d.text((52,79),"F6 • native scarcity, finish the pending meal before optional spending",font=f(24),fill="#c9b998")
for file,x,title,sub in [
("lean-prep.jpg",52,"01  PENDING MEAL, ZERO SPENDABLE VALUE","Actual native prep; discretionary capture and birth deferred"),
("lean-delivered.jpg",916,"02  NEXT DAY, REAL MEAL DELIVERED","Existing native six-second prep and physical storage delivery"),
]:
 im=Image.open(src/file).convert("RGB");im.thumbnail((832,468));c.paste(im,(x,203));d.text((x,145),title,font=f(22,True),fill="#f0e4cc");d.text((x,175),sub,font=f(18),fill="#c9b998")
d.rounded_rectangle((52,707,1748,1024),radius=10,fill="#34362d")
d.text((88,735),"DAY 1  •  SHORTFALL",font=f(27,True),fill="#e5b77e");d.text((88,783),"20.4 / 34 Food paid  →  0 stock",font=f(25),fill="#eee4d0");d.text((88,827),"Unfinished claim pays zero. Dusk adds no second charge.",font=f(19),fill="#c8b998")
d.text((916,735),"DAY 2  •  RATION PAID",font=f(27,True),fill="#e5b77e")
d.text((916,783),"35 available / 34 paid  →  1 stock",font=f(25),fill="#eee4d0")
d.text((916,827),"Original meal 22.5 Food + 12.5 net other native changes",font=f(19),fill="#c8b998")
d.text((88,901),"Temporary drying strips only during normal prep. No spoilage model, bonus yield or preservation credit.",font=f(23),fill="#eee4d0")
d.text((88,955),"Controlled native day transitions in an isolated save • no default or resource balance change",font=f(19),fill="#c8b998")
c.save(out,quality=92)
