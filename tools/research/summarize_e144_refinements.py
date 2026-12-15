"""Aggregate verified shard summaries using time/step weights, not mean percentages."""
import collections,hashlib,json,math,sys
from pathlib import Path

def summarize(folder,variant):
    folder=Path(folder); result={}; stress_hashes=set()
    for split,suffixes in [('dev','ab'),('confirm','abcd')]:
        ag=collections.defaultdict(collections.Counter); choices=collections.Counter(); totals=collections.Counter(); seeds=set()
        for suffix in suffixes:
            stem=f'{split}_{suffix}'
            d=json.loads((folder/(stem+'.json')).read_text()); py=json.loads((folder/(stem+'_py.json')).read_text())
            assert (folder/(stem+'.exit')).read_text().strip()=='0' and (folder/(stem+'_py.exit')).read_text().strip()=='0'
            assert d['failures']==py['failures']==0 and len(d['trace'])==py['trace_steps'] and len(d['rows'])==py['trajectories']
            assert py['split']==d['split']==stem
            totals.update(native=d['checks'],python=py['checks'],trajectories=len(d['rows']),intervals=len(d['trace']),stress_executions=len(d['stress']))
            stress_hashes.add(hashlib.sha256(json.dumps(d['stress'],sort_keys=True,separators=(',',':')).encode()).hexdigest())
            seeds.update(r['seed'] for r in d['rows'])
            for r in d['rows']:ag[r['scenario'],r['kind']].update({k:r[k] for k in ('time','error','jerk_sq','delta_sq','steps','switches','compatible')})
            for r in d['trace']:
                if r['choice']:choices[r['kind'],r['choice']['id']]+=1
        assert len(seeds)==len(suffixes)
        metrics={}
        for (s,k),a in ag.items():
            metrics.setdefault(s,{})[k]=dict(mae=a['error']/a['time'],jerk_rms=math.sqrt(a['jerk_sq']/a['time']),delta_jerk_rms=math.sqrt(a['delta_sq']/a['steps']),switches=a['switches'],compatible=a['compatible'],rejected=a['steps']-a['compatible'])
        delta={s:{k:{m:100*(x[m]/ks['smooth_4'][m]-1) for m in ('mae','jerk_rms','delta_jerk_rms')} for k,x in ks.items() if k!='smooth_4'} for s,ks in metrics.items()}
        target=[x for ks in delta.values() for x in ks[variant+'_hysteresis'].values()]
        gate=all(x<=0 for x in target) and any(x<0 for x in target)
        result[split]=dict(totals=totals,seeds=sorted(seeds),metrics=metrics,percent_vs_smooth4=delta,choices={f'{k}/{i}':v for (k,i),v in choices.items()},passes_performance_gate=gate)
    result['distinct_stress_sequences']=len(stress_hashes)
    return result
if __name__=='__main__':print(json.dumps(summarize(sys.argv[1],sys.argv[2]),indent=2))
