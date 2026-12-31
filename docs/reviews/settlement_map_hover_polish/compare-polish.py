from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys,os
q=Path(os.environ['TEMP'])/'cfo10w30'
d=Path(sys.argv[1])
b=Image.new('RGB',(1050,880),'#151413')
draw=ImageDraw.Draw(b)
font=ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf',17)
bold=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',24)
title=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',30)
def crop(case,name,box,left,top,label):
 draw.text((left,top),label,fill='#C5A45E',font=bold)
 im=Image.open(q/case/'cap'/name).convert('RGB').crop(box)
 im.thumbnail((490,337),Image.Resampling.LANCZOS)
 b.paste(im,(left,top+36))
draw.text((26,19),'CHRIST FALLOW  /  SETTLEMENT MAP CARD',font=title,fill='#EFE9DC')
draw.text((26,60),'Actual Godot captures • large UI • same disclosure rules',font=font,fill='#A69E91')
crop('maphover_targeted_large_02','map-hover-unshrouded.png',(705,325,1128,675),26,103,'FIRST PASS')
crop('maphoverpolish_large_02','map-hover-unshrouded.png',(705,325,1128,675),541,103,'REFINED')
crop('maphoverpolish_large_02','map-hover-rival-stale.png',(705,325,1128,675),26,493,'LAST OBSERVED')
crop('maphoverpolish_large_02','map-hover-home-passive.png',(788,260,1211,610),541,493,'PASSIVE HOVER')
draw.text((26,851),'Real totals, explicit estimates, visible trust state. Click pins; C cycles.',font=font,fill='#A69E91')
b.save(d/'Christ-Fallow-Map-Card-Before-After.png',optimize=True)
