"""Independent common-gauge contraction and cardinal stress coverage audit."""
import json,math,sys,itertools,hashlib
from pathlib import Path
import numpy as np
from scipy.spatial import HalfspaceIntersection

def main(paths):
    reports=[json.loads(Path(p).read_text()) for p in paths];d=reports[0]
    assert all(x['certs']==d['certs'] and x['stress']==d['stress'] for x in reports)
    checks=1; modes=[]; bounds={}; certs={}
    for c in d['certs']:
        floor=c['wet_floor'];N=np.array(c['normals']);H=np.array(c['half']);V=HalfspaceIntersection(np.c_[N,-H],np.zeros(2)).intersections
        certs[floor]=(N,H,V,c['common'])
        for h,g in itertools.product((.2,.4,1.),range(2)):
            A=np.array([[1.,h],[0.,1.]]);B=np.array([h*h/2,h]);p=np.exp(-np.array(((.1,.65),(.085,.585))[g])*h)
            K=np.linalg.solve(np.stack([B,np.linalg.solve(A,B)]),[2-sum(p),1-np.prod(p)]);F=A-np.outer(B,K)
            f=np.max(V@F.T@N.T,axis=0)/H;w=abs(N@B)*(.1+abs(K)@np.array([.6,.3]))/H
            gamma=float(np.max(f));dist=float(np.max(w));invariance=float(np.max(f+w));slack=float(np.min(H*(1-f-w)))
            assert gamma<1 and invariance<1 and slack>1e-8;checks+=3
            modes.append(dict(floor=floor,h=h,g=g,gamma=gamma,disturbance_gauge=dist,unit_radius_successor_bound=invariance,slack=slack))
    starts=set()
    for row in d['stress']:
        if row['k']!=0:continue
        f=row['floor'];axis=row['axis'];sign=row['sign'];edge=row['edge'];N,H,V,common=certs[f];key=(f,axis,sign,edge);assert key not in starts;starts.add(key);checks+=1
        z=np.array(row['z']);x=row['x'];err=np.array([x['v'],x['a']])-z
        assert abs(sign*err[axis]-np.max(sign*V[:,axis]))<1e-8;checks+=1
        assert np.max(N@err-H)<1e-8;checks+=1
        a=common['lo']+1e-7 if edge<0 else common['hi']-1e-7
        v=max(common['mv'],common['mv']-2*a)+1e-7 if edge<0 else min(120-common['mv'],120-common['mv']-2*a)-1e-7
        assert max(abs(z-np.array([v,a])))<1e-10;checks+=1
    assert starts==set(itertools.product((0.,1.),(0,1),(-1.,1.),(-1.,1.)));checks+=1
    result=dict(checks=checks,failures=0,mode_count=len(modes),max_gamma=max(m['gamma'] for m in modes),max_unit_radius_successor=max(m['unit_radius_successor_bound'] for m in modes),min_facet_slack=min(m['slack'] for m in modes),cardinal_initial_states=len(starts),unique_stress_intervals=len(d['stress']),modes=modes,limitation='Numerical conditional certificate of error-tube dynamics, not proof of full tracking stability or vehicle dynamics; no dwell assumption is needed for this common error set.')
    print(json.dumps(result,indent=2))
if __name__=='__main__':main(sys.argv[1:])
