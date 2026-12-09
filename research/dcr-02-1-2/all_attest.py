"""Read-only exact wheel attestation inventory across all historical ABIs."""
import hashlib,json,os,subprocess,sys,tempfile
from pathlib import Path
from hosted import verify,run,ENV,INDEX
from attest import PUBLISHERS,acquire,install_offline
def emit(**x):print(json.dumps(x,sort_keys=True),flush=True)
def main(root,seed):
    root=Path(root)
    tools=root/'verifier';rows=acquire(['pypi-attestations==0.0.32'],tools,sys.executable)
    if any(x['advisories'] for x in rows.values()):raise ValueError('verifier advisory')
    emit(kind='verifier_closure',wheels=[dict(name=n,version=r['version'],sha256=r['sha256'],state=r['provenance']['state']) for n,r in sorted(rows.items())],trust='NOT_INDEPENDENTLY_AUTHENTICATED')
    v=root/'verifyenv';install_offline(sys.executable,v,tools,root/'verifier.lock')
    cli=v/'bin/pypi-attestations'
    observed_python=run([seed,'-I','-S','-c','import sys; print(".".join(map(str,sys.version_info[:3])))'],root).strip()
    manifest=json.loads(Path(__file__).with_name('all-wheel-receipt.json').read_text())
    assert len(manifest['wheels'])==48 and len({x['sha256'] for x in manifest['wheels']})==48
    expected=[x for x in manifest['wheels'] if x['python']==observed_python]
    if not expected:raise ValueError('wrong interpreter')
    counts={};positive=None
    for i,row in enumerate(expected):
        d=root/str(i);d.mkdir();lock=d/'input.lock'
        lock.write_text(f"{row['name']}=={row['version']} --hash=sha256:{row['sha256']}\n")
        run([seed,'-I','-m','pip','download','--no-deps','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--require-hashes','--dest',d,'-r',lock],d)
        seen=verify(d,d/'verified.lock')
        if set(seen)!={row['name']}:raise ValueError('wrong package')
        r=seen[row['name']]
        if any(r[k]!=row[k] for k in ('version','sha256','filename')):raise ValueError('frozen digest changed')
        p=d/r['filename'];state=r['provenance']['state'];repo=PUBLISHERS.get(row['name'])
        status='ABSENT' if state=='ABSENT' else 'BLOCKED_NO_POLICY' if state=='PRESENT_UNVERIFIED' and not repo else 'QUERY_OR_FORMAT_ERROR'
        if state=='PRESENT_UNVERIFIED' and repo:
            result=subprocess.run([cli,'verify','pypi','--repository','https://github.com/'+repo,str(p)],env=ENV,capture_output=True,text=True,timeout=180)
            status='CRYPTO_VERIFIED_EXPERIMENTAL' if result.returncode==0 else 'VERIFY_FAILED'
            if result.returncode==0 and row['name']=='pillow':positive=(p,repo)
        counts[status]=counts.get(status,0)+1
        emit(kind='wheel_provenance',**row,current_state=state,status=status,expected_repository=repo,advisory_count=len(r['advisories']),promotion='BLOCKED')
    if positive is None:raise ValueError('no successful Pillow positive control')
    p,repo=positive
    wrong=subprocess.run([cli,'verify','pypi','--repository','https://github.com/pypa/pip',str(p)],env=ENV,capture_output=True,timeout=180)
    d=root/'tampered';d.mkdir();q=d/p.name;q.write_bytes(p.read_bytes()+b'altered')
    bad=subprocess.run([cli,'verify','pypi','--repository','https://github.com/'+repo,str(q)],env=ENV,capture_output=True,timeout=180)
    emit(kind='negative_controls',wrong_repository=wrong.returncode,tampered_wheel=bad.returncode)
    emit(kind='final',python=observed_python,counts=counts,total=len(expected),promotion='BLOCKED')
    if wrong.returncode==0 or bad.returncode==0 or any(counts.get(x,0) for x in ('VERIFY_FAILED','BLOCKED_NO_POLICY','QUERY_OR_FORMAT_ERROR')):raise ValueError('provenance verification incomplete')
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-all-attest-') as d:main(d,sys.argv[1])
