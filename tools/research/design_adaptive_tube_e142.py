"""Offline candidate design; SciPy/NumPy only, not a Godot dependency.
Run with destination JSON path. Native and independent oracle re-certify.
"""
import sys
import numpy as np
from scipy.spatial import ConvexHull
from itertools import product
from math import exp
# normals normalized to scaled axes; arbitrary fixed envelope
angles=np.linspace(0,2*np.pi,32,endpoint=False);N=np.column_stack((np.cos(angles),2*np.sin(angles)))
# intersection adjacent lines for convex polygon via all pairs (in case inactive faces)
ix=np.array(list(__import__('itertools').combinations(range(len(N)),2)));M=N[ix];valid=abs(np.linalg.det(M))>1e-9;ix=ix[valid];I=np.linalg.inv(M[valid])
def vertices(H):
 V=np.einsum('ijk,ik->ij',I,H[ix]);V=V[(V@N.T<=H+1e-8).all(axis=1)];return V[ConvexHull(V).vertices]
def model(h,rates):
 p,q=np.exp(-np.array(rates)*h);kv=(1-p)*(1-q)/h**2;ka=(2-p-q)/h-.5*h*kv;K=np.array([kv,ka]);B=np.array([.5*h*h,h]);F=np.array([[1,h],[0,1.]])-np.outer(B,K);n=K@np.array([.6,.3]);return F,B,K,n,h
# bound all time polynomials exactly using vertex extrema
def margin(V,m):
 F,B,K,n,h=m; vv,aa=V.T;j=-V@K; vals=[abs(vv),abs(vv+2*aa+2*j)];t=np.divide(-aa,j,out=np.zeros_like(j),where=abs(j)>1e-14);vmax=max(np.max(vals),np.max(np.where((t>0)&(t<2),abs(vv+t*aa+.5*j*t*t),0)))
 ma=max(np.max(abs(aa)),np.max(abs(aa+2*j))+2*n,np.max(abs(aa+h*j))+h*(n+.1));mj=np.max(abs(j))+n+.1;return vmax+2*n+.5*h*h*.1,ma,mj
best=[]
for rates in [[(.2,.6),(.25,.7)],[(.2,.7),(.3,.8)],[(.25,.7),(.35,.85)],[(.3,.8),(.4,1)],[(.15,.6),(.2,.7)],[(.2,.8),(.25,.9)],[(.1,.65),(.085,.585)],[(.3,.7),(.35,.8)]]:
 modes=[model(h,ra) for h,ra in product([.2,.4,1.],rates)];H=np.full(len(N),.1)
 for it in range(1500):
  V=vertices(H);new=np.maximum(H,np.max([np.max(V@F.T@N.T,axis=0)+abs(N@B)*(.1+n)+.0002*(abs(N[:,0])+abs(N[:,1])) for F,B,K,n,h in modes],axis=0))
  if np.max(new-H)<1e-8:break
  H=new
  if max(H)>200:break
 V=vertices(H);m=np.max([margin(V,x) for x in modes],axis=0);slack=min(np.min(H-np.max(V@F.T@N.T,axis=0)-abs(N@B)*(.1+n)) for F,B,K,n,h in modes)
 print(rates,it,len(V),m,slack,flush=True)
 if m[1]<2 and m[2]<3 and slack>1e-7:best.append((m[1]+.02*m[0],rates,V,H,m,slack))
if best:
 _,rates,V,H,m,slack=min(best,key=lambda x:x[0]);print('best',rates,m,slack);import json;open(sys.argv[1] if len(sys.argv)>1 else 'e142_design.json','w').write(json.dumps({'rates':rates,'normals':N.tolist(),'bounds':H.tolist(),'vertices':V.tolist(),'margins':m.tolist(),'slack':slack}))
