from PIL import Image,ImageDraw,ImageFont,ImageOps
from pathlib import Path
import os
q=Path(os.environ["R4_Q"]);o=Path(os.environ["R4_OUTPUT"])
a=q/"earthrootraidcamps_r4_02forwardfinal"/"cap";b=q/"earthrootraidcamps_r4_03reverseheld"/"cap"
im=Image.new("RGB",(1600,1200),"#161713");d=ImageDraw.Draw(im)
def font(s,b=False):return ImageFont.truetype("C:/Windows/Fonts/"+("arialbd.ttf" if b else "arial.ttf"),s)
def text(x,y,t,s=25,col="#ecdfcc",b=False):d.text((x,y),t,font=font(s,b),fill=col)
text(42,24,"CHRIST FALLOW  |  RECOVERING RAID LOOT",24,"#c6a879",True)
text(42,66,"No magic refund. No duplicate loot.",43,"#f7ead1",True)
text(42,122,"The original five-Food bundle stays physical, even through a wounded escort and midnight.",26)
panels=[
(a/"recovery-ground-before.jpg","1 · ORIGINAL STRANDED LOAD","5 held; A has 0 Food","Actual wounded escort, real earlier debit"),
(a/"recovery-recovered.jpg","2 · NEW ESCORT, SAME LOAD","0.187m + 0.745m","Surviving residents touch the original ground position"),
(a/"recovery-delivered.jpg","3 · REAL RETURN DELIVERY","0 → 5 Food","One native non-production credit, no second theft"),
(b/"recovery-recovered.jpg","4 · REVERSE RECOVERY","5 then held again","Second escort wounded; no eligible replacement")]
for i,(file,title,note,detail) in enumerate(panels):
 x=42+770*(i%2);y=179+446*(i//2)
 picture=ImageOps.fit(Image.open(file),(735,318),Image.Resampling.LANCZOS,centering=(.5,.52))
 im.paste(picture,(x,y))
 text(x,y+328,title,23,"#c6a879",True);text(x,y+359,note,32,"#f7ead1",True);text(x,y+398,detail,21)
text(42,1090,"Midnight 1 (held): A paid 0 of 7 Food; B 147 → 142. Pending load did not count.",24)
text(42,1128,"Midnight 2 (cold carried): A paid 0 of 7; B 142 → 137. Original five delivered once afterward.",22)
text(42,1165,"35/35 original recovery + 28/28 carried cold   ·   Real reverse second hold   ·   Review only",21,"#c6a879",True)
im.save(o/"earthroot-raid-recovery-board.jpg",quality=90)
