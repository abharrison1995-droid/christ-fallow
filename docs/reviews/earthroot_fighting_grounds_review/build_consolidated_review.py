from pathlib import Path
from PIL import Image
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.lib.utils import ImageReader
import sys,io
p=Path(sys.argv[1]);last_sha=sys.argv[2];last_metrics=sys.argv[3];last_boundary=sys.argv[4]
out=p/'Christ-Fallow-Living-Liberated-Settlements-review.pdf'
C=canvas.Canvas(str(out),pagesize=(1152,720));W,H=1152,720
bg='#1e2421'; sand='#e8d3a4'; fg='#e9e6d8'; muted='#b8c1b9'; block='#303b34'
root='https://github.com/abharrison1995-droid/christ-fallow/tree/'
rows=[
 ('01','Corruption appearances','little-steve/earthroot-corruption-review','b81d1518e7eaf447d579c8ace39bbc9e775cb1d0','74/74 visual, 16/16 cold, 184/184 authored native regression','Six reversible visual states; general site-level possession authority held.'),
 ('02','First supper','little-steve/liberated-supper-review','7763f5ecf79cf4cb4b72f2c8c7515b64899a5f19','17/17 authored, 17/17 cold, 13/13 owned, 8/8 off','Same survivor lanes at real rebuilt hearth; neutral Food ledger absent.'),
 ('03','Food security','little-steve/earthroot-food-stock-review','deaea1ebeffb8291161a02a814ef831ef5445265','32/32 real stock delivery, 13/13 cold/midnight','True credited stock, 528-triangle rack; single-owner site only.'),
 ('04','Civilian refuge','little-steve/earthroot-civilian-shelter-review','315b7a233ad05f165860231bcfdab9e55fcce487','18/18 actual, 10/10 cold, 7/7 off','One prepared carrier; staged retreat, no new battle damage.'),
 ('05','Fighting grounds','little-steve/earthroot-fighting-grounds-review',last_sha,last_metrics,last_boundary),
]
def tx(x,y,t,sz=12,col=fg,bold=False):
 C.setFont('Helvetica-Bold' if bold else 'Helvetica',sz);C.setFillColor(HexColor(col));C.drawString(x,y,t)
def start():
 C.setFillColor(HexColor(bg));C.rect(0,0,W,H,fill=1,stroke=0)
def footer(i,n):
 tx(34,19,'CHRIST FALLOW  |  LITTLE STEVE  |  ISOLATED REVIEW  |  1 JAN 2027',9,muted)
 tx(1090,19,f'{i} / {n}',9,muted)
def picture(path,region=(28,42,1096,630)):
 im=Image.open(path).convert('RGB');im.thumbnail((1300,850));b=io.BytesIO();im.save(b,'JPEG',quality=86);b.seek(0)
 C.drawImage(ImageReader(b),*region,preserveAspectRatio=True,anchor='c')
start()
tx(32,669,'LIVING LIBERATED SETTLEMENTS / HANDOVER',32,sand,True)
tx(35,639,'Earthroot isolated cumulative review lineage • no default activation • exact published branches',13,muted)
for i,(num,name,branch,sha,metrics,summary) in enumerate(rows):
 y=528-i*100
 C.setFillColor(HexColor(block));C.rect(34,y,1084,91,fill=1,stroke=0)
 tx(47,y+53,num,26,sand,True);tx(107,y+60,name,16,fg,True);tx(107,y+39,branch,11,sand)
 tx(107,y+19,sha,10,muted)
 C.linkURL(root+branch,(106,y+34,474,y+53),relative=0,thickness=0)
 tx(510,y+59,metrics,12,sand,True);tx(510,y+35,summary,11,fg)
tx(35,78,'Base: published Earthroot EN4 416fcaf764f2096caa5e1a0029bc7cc993d16cbf. Earlier four-stage review remains separately available.',11,muted)
tx(35,52,'Conditional integration only. Held cases and exact native checks are retained in each review, not hidden by art previews.',11,muted)
footer(1,8); C.showPage()
for i in range(2,5):
 start();picture(p/'corruption-pdf-render'/f'page-{i}.png',(12,30,1128,680));footer(i,8);C.showPage()
for i,name in enumerate(['liberated-supper-board.jpg','earthroot-food-stock-board.jpg','earthroot-shelter-board.jpg','earthroot-fighting-grounds-board.jpg'],5):
 start();picture(p/name,(20,40,1112,640));footer(i,8);C.showPage()
C.save();print(out,out.stat().st_size)
