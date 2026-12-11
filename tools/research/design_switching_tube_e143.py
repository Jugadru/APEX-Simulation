"""E143 offline common-RPI candidate search with fixed E142 gain families.
No trajectory data used for geometric selection. Recertify in native/oracle.
"""
import json,sys
from pathlib import Path
import numpy as np
from scipy.spatial import HalfspaceIntersection, ConvexHull
from itertools import product
HS=(.2,.4,1.); W=.1; RATES=((.1,.65),(.085,.585)); PAD=1e-8

def modes():
    out=[]
    for h,rate in product(HS,RATES):
        A=np.array([[1.,h],[0.,1.]]); B=np.array([h*h/2,h]); poles=np.exp(-np.array(rate)*h)
        K=np.linalg.solve(np.stack([B,np.linalg.solve(A,B)]),[2-sum(poles),1-np.prod(poles)])
        out.append((h,K,A-np.outer(B,K),B))
    return out

def vertices(N,H):
    v=HalfspaceIntersection(np.c_[N,-H],np.zeros(2)).intersections
    return v[ConvexHull(v).vertices]

def margins(V,ms):
    out=[]
    for h,K,F,B in ms:
        vv,aa=V.T; j=-V@K; n=abs(K)@np.array([.6,.3]); t=np.divide(-aa,j,out=np.zeros_like(j),where=abs(j)>1e-14)
        v=max(np.max(abs(vv)),np.max(abs(vv+2*aa+2*j)),np.max(np.where((t>0)&(t<2),abs(vv+t*aa+.5*j*t*t),0)))
        a=max(np.max(abs(aa)),np.max(abs(aa+2*j))+2*n,np.max(abs(aa+h*j))+h*(n+W))
        out.append([v+2*n+.5*h*h*W+PAD,a+PAD,np.max(abs(j))+n+W+PAD])
    return np.max(out,axis=0)

def design(old):
    ms=modes(); N0,H0=np.array(old['normals']),np.array(old['bounds']); V0=vertices(N0,H0); m0=margins(V0,ms); candidates=[]; results=[]
    for size,scale in product((32,48,64,96),(1.,2.,4.)):
        a=np.arange(size)*2*np.pi/size; N=np.c_[np.cos(a),scale*np.sin(a)]
        N=np.vstack([N0,N]); N=N[np.unique(np.round(N/np.linalg.norm(N,axis=1)[:,None],12),axis=0,return_index=True)[1]]
        H=np.max(V0@N.T,axis=0)+1e-10; eps=2e-4*(abs(N[:,0])+abs(N[:,1]))
        for it in range(1800):
            V=vertices(N,H)
            new=np.minimum(H,np.max([np.max(V@F.T@N.T,axis=0)+abs(N@B)*(W+abs(K)@np.array([.6,.3]))+eps for h,K,F,B in ms],axis=0))
            if np.max(H-new)<1e-9:break
            H=new
            if max(H)>200:break
        V=vertices(N,H); m=margins(V,ms); slack=min(np.min(H-np.max(V@F.T@N.T,axis=0)-abs(N@B)*(W+abs(K)@np.array([.6,.3]))) for h,K,F,B in ms)
        old_excess=float(np.max(V@N0.T-H0)); area=float(ConvexHull(V).volume); old_area=float(ConvexHull(V0).volume)
        # Compare like-for-like. Select only certified subsets with no worse margins.
        eligible=bool(slack>1e-5 and m[1]<2 and m[2]<3 and old_excess<=1e-8 and np.all(m<=m0+1e-9))
        row=dict(facets=len(N),requested_facets=size,scale=scale,iterations=it+1,vertices=len(V),margins=m.tolist(),slack=float(slack),old_excess=old_excess,area=area,eligible=eligible)
        results.append(row);print(json.dumps(row),flush=True)
        if eligible:candidates.append((float(m[1]+.02*m[0]+.1*m[2]),len(N),scale,N,H,V,m,slack,area))
    if not candidates:raise RuntimeError('No strictly certified subset candidate')
    _,size,scale,N,H,V,m,slack,area=min(candidates,key=lambda x:x[:3]);return dict(rates=RATES,normals=N.tolist(),bounds=H.tolist(),vertices=V.tolist(),margins=m.tolist(),slack=float(slack),area=area,old_area=float(ConvexHull(V0).volume),old_margins=m0.tolist(),candidates=results,facets=size,scale=scale)
if __name__=='__main__':
    old=json.loads(Path(sys.argv[1]).read_text()); out=design(old);Path(sys.argv[2]).write_text(json.dumps(out,indent=2)+'\n');print('SELECTED',out['facets'],out['scale'],out['margins'],out['old_margins'],out['area'],out['old_area'])
