"""Candidate research only. Wheels remain on the ephemeral hosted runner.
No cache, uploads, credentials, releases, sdist builds or production promotion.
Metadata integrity is not cryptographic publisher attestation or license approval.
"""
import email.parser
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import stat
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
import zipfile

INDEX = "https://pypi.org/simple"
PROFILES = {
    "asset-factory-image": ("Pillow", "PIL"),
    "engineering-lab-outline": ("svgpathtools==1.7.1", "svgpathtools"),
    "simulation-gdscript": ("gdtoolkit==4.5.0", "gdtoolkit"),
    "simulation-native": ("SCons==4.10.1\npsutil==7.2.2", "SCons,psutil"),
    "simulation-outline": ("svgpathtools==1.6.1", "svgpathtools"),
    "simulation-security": ("bandit==1.9.4", "bandit"),
    "simulation-visual": ("Pillow==11.3.0", "PIL"),
}
CANDIDATES = {"candidate-pillow": ("Pillow==13.0.0", "PIL"),
              "candidate-setuptools": ("setuptools==84.2.1", "setuptools")}
ENV = {k:v for k,v in os.environ.items()
       if not k.startswith(("PIP_", "PYTHON", "UV_", "GITHUB_TOKEN", "GH_TOKEN"))}
ENV.update(PIP_CONFIG_FILE=os.devnull, PIP_DISABLE_PIP_VERSION_CHECK="1",
           PIP_NO_INPUT="1", UV_NO_CONFIG="1", UV_PYTHON_DOWNLOADS="never")
def emit(kind, **kw):
    print(json.dumps({"kind":kind, **kw},sort_keys=True),flush=True)
def run(cmd, cwd, env=None):
    r=subprocess.run([str(x) for x in cmd], cwd=cwd, env=env or ENV,
                     text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=420)
    if r.returncode:
        print(r.stdout[-6000:],flush=True)
        raise RuntimeError("command failed: "+str(cmd[0:4])+" exit="+str(r.returncode))
    return r.stdout
def norm(s):
    return re.sub(r"[-_.]+","-",s).lower()
def metadata(name,version):
    url="https://pypi.org/pypi/"+urllib.parse.quote(name,safe="")+"/"+urllib.parse.quote(version,safe="")+"/json"
    with urllib.request.urlopen(url,timeout=25) as r:
        if urllib.parse.urlsplit(r.geturl()).hostname!="pypi.org":
            raise ValueError("metadata origin")
        raw=r.read(16*1024*1024+1)
    if len(raw)>16*1024*1024: raise ValueError("metadata size")
    return json.loads(raw)
def provenance(name,version,filename):
    path="/".join(urllib.parse.quote(s,safe="") for s in (name,version,filename))
    url="https://pypi.org/integrity/"+path+"/provenance"
    try:
        with urllib.request.urlopen(url,timeout=25) as r:
            if urllib.parse.urlsplit(r.geturl()).hostname!="pypi.org": raise ValueError("provenance origin")
            raw=r.read(4*1024*1024+1)
        if len(raw)>4*1024*1024: raise ValueError("provenance too large")
        obj=json.loads(raw); bundles=obj.get("attestation_bundles",[])
        if not bundles or not all(b.get("attestations") and b.get("publisher") for b in bundles):
            return {"state":"INVALID_OR_EMPTY","cryptographic_verification":"NOT_RUN"}
        return {"state":"PRESENT_UNVERIFIED","sha256":hashlib.sha256(raw).hexdigest(),
                "publishers":[b["publisher"] for b in bundles],
                "cryptographic_verification":"NOT_RUN"}
    except urllib.error.HTTPError as e:
        if e.code==404: return {"state":"ABSENT","cryptographic_verification":"NOT_RUN"}
        return {"state":"QUERY_ERROR","http_status":e.code,"cryptographic_verification":"NOT_RUN"}
    except (OSError, ValueError) as e:
        return {"state":"QUERY_ERROR","error":type(e).__name__,"cryptographic_verification":"NOT_RUN"}
def verify(folder,lock):
    rows={}
    for p in sorted(folder.glob("*.whl")):
        if p.is_symlink() or not 0<p.stat().st_size<=256*1024*1024:
            raise ValueError("unsafe wheel size/path")
        digest=hashlib.file_digest(p.open("rb"),"sha256").hexdigest() if sys.version_info>=(3,11) else hashlib.sha256(p.read_bytes()).hexdigest()
        with zipfile.ZipFile(p) as z:
            es=z.infolist(); ns=[x.filename for x in es]
            if len(set(ns))!=len(ns) or sum(x.file_size for x in es)>1024**3: raise ValueError("archive limits")
            if any(PurePosixPath(x.filename).is_absolute() or ".." in PurePosixPath(x.filename).parts or "\\" in x.filename or ":" in x.filename or stat.S_ISLNK(x.external_attr>>16) for x in es): raise ValueError("unsafe entry")
            mds=[x for x in es if re.fullmatch(r"[^/]+\.dist-info/METADATA",x.filename)]
            if len(mds)!=1 or mds[0].file_size>16*1024*1024 or z.testzip() is not None: raise ValueError("bad metadata or CRC")
            m=email.parser.BytesParser().parsebytes(z.read(mds[0]))
            name=norm(m["Name"]); version=m["Version"]
            licenses=[x for x in ns if not x.endswith("/") and ("/licenses/" in x.lower() or re.search(r"(?:^|/)(?:licen[cs]e|copying|notice|copyright)(?:[._-]|$)",x,re.I))]
            license_hashes={x:hashlib.sha256(z.read(x)).hexdigest() for x in licenses if z.getinfo(x).file_size<=2*1024*1024}
        if name in rows: raise ValueError("duplicate distribution")
        md=metadata(name,version)
        if norm(md["info"]["name"])!=name or md["info"]["version"]!=version: raise ValueError("release mismatch")
        matches=[x for x in md["urls"] if x["filename"]==p.name and x["packagetype"]=="bdist_wheel"]
        if len(matches)!=1: raise ValueError("not an official wheel")
        a=matches[0]; url=urllib.parse.urlsplit(a["url"])
        if a["yanked"] is not False or a["digests"]["sha256"]!=digest or a["size"]!=p.stat().st_size or url.scheme!="https" or url.hostname!="files.pythonhosted.org": raise ValueError("wheel provenance mismatch")
        rows[name]={"version":version,"sha256":digest,"filename":p.name,
                    "requires_python":m["Requires-Python"],"requires_dist":m.get_all("Requires-Dist",[]),
                    "license":m["License-Expression"] or md["info"].get("license_expression") or md["info"].get("license"),
                    "license_files":licenses,"license_sha256":license_hashes,
                    "license_classifiers":[x for x in m.get_all("Classifier",[]) if x.startswith("License ::")],
                    "provenance":provenance(name,version,p.name),
                    "advisories":[{"id":x.get("id"),"aliases":x.get("aliases"),"fixed_in":x.get("fixed_in")} for x in md.get("vulnerabilities",[])],
                    "attestation":"NOT_VERIFIED","license_review":"PENDING","security_review":"PENDING"}
    if not rows: raise ValueError("empty wheelhouse")
    lock.write_text("".join(f"{n}=={r['version']} --hash=sha256:{r['sha256']}\n" for n,r in sorted(rows.items())))
    return rows
def versions(rows): return {k:v["version"] for k,v in rows.items()}
def inventory(py,cwd):
    return json.loads(run([py,"-I","-c","import importlib.metadata as m,json; print(json.dumps({d.metadata['Name']:d.version for d in m.distributions()}))"],cwd))
def report_versions(report):
    return {norm(x["metadata"]["name"]):x["metadata"]["version"] for x in json.loads(report.read_text())["install"]}
def main(root):
    root=Path(root)
    seed=[sys.executable,"-I","-m","pip"]
    emit("runner",python=sys.version,platform=sys.platform,seed_pip=run(seed+["--version"],root).strip())
    bw=root/"bootstrap"; bw.mkdir(); bl=root/"bootstrap.lock"
    # Seed pip downloads only; verify every wheel before candidate installation.
    run(seed+["download","--no-cache-dir","--index-url",INDEX,"--only-binary=:all:","--dest",bw,"pip==26.3","uv==0.13.13","pip-tools==7.7.0","setuptools==84.2.1"],root)
    br=verify(bw,bl); emit("bootstrap_metadata_match",wheels=br)
    if any(r["advisories"] for r in br.values()):
        raise ValueError("candidate bootstrap has known PyPI advisories; refused before installation")
    v=root/"tools"; run([sys.executable,"-I","-m","venv","--without-pip",v],root)
    py=v/"bin/python"; uv=v/"bin/uv"; pc=v/"bin/pip-compile"
    run(seed+["--python",py,"install","--no-index","--no-cache-dir","--only-binary=:all:","--require-hashes","--find-links",bw,"-r",bl],root)
    pip=[py,"-I","-m","pip"]
    run(pip+["check"],root)
    emit("bootstrap_installed",versions=inventory(py,root),uv=run([uv,"--version"],root).strip(),pip_tools=run([pc,"--version"],root).strip())
    results={}
    frozen=json.loads((Path(__file__).parent/"historical-locks.json").read_text())[ ".".join(map(str,sys.version_info[:3])) ]
    for name,(req,imports) in {**PROFILES,**CANDIDATES}.items():
        d=root/name; d.mkdir(); inp=d/"requirements.in"; inp.write_text(req+"\n"); wh=d/"wheels"; wh.mkdir()
        constraints=d/"historical-constraints.txt"
        old=frozen.get(name)
        constraints.write_text("".join(f"{n}=={r['version']}\n" for n,r in sorted((old or {}).items())))
        constraint_args=["-c",constraints] if old else []
        try:
            ul=d/"uv.lock"; pl=d/"pip-tools.lock"; pr=d/"pip.json"
            run([uv,"pip","compile","--no-config","--no-cache","--python",py,"--index-url",INDEX,"--only-binary",":all:","--generate-hashes","--no-header","-o",ul,*constraint_args,inp],d)
            run(pip+["download","--no-cache-dir","--index-url",INDEX,"--only-binary=:all:","--require-hashes","--dest",wh,"-r",ul],d)
            lock=d/"verified.lock"; rows=verify(wh,lock)
            emit("verified_wheels",profile=name,wheels=rows,lock=lock.read_text())
            if old:
                observed={n:{k:r[k] for k in ("version","filename","sha256")} for n,r in rows.items()}
                if observed!=old: raise ValueError("historical wheel closure changed")
            if not old and any(r["advisories"] for r in rows.values()):
                raise ValueError("candidate profile has known PyPI advisories")
            emit("security_provenance_gate",profile=name,advisory_packages=[n for n,r in rows.items() if r["advisories"]],
                 missing_license_evidence=[n for n,r in rows.items() if not r["license_files"] or not (r["license"] or r["license_classifiers"])],
                 provenance_states={n:r["provenance"]["state"] for n,r in rows.items()},promotion="BLOCKED")
            run([pc,"--resolver=backtracking","--generate-hashes","--allow-unsafe","--no-header","--no-emit-index-url","--no-emit-trusted-host","--index-url",INDEX,"--pip-args=--only-binary=:all: --no-cache-dir","-o",pl,*constraint_args,inp],d)
            run(pip+["install","--dry-run","--ignore-installed","--no-cache-dir","--index-url",INDEX,"--only-binary=:all:","--report",pr,*constraint_args,"-r",inp],d)
            pt=d/"pip-tools.json"
            run(pip+["install","--dry-run","--ignore-installed","--no-cache-dir","--index-url",INDEX,"--only-binary=:all:","--require-hashes","--report",pt,"-r",pl],d)
            expected=versions(rows); pv=report_versions(pr); tv=report_versions(pt)
            emit("resolver_comparison",profile=name,uv=expected,pip=pv,pip_tools=tv,equal=(expected==pv==tv))
            envs=[]
            for kind in ("pip","uv"):
                dest=d/kind; run([sys.executable,"-I","-m","venv","--without-pip",dest],d); target=dest/"bin/python"
                if kind=="pip":
                    run(pip+["--python",target,"install","--no-index","--no-cache-dir","--only-binary=:all:","--require-hashes","--find-links",wh,"-r",lock],d)
                else:
                    run([uv,"pip","install","--no-config","--offline","--no-cache","--no-index","--python",target,"--only-binary",":all:","--require-hashes","--find-links",wh,"-r",lock],d)
                run(pip+["--python",target,"check"],d)
                # Known historical image pins: no untrusted image inputs.
                run([target,"-I","-c","import "+imports],d)
                got={norm(k):v for k,v in inventory(target,d).items()}
                if got!=expected: raise ValueError("installed closure differs")
                envs.append(got)
            if envs[0]!=envs[1]: raise ValueError("rebuild differs")
            results[name]="MATCH" if expected==pv==tv else "RESOLVER_DIVERGENCE"
        except Exception as e:
            results[name]="BLOCKED"; emit("profile_error",profile=name,error=str(e),known_compatibility_block=(name=="candidate-pillow" and sys.version_info[:2]==(3,10)))
        emit("profile_result",profile=name,status=results[name],promotion="BLOCKED_PENDING_SECURITY_LICENSE_ATTESTATION_QA")
    emit("final",results=results,promotion="BLOCKED")
    return int(any(x!="MATCH" for x in results.values()))
if __name__=="__main__":
    with tempfile.TemporaryDirectory(prefix="apex-dcr0212-") as root:
        raise SystemExit(main(root))
