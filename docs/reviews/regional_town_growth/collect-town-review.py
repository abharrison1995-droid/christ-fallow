from pathlib import Path
import json,os,re,sys,hashlib,shutil
root=Path(os.environ['TEMP'])/'cfo10w30'
dest=Path(sys.argv[1]);dest.mkdir(parents=True,exist_ok=True)
mapping=json.loads(Path(sys.argv[2]).read_text(encoding='utf-8-sig'))
regions=['home','forest','shore','ridge','badlands','canyon','peaks','marsh']
reports=[]; receipts=[]
def copy_case(case,include_captures=True):
 src=root/case
 exit_code=int((src/'exit.txt').read_text().strip())
 console=(src/'console.log').read_text(encoding='utf-8',errors='replace')
 stderr=(src/'stderr.log').read_text(encoding='utf-8',errors='replace')
 receipt={'case':case,'exit':exit_code,'summary':[x for x in console.splitlines() if x.startswith(('TOWN VERIFICATION','TOWN CONTINUE'))],
          'failed_lines':[x for x in console.splitlines() if x.startswith('FAIL ')], 'script_errors':[x for x in stderr.splitlines() if 'SCRIPT ERROR' in x or 'Parse Error' in x], 'files':[]}
 raw=dest/'raw'/case;raw.mkdir(parents=True,exist_ok=True)
 for name in ['command.txt','console.log','stderr.log','exit.txt']:
  f=src/name;to=raw/name;shutil.copyfile(f,to)
  receipt['files'].append({'path':str(to.relative_to(dest)).replace('\\','/'),'sha256':hashlib.sha256(to.read_bytes()).hexdigest()})
 if include_captures:
  capture=dest/case;capture.mkdir(parents=True,exist_ok=True)
  for f in (src/'cap').iterdir():
   if f.is_file() and (f.suffix.lower()=='.jpg' or f.name=='town-results.json'):
    to=capture/f.name;shutil.copyfile(f,to)
    receipt['files'].append({'path':str(to.relative_to(dest)).replace('\\','/'),'sha256':hashlib.sha256(to.read_bytes()).hexdigest()})
 receipts.append(receipt)
 return receipt
for region in regions:
 for tier in ('town','tribal'):
  key=region+'/'+tier
  case=mapping['selected'][key]
  receipt=copy_case(case)
  f=dest/case/'town-results.json'
  if not f.is_file():raise RuntimeError(f'Missing results {case}')
  j=json.loads(f.read_text(encoding='utf-8-sig'))
  checks,failures=int(j['checks']),int(j['failures'])
  s=f'TOWN VERIFICATION {region} {tier} checks={checks} failures={failures}'
  if s not in receipt['summary']:raise RuntimeError(f'Missing actual summary {case}')
  if (receipt['exit']==0)!=(failures==0):raise RuntimeError(f'Exit inconsistent {case}')
  if receipt['script_errors']:raise RuntimeError(f'Script error {case}')
  row={'region':region,'tier':tier,'case':case,'exit':receipt['exit'],'checks':checks,'failures':failures,
       'initial_homes':j['initial_homes'],'final_homes':j['final_homes'],'initial_buildings':len(j['initial_buildings']),
       'plots':len(j['initial_plots']),'identity':j['profile']['identity'],'motif':j['profile']['motif'],
       'anchor':j['anchor'],'paving_failures':j['initial_paving']['failed'],'note':'; '.join(receipt['failed_lines'])}
  if key in ('ridge/town','marsh/tribal'):
   row['growth']={'start_pop':j['initial_homes']['occupied'],'end_pop':j['final_homes']['occupied'],
     'start_beds':j['initial_homes']['capacity'],'end_beds':j['final_homes']['capacity'],
     'days':j['growth_days'],'nights':j['nights'],
     'night_summary':'Two nights '+', '.join(f"{n['arrived']}/{n['eligible']} at assigned beds" for n in j['nights']),
     'continue_summary':'Native mid-build and completed cold Continue passed'}
  reports.append(row)
other=[]
for case in mapping['controls_and_cold']:
 receipt=copy_case(case,False)
 summary=receipt['summary'][-1] if receipt['summary'] else ''
 match=re.search(r'checks=(\d+) failures=(\d+)',summary)
 if receipt['exit'] or not match or int(match.group(2)):raise RuntimeError(f'Control/cold gate failed {case}')
 other.append({'case':case,'checks':int(match.group(1)),'failures':int(match.group(2)),'summary':summary})
for case in mapping['previous_diagnostics']:
 if case not in [r['case'] for r in receipts]:copy_case(case,False)
checks=sum(r['checks'] for r in reports)+sum(o['checks'] for o in other)
failures=sum(r['failures'] for r in reports)
passed=sum(r['failures']==0 and r['exit']==0 for r in reports)
m={'base':'615f0da6bc780a49c63aae023b6004b30a4cdd31','layouts':reports,'passed_layouts':passed,'selected_checks':checks,'selected_failures':failures,'controls_and_cold':other,
   'summary':f'{checks-failures}/{checks} selected native assertions including two growth pilots, full-housing control and four fresh title Continue runs. {passed}/16 starting layouts qualified; earlier failed diagnostic receipts retained separately.'}
(dest/'MANIFEST.json').write_text(json.dumps(m,indent=2),encoding='utf-8')
(dest/'RECEIPTS.json').write_text(json.dumps(receipts,indent=2),encoding='utf-8')
(dest/'.gitattributes').write_text('raw/** -text\n',encoding='utf-8')
print(json.dumps({'passed_layouts':passed,'checks':checks,'failures':failures,'other':other},indent=2))
