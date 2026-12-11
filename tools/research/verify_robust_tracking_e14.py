"""Independent scalar oracle: enumerates all grid pairs and verifies native trace.
No Godot bindings. Tests exact extrema, separate quadrature, strict C2 and K.
"""
import json, math, sys, collections, pathlib
from itertools import product

def limits(wet): return -8+4*wet,4-2*wet,6-3*wet

def bounded(v,a,j,t,L):
    lo,hi,jmax=L
    ts=[0,t]
    if j and 0 < -a/j < t: ts.append(-a/j)
    return abs(j)<=jmax and lo<=a<=hi and lo<=a+j*t<=hi and all(0<=v+a*q+j*q*q/2<=120 for q in ts)

def K(v,a,L): return 0<=v<=120 and 0<=v+2*a<=120 and L[0]<=a<=L[1]
def clamp(x,L): return max(L[0],min(L[1],x))
def targets(v,a,r,L): return [0.,clamp(2*(r-v)-2*a,L)]+[L[0]+(L[1]-L[0])*i/8 for i in range(9)]
def predict(v,a,j,t): return v+a*t+j*t*t/2,a+j*t

def first(v,a,j,dt,L,ev,ea,w):
    for sv,sa in product((-1,1),repeat=2):
        V,A=v+sv*ev,a+sa*ea
        if not bounded(V,A,j,2,L): return False
        for sw in (-1,1):
            d=j+sw*w
            if not bounded(V,A,d,dt,L) or not K(*predict(V,A,d,dt),L): return False
    return True

def solve(row):
    k,v,a,r,dt,wet,ev,ea,w=(row[x] for x in ('kind','v','a','r','dt','wet','ev','ea','w'))
    L=limits(wet)
    if k!='mpc':
        target=clamp(.5*(r-v) if k=='e13' else 2*(r-v)-2*a,L)
        j=(target-a)/2
        # E1.3 checks its exact target endpoint rather than reconstructing
        # a+2j (which can differ by one ULP at saturation).
        ts=[0.,2.]+([-a/j] if j and 0<-a/j<2 else [])
        valid=L[0]<=a<=L[1] and L[0]<=target<=L[1] and abs(j)<=L[2] and all(0<=v+a*t+.5*j*t*t<=120 for t in ts)
        return (j,None,None) if valid else None
    best=None
    for t1 in targets(v,a,r,L):
        j=(t1-a)/2
        if not first(v,a,j,dt,L,ev,ea,w): continue
        v1,a1=predict(v,a,j,dt)
        for t2 in targets(v1,a1,r,L):
            j2=(t2-a1)/2
            if not bounded(v1,a1,j2,2,L): continue
            v2,a2=predict(v1,a1,j2,1.)
            if not K(v2,a2,L): continue
            cost=dt*((v1-r)**2+.15*a1*a1+.03*j*j)+3*(v2-r)**2+1.5*a2*a2+.03*j2*j2
            if best is None or cost<best[2]-1e-10: best=(j,j2,cost)
    return best

def main(path):
    d=json.load(open(path)); errors=[]; diffs=collections.Counter(); max_err=collections.defaultdict(float); metrics=collections.defaultdict(lambda:collections.Counter()); checks=0
    def check(ok,label,i):
        nonlocal checks
        checks+=1
        if not ok: errors.append((i,label))
    for i,row in enumerate(d['trace']):
        L=limits(row['wet']); x=row['before']; dt=row['dt']; c=row['cmd']; ans=solve(row)
        # Native JSON prints finite precision; boundary roundoff may alter a
        # recomputed inequality exactly at a bound. Never loosen the native gate.
        check((ans is not None)==c['ok'],'policy availability',i)
        if (ans is not None)!=c['ok']: diffs['availability']+=1
        if ans is not None and c['ok']:
            max_err['policy_jerk']=max(max_err['policy_jerk'],abs(ans[0]-c['j']))
            check(abs(ans[0]-c['j'])<1e-8,'policy first action',i)
            if abs(ans[0]-c['j'])>1e-8: diffs['policy_choice']+=1
            if row['kind']=='mpc':
                max_err['policy_cost']=max(max_err['policy_cost'],abs(ans[2]-c['cost']))
                check(abs(ans[2]-c['cost'])<1e-7,'mpc optimum cost',i)
        if row['kind']=='mpc':
            check(c['ok'] and ans is not None,'mpc available',i)
            check(abs(ans[0]-c['j'])<1e-8,'mpc optimum first action',i)
            check(first(row['v'],row['a'],c['j'],dt,L,row['ev'],row['ea'],row['w']),'robust first box',i)
        if not row['ok']: continue
        y=row['after']; j=row['actual_j']; a0=x['a']; v0=x['v']; a1=a0+j*dt
        # independent trapezoidal acceleration integration, Simpson speed integration
        v1=v0+(a0+a1)*dt/2; vm=v0+(a0+(a0+j*dt/2))*dt/4
        s1=x['s']+dt*(v0+4*vm+v1)/6
        for k,value in [('s',s1),('v',v1),('a',a1)]:
            e=abs(value-y[k]);max_err[k]=max(max_err[k],e);check(e<1e-8,'quadrature '+k,i)
        # Numeric serialization check only, not substitute for original C2.
        check(abs(j-(c['j']+row['d']))<1e-10,'no command clipping',i)
        check(L[0]-1e-10<=min(a0,a1) and max(a0,a1)<=L[1]+1e-10 and abs(j)<=L[2]+1e-10,'physical acceleration/jerk',i)
        ts=[0,dt]+([-a0/j] if j and 0<-a0/j<dt else [])
        check(all(-1e-10<=v0+a0*t+.5*j*t*t<=120+1e-10 for t in ts),'physical continuous speed',i)
        if row['kind']=='mpc':check(K(y['v'],y['a'],L),'K successor',i)
        if row['comparable']:
            nominal_j=c['j']; p_v,p_a=predict(v0,a0,nominal_j,dt)
            p_s=x['s']+dt*(v0+4*(v0+a0*dt/2+nominal_j*dt*dt/8)+p_v)/6
            match=max(abs(p_s-y['s']),abs(p_v-y['v']),abs(p_a-y['a']))<=1e-6
            check(match==row['compatible'],'strict C2',i)
    for x in d['matrix']:
        key=(x['kind'],x['profile'],x['mode']); m=metrics[key]
        for k in ('expected','steps','sum_error','jerk_sq','compatible','rejected','unavailable'):m[k]+=x[k]
        m['trajectories']+=1;m['completed']+=x['stop']=='complete'
    results=[]
    for (kind,profile,mode),m in metrics.items():
        results.append(dict(kind=kind,profile=profile,mode=mode,**m,mae=m['sum_error']/max(m['steps'],1),jerk_rms=math.sqrt(m['jerk_sq']/max(m['steps'],1))))
    out=dict(checks=checks,failures=len(errors),first_errors=errors[:20],trace_rows=len(d['trace']),serialization_differences=dict(diffs),max_error=dict(max_err),groups=results)
    print(json.dumps(out,indent=2)); return bool(errors)
if __name__=='__main__':sys.exit(main(sys.argv[1]))
