import pathlib, hashlib, json, struct, numpy as np
class GLB:
 def __init__(self,p):
  self.b=p.read_bytes();n=struct.unpack_from('<I',self.b,12)[0];self.g=json.loads(self.b[20:20+n]);self.buf=self.b[28+n:];self.ns=self.g['nodes'];self.skin=self.g['skins'][0]
 def arr(self,i):
  a=self.g['accessors'][i];v=self.g['bufferViews'][a['bufferView']];fmt='<'+{5120:'b',5121:'B',5122:'h',5123:'H',5125:'I',5126:'f'}[a['componentType']]*{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']];sz=struct.calcsize(fmt);off=v.get('byteOffset',0)+a.get('byteOffset',0);stride=v.get('byteStride',sz);return np.asarray([struct.unpack_from(fmt,self.buf,off+k*stride) for k in range(a['count'])])
 def rig(self):
  parents={i:node['name'] for node in self.ns for i in node.get('children',[])};return [(self.ns[j]['name'],parents.get(j),{k:self.ns[j].get(k) for k in ['translation','rotation','scale','matrix']}) for j in self.skin['joints']]
 def tracks(self):
  return {a['name']:{(self.ns[ch['target']['node']]['name'],ch['target']['path']):(self.arr(a['samplers'][ch['sampler']]['input']),self.arr(a['samplers'][ch['sampler']]['output']),a['samplers'][ch['sampler']].get('interpolation','LINEAR')) for ch in a['channels']} for a in self.g['animations']}
 def markers(self):
  parents={i:node['name'] for node in self.ns for i in node.get('children',[])};return {n['name']:(parents.get(i),{k:n.get(k) for k in ['translation','rotation','scale','matrix']}) for i,n in enumerate(self.ns) if n.get('name','').startswith('HitZone_')}
 def receipt(self):
  return dict(sha256=hashlib.sha256(self.b).hexdigest(),triangles=sum(self.g['accessors'][p['indices']]['count']//3 for m in self.g['meshes'] for p in m['primitives']),joints=len(self.skin['joints']),clips=list(self.tracks()),markers=self.markers())
out={}
for s in ['european_mouflon','wild_yak']:
 a,b=[GLB(pathlib.Path('assets/models')/d/'earthroot_highlands'/(s+'.glb')) for d in ['wildlife/regional','regional_review']];x,y=a.tracks(),b.tracks();result=dict(legacy=a.receipt(),candidate=b.receipt(),rig_exact=a.rig()==b.rig(),bind_exact=np.array_equal(a.arr(a.skin['inverseBindMatrices']),b.arr(b.skin['inverseBindMatrices'])),marker_nodes_exact=a.markers()==b.markers(),source_tracks_exact={})
 for k,t in x.items(): result['source_tracks_exact'][k]=t.keys()==y[k].keys() and all(np.array_equal(t[i][0],y[k][i][0]) and np.array_equal(t[i][1],y[k][i][1]) and t[i][2]==y[k][i][2] for i in t)
 assert result['rig_exact'] and result['bind_exact'] and result['marker_nodes_exact'] and all(result['source_tracks_exact'].values())
 out[s]=result
print(json.dumps(out,indent=2))
