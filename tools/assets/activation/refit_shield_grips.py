"""Deterministic visual-only refit of exact approved shield GLBs.
Preserve the complete front/side exterior, source triangle topology and
materials. Extend only the existing rear bail and its leather wrap; author
an invisible Grip anchor at the wrap's actual centre. No gameplay geometry.
"""
import hashlib, json, math, struct
from pathlib import Path
from collections import defaultdict
import numpy as np

ROOT=Path(__file__).resolve().parents[3]
SRC=json.loads((ROOT/'scripts/entities/weapons30.json').read_text())
OUT=ROOT/'assets/models/gear/activation_shields'
OUT.mkdir(exist_ok=True)
SPECS={
 'WOOD_SHIELD':('wood_shield', 'Mat_Wood', -0.08, -0.002, 0.03),
 'BONE_SHIELD':('bone_shield','Mat_Bone',-0.08,-0.002,0.03),
 'HIDE_BUCKLER':('hide_buckler','Mat_Wood',0.045,-0.047,-0.09),
}
TYPES={5120:'b',5121:'B',5122:'h',5123:'H',5125:'I',5126:'f'}
WIDTHS={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def decode(path):
 data=path.read_bytes()
 size=struct.unpack_from('<I',data,12)[0];doc=json.loads(data[20:20+size])
 return doc,bytearray(data[28+size:])
def accessor(doc,buf,i,values=None):
 a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']]
 fmt='<'+TYPES[a['componentType']]*WIDTHS[a['type']];sz=struct.calcsize(fmt)
 off=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',sz)
 if values is None:return np.array([struct.unpack_from(fmt,buf,off+k*stride) for k in range(a['count'])])
 assert a['componentType']==5126 and len(values)==a['count']
 for k,p in enumerate(values):struct.pack_into(fmt,buf,off+k*stride,*p)
 if 'min' in a:a['min']=values.min(0).tolist()
 if 'max' in a:a['max']=values.max(0).tolist()
def components(vs,fs):
 lookup={};weld=[]
 for v in vs:
  key=tuple(np.round(v,5))
  if key not in lookup:lookup[key]=len(lookup)
  weld.append(lookup[key])
 parent=list(range(len(lookup)))
 def root(x):
  while parent[x]!=x:parent[x]=parent[parent[x]];x=parent[x]
  return x
 for f in fs:
  a,b,c=[weld[j] for j in f];parent[root(b)]=root(a);parent[root(c)]=root(a)
 groups=defaultdict(list)
 for i,f in enumerate(fs):groups[root(weld[f[0]])].append(i)
 return [np.unique(fs[g]) for g in groups.values()]
def encode(doc,buf,path):
 raw=json.dumps(doc,separators=(',',':')).encode()
 raw+=b' ' * ((-len(raw))%4);buf+=b'\x00'*((-len(buf))%4)
 path.write_bytes(struct.pack('<4sII',b'glTF',2,12+8+len(raw)+8+len(buf))+struct.pack('<I4s',len(raw),b'JSON')+raw+struct.pack('<I4s',len(buf),b'BIN\x00')+buf)
receipt={}
for old,row in SRC.items():
 if row['id'] not in SPECS:continue
 id=row['id'];name,support_mat,shift,threshold,anchor=SPECS[id]
 src=ROOT/row['path'].removeprefix('res://')
 assert hashlib.sha256(src.read_bytes()).hexdigest()==row['sha256'],src
 doc,buf=decode(src)
 assert len(doc['meshes'])==1 and len(doc['nodes'])==1
 original_buf=bytes(buf)
 edited=set();centres={};report=[]
 for p in doc['meshes'][0]['primitives']:
  mat=doc['materials'][p['material']]['name']
  if mat not in ['Mat_Leather',support_mat]:continue
  ia=p['attributes']['POSITION'];ina=p['attributes']['NORMAL']
  vs=accessor(doc,buf,ia);norm=accessor(doc,buf,ina)
  fs=accessor(doc,buf,p['indices']).reshape(-1,3)
  candidates=[]
  for ids in components(vs,fs):
   lo,hi=vs[ids].min(0),vs[ids].max(0)
   rear=lo[2]<0 if id!='HIDE_BUCKLER' else hi[2]>-.06
   if rear and max(abs(lo[1]),abs(hi[1]))<.035 and len(ids)>10:
    candidates.append(ids)
  assert len(candidates)==1,(id,mat,len(candidates))
  vi=candidates[0];old_v=vs[vi].copy()
  if mat=='Mat_Leather':
   # Widen the existing horizontal wrapped grasp span to 0.21 m.
   xmid=(old_v[:,0].min()+old_v[:,0].max())*.5
   sx=.21/(old_v[:,0].max()-old_v[:,0].min())
   vs[vi,0]=xmid+(old_v[:,0]-xmid)*sx
   vs[vi,2]+=shift
   norm[vi,0]/=sx
   centres['grip']=(vs[vi].min(0)+vs[vi].max(0))*.5
  else:
   # Move the bail's rear section with the strap. Keep the original
   # attachment ends/front exactly fixed, stretch the existing posts.
   z=old_v[:,2];t=np.clip((z-anchor)/(threshold-anchor),0,1)
   vs[vi,2]=z+shift*t
   derivative=np.where((t>0)&(t<1),1+shift/(threshold-anchor),1)
   norm[vi,2]/=derivative
  norm[vi]/=np.maximum(np.linalg.norm(norm[vi],axis=1,keepdims=True),1e-12)
  assert ia not in edited and ina not in edited
  accessor(doc,buf,ia,vs);accessor(doc,buf,ina,norm);edited.update([ia,ina])
  report.append({'material':mat,'vertices':int(len(vi)),'before_bounds':[old_v.min(0).tolist(),old_v.max(0).tolist()],'after_bounds':[vs[vi].min(0).tolist(),vs[vi].max(0).tolist()]})
 assert len(report)==2 and 'grip' in centres
 # Marker's Y axis is the horizontal local +X handle axis.
 grip=centres['grip'].tolist();n=len(doc['nodes'])
 doc['nodes'].append({'name':'Grip','translation':grip,'rotation':[0,0,-math.sqrt(.5),math.sqrt(.5)]})
 doc['scenes'][doc.get('scene',0)]['nodes'].append(n)
 dest=OUT/(name+'_gripfit.glb');encode(doc,buf,dest)
 receipt[old]={'id':id,'approved_source':row['path'],'approved_sha256':row['sha256'],'path':'res://'+str(dest.relative_to(ROOT)),'sha256':hashlib.sha256(dest.read_bytes()).hexdigest(),'grip':grip,'triangles':row['triangles'],'edited_components':report}
(ROOT/'scripts/entities/shield_grip_activation.json').write_text(json.dumps(receipt,indent=2)+'\n')
print(json.dumps(receipt,indent=2))
