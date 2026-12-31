from pathlib import Path
import sys,json
from reportlab.pdfgen import canvas
from reportlab.lib.pagesizes import landscape,A4
from reportlab.lib.utils import ImageReader
from reportlab.lib.colors import HexColor
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import Paragraph
from reportlab.lib.enums import TA_LEFT

root=Path(sys.argv[1])
m=json.loads((root/'MANIFEST.json').read_text(encoding='utf-8-sig'))
dest=Path(sys.argv[2]); sha=sys.argv[3]
W,H=landscape(A4); c=canvas.Canvas(str(dest),pagesize=(W,H))
BG='#171d1b'; INK='#e7e6da'; MUTED='#bbc7b5'; GOLD='#d6b47b'; GREEN='#b0d49f'; HOLD='#f0ba93'
total=11
regions={'home':'Awakening Valley','forest':'Sunbough Forest','shore':'Reedwater Shore','ridge':'Earthroot Highlands','badlands':'Embercrest Badlands','canyon':'Splitstone Canyon','peaks':'Crown Peaks','marsh':'Fen Marsh'}
motifs={
 'home':'Open home groups around a shared hearth and branching earth approaches',
 'forest':'Home clusters worked into native woodland clearings',
 'shore':'Linear home rows and packed-reed approaches on dry ground',
 'ridge':'Contour-spaced dwellings and stone access network',
 'badlands':'Dry terrace home groups and a modest lookout/entry landmark',
 'canyon':'Staggered shelter positions beside the dry passage',
 'peaks':'Compact hearth court beside the mountain terrain',
 'marsh':'Separated reed-dressed home clusters and linked packed-mat approaches',
}
def label(x,y,t,size=11,col=INK,bold=False):
 c.setFillColor(HexColor(col)); c.setFont('Helvetica-Bold' if bold else 'Helvetica',size); c.drawString(x,y,str(t))
def wrap(x,y,t,width=740,size=11,col=INK):
 p=Paragraph(t,ParagraphStyle('body',fontName='Helvetica',fontSize=size,leading=size*1.35,textColor=HexColor(col),alignment=TA_LEFT))
 _,h=p.wrap(width,2000);p.drawOn(c,x,y-h);return y-h
def page(i,title,tag):
 c.setFillColor(HexColor(BG));c.rect(0,0,W,H,fill=1,stroke=0)
 label(32,H-31,'CHRIST FALLOW  /  REGIONAL SETTLEMENTS',10,GOLD,True)
 label(32,H-63,title,23,INK,True)
 c.setStrokeColor(HexColor('#53635a'));c.line(32,36,W-32,36)
 label(32,22,'Little Steve | Isolated Godot preview | '+tag,9,MUTED)
 label(W-70,22,f'{i} / {total}',9,MUTED)
def image(case,name,x,top,width):
 path=root/case/name
 if not path.is_file():
  label(x,top-20,'Capture unavailable',12,HOLD);return top-24
 im=ImageReader(str(path));iw,ih=im.getSize();height=width*ih/iw
 c.drawImage(im,x,top-height,width=width,height=height)
 return top-height
def find(region,tier):
 return next(x for x in m['layouts'] if x['region']==region and x['tier']==tier)
def stats(row):
 h=row['initial_homes']
 return f"{h['occupied']} residents | {h['capacity']} usable beds | {h['vacancies']} spare"
def condition(row):
 return 'CONDITIONAL GO' if row['failures']==0 and row['exit']==0 else 'HOLD'
page(1,'Small beginnings • living settlements','Consolidated review')
y=H-108
label(34,y,str(len(m['layouts'])),34,GOLD,True);label(89,y+9,'regional concepts',14,MUTED,True)
label(310,y,'2',34,GREEN,True);label(343,y+9,'native growth pilots',14,MUTED,True)
label(595,y,str(m['passed_layouts']),34,GREEN,True);label(650,y+9,'qualified layouts',14,MUTED,True)
y=wrap(34,y-35,'<b>What changes:</b> capitals remain the large civic centres. Towns have a modest service and craft programme, a chieftain, native resource nodes, four starter huts and a connected access network. Small tribes start with two homes, hearth and storage; six residents, not miniature capital clones.',W-68,12)
y=wrap(34,y-18,'<b>Growth proof:</b> Earthroot town and Fen Marsh tribe used the native day, household, food, builder and save paths. A parent-linked birth, housing demand, affordability and a dry reserve plot produced one paid blueprint and a real builder-built dwelling. Existing resident IDs and home/slot claims persisted. Separate controls block birth without real food or physical space.',W-68,11)
y=wrap(34,y-18,'<b>Test receipts:</b> '+m['summary'],W-68,11)
y=wrap(34,y-18,'<b>Decision:</b> review-only. No permanent sites, names, lore, ownership, settlement tier switch or new campaign default. Multiple sites for one faction need their own stable registry, resident balances and scouting records. Native homes currently use exterior rest slots; no walk-in interior claimed.',W-68,11)
label(34,y-22,'Base: 615f0da6bc780a49c63aae023b6004b30a4cdd31',10,MUTED)
label(34,y-38,'Published: '+sha,10,MUTED)
label(34,y-54,'Branch little-steve/regional-town-growth',10,MUTED)
c.showPage()
for i,(region,tier) in enumerate((('ridge','town'),('marsh','tribal')),2):
 r=find(region,tier); case=r['case']; g=r['growth']
 page(i,regions[region]+'  /  '+tier.capitalize()+' growth proof','Actual native work and construction')
 label(32,H-96,f"{g['start_pop']} to {g['end_pop']} residents    •    {g['start_beds']} to {g['end_beds']} usable beds    •    new home paid once",14,GREEN,True)
 y=H-120; width=335
 for k,(name,desc) in enumerate([('initial-overview.jpg','01  Starting native settlement'),('growth-blueprint.jpg','02  Affordable plot and blueprint'),('growth-midbuild.jpg','03  Real worker building'),('growth-complete.jpg','04  New home, connected path')]):
  x=32+(k%2)*((W-64+14)/2); top=y-(k//2)*216
  label(x,top+5,desc,10,MUTED,True)
  image(case,name,x,top-3,width)
 label(32,48,g['night_summary']+' | '+g['continue_summary'],10,GREEN,True)
 c.showPage()
for i,(region,title) in enumerate(regions.items(),4):
 t=find(region,'town');v=find(region,'tribal')
 page(i,title,'Two independent settlement-size concepts')
 identity=t.get('identity','Native regional lineage')
 y=wrap(32,H-84,identity,W-64,12,GOLD)
 y=wrap(32,y-8,motifs[region],W-64,10,MUTED)
 top=y-15
 for k,(r,tag) in enumerate([(t,'TOWN / modest service centre'),(v,'TRIBAL / basic founding settlement')]):
  x=32+k*((W-64+14)/2)
  label(x,top,tag,13,INK,True)
  bottom=image(r['case'],'initial-overview.jpg',x,top-14,375)
  label(x,bottom-17,stats(r),10,GREEN if r['failures']==0 else HOLD,True)
  text=f"{r['initial_buildings']} native buildings | {r['plots']} future plots | {r['checks']-r['failures']}/{r['checks']} checks"
  label(x,bottom-33,text,10,MUTED)
  label(x,bottom-49,condition(r),10,GREEN if r['failures']==0 else HOLD,True)
  if r.get('note'):
   wrap(x,bottom-62,r['note'],375,9,HOLD if r['failures'] else MUTED)
 y2=96
 wrap(32,y2,'All views are actual rendered engine fixtures with existing approved tribe dressing and native terrain. Roads/approaches are review surfaces, not permanent world placement. No automatic roster or campaign change.',W-64,10,MUTED)
 c.showPage()
c.save()
