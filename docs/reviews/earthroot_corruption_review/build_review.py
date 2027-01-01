import sys, json, pathlib, io
from PIL import Image
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import ImageReader
root=pathlib.Path(sys.argv[1]); dest=pathlib.Path(sys.argv[2]); cold=sys.argv[3]
out=dest/'Christ-Fallow-Earthroot-corruption-review.pdf'
C=canvas.Canvas(str(out),pagesize=(1152,720))
W,H=1152,720
bg='#1E2421'; fg='#E9E6D8'; sand='#E8D3A4'; muted='#B8C1B9'; block='#303B34'
def text(x,y,t,sz=12,c=fg,b=False):
 C.setFont('Helvetica-Bold' if b else 'Helvetica',sz); C.setFillColor(HexColor(c)); C.drawString(x,y,t)
def footer(n):
 text(34,18,'CHRIST FALLOW  |  LITTLE STEVE  |  EARTHROOT VISUAL REVIEW  |  1 JAN 2027',9,muted)
 text(1095,18,f'{n} / 4',9,muted)
def start(title,sub):
 C.setFillColor(HexColor(bg)); C.rect(0,0,W,H,fill=1,stroke=0)
 text(32,665,title,30,sand,True); text(34,635,sub,13,muted)
def img(path,x,y,w=255,h=144):
 im=Image.open(path).convert('RGB');im.thumbnail((510,288));bio=io.BytesIO();im.save(bio,'JPEG',quality=84);bio.seek(0)
 C.drawImage(ImageReader(bio),x,y,w,h,preserveAspectRatio=True,anchor='c')
start('EARTHROOT / SIX CORRUPTION APPEARANCES','Three native settlement sizes  •  Healthy → tainted → possessed → restored')
text(34,583,'CONDITIONAL GO — presentation only',24,sand,True)
text(34,550,'74/74  final reversible visual and identity checks  |  '+cold+'  cold Continue  |  184/184  native first-camp regression',15,fg,True)
C.setFillColor(HexColor(block));C.rect(34,385,1084,128,fill=1,stroke=0)
text(48,485,'01  TAINTED',18,sand,True)
text(48,458,'Subdued dusty grey-green and weathered hide; one pale binding.',14)
text(48,423,'02  POSSESSED',18,sand,True)
text(48,396,'Muted dark plum/charcoal, crossed pale binding and cut textile ends. No altered structure or collision.',14)
text(34,340,'KEEP ORIGINAL IDENTITY',15,sand,True)
text(34,316,'Exact original material objects and transforms restored, no new faction, resident or settlement identity.',14)
text(34,294,'Palette copies are scoped per site/state; shared originals are never mutated. Nearby settlement unaffected.',14)
text(34,246,'INTEGRATION BOUNDARY',15,sand,True)
text(34,220,'Actual authored first-camp victory and save/Continue passed the existing staged-damage verifier.',14)
text(34,198,'Ordinary capital, town and camp have no native possession authority on this base. Their restoration is a visual test,',14)
text(34,176,'not a qualified gameplay conquest. Big Steve must wire a verified native site-state transition before activation.',14)
text(34,132,'Base 416fcaf764f2096caa5e1a0029bc7cc993d16cbf  •  Godot 4.8 Forward+  •  No default switch',12,muted)
text(34,102,'Review scopes only: provisional Earthroot layouts, no blanket region activation, no change to game combat or balance.',12,muted)
footer(1);C.showPage()
for idx,tier in enumerate(['TRIBAL CAMP','MINOR TOWN','CAPITAL']):
 start(tier+' / MATCHED STATES','Original native buildings and residents  •  Two complete reversible cycles')
 stages=['normal','tainted','possessed','restored']
 for i,stage in enumerate(stages):text(34+276*i,608,stage.upper() if stage!='restored' else 'RESTORED (VISUAL)',13,sand,True)
 for row,(cycle,close,lab) in enumerate([(0,False,'NOON / OVERVIEW'),(0,True,'NOON / HEARTH CLOSE'),(1,True,'DUSK / HEARTH CLOSE')]):
  y=443-row*175
  text(34,y+148,lab,9,muted)
  for i,stage in enumerate(stages):img(root/f'{idx}-{cycle}-{stage}{"-close" if close else ""}.jpg',34+i*276,y)
 footer(idx+2);C.showPage()
C.save()
print(out,out.stat().st_size)
