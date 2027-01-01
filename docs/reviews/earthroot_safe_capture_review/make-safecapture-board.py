from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import sys
src=Path(sys.argv[1]);out=Path(sys.argv[2]);c=Image.new("RGB",(1800,940),"#25241f");d=ImageDraw.Draw(c)
def f(n,b=False):return ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf" if b else r"C:\Windows\Fonts\segoeui.ttf",n)
d.text((52,30),"CHRIST FALLOW  |  SAFE CAPTURE CANCELLATION",font=f(35,True),fill="#f0e4cc")
d.text((52,80),"F5  •  escape danger without losing track of the actual animal or its food cost",font=f(24),fill="#cbbd9c")
for file,x,title,sub in [
("danger-cancel.jpg",52,"01  NATIVE THREAT","Actual hostile response cancelled the unpaid deer approach"),
("pen-loss.jpg",916,"02  NATIVE PEN LOSS","Staged native destruction cancelled separate selected approach"),
]:
 im=Image.open(src/file).convert("RGB");im.thumbnail((832,468));c.paste(im,(x,203));d.text((x,145),title,font=f(23,True),fill="#f1e4c7");d.text((x,175),sub,font=f(19),fill="#c5b69a")
d.rounded_rectangle((52,707,1748,904),radius=10,fill="#34362d")
d.text((88,735),"372.25  →  372.25 Food",font=f(27,True),fill="#e5b77e");d.text((88,773),"No paid offer or refund; native reservation released",font=f(20),fill="#eee4d0")
d.text((916,735),"TRUE RELEASE: GATED",font=f(27,True),fill="#e5b77e")
d.text((916,773),"Native wild identity/save migration still requires qualification",font=f(20),fill="#eee4d0")
d.text((88,850),"No damage, cost, tame chance, ownership or default rule changes.",font=f(20),fill="#c8b998")
c.save(out,quality=92)
