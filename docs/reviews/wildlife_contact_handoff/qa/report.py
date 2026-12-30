from pathlib import Path
import os,sys,csv,numpy as np,collections,subprocess
d=Path(os.environ['D'])
fields='species,stage,ticks,active,peak_queries,max_grade,root_delta,speed_delta,duty,air_fraction,persistent_samples,original_drift95,pilot_drift95,anchor99,reach95,original_gap_min,pilot_gap_min,head_bone_delta95,body_bone_delta95'
a,b=sys.argv[1:3]
with (d/'results.csv').open('w') as out:
 print(fields,file=out)
 for base,case in [('before',a),('terrainBase',b)]:
  subprocess.run([sys.executable,d/'compare.py',base,case],stdout=out,check=True)
checks=collections.Counter()
for line in (d/a/'console.log').read_text().splitlines():
 if not line.startswith('PROBE '): continue
 _,k,s,z,v=line.split()
 zone=z.split('_')[0]
 checks[(k,zone,'all')]+=1
 checks[(k,zone,'correct' if int(v)==['Head','Body','Legs'].index(zone) else 'miss' if int(v)==-1 else 'other')]+=1
with (d/'contacts.csv').open('w') as out:
 print('species,zone,probes,correct,miss,other',file=out)
 for k,z in sorted(set((k,z) for k,z,c in checks)):
  print(k,z,*[checks[k,z,c] for c in ['all','correct','miss','other']],sep=',',file=out)
