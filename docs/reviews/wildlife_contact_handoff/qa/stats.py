import csv,os,sys,numpy as n
from pathlib import Path
d=Path(os.environ['D'])
for case in sys.argv[1:]:
 p=d/case/'cap'
 if (p/'perf.csv').exists():
  rows=n.genfromtxt(p/'perf.csv',delimiter=',',names=True,dtype=None,encoding='utf8')
  for species in n.unique(rows['species']):
   for i in [1,4,12]:
    r=rows[(rows['count']==i)&(rows['species']==species)]
    assert len(r)==240
    # Discard the partial physics-to-idle interval immediately after warmup.
    r=r[1:]
    low=1000/n.sort(r['ms'])[-int(n.ceil(len(r)*0.01)):].mean()
    timing=[n.percentile(r[field],[50,95]) for field in ('ms','cpu_ms','physics_ms')]
    counters=[r['active'].mean()/i,r['queries'].mean(),r['draws'].mean()]
    print(case,species,i,*n.round(n.r_[n.ravel(timing),low,counters],3))
  continue
 r=list(csv.DictReader(open(p/'trace.csv')))
 for key,stage in dict.fromkeys((v['species'],v['stage']) for v in r):
  a=[v for v in r if v['species']==key and v['stage']==stage];take=lambda *k:n.array([[float(v[i]) for i in k] for v in a])
  active,st,gap,reach,err,grade,head,body=take('active','stance','gap','clamp','anchor','grade','head_delta','body_delta').T
  drift=n.linalg.norm(n.diff(take('sx','sz').reshape(-1,4,2),axis=0),axis=2).flatten()*60
  mask=(st[:-4]*st[4:])>0
  print(case,key,stage,len(a)//4,'active,duty,air,drift95,anchor99,reach95,minY,grade,head95,body95',n.round([active.mean(),st.mean(),(st.reshape(-1,4).sum(1)==0).mean(),n.percentile(drift[mask] if mask.any() else drift,95),n.percentile(err[st>0],99) if st.any() else 0,n.percentile(reach,95),gap.min(),grade.max(),n.percentile(head,95),n.percentile(body,95)],4))
