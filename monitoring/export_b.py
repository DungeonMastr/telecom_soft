import csv,json,re,urllib.request,urllib.parse
from pathlib import Path
from datetime import datetime
base=Path(__file__).resolve().parent
log=(base/'demonstration_b.log').read_text()
phases=re.findall(r'^(baseline|n3_delay|n3_loss|n3_rate|n6_delay|n6_loss|n6_rate|recovery|FINISHED) (\S+)$',log,re.M)
assert len(phases)==9 and phases[-1][0]=='FINISHED', 'Incomplete demonstration log'
start=datetime.fromisoformat(phases[0][1]).timestamp();end=datetime.fromisoformat(phases[-1][1]).timestamp()
out=base/'results_b';out.mkdir(exist_ok=True)
q={'query':'{__name__=~"telecom_b_.*"}','start':start,'end':end,'step':'5s'}
with urllib.request.urlopen('http://localhost:9090/api/v1/query_range?'+urllib.parse.urlencode(q),timeout=30) as r: data=json.load(r)
assert data['status']=='success' and data['data']['result'], 'No metrics returned'
(out/'monitoring_raw.json').write_text(json.dumps(data,indent=2))
with (out/'monitoring_data.csv').open('w',newline='') as f:
 w=csv.writer(f);w.writerow(['timestamp','metric','value'])
 for series in data['data']['result']:
  print(series['metric']['__name__'],len(series['values']))
  for t,v in series['values']: w.writerow([t,series['metric']['__name__'],v])
