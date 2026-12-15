#!/usr/bin/env python3
"""Compare native E1.2 QR states against an independent NumPy SVD solve."""
import argparse
import json
from pathlib import Path
import numpy as np

def verify(report):
    checks = 0
    max_err = np.zeros(3)
    for item in report["oracle"]:
        t = np.array([p["t"] for p in item["history"]], dtype=float)
        x = np.array([p["x"] for p in item["history"]], dtype=float)
        span = t[-1]-t[0]
        for key, degree in [("qr2",2),("qr3",3)]:
            actual = item[key]
            assert actual["valid"] == (len(t)>=degree+1)
            if not actual["valid"]:
                continue
            design = np.vander((t-t[-1])/span, degree+1, increasing=True)
            c, _, rank, _ = np.linalg.lstsq(design,x-x[-1],rcond=None)
            assert rank == degree+1
            expected = np.array([x[-1]+c[0],c[1]/span,2*c[2]/span**2])
            native = np.array([actual["s"],actual["v"],actual["a"]])
            np.testing.assert_allclose(native,expected,rtol=1e-10,atol=1e-8)
            residual = float(np.median(np.abs(design@c-(x-x[-1]))))
            np.testing.assert_allclose(actual["median_abs_fit_residual_m"],residual,rtol=1e-10,atol=1e-8)
            max_err = np.maximum(max_err,np.abs(native-expected))
            checks += 1
    return {"states":checks,"max_abs_error_s_v_a":max_err.tolist(),"status":"PASS"}

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("native_json",type=Path)
    args=p.parse_args()
    report=json.loads(args.native_json.read_text())
    assert report["failures"]==0
    print(json.dumps(verify(report)))
