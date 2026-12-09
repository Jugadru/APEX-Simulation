"""Independent numerical certificate, grid, trace and boundary oracle.
Uses NumPy eigensystem (not native pole/eigenvector formula) and original E14
Python baseline. Exact mathematical reasoning is documented separately.
"""
import collections, json, math, sys
from itertools import product
import numpy as np
from verify_robust_tracking_e14 import solve as e14_solve, limits

PAD=1e-8
checks=0
errors=[]
maxerr=collections.defaultdict(float)
def check(ok, label, idx):
    global checks
    checks+=1
    if not ok: errors.append((idx,label))
def close(x,y,tol,label,idx):
    d=abs(x-y);maxerr[label]=max(maxerr[label],d);check(d<=tol,label,idx)

def polynomial_max(v,a,j,t):
    ts=[0,t]
    if j and 0<-a/j<t:ts.append(-a/j)
    return max(abs(v+a*q+j*q*q/2) for q in ts)

def certificate(c,idx):
    dt,lag,w,nv,na=(c[k] for k in ('dt','lag','w','nv','na'))
    A=np.array([[1.,dt],[0.,1.]])
    B=np.array([dt*dt/2,dt])
    # Independent discrete pole placement via trace and determinant.
    poles=np.exp(np.array([-.4,-1.])*dt)
    # tr(A-BK)=2-BK; det(A-BK)=1-K A^-1 B.
    K=np.linalg.solve(np.stack([B,np.linalg.solve(A,B)]),np.array([2-sum(poles),1-np.prod(poles)]))
    F=A-np.outer(B,K)
    val,P=np.linalg.eig(F)
    ev=nv+lag*dt*na+w*(lag*dt)**2/2;ea=na+w*lag*dt
    n=abs(K)@np.array([ev,ea]);D=w+n
    G=np.array(c['gens'],dtype=float)
    N=len(G)-2
    check(N==50,'generator count',idx)
    for key,v in [('kv',K[0]),('ka',K[1]),('ev',ev),('ea',ea)]: close(c[key],v,1e-12,'certificate '+key,idx)
    check(np.max(np.abs(val))<1,'Schur stable',idx)
    # Compare each finite generator with direct matrix powers, not recurrence.
    for i,g in enumerate(G[:N]):
        check(np.max(np.abs(g-np.linalg.matrix_power(F,i)@B*D))<1e-12,'finite generator',idx)
    # Verify tail generators are eigenvectors, and their parallelogram
    # absorbs the omitted next generator plus its own image.
    T=G[N:].T;Pnext=np.linalg.solve(T,F@T);gap=np.abs(np.linalg.solve(T,np.linalg.matrix_power(F,N)@B*D))
    tail_res=np.abs(Pnext).sum(axis=1)+gap-1
    check(np.max(tail_res)<=1e-10,'tail invariant',idx)
    maxerr['tail_max_residual']=max(maxerr['tail_max_residual'],float(np.max(tail_res)))
    # Facet-normal support certificate: FZ+B D subset Z (all facets).
    norms=np.stack([-G[:,1],G[:,0]],axis=1);norms/=np.abs(norms).sum(axis=1,keepdims=True)
    supports=np.abs(norms@G.T).sum(axis=1)
    residual=np.abs(norms@F@G.T).sum(axis=1)+np.abs(norms@B)*D-supports
    check(np.max(residual)<=1e-11,'RPI support inclusion',idx)
    maxerr['rpi_max_residual']=max(maxerr['rpi_max_residual'],float(np.max(residual)))
    for h,support in zip(c['normals'],supports):close(h[2],support,1e-12,'facet support',idx)
    # Continuous-time constraint margins, original 2-second arm and actual step.
    mv=sum(polynomial_max(v,a,-K@np.array([v,a]),2) for v,a in G)+2*n+dt*dt*w/2+PAD
    ma=max(np.abs(G[:,1]).sum(),np.abs(G[:,1]-2*(G@K)).sum()+2*n,np.abs(G[:,1]-dt*(G@K)).sum()+dt*(n+w))+PAD
    mj=np.abs(G@K).sum()+n+w+PAD
    for k,v in [('mv',mv),('ma',ma),('mj',mj)]:close(c[k],v,1e-11,'margin '+k,idx)
    lo,hi,j=limits(c['wet']);jm=j-mj
    close(c['lo'],max(lo+ma,-2*jm),1e-11,'tightened lo',idx)
    close(c['hi'],min(hi-ma,2*jm),1e-11,'tightened hi',idx)
    close(c['jmax'],jm,1e-11,'tightened jerk',idx)
    check(c['lo']<=0<=c['hi'] and c['jmax']>0 and 0<=c['mv']<60,'nonempty K',idx)
    # Entire reinitialization observation box fits Z.
    check(np.all(np.abs(norms)@np.array([ev,ea])<=supports+1e-12),'recovery box inclusion',idx)
    return norms,supports

def K(v,a,c):return c['mv']<=v<=120-c['mv'] and c['mv']<=v+2*a<=120-c['mv'] and c['lo']<=a<=c['hi']
def tight(v,a,j,c):
    ts=[0.,2.]
    if j and 0<-a/j<2:ts.append(-a/j)
    return abs(j)<=c['jmax'] and c['lo']<=a<=c['hi'] and c['lo']<=a+2*j<=c['hi'] and all(c['mv']<=v+a*t+j*t*t/2<=120-c['mv'] for t in ts)
def pred(v,a,j,t):return v+a*t+j*t*t/2,a+j*t

def targets(v,a,r,c):
    lo,hi=c['lo'],c['hi'];return [0.,max(lo,min(hi,2*(r-v)-2*a))]+[lo+(hi-lo)*i/8 for i in range(9)]
def tube_solve(row,c):
    v,a=row['z'];r=row['r'];dt=row['dt'];best=None
    for t in targets(v,a,r,c):
        u=(t-a)/2
        if not tight(v,a,u,c):continue
        v1,a1=pred(v,a,u,dt)
        if not K(v1,a1,c):continue
        for t2 in targets(v1,a1,r,c):
            u2=(t2-a1)/2
            if not tight(v1,a1,u2,c):continue
            v2,a2=pred(v1,a1,u2,1.)
            if not K(v2,a2,c):continue
            cost=dt*((v1-r)**2+.15*a1*a1+.03*u*u)+3*(v2-r)**2+1.5*a2*a2+.03*u2*u2
            if best is None or cost<best[2]-1e-10:best=(u,u2,cost)
    return best

def ref(t,v,p):
    if p=='hold':return v
    if p=='wave':return v+4*math.sin(t*.65)
    if p=='ramp':return v+min(5.,1.2*t)-max(0.,t-5)*1.1
    if p=='chirp':return v+4*math.sin(.15*t*t+.4*t)
    if p=='pulse':return v+(5 if t%3.2<1.1 else -3)
    return v+(6 if t<4 else -6 if t<8 else 2)

def original_bounds(v,a,j,t,wet):
    lo,hi,mj=limits(wet);ts=[0,t]
    if j and 0<-a/j<t:ts.append(-a/j)
    # Strict gate was executed natively; 1e-10 here solely numeric cross-check.
    return abs(j)<=mj+1e-10 and lo-1e-10<=min(a,a+j*t) and max(a,a+j*t)<=hi+1e-10 and all(-1e-10<=v+a*q+j*q*q/2<=120+1e-10 for q in ts)

def step(row,c,ns,sp,idx):
    x,y,cmd,d,dt=row['x'],row['y'],row['cmd'],row['d'],row['dt'];j=row['actual_j'];v,a=x['v'],x['a']
    close(j,cmd['j']+d,1e-10,'command vs actual jerk',idx)
    check(abs(d)<=c['w']+1e-12,'model disturbance envelope',idx)
    check(original_bounds(v,a,cmd['j'],2.,row['wet']),'original full arm',idx)
    check(original_bounds(v,a,j,dt,row['wet']),'actual continuous physical limits',idx)
    a1=a+j*dt;v1=v+(a+a1)*dt/2;vm=v+(a+(a+j*dt/2))*dt/4;s1=x['s']+dt*(v+4*vm+v1)/6
    for k,q in [('a',a1),('v',v1),('s',s1)]:close(y[k],q,1e-9,'quadrature '+k,idx)
    if row.get('kind')=='tube' or 'edge' in row:
        zv,za=row['z'];obs=row['obs'];u=cmd['u']
        close(cmd['j'],u-c['kv']*(obs['v']-zv)-c['ka']*(obs['a']-za),1e-12,'ancillary action',idx)
        check(abs(obs['v']-v)<=c['ev']+1e-10 and abs(obs['a']-a)<=c['ea']+1e-10,'observation envelope',idx)
        check(K(zv,za,c) and tight(zv,za,u,c),'tightened nominal arm',idx)
        z1=pred(zv,za,u,dt)
        close(cmd['next_v'],z1[0],1e-10,'nominal velocity',idx);close(cmd['next_a'],z1[1],1e-10,'nominal acceleration',idx)
        check(K(*z1,c),'successor K',idx)
        for ee in (np.array([v-zv,a-za]),np.array([y['v']-z1[0],y['a']-z1[1]])):
            res=float(np.max(np.abs(ns@ee)-sp));check(res<=1e-10,'tube membership',idx);maxerr['membership_max_residual']=max(maxerr['membership_max_residual'],res)
    if 'comparable' in row:
        check(row['comparable'],'seam comparable',idx)
        pv,pa=pred(v,a,cmd['j'],dt);ps=x['s']+dt*(v+4*(v+a*dt/2+cmd['j']*dt*dt/8)+pv)/6
        check((max(abs(ps-y['s']),abs(pv-y['v']),abs(pa-y['a']))<=1e-6)==row['compatible'],'strict C2',idx)

def main(path):
    d=json.load(open(path));cs={};geom={};hist={};agg=collections.defaultdict(collections.Counter)
    for i,c in enumerate(d['certs']):
        key=(c['wet'],c['dt'],c['lag']);cs[key]=c;geom[key]=certificate(c,i)
    check(len(cs)==18,'all certificates',-1)
    for i,row in enumerate(d['trace']):
        key=(row['wet'],row['dt'],row['lag']);c=cs[key];ns,sp=geom[key];dt=row['dt'];k=row['k'];cmd=row['cmd'];x=row['x'];mode=row['mode'];speed=row['speed']
        g=(row['kind'],row['wet'],dt,speed,row['profile'],mode)
        if k==0:hist[g]=([x],[])
        states,issued=hist[g];check(states[-1]==x and k==len(issued),'sequential actual history',i)
        start=max(0,k-row['lag']);old=states[start];v=old['v']+(0 if mode=='ideal' else .2*math.sin(1.7*k+.2+speed));a=old['a']+(0 if mode=='ideal' else .1*math.cos(1.1*k+.4+speed))
        # Independent trapezoidal integration of known previous commands only.
        for q in issued[start:k]:
            a1=a+q*dt;v+=(a+a1)*dt/2;a=a1
        close(row['obs']['v'],v,1e-10,'causal velocity estimate',i);close(row['obs']['a'],a,1e-10,'causal acceleration estimate',i)
        close(row['r'],ref(k*dt,speed,row['profile']),1e-10,'causal reference',i)
        expected_d=0 if mode in ('ideal','noise_delay') else (.1 if k%11<6 else -.1) if mode=='persistent' else .06*cmd['j']/limits(row['wet'])[2]+.04*math.sin(.8*k+.3)
        close(row['d'],expected_d,1e-12,'mismatch model',i)
        if row['kind']=='tube':
            opt=tube_solve(row,c);check(opt is not None and cmd['ok'],'tube feasible',i)
            if opt is not None:
                for name,v in zip(('u','u2','cost'),opt):close(cmd[name],v,1e-8,'tube grid '+name,i)
        else:
            opt=e14_solve(dict(kind='mpc',v=row['obs']['v'],a=row['obs']['a'],r=row['r'],dt=dt,wet=row['wet'],ev=c['ev'],ea=c['ea'],w=c['w']))
            check(opt is not None and cmd['ok'],'baseline feasible',i)
            if opt is not None:
                for name,v in zip(('j','j2','cost'),opt):close(cmd[name],v,1e-8,'baseline grid '+name,i)
        check(row['ok'],'full trajectory',i)
        if not row['ok']:continue
        step(row,c,ns,sp,i);states.append(row['y']);issued.append(cmd['j'])
        z=agg[g];z['steps']+=1;z['sum_error']+=abs(row['y']['v']-row['r']);z['jerk_sq']+=row['actual_j']**2;z['compatible']+=row['compatible'];z['rejected']+=row['comparable'] and not row['compatible'];z['unavailable']+=not row['comparable']
    for i,row in enumerate(d['stress']):
        key=(row['wet'],row['dt'],row['lag']);c=cs[key];ns,sp=geom[key];step(row,c,ns,sp,'stress'+str(i));close(row['cmd']['u'],-row['z'][1]/2,1e-12,'backup jerk',i)
    check(len(d['stress'])==18*4*2*40,'complete stress matrix',-1)
    for i,row in enumerate(d['rows']):
        g=tuple(row[k] for k in ('kind','wet','dt','speed','profile','mode'));a=agg[g]
        for k,v in a.items():close(row[k],v,1e-8,'summary '+k,i)
        check(row['steps']==row['expected'] and row['stop']=='complete','summary complete',i)
    check(len(agg)==len(d['rows'])==864,'all trajectories',-1)
    out={'checks':checks,'failures':len(errors),'first_errors':errors[:40],'trace_steps':len(d['trace']),'stress_steps':len(d['stress']),'certificates':len(cs),'max_errors':dict(maxerr)}
    print(json.dumps(out,indent=2));return bool(errors)
if __name__=='__main__':sys.exit(main(sys.argv[1]))
