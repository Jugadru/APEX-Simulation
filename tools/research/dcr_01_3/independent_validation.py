#!/usr/bin/env python3
"""Isolated DCR experiment: static data only, no execution of audited workflows."""
import yaml
import collections, hashlib, json, os, pathlib, re, shutil, subprocess, sys, tarfile, tempfile, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
from workflow_audit import audit
from test_workflow_audit import CASES, PREFIX

OUT = pathlib.Path("dcr-evidence").resolve()
OUT.mkdir(exist_ok=True)
SOURCES = [
 ("simulation", "APEX-Simulation", "2e13042ab5a42d9918761d674339ec06f1e027cd", 43),
 ("engineering", "APEX-Engineering-Lab", "b4e2aa8ef50ee37fb7d7e97f9722e1dfbe6f0aa4", 12),
 ("assets", "apex-asset-factory", "d130b0c608685f2709eb63313b540abca097a4f4", 4),
 ("foundation", "APEX-Foundation", "57d82064684ddb1f40ae2f5f4af6295d93cf8d50", 1),
 ("hyper", "APEX-Hyper-Engine", "d1c853c07a1c8b55c9c204c144bbc846a083d12e", 18),
 ("hub", "Jugadru-APEX-Lab-Hub", "b68deda9ddc2bb12f11dc303f49c35c0501d08d1", 4),
 ("racecraft-historical", "APEX-Simulation", "d8752f57dbbb554bd46ee1172d32c55f42fa8da4", 47),
]
TOOLS = {
 "actionlint": ("https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_amd64.tar.gz", "8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8", "1.7.12"),
 "zizmor": ("https://github.com/zizmorcore/zizmor/releases/download/v1.20.0/zizmor-x86_64-unknown-linux-gnu.tar.gz", "42fc3dcb9242261309fef0156213c5cb7a7179c1a0693ac8d067cc308f3a55cf", "1.20.0"),
}
def download(url, limit):
    req = urllib.request.Request(url, headers={"User-Agent":"APEX-DCR-01-3-1", "Accept":"application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=35) as res:
        data = res.read(limit+1)
        if len(data)>limit: raise ValueError("download size limit")
        return data
def save(name, obj):
    (OUT/name).write_text(json.dumps(obj, indent=2, sort_keys=True)+"\n", encoding="utf-8")
def run(args, cwd, label, timeout=90):
    start=time.perf_counter()
    try:
        p=subprocess.run([str(x) for x in args],cwd=cwd,capture_output=True,timeout=timeout,
                         env={k:v for k,v in os.environ.items() if k not in ("GH_TOKEN","GITHUB_TOKEN","GITHUB_PAT","ZIZMOR_GITHUB_TOKEN")})
        status=p.returncode; stdout=p.stdout; stderr=p.stderr
    except subprocess.TimeoutExpired as e:
        status=None; stdout=e.stdout or b""; stderr=e.stderr or b""
    for ext,data in (("stdout",stdout),("stderr",stderr)):
        (OUT/(label+"."+ext)).write_bytes(data)
    return {"exit":status,"seconds":time.perf_counter()-start,"stdout_sha256":hashlib.sha256(stdout).hexdigest(),"stderr_sha256":hashlib.sha256(stderr).hexdigest()}
def get_tools(tmp):
    result={}
    for name,(url,digest,version) in TOOLS.items():
        raw=download(url,32*1024*1024)
        if hashlib.sha256(raw).hexdigest()!=digest: raise ValueError(name+" checksum mismatch")
        path=tmp/(name+".tar.gz");path.write_bytes(raw)
        target=tmp/name
        with tarfile.open(path,"r:gz") as tf:
            members=[m for m in tf.getmembers() if pathlib.PurePosixPath(m.name).name==name and m.isfile() and m.size<=64*1024*1024]
            if len(members)!=1: raise ValueError(name+" archive layout mismatch")
            with tf.extractfile(members[0]) as src, target.open("wb") as dst: shutil.copyfileobj(src,dst)
        target.chmod(0o700)
        r=run([target,"--version"],tmp,name+"-version")
        actual=(OUT/(name+"-version.stdout")).read_text(errors="replace")
        if r["exit"]!=0 or version not in actual: raise ValueError(name+" version mismatch")
        result[name]=target
        save(name+"-provenance.json",{"source":url,"expected_sha256":digest,"observed_sha256":hashlib.sha256(raw).hexdigest(),"binary_sha256":hashlib.sha256(target.read_bytes()).hexdigest(),"version":actual,"version_run":r})
    return result
def lint(tools, root, paths, label):
    if not paths:return {}
    return {
       "actionlint":run([tools["actionlint"],"-shellcheck=","-pyflakes="]+paths,root,label+"-actionlint",120),
       "zizmor":run([tools["zizmor"],"--offline","--format=json"]+paths,root,label+"-zizmor",120)
    }
def skipped_headers(raw):
    # Diagnostic only: list syntactic heredoc headers outside detector pattern,
    # without evaluating any shell expression or GitHub context.
    import workflow_audit
    root=yaml.compose(raw.decode("utf-8"),Loader=yaml.SafeLoader)
    from yaml.nodes import MappingNode,SequenceNode,ScalarNode
    result=[]
    visited=set()
    def walk(node):
        if id(node) in visited:return
        visited.add(id(node))
        if isinstance(node,MappingNode):
            for key,value in node.value:
                if isinstance(key,ScalarNode) and key.value=="run" and isinstance(value,ScalarNode):
                    for line in value.value.splitlines():
                        if re.search(r"\bpython(?:3(?:\.\d+)?)?\s+-\s+<<",line) and not workflow_audit.HERE.fullmatch(line):
                            result.append(line.strip()[:200])
                walk(value)
        elif isinstance(node,SequenceNode):
            for child in node.value:walk(child)
    walk(root)
    return result
def diagnostics(label, tool):
    p=OUT/(label+"-"+tool+".stdout")
    q=OUT/(label+"-"+tool+".stderr")
    return {"stdout":p.read_text(errors="replace")[:4000],"stderr":q.read_text(errors="replace")[:1200]}

def collect(repo,sha,count,root):
    # Frozen complete public Git trees obtained through the GitHub connector.
    # Avoid unauthenticated REST quota while checking every downloaded blob.
    manifest_path=pathlib.Path(__file__).with_name("public_snapshot_manifest.json")
    manifest=json.loads(manifest_path.read_text(encoding="utf-8"))
    matches=[m for m in manifest if m["repo"]==repo and m["commit"]==sha]
    if len(matches)!=1:raise ValueError("snapshot not uniquely identified")
    m=matches[0];files=m["files"]
    if not re.fullmatch(r"[0-9a-f]{40}",m["tree"]):raise ValueError("invalid tree identity")
    if m["count"]!=count or len(files)!=count or len({f["path"] for f in files})!=count:
        raise ValueError("inventory mismatch")
    if any(not re.fullmatch(r"\.github/workflows/[^/]+\.ya?ml",f["path"]) or not re.fullmatch(r"[0-9a-f]{40}",f["sha"]) for f in files):
        raise ValueError("invalid workflow manifest entry")
    def one(f):
        if f["mode"] not in ("100644","100755"):raise ValueError("non-regular workflow")
        raw=download("https://raw.githubusercontent.com/Jugadru/"+repo+"/"+sha+"/"+f["path"],2*1024*1024)
        row=audit(raw,f["path"])
        if row["python_skipped"]:row["unrecognized_headers"]=skipped_headers(raw)
        if row["git_blob"]!=f["sha"]:raise ValueError("blob mismatch")
        target=root/f["path"];target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(raw)
        return row
    with ThreadPoolExecutor(max_workers=4) as pool: rows=list(pool.map(one,files))
    return rows,m["tree"]
def main():
    summary={"status":"INCONCLUSIVE","python":sys.version,"sources":[],"fixtures":[],"errors":[]}
    with tempfile.TemporaryDirectory() as td:
        tmp=pathlib.Path(td);tools=get_tools(tmp)
        # Preserve frozen fixtures. Real pin and composite are separate adapted controls.
        for label,(body,expected) in CASES.items():
            root=tmp/("fixture-"+label);root.mkdir()
            subprocess.run(["git","init","-q",str(root)],check=True)
            f=root/".github/workflows/fixture.yml";f.parent.mkdir(parents=True)
            raw=(PREFIX+body).encode();f.write_bytes(raw)
            row=audit(raw,str(f.relative_to(root)))
            reports=lint(tools,root,[str(f.relative_to(root))],"fixture-"+label)
            summary["fixtures"].append({"case":label,"expected":expected,"apex":row,"runs":reports,"diagnostics":{tool:diagnostics("fixture-"+label,tool) for tool in reports}})
        # Adapted valid controls are supplemental, not replacements for originals.
        for label,body in {
            "real_pin":"      - uses: actions/checkout@11d5960a326750d5838078e36cf38b85af677262\n        with:\n          persist-credentials: false\n",
            "real_local":"      - uses: ./local-action\n",
        }.items():
            root=tmp/("adapted-"+label);root.mkdir()
            subprocess.run(["git","init","-q",str(root)],check=True)
            f=root/".github/workflows/fixture.yml";f.parent.mkdir(parents=True)
            if label=="real_local":
                a=root/"local-action/action.yml";a.parent.mkdir()
                a.write_text("name: local fixture\ndescription: inert control\nruns:\n  using: composite\n  steps:\n    - run: echo ok\n      shell: bash\n")
            raw=(PREFIX+body).encode();f.write_bytes(raw)
            reports=lint(tools,root,[str(f.relative_to(root))],"adapted-"+label)
            summary["fixtures"].append({"case":label,"expected":None,"apex":audit(raw,str(f.relative_to(root))),"runs":reports,"diagnostics":{tool:diagnostics("adapted-"+label,tool) for tool in reports}})
        for label,repo,sha,count in SOURCES:
            try:
                root=tmp/label;root.mkdir();subprocess.run(["git","init","-q",str(root)],check=True)
                rows,tree=collect(repo,sha,count,root)
                save(label+"-apex.json",rows)
                paths=[r["path"] for r in rows]
                reports=lint(tools,root,paths,label)
                summary["sources"].append({"label":label,"repo":repo,"sha":sha,"tree":tree,"count":len(rows),"yaml_valid":sum(r["yaml_valid"] for r in rows),"python_blocks":sum(r["python_blocks"] for r in rows),"python_skipped":sum(r["python_skipped"] for r in rows),"findings":dict(collections.Counter(f["code"] for r in rows for f in r["findings"])),"skipped_details":[{"path":r["path"],"count":r["python_skipped"],"headers":r.get("unrecognized_headers",[])} for r in rows if r["python_skipped"]],"runs":reports})
            except Exception as exc:
                summary["errors"].append({"source":label,"error":str(exc)})
        save("summary.json",summary)
        print("APEX_DCR_01_3_1_SUMMARY",json.dumps(summary,sort_keys=True))
        if summary["errors"] or any(r["runs"][tool]["exit"] is None for r in summary["fixtures"]+summary["sources"] for tool in r["runs"]):
            return 2
        # Exit 0 means experiment completed, not zero findings or DCR approval.
        return 0
if __name__=="__main__": sys.exit(main())
