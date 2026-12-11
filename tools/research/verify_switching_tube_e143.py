"""Independent E143 oracle: scipy halfspaces, NumPy mode matrices, finite-grid
minimum, deterministic input reconstruction, original physical/C2 gates.
Usage: python ... REPORT DESIGN_E142 DESIGN_E143 EXACT_E142_REPORT
"""
import collections,itertools,json,math,sys
from pathlib import Path
import numpy as np
from scipy.spatial import HalfspaceIntersection,ConvexHull
import verify_adaptive_tube_e142 as old
from verify_invariant_tube_e141 import K,tight,pred,polynomial_max,limits,original_bounds
HS=(.2,.4,1.);RATES=((.1,.65),(.085,.585));W=.1;PAD=1e-8
DEV=[313,617,911,1601];VALID=[1201,2401,4099,8191];CONFIRM=[10007,20011,30011,40009];CONFIRM_POLICIES={"legacy_fixed","legacy_guarded","smooth_4"};STEPS=30
checks=0;failures=0;errors=[];maxerr=collections.defaultdict(float)
def ck(ok,label,i):
    global checks,failures
    checks+=1
    if not ok:
        failures+=1
        if len(errors)<40:errors.append([str(i),label])
def near(a,b,tol,label,i):
    d=abs(a-b);maxerr[label]=max(maxerr[label],d);ck(d<=tol,label,i)
def clamp(v,l,h):return min(h,max(l,v))
def policy(rad,gain,forecast,jpen=0.,dpen=0.):return dict(rad=bool(rad),gain=bool(gain),forecast=forecast,jpen=jpen,dpen=dpen)
def policies():
    out=[dict(name='legacy_fixed',legacy=True,refined=False,p=policy(0,0,0)),dict(name='legacy_guarded',legacy=True,refined=False,p=policy(1,1,1))]
    for rad,gain,ex in itertools.product(range(2),repeat=3):out.append(dict(name=f'f{rad}{gain}{ex}',legacy=False,refined=False,p=policy(rad,gain,ex)))
    for n,ex,j,d in [('refined_111',1,0,0),('refined_110',0,0,0),('refined_switch',2,0,0),('smooth_1',2,.1,.05),('smooth_2',2,.5,.2),('smooth_3',2,1.5,.5),('smooth_4',2,3.,1.),('smooth_5',2,6.,2.),('smooth_6',2,3.,.1),('smooth_7',2,.5,2.)]:out.append(dict(name=n,legacy=False,refined=True,p=policy(1,1,ex,j,d)))
    return out

def inputs(seed,scenario):
    out=[];s=seed
    for k in range(STEPS):
        q=[]
        for _ in range(6):s=s*48271%2147483647;q.append(s)
        out.append(dict(h=HS[q[0]%3] if scenario=='switch' else .4,wet=q[1]%2 if scenario=='switch' else int(scenario=='wet'),lag=q[2]%3,nv=.4*q[3]/2147483647.-.2,na=.2*q[4]/2147483647.-.1,d=.08*q[5]/2147483647.-.04))
    return out

def certify(c,design,prior):
    tag=(c['refined'],c['wet_floor']);N=np.array(design['normals']);H=np.array(design['bounds']);nv=np.array(c['vertices'])
    ck(np.max(abs(np.array(c['normals'])-N))<1e-13 and np.max(abs(np.array(c['half'])-H))<1e-13,'design identity',tag)
    V=HalfspaceIntersection(np.c_[N,-H],np.zeros(2)).intersections
    # Support comparison checks the native deduplication, not Qhull's raw vertex count.
    ck(np.max(N@nv.T-H[:,None])<=1e-9,'native vertices feasible',tag)
    ck(np.max(abs(np.max(V@N.T,axis=0)-np.max(nv@N.T,axis=0)))<1e-8,'native complete facet supports',tag)
    if c['refined']:
        N0=np.array(prior['normals']);H0=np.array(prior['bounds']);V0=HalfspaceIntersection(np.c_[N0,-H0],np.zeros(2)).intersections
        ck(np.max(V@N0.T-H0)<=1e-9,'containment to numerical tolerance',tag)
        near(float(ConvexHull(V).volume),design['area'],1e-8,'area',tag)
        ck(ConvexHull(V).volume<ConvexHull(V0).volume,'smaller area',tag)
    modes={};mm=[]
    for m in c['modes']:
        h,g=m['h'],m['g'];A=np.array([[1.,h],[0.,1.]]);B=np.array([h*h/2,h]);p=np.exp(-np.array(RATES[g])*h)
        Kf=np.linalg.solve(np.stack([B,np.linalg.solve(A,B)]),[2-sum(p),1-np.prod(p)]);F=A-np.outer(B,Kf)
        f=np.max(V@F.T@N.T,axis=0);b=abs(N@B);slack=H-f-b*(W+abs(Kf)@np.array([.6,.3]));ck(np.min(slack)>PAD,'all facet inclusions',tag)
        near(m['slack'],float(np.min(slack)),1e-8,'slack',tag)
        ck(np.max(abs(np.array(m['f'])-f))<1e-8 and np.max(abs(np.array(m['b'])-b))<1e-12,'mode support',tag)
        ck(np.max(abs(np.array(m['k'])-Kf))<1e-11,'gain pole placement',tag)
        j=-V@Kf;sm=dict(h=h,g=g,k=Kf.tolist(),f=f,b=b,sv=max(polynomial_max(v,a,jj,2.) for (v,a),jj in zip(V,j)),sa0=float(np.max(abs(V[:,1]))),sa2=float(np.max(abs(V[:,1]+2*j))),sah=float(np.max(abs(V[:,1]+h*j))),sj=float(np.max(abs(j))))
        for k in ['sv','sa0','sa2','sah','sj']:near(m[k],sm[k],1e-8,'mode '+k,tag)
        modes[h,g]=sm;mm.append(old.margin(sm,1.,.6,.3))
    ck(len(modes)==6,'six modes',tag);marg=np.max(mm,axis=0);common=old.bounds(c['wet_floor'],marg)
    for k in common:near(c['common'][k],common[k],1e-8,'common '+k,tag)
    ck(common['lo']<=0<=common['hi'] and common['jmax']>0 and common['mv']<60,'common backup region',tag)
    if c['refined']:ck(np.all(marg<=np.array(design['old_margins'])+1e-8),'no worse common margins',tag)
    return N,H,modes,c['common']

def targets(r,v,a,trend,arm,fb,prev):
    lo,hi=arm['lo'],arm['hi'];arr=[0.,2*(r-v)-2*a]+[lo+(hi-lo)*i/8 for i in range(9)]+[trend,2*(r-v)+trend,a,a+2*fb,a+2*(prev+fb)]
    return list(dict.fromkeys(clamp(x,lo,hi) for x in arr))
def solve(z,r,trend,h,arm,common,p,fb,prev,sp):
    r1=clamp(r+sp*h,0.,120.);r2=clamp(r+sp*(h+1.),0.,120.);best=None
    for t in targets(r,*z,trend,arm,fb,prev):
        u=(t-z[1])/2;j=u-fb
        if not tight(*z,u,arm):continue
        z1=pred(*z,u,h)
        if not K(*z1,common):continue
        for t2 in targets(r,*z1,trend,common,0.,u):
            u2=(t2-z1[1])/2
            if not tight(*z1,u2,common):continue
            z2=pred(*z1,u2,1.)
            if not K(*z2,common):continue
            cost=h*((z1[0]-r1)**2+.15*(z1[1]-sp)**2+.03*u*u)+3*(z2[0]-r2)**2+1.5*(z2[1]-sp)**2+.03*u2*u2+p['jpen']*(h*j*j+u2*u2)+p['dpen']*((j-prev)**2+(u2-u)**2)
            if best is None or cost<best[2]-1e-10:best=(u,u2,cost)
    return best

def audit_step(row,cert,p,legacy,i,stress=False):
    N,H,modes,common=cert;x,y,z,ob,cmd=(row[k] for k in ('x','y','z','obs','cmd'));h=row['h'] if stress else row['q']['h'];wet=row['wet'] if stress else row['q']['wet'];floor=row['floor'] if stress else int(row['scenario']!='dry');alpha=row['alpha'];d=row['d']
    g=int(p['gain'] and ob['t']>.4);m=modes[h,g];kv,ka=m['k'];ev,ea=(.6,.3) if legacy and not p['rad'] else (ob['ev'],ob['ea']);rad=alpha if p['rad'] else 1.
    nxt=float(np.max((rad*m['f']+m['b']*(W+kv*ev+ka*ea))/H))+PAD if p['rad'] else 1.
    ck(0<=nxt<=1.,'certified radius successor',i);near(cmd['next_alpha'],nxt,1e-8,'radius',i);ck(cmd['gain']==g,'gain schedule',i)
    arm=old.bounds(floor,old.margin(m,rad,ev,ea));
    for k in arm:near(cmd['arm'][k],arm[k],1e-8,'arm '+k,i)
    arm=cmd['arm'];z1=pred(*z,cmd['u'],h);fb=kv*(ob['v']-z[0])+ka*(ob['a']-z[1]);near(cmd['j'],cmd['u']-fb,1e-9,'feedback',i)
    ck(K(*z,common),'initial K',i);ck(tight(*z,cmd['u'],arm),'tightened arm',i);ck(K(*z1,common),'successor K',i)
    for a,b in zip(cmd['next_z'],z1):near(a,b,1e-9,'nominal successor',i)
    for ee,r in [(np.array([x['v']-z[0],x['a']-z[1]]),alpha),(np.array([y['v']-z1[0],y['a']-z1[1]]),nxt)]:
        res=float(np.max(N@ee-r*H));ck(res<=1e-8,'tube membership',i);maxerr['membership_residual']=max(maxerr['membership_residual'],res)
    ck(not cmd['motion_authorized'] and not cmd['sporting_ready'],'no authority',i)
    if stress:near(cmd['u'],-z[1]/2,1e-12,'backup jerk',i)
    else:
        trend=row['trend'];prev=row['prev'];sp=0. if p['forecast']==0 or (p['forecast']==2 and (row['changed'] or ob['t']>.4)) else clamp(trend,-2,2)
        if not legacy:near(cmd['slope'],sp,1e-12,'forecast gate',i)
        opt=old.solve(z,row['r'],sp,h,arm,common,p['rad']) if legacy else solve(z,row['r'],trend,h,arm,common,p,cmd['u']-cmd['j'],prev,sp)
        ck(opt is not None,'grid feasible',i)
        if opt:
            for k,v in zip(('u','u2','cost'),opt):near(cmd[k],v,1e-8,'grid '+k,i)
    old.plant(row,h,wet,i)

def main(path,old_path,new_path,legacy_path):
    d=json.loads(Path(path).read_text());prior=json.loads(Path(old_path).read_text());new=json.loads(Path(new_path).read_text());certs={(c['refined'],c['wet_floor']):certify(c,new if c['refined'] else prior,prior) for c in d['certs']};ps={p['name']:p for p in policies()};ck(d['policies']==policies(),'predeclared factorial policies',-1);ck(d['failures']==0,'native PASS',-1);ck(len(certs)==4,'four certificates',-1)
    # Verify the exact legacy certificate independently; use its exact common bounds
    # for strict finite-grid boundary decisions, not the deduplicated reconstruction.
    legacy_data=json.loads(Path(legacy_path).read_text());legacy_certs={}
    for c in legacy_data['certs']:
        n,h,m,common=old.certify(c,prior)
        legacy_certs[c['wet_floor']]=(n,h,m,c['common'])
    split=d['split'];seeds=DEV if split=='dev' else VALID if split=='validation' else CONFIRM if split=='confirm' else [] if split=='stress' else DEV+VALID+CONFIRM
    expected={(s,seed,v,p,k) for s,seed,v,p,k in itertools.product(('dry','wet','switch'),seeds,(30.,90.),('ramp','chirp','pulse','step'),ps) if seed not in CONFIRM or k in CONFIRM_POLICIES}
    draws={(s,seed):inputs(seed,s) for s in ('dry','wet','switch') for seed in seeds};hist={};ag=collections.defaultdict(collections.Counter)
    for i,row in enumerate(d['trace']):
        scenario,seed,v,profile,kind=(row[k] for k in ('scenario','seed','speed','profile','kind'));key=(scenario,seed,v,profile,kind);pol=ps[kind];p=pol['p'];floor=int(scenario!='dry');k=row['k'];q=row['q'];h=q['h'];x=row['x'];ob=row['obs'];cmd=row['cmd']
        if k==0:hist[key]=([x],[],[],[],[],0.)
        states,issued,hs,refs,wets,t=hist[key];ck(k==len(issued) and x==states[-1],'trace history',i);near(t,row['t'],1e-10,'time',i)
        for a,b in draws[scenario,seed][k].items():near(q[a],b,1e-12,'independent input '+a,i)
        idx=max(0,k-q['lag']);vh=states[idx]['v']+q['nv'];ah=states[idx]['a']+q['na'];elapsed=0.
        for j,dt in zip(issued[idx:k],hs[idx:k]):vh,ah=pred(vh,ah,j,dt);elapsed+=dt
        for name,val in [('v',vh),('a',ah),('t',elapsed),('ev',.2+.1*elapsed+.05*elapsed**2),('ea',.1+.1*elapsed)]:near(ob[name],val,1e-10,'causal obs '+name,i)
        r=old.ref(t,v,profile);near(row['r'],r,1e-10,'reference',i);raw=(r-refs[-1])/hs[-1] if k else 0.;last=(refs[-1]-refs[-2])/hs[-2] if k>=2 else 0.;trend=(raw+last)/2 if k>=2 and abs(raw)<=2 and abs(last)<=2 and raw*last>0 and abs(raw-last)<=.35 else 0.
        near(row['trend'],trend,1e-10,'guarded derivative',i);prev=issued[-1] if k else 0.;near(row['prev'],prev,1e-12,'previous command',i);ck(row['changed']==(k>0 and (h!=hs[-1] or q['wet']!=wets[-1])),'causal transition flag',i);near(row['d'],q['d']+.06*cmd['j']/limits(q['wet'])[2],1e-12,'mismatch',i)
        audit_step(row,legacy_certs[floor] if pol['legacy'] else certs[pol['refined'],floor],p,pol['legacy'],i)
        states.append(row['y']);issued.append(cmd['j']);hs.append(h);refs.append(r);wets.append(q['wet']);hist[key]=(states,issued,hs,refs,wets,t+h)
        a=ag[key];a['steps']+=1;a['time']+=h;a['error']+=abs(row['y']['v']-r)*h;a['jerk_sq']+=row['actual_j']**2*h;a['delta_sq']+=(cmd['j']-prev)**2;a['compatible']+=row['compatible'];a['rejected']+=not row['compatible'];a['radii']+=cmd['next_alpha']
    expected_stress=sum(len(c['vertices'])*2*3*2*2*2*2+8*24 for c in d['certs']) if split in ('all','stress') else 0
    ck(len(d['stress'])==d['stress_count']==expected_stress,'stress completeness',-1)
    for i,row in enumerate(d['stress']):audit_step(row,certs[row['refined'],row['floor']],row['p'],False,f'stress{i}',True)
    ck(set(ag)==expected and len(d['rows'])==len(expected) and len(d['trace'])==len(expected)*STEPS,'complete matrix',-1)
    for i,row in enumerate(d['rows']):
        key=tuple(row[k] for k in ('scenario','seed','speed','profile','kind'));ck(row['steps']==STEPS,'30 steps',i)
        for k,val in ag[key].items():near(row[k],val,1e-8,'summary '+k,i)
    out=dict(split=split,checks=checks+old.checks,local_checks=checks,plant_checks=old.checks,failures=failures+int(old.maxerr['failures_total']),errors=errors,plant_errors=old.errors[:40],trajectories=len(d['rows']),trace_steps=len(d['trace']),stress_steps=len(d['stress']),certificate_modes=len(certs)*6,max_errors=dict(maxerr),plant_max_errors=dict(old.maxerr));print(json.dumps(out,indent=2));return bool(out['failures'])
if __name__=='__main__':sys.exit(main(*sys.argv[1:]))
