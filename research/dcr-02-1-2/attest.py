"""Research receipt only: no promotion, no artifact upload."""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import urllib.request
import zipfile
from hosted import verify, run, ENV, INDEX

PUBLISHERS={"pip":"pypa/pip","pillow":"python-pillow/Pillow","numpy":"numpy/numpy-release","scipy":"scipy/scipy-release",
            "bandit":"PyCQA/bandit","markdown-it-py":"executablebooks/markdown-it-py","build":"pypa/build",
            "click":"pallets/click","packaging":"pypa/packaging","pip-tools":"pypa/pip-tools",
            "pyproject-hooks":"pypa/pyproject-hooks","tomli":"hukkin/tomli","typing-extensions":"python/typing_extensions",
            "wheel":"pypa/wheel","pypi-attestations":"pypi/pypi-attestations"}
def emit(**kw): print(json.dumps(kw,sort_keys=True),flush=True)
def acquire(req,folder,python):
    folder.mkdir()
    run([python,"-I","-m","pip","download","--no-cache-dir","--index-url",INDEX,"--only-binary=:all:","--dest",folder,*req],folder)
    return verify(folder,folder.parent/(folder.name+".lock"))
def install_offline(seed,venv,folder,lock):
    run([seed,"-I","-m","venv","--without-pip",venv],folder)
    run([seed,"-I","-m","pip","--python",venv/"bin/python","install","--no-index","--no-cache-dir","--only-binary=:all:","--require-hashes","--find-links",folder,"-r",lock],folder)
def main(root):
    root=Path(root); seed=sys.executable
    tools=root/"tools"; rows=acquire(["pypi-attestations==0.0.32"],tools,seed)
    emit(kind="verifier_closure",rows=rows,promotion="BLOCKED_UNTIL_VERIFIER_TRUSTED")
    if any(x["advisories"] for x in rows.values()): raise ValueError("verifier has advisories")
    env=root/"verifyenv"; install_offline(seed,env,tools,root/"tools.lock")
    cli=env/"bin/pypi-attestations"
    # Policy is explicit; never infer expected identity from the attestation under test.
    historical=json.loads(Path(__file__).with_name("historical-locks.json").read_text())[".".join(map(str,sys.version_info[:3]))]
    allrows={}
    for profile,entries in historical.items():
        wh=root/profile; wh.mkdir()
        lock=root/(profile+".observed")
        lock.write_text("".join(f"{n}=={r['version']} --hash=sha256:{r['sha256']}\n" for n,r in sorted(entries.items())))
        run([seed,"-I","-m","pip","download","--no-cache-dir","--index-url",INDEX,"--only-binary=:all:","--require-hashes","--dest",wh,"-r",lock],wh)
        observed=verify(wh,root/(profile+".lock"))
        if {n:{k:r[k] for k in ("version","filename","sha256")} for n,r in observed.items()}!=entries:
            raise ValueError("historical lock changed")
        for n,r in observed.items(): allrows[r["sha256"]]=(n,r,wh/r["filename"])
    candidates=root/"candidates"; cr=acquire(["pip==26.3","setuptools==84.2.1","uv==0.13.13","pip-tools==7.7.0","Pillow==13.0.0"],candidates,seed)
    for n,r in cr.items(): allrows[r["sha256"]]=(n,r,candidates/r["filename"])
    counts={}; verified=set()
    for digest,(n,r,p) in sorted(allrows.items()):
        repo=PUBLISHERS.get(n)
        status="ABSENT" if r["provenance"]["state"]=="ABSENT" else "BLOCKED_NO_POLICY"
        if repo and r["provenance"]["state"]=="PRESENT_UNVERIFIED":
            result=subprocess.run([cli,"verify","pypi","--repository","https://github.com/"+repo,str(p)],env=ENV,capture_output=True,text=True,timeout=180)
            status="CRYPTO_VERIFIED_EXPERIMENTAL" if result.returncode==0 else "VERIFY_FAILED"
            emit(kind="pep740",package=n,filename=p.name,sha256=digest,expected_repository=repo,status=status,returncode=result.returncode,output=(result.stdout+result.stderr)[-1200:])
        if status=="CRYPTO_VERIFIED_EXPERIMENTAL": verified.add(digest)
        counts[status]=counts.get(status,0)+1
        emit(kind="license_inventory",package=n,version=r["version"],sha256=digest,declared=r["license"],classifiers=r["license_classifiers"],license_hashes=r["license_sha256"],advisory_count=len(r["advisories"]),state="REVIEW_PENDING")
    # Negative controls require a successful positive verification first.
    n,r,p=next((n,r,p) for n,r,p in allrows.values() if n=="pillow" and r["version"]=="13.0.0")
    if r["sha256"] not in verified: raise ValueError("Pillow positive control did not verify")
    wrong=subprocess.run([cli,"verify","pypi","--repository","https://github.com/pypa/pip",str(p)],env=ENV,capture_output=True,timeout=180)
    tam=root/"tampered"; tam.mkdir(); q=tam/p.name; q.write_bytes(p.read_bytes()+b"altered")
    bad=subprocess.run([cli,"verify","pypi","--repository","https://github.com/python-pillow/Pillow",str(q)],env=ENV,capture_output=True,timeout=180)
    emit(kind="negative_controls",wrong_repository=wrong.returncode,tampered_wheel=bad.returncode,positive_count=counts.get("CRYPTO_VERIFIED_EXPERIMENTAL",0))
    emit(kind="provenance_summary",counts=counts,promotion="BLOCKED")
    if wrong.returncode==0 or bad.returncode==0 or counts.get("VERIFY_FAILED",0) or not counts.get("CRYPTO_VERIFIED_EXPERIMENTAL"): raise ValueError("verification control failed")
if __name__=="__main__":
    with tempfile.TemporaryDirectory(prefix="apex-attest-") as root: main(root)
