from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
root=Path(sys.argv[1]);out=Path(sys.argv[2]);c=Image.new("RGB",(1800,1280),"#25241f");d=ImageDraw.Draw(c)
def f(n,b=False):return ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf" if b else r"C:\Windows\Fonts\segoeui.ttf",n)
d.text((52,31),"CHRIST FALLOW  |  BROKEN RAW HAUL",font=f(35,True),fill="#f1e5cb")
d.text((52,79),"F3  •  real native combat contact in a controlled stationary test",font=f(24),fill="#c9b998")
for case,name,x,y,title,sub in [
("07melee","raw-dropped.jpg",52,145,"01  INJURED HUNTER DROPS LOAD","Real enemy melee: health fell below the native retreat threshold"),
("07melee","raw-resumed.jpg",916,145,"02  SURVIVOR + LOCAL REPLACEMENT","Same carcass, actual paired pickup after staged enemy withdrawal"),
("06coldreconcile","raw-cold-delivered.jpg",52,735,"03  COLD CONTINUE AND DELIVERY","Separate role-unavailability fixture recovered original load"),
]:
 im=Image.open(root/("earthrootbrokenhaul_"+case)/"cap"/name).convert("RGB");im.thumbnail((832,468));c.paste(im,(x,y+57));d.text((x,y),title,font=f(22,True),fill="#f0e4cc");d.text((x,y+29),sub,font=f(18),fill="#c9b998")
d.rounded_rectangle((916,735,1748,1262),radius=12,fill="#34362d")
d.text((951,775),"SAME ORIGINAL CLAIM",font=f(26,True),fill="#efd9b3")
for n,(a,b) in enumerate([("118.68  →  10.98 HP","Native hit damage, existing retreat threshold"),("No second carrier","No solo move, teleport or spendable credit"),("225 + 232","Actual survivor and replacement picked up together"),("30 Food / 10 Hide / 7.5 Bone","One native processing and storage payout")]):
 y=838+n*100;d.text((951,y),a,font=f(25,True),fill="#e6bd83");d.text((951,y+36),b,font=f(19),fill="#eee4d0")
c.save(out,quality=92)
