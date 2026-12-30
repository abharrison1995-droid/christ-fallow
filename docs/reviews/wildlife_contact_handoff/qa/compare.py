import numpy as np,os,sys,csv
from pathlib import Path
d=Path(os.environ['D'])
def traces(case):return {(r['species'],r['stage'],int(r['tick']),int(r['leg'])):r for r in csv.DictReader((d/case/'cap/trace.csv').open())}
a,b=map(traces,sys.argv[1:3])
for key,stage in dict.fromkeys(k[:2] for k in b):
 pairs=[k for k in b if k[:2]==(key,stage) and k in a]
 def array(c,*cols):return np.array([[float(c[k][i]) for i in cols] for k in pairs])
 pos=lambda c:array(c,'x','y','z')
 vel=lambda c:np.linalg.norm(np.diff(array(c,'sx','sz').reshape(-1,4,2),axis=0),axis=2).flatten()*60
 active,stance,err,reach,queries,grade=array(b,'active','stance','anchor','clamp','queries','grade').T
 am=active==1
 if not am.any():print('INACTIVE',key,stage);continue
 sm=stance==1
 mask=sm[:-4]&sm[4:]
 valid=np.diff([k[2] for k in pairs[::4]])==1
 mask &= np.repeat(valid,4)
 pct=lambda v,p=95: float(np.percentile(v,p)) if len(v) else -1
 metrics=[len(pairs)//4,am.mean(),queries.max(),grade.max(),np.max(abs(pos(a)-pos(b))),np.max(abs(array(a,'speed')-array(b,'speed'))),sm[am].mean(),(stance.reshape(-1,4)[am[::4]].sum(1)==0).mean(),int(mask.sum()),pct(vel(a)[mask]),pct(vel(b)[mask]),pct(err[sm],99),pct(reach[am]),array(a,'gap')[am].min(),array(b,'gap')[am].min(),pct(array(b,'head_delta')[am]),pct(array(b,'body_delta')[am])]
 print(','.join([key,stage]+[str(round(x,6)) for x in metrics]))
