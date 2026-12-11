#!/usr/bin/env python3
"""Independent NumPy/SVD reference for E1; consumes the native JSON report."""
import argparse
import csv
import json
import math
import time
from pathlib import Path

import numpy as np

def truth(t,v,a,profile):
    s=100+v*t+.5*a*t*t; vv=v+a*t; aa=a
    if profile=="variable_jerk":
        s+=1.2*(t-math.sin(2*t)/2);vv+=1.2*(1-math.cos(2*t));aa+=2.4*math.sin(2*t)
    if profile=="abrupt":
        d=max(0,t-2.35);s-=2.5*d*d;vv-=5*d
        if t>=2.35:aa-=5
    return np.array([s,vv,aa])

def est(hist):
    suffix=[]
    for t,x,active in reversed(hist):
        if not active or hist[-1][0]-t>2.000001:break
        suffix.insert(0,(t,x))
    if len(suffix)<3:return None
    ts,xs=np.array(suffix).T
    def three(t,x):
        d0,d1=np.diff(t);v0,v1=np.diff(x)/[d0,d1];a=(v1-v0)/(.5*(d0+d1))
        return x[-1],v1,a,d1,0<=v0<=120 and 0<=v1<=120
    s,v,a,dt,ok=three(ts[-3:],xs[-3:])
    if not ok:return None
    out={'baseline':np.array([s,v,a]),'endpoint':np.array([s,v+.5*a*dt,a])}
    bad=np.where((np.diff(xs)/np.diff(ts)<0)|(np.diff(xs)/np.diff(ts)>120))[0]
    if len(bad):ts,xs=ts[bad[-1]+1:],xs[bad[-1]+1:]
    scale=ts[-1]-ts[0]
    for name,degree in [('quadratic',2),('cubic',3)]:
        if len(ts)<degree+1:continue
        u=(ts-ts[-1])/scale
        c=np.linalg.lstsq(np.vander(u,degree+1,increasing=True),xs-xs[-1],rcond=None)[0]
        out[name]=np.array([xs[-1]+c[0],c[1]/scale,2*c[2]/scale**2])
    s,v,a,dt,_=three(ts[:3],xs[:3]);v+=.5*a*dt
    for i in range(3,len(ts)):
        dt=ts[i]-ts[i-1];s+=v*dt+.5*a*dt**2;v+=a*dt
        residual=xs[i]-s;s+=.65*residual;v+=.35*residual/dt;a+=.16*residual/dt**2
    out['abg']=np.array([s,v,a])
    return out

def validate(report):
    rows = []
    for matrix in report["matrix"]:
        profile, dt = matrix["profile"], matrix["dt"]
        stats = {name: [] for name in matrix["stats"]}
        common = {name: [] for name in stats}
        attempts = abstentions = 0
        for v in [30., 60., 90.]:
            for a in [-4., -2., 0., 2., 4.]:
                history = []
                for k in range(round(6/dt)+1):
                    t = k*dt
                    ref = truth(t,v,a,profile)
                    x = ref[0]
                    if profile == "noise":
                        x += .025*math.sin(17*t+v)+.012*math.cos(31*t+a)+(.12 if k%11==0 else 0)
                    active = not (profile=="interrupted" and k==round(2/dt))
                    history.append((t,x,active))
                    history = [h for h in history[-11:] if t-h[0]<=2.000001]
                    attempts += 1
                    estimates = est(history)
                    if estimates is None:
                        abstentions += 1
                        continue
                    for name, state in estimates.items():
                        err = np.abs(state-ref)
                        stats[name].append(err)
                        if "cubic" in estimates:
                            common[name].append(err)
        assert attempts == matrix["attempts"] and abstentions == matrix["abstentions"]
        for name, errors in stats.items():
            d = matrix["stats"][name]
            es = np.asarray(errors).reshape(-1,3)
            co = np.asarray(common[name]).reshape(-1,3)
            assert len(es) == d["count"] and len(co) == d["common_count"]
            np.testing.assert_allclose(es.sum(axis=0), [d["abs_s"], d["abs_v"], d["abs_a"]], atol=1e-7, rtol=1e-9)
            np.testing.assert_allclose(co.sum(axis=0), [d["common_abs_s"], d["common_abs_v"], d["common_abs_a"]], atol=1e-7, rtol=1e-9)
            if len(es):
                np.testing.assert_allclose(es[:,1].max(), d["max_v"], atol=1e-7, rtol=1e-9)
            row = dict(profile=profile, dt=dt, method=name, attempts=attempts,
                       abstentions=attempts-len(es), count=len(es), common_count=len(co))
            for field, index in [("s",0),("v",1),("a",2)]:
                row["mae_"+field] = float(es[:,index].mean()) if len(es) else None
                row["common_mae_"+field] = float(co[:,index].mean()) if len(co) else None
            row["max_v"] = float(es[:,1].max()) if len(es) else None
            rows.append(row)
    return rows

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("native_json", type=Path)
    parser.add_argument("csv_out", type=Path)
    args = parser.parse_args()
    start = time.perf_counter()
    report = json.loads(args.native_json.read_text())
    assert report["failures"] == 0
    rows = validate(report)
    with args.csv_out.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    print(json.dumps({"parity_rows":len(rows),
                      "attempts":sum(m["attempts"] for m in report["matrix"]),
                      "common_input_abstentions":sum(m["abstentions"] for m in report["matrix"]),
                      "seconds":time.perf_counter()-start,
                      "status":"PASS"}))

if __name__ == "__main__":
    main()
