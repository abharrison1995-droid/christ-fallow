from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import os,json
q=Path(os.environ["R1_Q"]);o=Path(os.environ["R1_OUTPUT"])
r=q/"earthrootraidcamps_04final"/"cap"
data=json.loads((r/"raid-camps-results.json").read_text())
im=Image.new("RGB",(1600,1190),"#161713")
d=ImageDraw.Draw(im)
def font(s,bold=False):
 return ImageFont.truetype("C:/Windows/Fonts/"+("arialbd.ttf" if bold else "arial.ttf"),s)
def label(x,y,t,size=26,color="#e6d7bd",bold=False):d.text((x,y),t,font=font(size,bold),fill=color)
label(45,30,"CHRIST FALLOW  |  RIVAL TRIBE FIXTURE",24,"#c6a879",True)
label(45,70,"Two tribes. Two independent stores.",43,"#f7ead1",True)
label(45,130,"Native seeded Earthroot valley · actual workers, beds, chiefs and storage · R1",27)
for i,fid in enumerate([7,8]):
 x=45+i*770
 pic=Image.open(r/f"initial-{fid}.jpg").resize((735,414),Image.Resampling.LANCZOS)
 im.paste(pic,(x,190))
 label(x,620,"TRIBAL CAMP "+("A" if i==0 else "B")+f"    ·    site_{5+i}",29,"#f7ead1",True)
 label(x,661,"1 chief  +  3 workers  +  2 warriors",26)
 label(x,699,"2 homes  ·  1 hearth  ·  1 storage pit",24)
 img=Image.open(r/f"after-{fid}.jpg").resize((450,253),Image.Resampling.LANCZOS)
 im.paste(img,(x,751))
 label(x+468,765,"NATIVE",19,"#c6a879",True)
 label(x+468,797,"MIDNIGHT",19,"#c6a879",True)
 label(x+468,845,("75 → 67" if fid==7 else "135 → 127"),31,"#f7ead1",True)
 label(x+468,887,"8 Food paid",24)
 label(x+468,923,"per tribe",23)
label(45,1043,"First layout: A's workers stuck outside depot range. Rotated provisional layout; both delivered natively.",23)
label(45,1082,"31/31 fresh + 13/13 cold Continue. No raid, loot or conquest enabled yet.",23)
label(45,1125,"Review build only  ·  No campaign placement, balance or global AI changes",21,"#c6a879",True)
im.save(o/"earthroot-raid-camps-board.jpg",quality=90)
