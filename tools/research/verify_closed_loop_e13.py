#!/usr/bin/env python3
"""Independent Simpson/trapezoid oracle for the isolated native E1.3 trace."""
import argparse
import json
import math
from pathlib import Path

TOL = 1e-6

def integrate(x, j, dt):
    # Integrate linear acceleration by trapezoid and quadratic velocity by
    # Simpson; independently reconstruct state without the native cubic formula.
    a0, v0 = x['a'], x['v']
    a1 = a0 + j*dt
    ah = (a0+a1)/2
    vh = v0 + (a0+ah)*dt/4
    v1 = v0 + (a0+a1)*dt/2
    return (x['s'] + dt*(v0+4*vh+v1)/6, v1, a1)

def verify(report):
    assert report['failures'] == 0 and report['trace'], 'native --trace required'
    errors = [0.0]*3
    actual = alternative = actual_ok = alternative_ok = 0
    for row in report['trace']:
        x, y, j, dt, wet = (row[k] for k in ['before','after','jerk','dt','wet'])
        assert math.isclose(j,row['command']+row['disturbance'],abs_tol=1e-10)
        observed = tuple(y[k] for k in ['s','v','a'])
        expected = integrate(x,j,dt)
        errors = [max(e,abs(a-b)) for e,a,b in zip(errors,observed,expected)]
        assert all(abs(a-b)<1e-8 for a,b in zip(observed,expected))
        assert abs(j)<=6-3*wet+1e-10
        assert -8+4*wet-1e-10<=min(x['a'],y['a'])<=max(x['a'],y['a'])<=4-2*wet+1e-10
        speeds=[x['v'],y['v']]
        if j and 0 < -x['a']/j < dt:
            speeds.append(integrate(x,j,-x['a']/j)[1])
        assert min(speeds)>=-1e-10 and max(speeds)<=120+1e-10
        for prefix, jerk in [('actual',row['command']),('alternate',row['alternate_jerk'])]:
            if not row[prefix+'_comparable']:
                continue
            expected = integrate(x,jerk,dt)
            compatible = all(abs(a-b)<=TOL for a,b in zip(expected,observed))
            assert compatible == row[prefix+'_compatible']
            if prefix=='actual':
                actual+=1; actual_ok+=int(compatible)
            else:
                alternative+=1; alternative_ok+=int(compatible)
    assert len(report['trace'])==sum(r['steps'] for r in report['matrix'])
    assert actual==sum(r['compatible']+r['rejected'] for r in report['matrix'])
    assert actual_ok==sum(r['compatible'] for r in report['matrix'])
    assert alternative==sum(r['alternate_comparable'] for r in report['matrix'])
    assert alternative_ok==sum(r['alternate_compatible'] for r in report['matrix'])
    return {'steps':len(report['trace']),'actual_comparable':actual,'actual_compatible':actual_ok,
            'alternate_comparable':alternative,'alternate_compatible':alternative_ok,
            'max_abs_error_s_v_a':errors,'status':'PASS'}

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('report',type=Path)
    print(json.dumps(verify(json.loads(p.parse_args().report.read_text()))))
