"""Independent oracle of active (not forced backup) extreme-state chains."""
import json,sys
from pathlib import Path
import verify_regime_certified_direct_e144 as q
import verify_switching_tube_e143 as e
from verify_invariant_tube_e141 import K
ck,near=e.ck,e.near

def main(path):
    d=json.loads(Path(path).read_text());root=Path(__file__).resolve().parents[2];rd=lambda p:json.loads((root/p).read_text())
    prior=rd('tools/research/e142_design.json');new=rd('tools/research/e143_design.json');certs={c['wet_floor']:e.certify(c,new,prior) for c in d['certs']};raw={c['wet_floor']:c for c in d['certs']};st={};active=0
    ck(d['failures']==0 and d['split']=='active_stress','native result',-1)
    for i,row in enumerate(d['stress']):
        f,k,h,w,m,ob,x=[row[t] for t in ('floor','k','h','wet','m','obs','x')];key=(f,row['axis'],row['sign'],row['edge']);z=row['z'];c=certs[f];edge=row['edge'];prev=row['prev']
        if k==0:
            ck(key not in st and m==q.initial() and row['alpha']==1. and prev==0.,'initial stress state',i)
            n=row['axis'];sg=row['sign'];offset=(x['v']-z[0],x['a']-z[1]);near(sg*offset[n],max(sg*v[n] for v in raw[f]['vertices']),1e-9,'extreme support',i)
            common=c[-1];a=common['lo']+1e-7 if edge<0 else common['hi']-1e-7;v=max(common['mv'],common['mv']-2*a)+1e-7 if edge<0 else min(120-common['mv'],120-common['mv']-2*a)-1e-7
            near(z[0],v,1e-10,'nominal boundary v',i);near(z[1],a,1e-10,'nominal boundary a',i)
        else:
            y,z0,alpha,mm,kk,j=st[key];ck(x==y and z==z0 and k==kk+1,'stress chain',i);near(row['alpha'],alpha,1e-12,'radius chain',i);q.check_dict(m,mm,i);near(prev,j,1e-12,'previous jerk',i)
        elapsed=2. if k%2==0 else 0.;ev=.2+.1*elapsed+.05*elapsed**2;ea=.1+.1*elapsed
        ck(h==e.HS[k%3] and w==(f if k%2==0 else 0.) and row['d']==edge*e.W,'stress inputs',i)
        for n,val in [('v',x['v']+edge*ev),('a',x['a']-edge*ea),('t',elapsed),('ev',ev),('ea',ea)]:near(ob[n],val,1e-10,'stress observer',i)
        choice=q.pareto_choose(m,ob,60.,0.,h,w,z,row['cmd']['arm'],c,prev,False);q.check_dict(row['choice'],choice,i);q.check_dict(row['next_memory'],choice['next'],i);ck(row['changed']==choice['changed'],'changed',i)
        rr={**row,'q':dict(h=h,wet=w),'scenario':'dry' if f==0 else 'wet','kind':'direct_gated'};q.audit_step(rr,c,choice['p'],False,i,False)
        if f==0:active+=1
        st[key]=(row['y'],row['cmd']['next_z'],row['cmd']['next_alpha'],choice['next'],k,row['cmd']['j'])
    ck(len(st)==16 and len(d['stress'])==384 and all(v[4]==23 for v in st.values()) and active==192,'complete stress',-1)
    result=dict(checks=e.checks+e.old.checks,failures=e.failures+int(e.old.maxerr['failures_total']),errors=e.errors,plant_errors=e.old.errors,stress=len(d['stress']),active_dry=active,wet_fallback=len(d['stress'])-active)
    print(json.dumps(result,indent=2));return bool(result['failures'])
if __name__=='__main__':sys.exit(main(sys.argv[1]))
