from pathlib import Path
import json, csv, os, re, hashlib
import argparse
args=argparse.ArgumentParser(); args.add_argument('case_root',type=Path); args.add_argument('out',type=Path); ns=args.parse_args()
root=ns.case_root
p=ns.out
p.mkdir(exist_ok=True)
fields=[]
rows=[]
cases=[]
for d in sorted(root.glob('economy*seed*')):
    source=d/'cap/economy-measurement.json'
    exit_file=d/'exit.txt'
    if not source.is_file() or not exit_file.is_file() or exit_file.read_text().strip()!='0': continue
    console=(d/'console.log').read_text(encoding='utf-8',errors='replace')
    stderr=(d/'stderr.log').read_text(encoding='utf-8',errors='replace')
    m=re.search(r'EARLY ECONOMY MEASUREMENT PASSED \((\d+) checks\)',console)
    if not m or stderr.strip(): continue
    x=json.loads(source.read_text(encoding='utf-8-sig'))
    base=x['checkpoints'][0]['resources']
    flags='candidate' if '--worker-tools-review' in x['flags'] else 'baseline'
    for y in x['checkpoints']:
        t=y.get('tool',{})
        row={'case':d.name,'seed':x['seed'],'initial_population':x['initial_population'],'mode':flags,'label':y['label'],'native_seconds':round(y['elapsed_native_seconds'],4),'wall_seconds':y['wall_seconds'],'population':y['population'],'housing':y['housing'],'hungry_residents':y['hungry_residents'],'tool_cycles':t.get('cycles'),'tool_services':t.get('services'),'tool_fallback_cycles':t.get('fallback_cycles'),'tool_serial':t.get('serial'),'tool_uses':t.get('uses'),'sample_count':y['sample_count'],'blocked_samples':y['no_target_or_blocked_samples']}
        for k in sorted(base):
            row[k+'_stock']=y['resources'][k]
            row[k+'_produced']=y['production'].get(k,0)
            row[k+'_spent']=y['consumed'].get(k,0)
            row[k+'_ledger_residual']=round(y['resources'][k]-base[k]-y['production'].get(k,0)+y['consumed'].get(k,0),3)
        rows.append(row)
    cases.append({'case':d.name,'mode':flags,'seed':x['seed'],'population':x['initial_population'],'checks':int(m[1]),'exit':0,'stderr_bytes':len(stderr.encode()),'case_measurement_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'last_checkpoint':x['checkpoints'][-1]['label']})
if rows:
    with (p/'economy_checkpoints.csv').open('w',newline='',encoding='utf-8') as f:
        w=csv.DictWriter(f,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
(p/'cases.json').write_text(json.dumps(cases,indent=2),encoding='utf-8')
for c in cases: print(c['case'],c['checks'],c['last_checkpoint'])
print('Total',sum(c['checks'] for c in cases),'checks; checkpoints',len(rows))
print('Largest ledger residual',max(abs(v) for r in rows for k,v in r.items() if k.endswith('_ledger_residual')))
