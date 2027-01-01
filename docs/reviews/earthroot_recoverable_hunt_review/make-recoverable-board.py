from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import sys
root=Path(sys.argv[1]);out=Path(sys.argv[2])
canvas=Image.new("RGB",(1800,1310),"#25241e");d=ImageDraw.Draw(canvas)
reg=r"C:\Windows\Fonts\segoeui.ttf";bold=r"C:\Windows\Fonts\segoeuib.ttf"
def f(n,b=False):return ImageFont.truetype(bold if b else reg,n)
d.text((52,30),"CHRIST FALLOW  |  RECOVERABLE HUNTS",font=f(35,True),fill="#f3e8d0")
d.text((52,79),"F2 • actual native route selection, one hunter vs a two-person raw haul",font=f(23),fill="#cbbd9b")
for case,name,x,y,title,sub in [
("01","DEER-hit.jpg",52,138,"01  ONE HUNTER: CHOOSE DEER","Heavy boar refused; accessible deer hit"),
("01","DEER-carried-side.jpg",916,138,"02  NATIVE DEER RETURN","Real arrows, single cargo and exact delivery"),
("02boarmid","BOAR-carried-side.jpg",52,730,"03  TWO HANDLERS: BOAR","Actual combat, paired pickup and validated mid-carry save"),
("04coldraw","cold-delivered.jpg",916,730,"04  COLD CONTINUE","30 Food / 10 Hide / 7.5 Bone credited once"),
]:
 im=Image.open(root/("earthrootrecoverable_"+case)/"cap"/name).convert("RGB");im.thumbnail((832,468));canvas.paste(im,(x,y+57));d.text((x,y),title,font=f(23,True),fill="#f1e4c7");d.text((x,y+28),sub,font=f(19),fill="#c5b69a")
canvas.save(out,quality=92)
