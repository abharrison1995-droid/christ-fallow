"""Exact approved GLB contracts and bone-local calibration probes for a staged batch."""
import hashlib,json,struct,pathlib,sys
import numpy as np
R=pathlib.Path.cwd()
B=sys.argv[1] if len(sys.argv)>1 else '01'
spec=json.loads((R/'docs/reviews/wildlife_motion_rollout/batch_specs.json').read_text())[B]
class GLB:
 def __init__(self,p):
  self.b=p.read_bytes();n=struct.unpack_from('<I',self.b,12)[0];self.g=json.loads(self.b[20:20+n]);self.buf=self.b[28+n:];self.ns=self.g['nodes'];self.skin=self.g['skins'][0];self.names=[self.ns[j]['name'] for j in self.skin['joints']];self.p={i:node['name'] for node in self.ns for i in node.get('children',[])};self.inv=self.arr(self.skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);self.mesh=next(n for n in self.ns if 'mesh' in n and 'skin' in n)
 def arr(self,i):
  a=self.g['accessors'][i];v=self.g['bufferViews'][a['bufferView']];fmt='<'+{5120:'b',5121:'B',5122:'h',5123:'H',5125:'I',5126:'f'}[a['componentType']]*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];sz=struct.calcsize(fmt);off=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',sz);return np.asarray([struct.unpack_from(fmt,self.buf,off+k*stride) for k in range(a['count'])])
 def rig(self): return [(self.ns[j]['name'],self.p.get(j),{k:self.ns[j].get(k) for k in ['translation','rotation','scale','matrix']}) for j in self.skin['joints']]
 def tracks(self):return {a['name']:{(self.ns[ch['target']['node']]['name'],ch['target']['path']):(self.arr(a['samplers'][ch['sampler']]['input']),self.arr(a['samplers'][ch['sampler']]['output']),a['samplers'][ch['sampler']].get('interpolation','LINEAR')) for ch in a['channels']} for a in self.g['animations']}
 def markers(self):return {n['name']:(self.p.get(i),{k:n.get(k) for k in ['translation','rotation','scale','matrix']}) for i,n in enumerate(self.ns) if n.get('name','').startswith('HitZone_')}
 def triangles(self):
  total=0
  for m in self.g['meshes']:
   for p in m['primitives']:
    n=self.g['accessors'][p.get('indices',p['attributes']['POSITION'])]['count'];mode=p.get('mode',4)
    total+=n//3 if mode==4 else max(0,n-2) if mode in (5,6) else 0
  return total
 def receipt(self):return dict(sha256=hashlib.sha256(self.b).hexdigest(),triangles=self.triangles(),joints=len(self.skin['joints']),clips=list(self.tracks()),markers=self.markers())
 def weighted(self,bone):
  if bone not in self.names:return None
  j=self.names.index(bone);pts=[]
  for pr in self.g['meshes'][self.mesh['mesh']]['primitives']:
   a=pr['attributes'];x=self.arr(a['POSITION']);w=self.arr(a['WEIGHTS_0']).astype(float);w/=np.maximum(w.sum(1,keepdims=True),1e-12);ji=self.arr(a['JOINTS_0']);pts.extend(x[np.sum(w*(ji==j),axis=1)>.55])
  if not pts:return None
  xyz=np.asarray(pts);local=(np.c_[xyz,np.ones(len(xyz))]@self.inv[j].T)[:,:3];low=int(np.argmin(xyz[:,1]))
  return {'vertices':len(xyz),'median_local':np.round(np.median(local,axis=0),4).tolist(),'lowest_local':np.round(local[low],8).tolist(),'lowest_mesh':np.round(xyz[low],8).tolist()}
out={}
for k in spec['species']:
 a,b=[GLB(pathlib.Path('assets/models')/d/(k+'.glb')) for d in ['wildlife/regional','regional_review']];x,y=a.tracks(),b.tracks()
 result={'legacy':a.receipt(),'candidate':b.receipt(),'rig_exact':a.rig()==b.rig(),'bind_exact':np.array_equal(a.arr(a.skin['inverseBindMatrices']),b.arr(b.skin['inverseBindMatrices'])),'marker_nodes_exact':a.markers()==b.markers(),'source_tracks_exact':{}}
 for n,t in x.items():result['source_tracks_exact'][n]=n in y and t.keys()==y[n].keys() and all(np.array_equal(t[i][0],y[n][i][0]) and np.array_equal(t[i][1],y[n][i][1]) and t[i][2]==y[n][i][2] for i in t)
 result['marker_weighted_calibration']={n:b.weighted(v[0]) for n,v in b.markers().items()}
 result['foot_weighted_calibration']={n:b.weighted(n) for n in b.names if n.startswith('Foot')}
 out[k]=result
print(json.dumps(out,indent=2))
