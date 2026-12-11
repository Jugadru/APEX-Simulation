"""Independent reconstruction of E144 selector, histories and E143 constraints.
Uses the already independent NumPy/SciPy geometric and finite-grid oracle; never imports Godot.
"""
import collections,itertools,json,math,sys
from pathlib import Path
import verify_switching_tube_e143 as e
from verify_invariant_tube_e141 import pred,limits
from verify_adaptive_tube_e142 import ref
P=json.loads(Path(__file__).with_name('e144_horizon_protocol.json').read_text())
ck,near=e.ck,e.near
KEYS=('scenario','seed','speed','profile','kind')
def initial():return dict(id=1,dwell=0.,quiet=0.,h=0.,wet=-1.)
def policy(i):return e.policy(1,1,2,*[(.1,.05),(3.,1.),(6.,2.)][i])
def choose(m,ob,r,h,w,hys):
    changed=m['h']!=0 and (m['h']!=h or m['wet']!=w)
    risk=changed or ob['t']>.4
    error=abs(r-ob['v']); quiet=0. if risk else m['quiet']
    idx=1
    if not risk and (not hys or quiet>=.8):
        if w==0 and error>(1.3 if hys and m['id']==0 else 2.):idx=0
        elif error<(1. if hys and m['id']==2 else .6):idx=2
    if hys and not risk and m['dwell']<.8:idx=m['id']
    return dict(id=idx,p=policy(idx),next=dict(id=idx,dwell=m['dwell']+h if idx==m['id'] else h,quiet=0. if risk else quiet+h,h=h,wet=w),changed=changed,risk=risk)
def pareto_choose(m,ob,r,trend,h,w,z,arm,cert,prev,hys,backup=False):
    N,H,modes,common=cert
    changed=m['h']!=0 and (m['h']!=h or m['wet']!=w)
    risk=changed or ob['t']>.4
    mode=modes[h,int(ob['t']>.4)];kv,ka=mode['k'];fb=kv*(ob['v']-z[0])+ka*(ob['a']-z[1])
    sp=0. if risk else max(-2.,min(2.,trend))
    weight=max(0.,min(1.,abs(r-ob['v'])/6.))
    def adaptive_policy(i):
        if i==0:return e.policy(1,1,2,3.-1.5*weight,1.-.5*weight)
        if i==2:return e.policy(1,1,2,3.+3.*(1.-weight),1.+(1.-weight))
        return policy(1)
    def get(i):
        opt=e.solve(z,r,trend,h,arm,common,adaptive_policy(i),fb,prev,sp)
        if opt is None:return None
        u,u2,_=opt;v1,a1=pred(*z,u,h);v2,_=pred(v1,a1,u2,1.)
        return u-fb,u,u2,v2
    def dom(a,b):
        j,jb=a[0],b[0];center=ob['v']+h*ob['a']-r;rad=ob['ev']+h*ob['ea']+.5*h*h*e.W
        ds=[(center+offset+.5*h*h*j)**2-(center+offset+.5*h*h*jb)**2 for offset in (-rad,rad)]
        ds += [(j+d)**2-(jb+d)**2 for d in (-e.W,e.W)]
        ds += [(j-prev)**2-(jb-prev)**2]
        r2=max(0.,min(120.,r+sp*(h+1.)))
        return max(ds)<=0 and min(ds)<-1e-10 and abs(a[3]-r2)<=abs(b[3]-r2) and abs(a[2])<=abs(b[2]) and abs(a[2]-a[1])<=abs(b[2]-b[1])
    idx=1
    if not backup and not risk and (not hys or (m['quiet']>=.8 and m['dwell']>=.8)):
        b=get(1);j=b
        if b is None:raise ValueError('baseline infeasible')
        for i in (0,2):
            a=get(i)
            if a is not None and dom(a,b) and (idx==1 or dom(a,j)):idx=i;j=a
    return dict(id=idx,p=adaptive_policy(idx),next=dict(id=idx,dwell=m['dwell']+h if idx==m['id'] else h,quiet=0. if risk else m['quiet']+h,h=h,wet=w),changed=changed,risk=risk)

def inputs(seed,scenario):
    rows=e.inputs(seed,scenario)
    if scenario=='block':
        for k,q in enumerate(rows):q.update(h=e.HS[(k//6)%3],wet=(k//6)%2)
    return rows
def check_dict(a,b,i):
    ck(set(a)==set(b),'dictionary keys',i)
    for k,v in b.items():
        if isinstance(v,dict):check_dict(a[k],v,i)
        elif isinstance(v,bool):ck(a[k]==v,'selector '+k,i)
        else:near(a[k],v,1e-12,'selector '+k,i)
def main(path):
    d=json.loads(Path(path).read_text());root=Path(__file__).resolve().parents[2];rd=lambda p:json.loads((root/p).read_text())
    prior=rd('tools/research/e142_design.json');new=rd('tools/research/e143_design.json')
    certs={c['wet_floor']:e.certify(c,new,prior) for c in d['certs']}
    legacy={}
    for c in rd('evidence/reproduction_280/e142.json')['certs']:
        N,H,m,_=e.old.certify(c,prior);legacy[c['wet_floor']]=(N,H,m,c['common'])
    ck(len(certs)==2 and len(legacy)==2,'certificate matrix',-1);ck(d['failures']==0,'native PASS',-1)
    seeds=P[d['split']];expected=set(itertools.product(P['scenarios'],seeds,P['speeds'],P['profiles'],P['policies']))
    draws={(s,i):inputs(i,s) for s,i in itertools.product(P['scenarios'],seeds)}; hist={}; aggregates=collections.defaultdict(collections.Counter)
    for i,row in enumerate(d['trace']):
        key=tuple(row[k] for k in KEYS);s,seed,v,profile,kind=key;k=row['k'];q=row['q'];h=q['h'];w=q['wet'];x=row['x'];ob=row['obs'];cmd=row['cmd'];floor=int(s!='dry');leg=kind.startswith('legacy');pareto=kind.startswith('horizon');adapt=kind.startswith('adaptive') or pareto
        if k==0:
            ck(key not in hist and x==dict(s=100.,v=v,a=0.) and row['z']==[v,0.],'initial state',i)
            hist[key]=([x],[],[],[],[],0.,[v,0.],1. if kind=='legacy_fixed' else 0.,initial())
        states,js,hs,refs,wets,t,z,alpha,m=hist[key];ck(k==len(js) and x==states[-1],'trajectory chain',i);near(t,row['t'],1e-10,'time',i);check_dict(row['m'],m,i)
        for a,b in zip(row['z'],z):near(a,b,1e-9,'nominal chain',i)
        near(row['alpha'],alpha,1e-9,'radius chain',i)
        for a,b in draws[s,seed][k].items():near(q[a],b,1e-12,'independent exogenous '+a,i)
        start=max(0,k-q['lag']);vh=states[start]['v']+q['nv'];ah=states[start]['a']+q['na'];elapsed=0.
        for j,dt in zip(js[start:k],hs[start:k]):vh,ah=pred(vh,ah,j,dt);elapsed+=dt
        for name,val in [('v',vh),('a',ah),('t',elapsed),('ev',.2+.1*elapsed+.05*elapsed**2),('ea',.1+.1*elapsed)]:near(ob[name],val,1e-10,'observer '+name,i)
        r=ref(t,v,profile);near(row['r'],r,1e-10,'reference',i);raw=(r-refs[-1])/hs[-1] if k else 0.;last=(refs[-1]-refs[-2])/hs[-2] if k>=2 else 0.;trend=(raw+last)/2 if k>=2 and abs(raw)<=2 and abs(last)<=2 and raw*last>0 and abs(raw-last)<=.35 else 0.
        prev=js[-1] if k else 0.;changed=k>0 and (h!=hs[-1] or w!=wets[-1]);near(row['trend'],trend,1e-10,'trend',i);near(row['prev'],prev,1e-12,'issued jerk history',i);ck(row['changed']==changed,'regime transition',i)
        nxt=m
        if adapt:
            choice=pareto_choose(m,ob,r,trend,h,w,z,cmd['arm'],certs[floor],prev,kind=='horizon_hysteresis') if pareto else choose(m,ob,r,h,w,kind=='adaptive_hysteresis');check_dict(row['choice'],choice,i);nxt=choice['next'];p=choice['p']
            if kind=='adaptive_hysteresis' and not choice['risk'] and m['dwell']<.8:ck(choice['id']==m['id'],'dwell enforced',i)
            if choice['risk']:ck(choice['id']==1,'risk override',i)
        else:
            ck(row['choice']=={},'fixed controller no selector',i)
            p=e.policy(0,0,0) if kind=='legacy_fixed' else e.policy(1,1,1) if kind=='legacy_guarded' else policy({'smooth_1':0,'smooth_4':1,'smooth_5':2}[kind])
        check_dict(row['p'],p,i);check_dict(row['next_memory'],nxt,i)
        near(row['d'],q['d']+.06*cmd['j']/limits(w)[2],1e-12,'matched disturbance',i)
        e.audit_step(row,legacy[floor] if leg else certs[floor],p,leg,i)
        a=aggregates[key];a['steps']+=1;a['time']+=h;a['error']+=abs(row['y']['v']-r)*h;a['jerk_sq']+=row['actual_j']**2*h;a['delta_sq']+=(cmd['j']-prev)**2;a['compatible']+=row['compatible'];a['radii']+=cmd['next_alpha'];a['switches']+=nxt['id']!=m['id']
        states.append(row['y']);js.append(cmd['j']);hs.append(h);refs.append(r);wets.append(w);hist[key]=(states,js,hs,refs,wets,t+h,cmd['next_z'],cmd['next_alpha'],nxt)
    ck(set(aggregates)==expected and len(d['rows'])==len(expected) and len(d['trace'])==len(expected)*P['steps'],'complete matrix',-1)
    for i,row in enumerate(d['rows']):
        a=aggregates[tuple(row[k] for k in KEYS)];ck(row['steps']==P['steps'],'complete trajectory',i)
        for k in ('steps','time','error','jerk_sq','delta_sq','compatible','radii','switches'):near(row[k],a[k],1e-8,'summary '+k,i)
    st={}
    for i,row in enumerate(d['stress']):
        f=row['floor'];k=row['k'];h=row['h'];w=row['wet'];m=row['m'];key=(f,row['axis'],row['sign'],row['edge']);ob=row['obs'];x=row['x'];tag='stress'+str(i)
        if k==0:ck(key not in st and m==initial() and row['alpha']==1.,'stress start',tag)
        else:
            y,z,alpha,mm,kk=st[key];ck(x==y and row['z']==z and k==kk+1,'stress chain',tag);near(row['alpha'],alpha,1e-12,'stress radius chain',tag);check_dict(m,mm,tag)
        elapsed=2. if k%2==0 else 0.;edge=row['edge'];ev=.2+.1*elapsed+.05*elapsed**2;ea=.1+.1*elapsed
        ck(h==e.HS[k%3] and w==(f if k%2==0 else 0.) and row['d']==edge*e.W,'stress input',tag)
        for n,val in [('v',x['v']+edge*ev),('a',x['a']-edge*ea),('t',elapsed),('ev',ev),('ea',ea)]:near(ob[n],val,1e-10,'stress observer',tag)
        choice=pareto_choose(m,ob,60.,0.,h,w,row['z'],row['cmd']['arm'],certs[f],0.,True,True);check_dict(row['choice'],choice,tag);check_dict(row['next_memory'],choice['next'],tag)
        e.audit_step(row,certs[f],choice['p'],False,tag,True);st[key]=(row['y'],row['cmd']['next_z'],row['cmd']['next_alpha'],choice['next'],k)
    ck(len(d['stress'])==384 and len(st)==16 and all(v[-1]==23 for v in st.values()),'stress completeness',-1)
    grouped=collections.defaultdict(collections.Counter)
    for key,a in aggregates.items():grouped[key[0],key[-1]].update(a)
    metrics={}
    for (scenario,kind),a in grouped.items():metrics.setdefault(scenario,{})[kind]=dict(mae=a['error']/a['time'],jerk_rms=math.sqrt(a['jerk_sq']/a['time']),delta_jerk_rms=math.sqrt(a['delta_sq']/a['steps']),switches=a['switches'],compatible=a['compatible'],rejected=a['steps']-a['compatible'])
    comparisons={s:{k:m['horizon_hysteresis'][k]-m['smooth_4'][k] for k in ('mae','jerk_rms','delta_jerk_rms')} for s,m in metrics.items()};passes=all(v<=0 for m in comparisons.values() for v in m.values()) and any(v<0 for m in comparisons.values() for v in m.values())
    result=dict(split=d['split'],checks=e.checks+e.old.checks,failures=e.failures+int(e.old.maxerr['failures_total']),errors=e.errors,plant_errors=e.old.errors,trajectories=len(d['rows']),trace_steps=len(d['trace']),stress_steps=len(d['stress']),metrics=metrics,delta_vs_smooth4=comparisons,passes_performance_gate=passes,max_errors=dict(e.maxerr),plant_max_errors=dict(e.old.maxerr));print(json.dumps(result,indent=2));return bool(result['failures'])
if __name__=='__main__':sys.exit(main(sys.argv[1]))
