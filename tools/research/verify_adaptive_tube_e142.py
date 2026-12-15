"""Independent polygon, switched RPI, variable-delay and finite-grid oracle.
No Godot imports. Uses NumPy pole placement and intersections; checks every
logged interval, including original gates, causal histories and C2 seams.
"""
import json,math,sys,collections,itertools
from pathlib import Path
import numpy as np
import verify_invariant_tube_e141 as old
from verify_invariant_tube_e141 import K,tight,pred,original_bounds,limits,polynomial_max
PAD=1e-8;W=.1;HS=(.2,.4,1.);RATES=((.1,.65),(.085,.585));checks=0;errors=[];maxerr=collections.defaultdict(float)
def ck(b,label,i):
 global checks
 checks+=1
 if not b and len(errors)<100:errors.append([i,label])
 if not b: maxerr['failures_total']+=1

def near(a,b,tol,label,i):
 d=abs(a-b);maxerr[label]=max(maxerr[label],d);ck(d<=tol,label,i)
def clamp(v,a,b):return min(b,max(a,v))
def bounds(floor,ms):
 lo,hi,j=limits(floor);mv,ma,mj=ms;jm=j-mj;return dict(mv=mv,lo=max(lo+ma,-2*jm),hi=min(hi-ma,2*jm),jmax=jm)
def margin(m,alpha,ev,ea):
 kv,ka=m['k'];n=kv*ev+ka*ea;h=m['h'];return [alpha*m['sv']+2*n+.5*h*h*W+PAD,max(alpha*m['sa0'],alpha*m['sa2']+2*n,alpha*m['sah']+h*(n+W))+PAD,alpha*m['sj']+n+W+PAD]
def certify(c,design):
 N=np.array(design['normals']);H=np.array(design['bounds']);V=[]
 # Reconstruct all vertices of the H-polytope, not the native vertex list.
 for i,j in itertools.combinations(range(len(H)),2):
  q=N[[i,j]]
  if abs(np.linalg.det(q))<1e-10:continue
  x=np.linalg.solve(q,H[[i,j]])
  if np.max(N@x-H)<=1e-9:V.append(x)
 V=np.array(V);unique=np.unique(np.round(V,8),axis=0);ck(len(unique)==20,'20 distinct vertices',c['wet_floor']);ck(np.max(abs(np.max(np.array(c['vertices'])@N.T,axis=0)-np.max(V@N.T,axis=0)))<1e-9,'native vertex support',c['wet_floor'])
 modes={};margins=[]
 for m in c['modes']:
  h,g=m['h'],m['g'];A=np.array([[1,h],[0,1.]]);B=np.array([h*h/2,h]);p=np.exp(-np.array(RATES[g])*h)
  # Independent trace/determinant pole placement rather than native formula.
  kk=np.linalg.solve(np.stack([B,np.linalg.solve(A,B)]),[2-sum(p),1-np.prod(p)])
  F=A-np.outer(B,kk);sf=np.max(V@F.T@N.T,axis=0);sb=abs(N@B);w=W+kk@np.array([.6,.3]);slack=H-sf-sb*w
  ck(np.min(slack)>1e-8,'all facet inequalities RPI',str((h,g)));near(m['slack'],float(np.min(slack)),1e-10,'slack',str((h,g)))
  for a,b in zip(m['k'],kk):near(a,float(b),1e-11,'gains',str((h,g)))
  for a,b in zip(m['f'],sf):near(a,float(b),1e-10,'image support',str((h,g)))
  for a,b in zip(m['b'],sb):near(a,float(b),1e-12,'disturbance support',str((h,g)))
  jj=-V@kk;ms=dict(h=h,g=g,k=kk.tolist(),sv=max(polynomial_max(v,a,j,2.) for (v,a),j in zip(V,jj)),sa0=float(np.max(abs(V[:,1]))),sa2=float(np.max(abs(V[:,1]+2*jj))),sah=float(np.max(abs(V[:,1]+h*jj))),sj=float(np.max(abs(jj))),f=sf,b=sb)
  for name in ['sv','sa0','sa2','sah','sj']:near(m[name],ms[name],1e-10,name,str((h,g)))
  modes[h,g]=ms;margins.append(margin(ms,1.,.6,.3))
 common_ms=np.max(margins,axis=0);common=bounds(c['wet_floor'],common_ms)
 for k in common:near(c['common'][k],common[k],1e-10,'common '+k,c['wet_floor'])
 ck(common['lo']<=0<=common['hi'] and common['jmax']>0 and common['mv']<60,'nonempty common K',c['wet_floor'])
 return N,H,modes,common

def ref(t,v,p):
 if p=='hold':return v
 if p=='ramp':return v+min(6.,1.2*t)-max(0.,t-5)*1.1
 if p=='chirp':return v+4*math.sin(.15*t*t+.4*t)
 if p=='pulse':return v+(5 if t%3.2<1.1 else -3)
 if p=='triangle':return v+3-abs(t%8-4)*1.5
 return v+(6 if t<4 else -6 if t<8 else 2)
def targets(r,v,a,sp,c,adaptive):
 lo,hi=c['lo'],c['hi'];ts=[0.,clamp(2*(r-v)-2*a,lo,hi)]+[lo+(hi-lo)*i/8 for i in range(9)]
 if adaptive:ts.extend([clamp(sp,lo,hi),clamp(2*(r-v)+sp,lo,hi)])
 return ts

def solve(z,r,sp,h,arm,common,adaptive):
 r1=clamp(r+sp*h,0,120);r2=clamp(r+sp*(h+1),0,120);best=None
 for t in targets(r1,*z,sp,arm,adaptive):
  u=(t-z[1])/2
  if not tight(*z,u,arm):continue
  z1=pred(*z,u,h)
  if not K(*z1,common):continue
  for t2 in targets(r2,*z1,sp,common,adaptive):
   u2=(t2-z1[1])/2
   if not tight(*z1,u2,common):continue
   z2=pred(*z1,u2,1.)
   if not K(*z2,common):continue
   cost=h*((z1[0]-r1)**2+.15*(z1[1]-sp)**2+.03*u*u)+3*(z2[0]-r2)**2+1.5*(z2[1]-sp)**2+.03*u2*u2
   if best is None or cost<best[2]-1e-10:best=(u,u2,cost)
 return best

def audit_step(row,cert,idx,stress=False):
 N,H,modes,common=cert;x,y,z,ob,cmd=(row[k] for k in ['x','y','z','obs','cmd']);h=row['h'] if stress else row['q']['h'];wet=row['wet'] if stress else row['q']['wet'];floor=row['floor'] if stress else float(row['scenario']!='dry');d=row['d'];j=row['actual_j'];alpha=row['alpha'];adaptive=stress or row['kind'] in ('adaptive','guarded')
 g=int(adaptive and ob['t']>.4);m=modes[h,g];kv,ka=m['k'];ev,ea=(ob['ev'],ob['ea']) if adaptive else (.6,.3);rad=alpha if adaptive else 1.
 nxt=float(np.max((rad*m['f']+m['b']*(W+kv*ev+ka*ea))/H))+PAD if adaptive else 1.
 ck(nxt<=1.,'homothetic successor radius',idx);near(cmd['next_alpha'],nxt,1e-9,'radius',idx);ck(cmd['gain']==g,'causal gain schedule',idx)
 arm=bounds(floor,margin(m,rad,ev,ea));
 # Numeric grid tie/boundary auditing uses native recorded exact bounds after
 # independent margin validation, avoiding changed boundary decisions from ULPs.
 for k in arm:near(cmd['arm'][k],arm[k],1e-10,'arm '+k,idx)
 arm=cmd['arm'];ck(K(*z,common) or K(*z,{**common,'lo':common['lo']-1e-10,'hi':common['hi']+1e-10}),'common initial K',idx)
 ck(tight(*z,cmd['u'],arm),'tightened nominal arm',idx)
 z1=pred(*z,cmd['u'],h);near(z1[0],cmd['next_z'][0],1e-10,'nominal v',idx);near(z1[1],cmd['next_z'][1],1e-10,'nominal a',idx);ck(K(*z1,common) or K(*z1,{**common,'lo':common['lo']-1e-10,'hi':common['hi']+1e-10}),'successor K',idx)
 for ee,r in [(np.array([x['v']-z[0],x['a']-z[1]]),alpha),(np.array([y['v']-z1[0],y['a']-z1[1]]),nxt)]:
  res=float(np.max(N@ee-r*H));ck(res<=1e-9,'tube membership',idx);maxerr['membership_residual']=max(maxerr['membership_residual'],res)
 near(cmd['j'],cmd['u']-kv*(ob['v']-z[0])-ka*(ob['a']-z[1]),1e-10,'feedback jerk',idx)
 if stress:near(cmd['u'],-z[1]/2,1e-12,'backup jerk',idx)
 else:
  sp=row['slope'] if adaptive else 0.;opt=solve(z,row['r'],sp,h,arm,common,adaptive);ck(opt is not None,'grid available',idx)
  if opt:
   for k,v in zip(('u','u2','cost'),opt):near(cmd[k],v,1e-8,'grid '+k,idx)
 plant(row,h,wet,idx)

def plant(row,h,wet,idx):
 x,y,ob,cmd=(row[k] for k in ['x','y','obs','cmd']);d=row['d'];j=row['actual_j'];v,a=x['v'],x['a']
 ck(abs(d)<=W+1e-12,'disturbance bound',idx);ck(abs(ob['v']-v)<=ob['ev']+1e-10 and abs(ob['a']-a)<=ob['ea']+1e-10,'observer error',idx)
 near(j,cmd['j']+d,1e-10,'actual jerk',idx);ck(original_bounds(v,a,cmd['j'],2.,wet),'original arm',idx);ck(original_bounds(v,a,j,h,wet),'actual physical limits',idx)
 a1=a+j*h;v1=v+(a+a1)*h/2;vm=v+(a+(a+j*h/2))*h/4;s1=x['s']+h*(v+4*vm+v1)/6
 for k,q in [('a',a1),('v',v1),('s',s1)]:near(y[k],q,1e-9,'quadrature '+k,idx)
 if 'compatible' in row:
  pv,pa=pred(v,a,cmd['j'],h);ps=x['s']+h*(v+4*(v+a*h/2+cmd['j']*h*h/8)+pv)/6;ck((max(abs(ps-y['s']),abs(pv-y['v']),abs(pa-y['a']))<=1e-6)==row['compatible'],'original C2',idx)

def main(path,design_path,old_path):
 d=json.load(open(path));design=json.load(open(design_path));prior=json.load(open(old_path));certs={c['wet_floor']:certify(c,design) for c in d['certs']};native_common={c['wet_floor']:c['common'] for c in d['certs']}
 # Use exact native common bounds after independent verification to preserve
 # exact boundary semantics of the finite grid.
 certs={f:(n,h,m,native_common[f]) for f,(n,h,m,c) in certs.items()}
 olds={c['wet']:c for c in prior['certs'] if c['dt']==.4 and c['lag']==2};old_geo={f:old.certificate(c,'legacy') for f,c in olds.items()}
 hist={};qhistory={};aggregate=collections.defaultdict(collections.Counter)
 for i,row in enumerate(d['trace']):
  scenario,seed,speed,profile,kind=(row[k] for k in ['scenario','seed','speed','profile','kind']);g=(scenario,seed,speed,profile,kind);floor=float(scenario!='dry');k=row['k'];q=row['q'];h=q['h'];wet=q['wet'];x=row['x'];obs=row['obs'];cmd=row['cmd']
  if k==0:hist[g]=([x],[],[],[],0.)
  states,issued,hs,refs,t=hist[g];ck(k==len(issued) and x==states[-1],'causal sequence',i);near(t,row['t'],1e-10,'elapsed time',i)
  key=(scenario,seed,k);ck(qhistory.setdefault(key,q)==q,'identical exogenous draw across policies/profiles',i);ck(h in HS and wet in (0.,1.) and abs(q['nv'])<=.2 and abs(q['na'])<=.1 and abs(q['d'])<=.04 and 0<=q['lag']<=2,'input envelope',i)
  if scenario!='switch':ck(h==.4 and wet==floor,'fixed baseline regime',i)
  start=max(0,k-q['lag']);v=states[start]['v']+q['nv'];a=states[start]['a']+q['na'];elapsed=0.
  for prev,dt in zip(issued[start:k],hs[start:k]):
   a1=a+prev*dt;v+=(a+a1)*dt/2;a=a1;elapsed+=dt
  for key,val in [('v',v),('a',a),('t',elapsed),('ev',.2+.1*elapsed+.05*elapsed**2),('ea',.1+.1*elapsed)]:near(obs[key],val,1e-10,'causal obs '+key,i)
  r=ref(t,speed,profile);near(row['r'],r,1e-10,'reference',i);raw=(r-refs[-1])/hs[-1] if k else 0.;sp=clamp(raw,-2,2)
  if kind=='guarded':
   prev=(refs[-1]-refs[-2])/hs[-2] if k>=2 else 0.;sp=(raw+prev)/2 if k>=2 and abs(raw)<=2 and abs(prev)<=2 and raw*prev>0 and abs(raw-prev)<=.35 else 0.
  near(row['slope'],sp,1e-10,'causal slope',i);near(row['d'],q['d']+.06*cmd['j']/limits(wet)[2],1e-12,'matched mismatch',i)
  ck(not cmd['motion_authorized'] and not cmd['sporting_ready'],'no authority',i)
  if kind=='e141':
   c=olds[floor];z=row['z'];opt=old.tube_solve({'z':z,'r':r,'dt':h},c);ck(opt is not None,'legacy grid feasible',i)
   if opt:
    for key,vv in zip(('u','u2','cost'),opt):near(cmd[key],vv,1e-8,'legacy '+key,i)
   ns,support=old_geo[floor];old.step({**row,'kind':'tube','dt':h,'wet':wet,'comparable':True},c,ns,support,i);plant(row,h,wet,i)
  else:audit_step(row,certs[floor],i)
  states.append(row['y']);issued.append(cmd['j']);hs.append(h);refs.append(r);hist[g]=(states,issued,hs,refs,t+h)
  z=aggregate[g];z['steps']+=1;z['time']+=h;z['error']+=abs(row['y']['v']-r)*h;z['jerk_sq']+=row['actual_j']**2*h;z['compatible']+=row['compatible'];z['rejected']+=not row['compatible']
  if kind!='e141':z['radii']+=cmd['next_alpha'];z['arm_range']+=cmd['arm']['hi']-cmd['arm']['lo']
 for i,row in enumerate(d['stress']):audit_step(row,certs[row['floor']],f'stress{i}',True)
 ck(len(d['stress'])==7680,'complete stress',-1);ck(len(d['trace'])==31680,'complete trajectories',-1);ck(len(aggregate)==len(d['rows'])==1056,'matrix size',-1)
 for i,row in enumerate(d['rows']):
  g=tuple(row[k] for k in ['scenario','seed','speed','profile','kind']);ck(row['steps']==30,'complete 30 steps',i)
  for k,v in aggregate[g].items():near(row[k],v,1e-8,'summary '+k,i)
 ck(not old.errors,'legacy independent audit',-1)
 out=dict(checks=checks+old.checks,local_checks=checks,legacy_checks=old.checks,failures=int(maxerr['failures_total'])+len(old.errors),first_errors=errors[:30],legacy_errors=old.errors[:10],trajectories=len(d['rows']),trace_steps=len(d['trace']),stress_steps=len(d['stress']),certificate_mode_checks=len(certs)*6,max_errors=dict(maxerr))
 print(json.dumps(out,indent=2));return bool(out['failures'])
if __name__=='__main__':sys.exit(main(*sys.argv[1:]))
