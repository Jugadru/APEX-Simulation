"""Stdlib-only client, compatible with Python 3.10. Linux research profile."""
import json
import os
from pathlib import Path
import subprocess
import tempfile

def call(python,worker,request,timeout=30):
    env={k:v for k,v in os.environ.items() if k in ('LANG','LC_ALL','TZ','PATH')}
    with tempfile.TemporaryDirectory(prefix='apex-image-ipc-') as cwd:
        p=subprocess.run([os.path.abspath(python),'-I',str(Path(worker).resolve())],input=request,
                         stdout=subprocess.PIPE,stderr=subprocess.PIPE,cwd=cwd,env=env,timeout=timeout)
    if len(p.stdout)>16384 or p.stderr or p.returncode not in (0,2):
        raise RuntimeError('worker failed')
    response=json.loads(p.stdout)
    if type(response) is not dict or response.get('ok') is not (p.returncode==0):
        raise RuntimeError('protocol mismatch')
    if p.returncode==2 and response!={'ok':False,'error':'INVALID_REQUEST'}:
        raise RuntimeError('unexpected rejection')
    return response
