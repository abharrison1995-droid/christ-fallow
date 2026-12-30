import csv,os,sys,numpy as n
from pathlib import Path
d=Path(os.environ['D'])
for case in sys.argv[1:]:
 p=d/case/'cap'
 if (p/'perf.csv').exists():
  rows=n.loadtxt(p/'perf.csv',delimiter=',',skiprows=1)
  for i in [1,4,12]:
   r=rows[rows[:,0]==i]
   print(case,i,'frame/physics/process avg active, queries',n.round(n.percentile(r[:,[2,4,3]],[50,95],axis=0).flatten(),3),r[:,5:].mean(axis=0).round(2))
  continue
 r=list(csv.DictReader(open(p/'trace.csv')))
 for key,stage in dict.fromkeys((v['species'],v['stage']) for v in r):
  a=[v for v in r if v['species']==key and v['stage']==stage];take=lambda *k:n.array([[float(v[i]) for i in k] for v in a])
  active,st,gap,reach,err,grade,head,body=take('active','stance','gap','clamp','anchor','grade','head_delta','body_delta').T
  drift=n.linalg.norm(n.diff(take('sx','sz').reshape(-1,4,2),axis=0),axis=2).flatten()*60
  mask=(st[:-4]*st[4:])>0
  print(case,key,stage,len(a)//4,'active,duty,air,drift95,anchor99,reach95,minY,grade,head95,body95',n.round([active.mean(),st.mean(),(st.reshape(-1,4).sum(1)==0).mean(),n.percentile(drift[mask] if mask.any() else drift,95),n.percentile(err[st>0],99) if st.any() else 0,n.percentile(reach,95),gap.min(),grade.max(),n.percentile(head,95),n.percentile(body,95)],4))
