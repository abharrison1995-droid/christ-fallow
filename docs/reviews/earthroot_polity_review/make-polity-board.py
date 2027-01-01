from PIL import Image,ImageDraw,ImageFont,ImageOps
from pathlib import Path
import os
root=Path(os.environ["R5_Q"])/"earthrootraidcamps_r5_07finalterms"/"cap"
output=Path(os.environ["R5_OUT"])
im=Image.new("RGB",(1600,1050),"#161713");d=ImageDraw.Draw(im)
def font(s,b=False):return ImageFont.truetype("C:/Windows/Fonts/"+("arialbd.ttf" if b else "arial.ttf"),s)
def text(x,y,t,s=25,col="#ecdfcc",b=False):d.text((x,y),t,font=font(s,b),fill=col)
text(42,24,"CHRIST FALLOW  |  NEGOTIATED TRIBAL INFLUENCE",24,"#c6a879",True)
text(42,66,"Two tribes. One treaty. Still two homes.",44,"#f7ead1",True)
text(42,125,"Controlled mutual acceptance, not AI surrender or annexation.",28)
for i,(fid,title,detail) in enumerate([(7,"CAMP A  |  OVERLORD","Chief 214 + five residents"),(8,"CAMP B  |  SUBJECT","Chief 220, retained advisory office")]):
 x=42+i*770;y=188
 src=Image.open(root/f"polity-{fid}.jpg")
 im.paste(ImageOps.fit(src,(735,415),Image.Resampling.LANCZOS),(x,y))
 text(x,y+425,title,25,"#c6a879",True);text(x,y+465,detail,25)
text(42,735,"Native opinion 0 to 50  |  Loyalty 62 to 62.5 at real midnight",31,"#f7ead1",True)
text(42,789,"Camp A food 67 to 59; Camp B food 127 to 119. Both paid their own eight.",25)
text(42,835,"The outside deputy's nomination is held. No foreign bed, ration payer or command authority.",24)
text(42,880,"The original chief keeps office, appearance, family and homes. No territory or taxes transfer.",24)
text(42,952,"ACTUAL ENGINE CAPTURES  |  Review-only explicit consent  |  Autonomous conquest not enabled",22,"#c6a879",True)
im.save(output/"earthroot-polity-board.jpg",quality=91)
