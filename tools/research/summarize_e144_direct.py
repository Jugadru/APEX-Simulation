"""Aggregate independent reports without averaging percentages; audit exact fallback."""
import collections,json,math,sys
from pathlib import Path

def aggregate(root,folder,stems,candidate='direct_gated'):
    ag=collections.defaultdict(collections.Counter); pairs={};total=collections.Counter(); seeds=set()
    for stem in stems:
        p=root/'evidence'/folder/stem;d=json.loads(p.with_suffix('.json').read_text());o=json.loads(p.with_name(stem+'_py.json').read_text())
        assert p.with_suffix('.exit').read_text().strip()=='0' and p.with_name(stem+'_py.exit').read_text().strip()=='0'
        assert d['failures']==o['failures']==0 and len(d['trace'])==o['trace_steps'] and len(d['rows'])==o['trajectories']
        total.update(native=d['checks'],python=o['checks'],trajectories=len(d['rows']),intervals=len(d['trace']),stress=len(d['stress']),compatible=sum(r['compatible'] for r in d['trace']))
        for r in d['rows']:
            seeds.add(r['seed']);ag[r['scenario'],r['kind']].update({k:r[k] for k in ('time','error','jerk_sq','delta_sq','steps')})
        for r in d['trace']:pairs.setdefault(tuple(r[k] for k in ('scenario','seed','speed','profile','k')),{})[r['kind']]=r
    metrics={};eq=collections.Counter();changed=collections.Counter();counts=collections.Counter()
    for (s,k),a in ag.items():metrics.setdefault(s,{})[k]=dict(mae=a['error']/a['time'],jerk=math.sqrt(a['jerk_sq']/a['time']),delta=math.sqrt(a['delta_sq']/a['steps']))
    delta={s:{k:{m:100*(v[m]/ks['smooth_4'][m]-1) for m in v} for k,v in ks.items() if k!='smooth_4'} for s,ks in metrics.items()}
    if candidate in next(iter(metrics.values())):
        for key,rs in pairs.items():
            b,g=rs['smooth_4'],rs[candidate];s=key[0];counts[s]+=1;changed[s]+=b['cmd']['j']!=g['cmd']['j'];eq[s]+=b['cmd']==g['cmd'] and b['x']==g['x'] and b['y']==g['y']
    gates={k:all(v<=0 for s in delta.values() for v in s[k].values()) and any(v<0 for s in delta.values() for v in s[k].values()) for k in next(iter(delta.values()))}
    return dict(totals=dict(total),seeds=sorted(seeds),metrics=metrics,percent_vs_smooth4=delta,gates=gates,paired_counts=dict(counts),exact_fallback=dict(eq),different_issued_jerk=dict(changed))
if __name__=='__main__':
    root=Path(sys.argv[1]) if len(sys.argv)>1 else Path(__file__).resolve().parents[2];dev=['dev_a','dev_b'];conf=['confirm_'+x for x in 'abcd']
    out={'direct_dev':aggregate(root,'e144_direct',dev,'direct_nominal'),'gated_dev':aggregate(root,'e144_certified_direct',dev),'gated_confirm':aggregate(root,'e144_certified_direct',conf),'dry_cadence_diagnostic':aggregate(root,'e144_direct_dry_cadence',['challenge_a','challenge_b']),'contract_confirm':aggregate(root,'e144_contract_direct',conf)}
    n=json.loads((root/'evidence/e144_direct_active_stress/report.json').read_text());p=json.loads((root/'evidence/e144_direct_active_stress/oracle.json').read_text());assert n['failures']==p['failures']==0 and len(n['stress'])==p['stress']==384
    out['active_stress']={'native':n['checks'],'python':p['checks'],'stress':p['stress'],'active_dry':p['active_dry'],'wet_fallback':p['wet_fallback']}
    sums=collections.Counter();[sums.update(v['totals']) for v in out.values() if 'totals'in v];sums.update({k:v for k,v in out['active_stress'].items() if k in ('native','python','stress')});out['new_totals']=dict(sums)
    c=out['contract_confirm'];assert c['gates']['direct_gated'] and all(c['exact_fallback'][s]==c['paired_counts'][s] for s in ('wet','switch','block','dry_slow','dry_switch','dry_block')) and all(c['different_issued_jerk'][s]>0 for s in ('dry','dry_fast'))
    print(json.dumps(out,indent=2))
