from PIL import Image,ImageDraw,ImageFont,ImageOps
from pathlib import Path
import os
q=Path(os.environ["R3_Q"]);o=Path(os.environ["R3_OUTPUT"])
a=q/"earthrootraidcamps_r3_04retreat"/"cap";b=q/"earthrootraidcamps_r3_05coldcarried"/"cap"
im=Image.new("RGB",(1600,1200),"#161713");d=ImageDraw.Draw(im)
def font(s,bold=False):return ImageFont.truetype("C:/Windows/Fonts/"+("arialbd.ttf" if bold else "arial.ttf"),s)
def text(x,y,t,size=25,col="#eadbc5",bold=False):d.text((x,y),t,font=font(size,bold),fill=col)
text(42,25,"CHRIST FALLOW   |   PHYSICAL TRIBAL RAID LOOT",24,"#c6a879",True)
text(42,68,"A stolen bundle is not yet food at home.",42,"#f7ead1",True)
text(42,126,"Real native storage contact, carried custody, escort danger and return.",27)
panels=[(a/"raid-loot-picked-up.jpg","1 · TAKE AT THE VICTIM PIT","152 → 147 Food","Actual handoff at 2.655m; home still has 0"),
        (b/"raid-loot-carried-home.jpg","2 · CARRY THE ORIGINAL LOAD","5 pending, 0 credited","Native path and original living party; no teleport"),
        (a/"raid-loot-delivered.jpg","3 · PAY IN AT HOME","0 → 5 Food","Actual 3.120m delivery; production unchanged"),
        (b/"raid-loot-cold-carrier.jpg","4 · CONTINUE PRESERVES CUSTODY","25/25 cold checks","Same carrier, group and amount; one delivery")]
for i,(path,title,metric,note) in enumerate(panels):
 x=42+(i%2)*770;y=179+(i//2)*446
 pic=ImageOps.fit(Image.open(path),(735,318),Image.Resampling.LANCZOS,centering=(.5,.52))
 im.paste(pic,(x,y))
 text(x,y+328,title,23,"#c6a879",True);text(x,y+359,metric,33,"#f7ead1",True);text(x,y+398,note,22)
text(42,1090,"Risk is real: escort HP 85.80 → 21.39 during loaded return. Carrier and escort both survived.",25)
text(42,1128,"Earlier native wounded escort trial held the same 5 without a refund or extra credit; recovery next.",22)
text(42,1165,"54/54 fresh + 25/25 carried Continue  ·  Review only  ·  No automatic loot, conquest or score",21,"#c6a879",True)
im.save(o/"earthroot-raid-loot-board.jpg",quality=91)
