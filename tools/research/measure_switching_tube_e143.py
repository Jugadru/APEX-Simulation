"""Aggregate time-weighted MAE/RMS and balanced factorial effects. Selection
records are created on development before opening each independent holdout.
This script reproduces metrics, not the historical timing of decisions.
"""
import collections,hashlib,json,math,sys
from pathlib import Path

def aggregate(path):
    d=json.loads(Path(path).read_text());g=collections.defaultdict(collections.Counter)
    for r in d['rows']:
        for k in ('time','error','jerk_sq','delta_sq','steps','compatible','rejected','radii'):g[r['scenario'],r['kind']][k]+=r[k]
    out={}
    for (s,p),a in g.items():out.setdefault(s,{})[p]=dict(mae=a['error']/a['time'],jerk_rms=math.sqrt(a['jerk_sq']/a['time']),delta_jerk_rms=math.sqrt(a['delta_sq']/a['steps']),mean_radius=a['radii']/a['steps'],compatible=a['compatible'],rejected=a['rejected'])
    effects={}
    for s,g in out.items():
        if not all('f'+str(i)+str(j)+str(k) in g for i in range(2) for j in range(2) for k in range(2)):continue
        effects[s]={}
        for idx,fac in enumerate(('radius','gain','forecast')):
            off=[x for x in g if x.startswith('f') and len(x)==4 and x[idx+1]=='0'];on=[x for x in g if x.startswith('f') and len(x)==4 and x[idx+1]=='1']
            effects[s][fac]={k:sum(g[x][k] for x in on)/4-sum(g[x][k] for x in off)/4 for k in ('mae','jerk_rms','delta_jerk_rms')}
    return dict(metrics=out,factorial_effects=effects,native_checks=d['checks'],rows=len(d['rows']),trace=len(d['trace']),sha256=hashlib.sha256(Path(path).read_bytes()).hexdigest())
if __name__=='__main__':
    out={Path(p).stem:aggregate(p) for p in sys.argv[1:]}
    dev=out['dev']['metrics']['switch'];base=dev['legacy_fixed']
    eligible=[(x['jerk_rms'],n,x['mae']) for n,x in dev.items() if n not in ('legacy_fixed','legacy_guarded') and x['mae']<=1.01*base['mae']]
    strict=[(x['jerk_rms'],n,x['mae']) for n,x in dev.items() if n not in ('legacy_fixed','legacy_guarded') and x['mae']<=base['mae'] and x['jerk_rms']<base['jerk_rms']]
    out['selection_reproduced']={'initial':min(eligible) if eligible else None,'stricter':min(strict) if strict else None}
    for name,selected in [('validation','smooth_5'),('confirm','smooth_4')]:
        m=out[name]['metrics']['switch'];b=m['legacy_fixed'];v=m[selected];out[name]['passes_selection']=v['mae']<=1.01*b['mae'] and v['jerk_rms']<b['jerk_rms']
    print(json.dumps(out,indent=2))
