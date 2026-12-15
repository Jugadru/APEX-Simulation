"""Independent reconstruction of E144 selector, histories and E143 constraints.
Uses the already independent NumPy/SciPy geometric and finite-grid oracle; never imports Godot.
"""
import collections,itertools,json,math,sys
from pathlib import Path
import verify_switching_tube_e143 as e
from verify_invariant_tube_e141 import pred,limits
from verify_adaptive_tube_e142 import ref
P=json.loads(Path(__file__).with_name('e144_contract_direct_protocol.json').read_text())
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
    changed=m['h']!=0 and (m['h']!=h or m['wet']!=w)
    risk=changed or ob['t']>.4
    return dict(id=1,p=policy(1),next=dict(id=1,dwell=m['dwell']+h if m['id']==1 else h,quiet=0. if risk else m['quiet']+h,h=h,wet=w),changed=changed,risk=risk)

# Independent least-squares Hessian and exact continuous-time polynomial constraints.
import numpy as np
from verify_invariant_tube_e141 import tight,K
from verify_switching_tube_e143 import PAD,W,clamp

def continuous_opt(z,r,trend,h,arm,common,p,fb,prev,sp,terminal,i):
    v,a=z;b=h*h/2;r1=clamp(r+sp*h,0.,120.);r2=clamp(r+sp*(h+1.),0.,120.)
    # Linear map to two successive states and terminal velocity of a certified backup.
    rows=[[h,v+h*a-r1,b,0.],[.15*h,a-sp,h,0.],[.03*h,0.,1.,0.],[3.,v+(h+1)*a-r2,b+h,.5],[1.5,a-sp,h,1.],[.03,0.,0.,1.],[3*h,-fb,1.,0.],[3.,0.,0.,1.],[1.,-fb-prev,1.,0.],[1.,0.,-1.,1.]]
    if terminal:rows += [[3.,v+(h+2)*a-clamp(r2+2*sp,0.,120.),b+2*h,1.5],[2*h,-fb-prev,1.,0.]]
    ar=np.asarray(rows);weights=ar[:,0];off=ar[:,1];M=ar[:,2:];H=M.T@(weights[:,None]*M);g=M.T@(weights*off)
    target=np.linalg.solve(H,-g)
    def value(u):
        e0=off+M@u;return float(e0@(weights*e0))
    def feasible(u):
        z1=pred(*z,u[0],h);z2=pred(*z1,u[1],1.)
        return tight(*z,u[0],arm) and K(*z1,common) and tight(*z1,u[1],common) and K(*z2,common)
    initial=e.solve(z,r,trend,h,arm,common,p,fb,prev,sp)
    ck(initial is not None,'grid incumbent',i)
    if initial is None:return None
    base=np.asarray(initial[:2]);ck(feasible(base),'incumbent exact feasible',i);ck(np.min(np.linalg.eigvalsh(H))>0,'strict convex cost',i)
    def line(u,d):
        den=float(d@H@d)
        if den<=1e-24:return u
        t=-float(d@(H@u+g))/den
        cand=u+t*d
        if not feasible(cand):
            lo=0.;hi=1.
            for _ in range(30):
                f=(lo+hi)/2
                if feasible(u+f*t*d):lo=f
                else:hi=f
            cand=u+lo*t*d
        return cand if feasible(cand) and value(cand)<value(u)-1e-10 else u
    u=line(base,target-base)
    for _ in range(3):
        u=line(u,np.array([1.,0.]));u=line(u,np.array([0.,1.]))
    ck(feasible(u),'continuous solution feasible',i);ck(value(u)<=value(base)+1e-10,'incumbent objective monotone',i)
    return u[0],u[1],value(u)

def inputs(seed,scenario):
    if scenario in ('dry','wet','switch'):return e.inputs(seed,scenario)
    rows=e.inputs(seed,'switch')
    for k,q in enumerate(rows):
        if scenario!='block':q['wet']=0
        if scenario=='dry_fast':q['h']=.2
        elif scenario=='dry_slow':q['h']=1.
        elif scenario in ('dry_block','block'):
            q['h']=e.HS[(k//6)%3]
            if scenario=='block':q['wet']=(k//6)%2
    return rows
def check_dict(a,b,i):
    ck(set(a)==set(b),'dictionary keys',i)
    for k,v in b.items():
        if isinstance(v,dict):check_dict(a[k],v,i)
        elif isinstance(v,bool):ck(a[k]==v,'selector '+k,i)
        else:near(a[k],v,1e-12,'selector '+k,i)
def audit_step(row,cert,p,legacy,i,stress=False):
    N,H,modes,common=cert;x,y,z,ob,cmd=(row[k] for k in ('x','y','z','obs','cmd'));h=row['h'] if stress else row['q']['h'];wet=row['wet'] if stress else row['q']['wet'];floor=row['floor'] if stress else int(not row['scenario'].startswith('dry'));alpha=row['alpha'];d=row['d']
    g=int(p['gain'] and ob['t']>.4);m=modes[h,g];kv,ka=m['k'];ev,ea=(.6,.3) if legacy and not p['rad'] else (ob['ev'],ob['ea']);rad=alpha if p['rad'] else 1.
    nxt=float(np.max((rad*m['f']+m['b']*(W+kv*ev+ka*ea))/H))+PAD if p['rad'] else 1.
    ck(0<=nxt<=1.,'certified radius successor',i);near(cmd['next_alpha'],nxt,1e-8,'radius',i);ck(cmd['gain']==g,'gain schedule',i)
    arm=e.old.bounds(floor,e.old.margin(m,rad,ev,ea));
    for k in arm:near(cmd['arm'][k],arm[k],1e-8,'arm '+k,i)
    arm=cmd['arm'];z1=pred(*z,cmd['u'],h);fb=kv*(ob['v']-z[0])+ka*(ob['a']-z[1]);near(cmd['j'],cmd['u']-fb,1e-9,'feedback',i)
    ck(K(*z,common),'initial K',i);ck(tight(*z,cmd['u'],arm),'tightened arm',i);ck(K(*z1,common),'successor K',i)
    for a,b in zip(cmd['next_z'],z1):near(a,b,1e-9,'nominal successor',i)
    for ee,r in [(np.array([x['v']-z[0],x['a']-z[1]]),alpha),(np.array([y['v']-z1[0],y['a']-z1[1]]),nxt)]:
        res=float(np.max(N@ee-r*H));ck(res<=1e-8,'tube membership',i);e.maxerr['membership_residual']=max(e.maxerr['membership_residual'],res)
    ck(not cmd['motion_authorized'] and not cmd['sporting_ready'],'no authority',i)
    if stress:near(cmd['u'],-z[1]/2,1e-12,'backup jerk',i)
    else:
        trend=row['trend'];prev=row['prev'];sp=0. if p['forecast']==0 or (p['forecast']==2 and (row['changed'] or ob['t']>.4)) else clamp(trend,-2,2)
        if not legacy:near(cmd['slope'],sp,1e-12,'forecast gate',i)
        opt=e.old.solve(z,row['r'],sp,h,arm,common,p['rad']) if legacy else (continuous_opt(z,row['r'],trend,h,arm,common,p,cmd['u']-cmd['j'],prev,sp,row['kind']=='direct_terminal',i) if (row['kind'] in ('direct_nominal','direct_terminal') or (row['kind']=='direct_gated' and floor==0 and row.get('schedule') in (.2,.4))) else e.solve(z,row['r'],trend,h,arm,common,p,cmd['u']-cmd['j'],prev,sp))
        ck(opt is not None,'grid feasible',i)
        if row['kind'].startswith('direct'):
            ck(tight(*z1,cmd['u2'],common) and K(*pred(*z1,cmd['u2'],1.),common),'second arm and terminal set',i)
        if opt:
            for k,v in zip(('u','u2','cost'),opt):near(cmd[k],v,1e-8,'optimizer '+k,i)
    e.old.plant(row,h,wet,i)


def main(path,legacy_report=None):
    d=json.loads(Path(path).read_text());root=Path(__file__).resolve().parents[2];rd=lambda p:json.loads((root/p).read_text())
    prior=rd('tools/research/e142_design.json');new=rd('tools/research/e143_design.json')
    certs={c['wet_floor']:e.certify(c,new,prior) for c in d['certs']}
    legacy={}
    for c in (json.loads(Path(legacy_report).read_text()) if legacy_report is not None else rd('evidence/reproduction_280/e142.json'))['certs']:
        N,H,m,_=e.old.certify(c,prior);legacy[c['wet_floor']]=(N,H,m,c['common'])
    ck(len(certs)==2 and len(legacy)==2,'certificate matrix',-1);ck(d['failures']==0,'native PASS',-1)
    seeds=P[d['split']];expected=set(itertools.product(P['scenarios'],seeds,P['speeds'],P['profiles'],P['policies']))
    draws={(s,i):inputs(i,s) for s,i in itertools.product(P['scenarios'],seeds)}; hist={}; aggregates=collections.defaultdict(collections.Counter)
    for i,row in enumerate(d['trace']):
        key=tuple(row[k] for k in KEYS);s,seed,v,profile,kind=key;k=row['k'];q=row['q'];h=q['h'];w=q['wet'];x=row['x'];ob=row['obs'];cmd=row['cmd'];floor=int(not s.startswith('dry'));leg=kind.startswith('legacy');pareto=kind.startswith('direct');adapt=kind.startswith('adaptive') or pareto
        expected_schedule=.2 if s=='dry_fast' else 1. if s=='dry_slow' else .4 if s in ('dry','wet') else 0.
        ck(row['schedule']==expected_schedule and (expected_schedule==0 or h==expected_schedule),'declared cadence contract',i)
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
            choice=pareto_choose(m,ob,r,trend,h,w,z,cmd['arm'],certs[floor],prev,kind=='direct_terminal') if pareto else choose(m,ob,r,h,w,kind=='adaptive_hysteresis');check_dict(row['choice'],choice,i);nxt=choice['next'];p=choice['p']
            if kind=='adaptive_hysteresis' and not choice['risk'] and m['dwell']<.8:ck(choice['id']==m['id'],'dwell enforced',i)
            if choice['risk']:ck(choice['id']==1,'risk override',i)
        else:
            ck(row['choice']=={},'fixed controller no selector',i)
            p=e.policy(0,0,0) if kind=='legacy_fixed' else e.policy(1,1,1) if kind=='legacy_guarded' else policy({'smooth_1':0,'smooth_4':1,'smooth_5':2}[kind])
        check_dict(row['p'],p,i);check_dict(row['next_memory'],nxt,i)
        near(row['d'],q['d']+.06*cmd['j']/limits(w)[2],1e-12,'matched disturbance',i)
        audit_step(row,legacy[floor] if leg else certs[floor],p,leg,i)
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
        audit_step(row,certs[f],choice['p'],False,tag,True);st[key]=(row['y'],row['cmd']['next_z'],row['cmd']['next_alpha'],choice['next'],k)
    ck(len(d['stress'])==384 and len(st)==16 and all(v[-1]==23 for v in st.values()),'stress completeness',-1)
    grouped=collections.defaultdict(collections.Counter)
    for key,a in aggregates.items():grouped[key[0],key[-1]].update(a)
    metrics={}
    for (scenario,kind),a in grouped.items():metrics.setdefault(scenario,{})[kind]=dict(mae=a['error']/a['time'],jerk_rms=math.sqrt(a['jerk_sq']/a['time']),delta_jerk_rms=math.sqrt(a['delta_sq']/a['steps']),switches=a['switches'],compatible=a['compatible'],rejected=a['steps']-a['compatible'])
    comparisons={s:{k:m['direct_gated'][k]-m['smooth_4'][k] for k in ('mae','jerk_rms','delta_jerk_rms')} for s,m in metrics.items()};passes=all(v<=0 for m in comparisons.values() for v in m.values()) and any(v<0 for m in comparisons.values() for v in m.values())
    result=dict(split=d['split'],checks=e.checks+e.old.checks,failures=e.failures+int(e.old.maxerr['failures_total']),errors=e.errors,plant_errors=e.old.errors,trajectories=len(d['rows']),trace_steps=len(d['trace']),stress_steps=len(d['stress']),metrics=metrics,delta_vs_smooth4=comparisons,passes_performance_gate=passes,max_errors=dict(e.maxerr),plant_max_errors=dict(e.old.maxerr));print(json.dumps(result,indent=2));return bool(result['failures'])
if __name__=='__main__':sys.exit(main(*sys.argv[1:]))
