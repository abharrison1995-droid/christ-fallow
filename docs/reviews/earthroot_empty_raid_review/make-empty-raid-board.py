from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import os,json
q=Path(os.environ["R2_Q"]);o=Path(os.environ["R2_OUTPUT"])
r=q/"earthrootraidcamps_r2_02trip"/"cap"
data=json.loads((r/"raid-expedition-results.json").read_text())
im=Image.new("RGB",(1600,1225),"#161713");d=ImageDraw.Draw(im)
def font(s,bold=False):return ImageFont.truetype("C:/Windows/Fonts/"+("arialbd.ttf" if bold else "arial.ttf"),s)
def label(x,y,t,size=26,col="#eedcc4",bold=False):d.text((x,y),t,font=font(size,bold),fill=col)
label(42,25,"CHRIST FALLOW   |   RIVAL EXPEDITION",24,"#c6a879",True)
label(42,66,"A raid with consequences.",43,"#f7ead1",True)
label(42,127,"Actual native simulation: food shortfall, march, contact, retreat and return.",27)
items=[("depart","01 · Departure","3 existing residents; actual native AI launched"),
       ("travel","02 · March","Real path, no projected arrival or teleport"),
       ("engagement","03 · Engagement","Arrived at the hostile settlement; combat native"),
       ("return","04 · Retreat","Only one remained in the expedition"),
       ("terminal","05 · Home","Original survivor returned at 18.26 HP")]
for k,(file,title,subtitle) in enumerate(items):
 x=42+(k%2)*770; y=188+(k//2)*335
 pic=Image.open(r/f"raid-{file}.jpg").resize((480,270),Image.Resampling.LANCZOS)
 im.paste(pic,(x,y))
 label(x+500,y+14,title,24,"#c6a879",True)
 # manual split
 words=subtitle.split();lines=[];line=""
 for w in words:
  test=(line+" "+w).strip()
  if d.textlength(test,font=font(21))>248 and line:lines.append(line);line=w
  else:line=test
 if line:lines.append(line)
 for j,line in enumerate(lines):label(x+500,y+65+j*30,line,21)
label(812,865,"38/38",47,"#f7ead1",True)
label(812,924,"fresh end-to-end assertions",23)
label(812,960,"No raid cargo was created or credited.",23)
label(812,991,"Two raiders absent at terminal.",23)
label(812,1032,"Native attack/contact/timing unchanged.",20)
label(42,1176,"Review only · Native empty raid pilot · No new conquest, ownership, or economy authority",22,"#c6a879",True)
im.save(o/"earthroot-empty-raid-board.jpg",quality=90)
