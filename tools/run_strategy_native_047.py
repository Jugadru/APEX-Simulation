#!/usr/bin/env python3
"""Explicit operator-only Linux benchmark runner. Never dispatches remote jobs."""
from __future__ import annotations
import argparse
import csv
import math
import statistics
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time

from compare_strategy_native_047 import compare, official_prefix, read_report, validate, require

SHA40 = re.compile(r"[0-9a-f]{40}")
SHA64 = re.compile(r"[0-9a-f]{64}")
ROOT = Path(__file__).resolve().parents[1]

def sha256_file(path):
    h = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024*1024), b""):
            h.update(chunk)
    return h.hexdigest()

def git(root, *args):
    return subprocess.check_output(["git","-C",str(root),*args], text=True, timeout=30).strip()

def worktree_status(root):
    # NUL-delimited porcelain preserves names, including spaces.
    raw=subprocess.check_output(["git","-C",str(root),"status","--porcelain=v1",
                                 "-z","--untracked-files=all"],timeout=30)
    return [os.fsdecode(item) for item in raw.split(b"\0") if item]

def generated_uids(root):
    """Only newly generated Godot script UID sidecars may survive import."""
    status=worktree_status(root)
    tracked=set(git(root,"ls-files","-z").split("\0"))
    result={}
    for row in status:
        require(row.startswith("?? "), "tracked source changed: "+repr(row))
        name=row[3:]
        require(name.endswith(".gd.uid") and name[:-4] in tracked,
                "unexpected untracked file: "+repr(name))
        sidecar=root/name
        require(sidecar.resolve().is_relative_to(root.resolve()) and not sidecar.is_symlink()
                and sidecar.is_file() and sidecar.stat().st_size<=128,
                "invalid generated UID path: "+repr(name))
        raw=sidecar.read_bytes()
        require(re.fullmatch(rb"uid://[a-z0-9]+\r?\n?",raw) is not None,
                "invalid generated UID contents: "+repr(name))
        result[name]=hashlib.sha256(raw).hexdigest()
    return result

def verify(root, godot, commit, binary_digest, allowed_uids=None):
    require(SHA40.fullmatch(commit) is not None, "exact 40-character commit required")
    require(SHA64.fullmatch(binary_digest) is not None, "exact trusted binary SHA256 required")
    require(git(root,"rev-parse","HEAD")==commit, "source commit mismatch")
    if allowed_uids is None:
        status=git(root,"status","--porcelain=v1","--untracked-files=all")
        require(not status, "worktree not clean before import: "+repr(status))
    else:
        require(generated_uids(root)==allowed_uids, "generated UID set or contents changed")
    require(godot.is_file() and os.access(godot,os.X_OK), "Godot executable unavailable")
    require(sha256_file(godot)==binary_digest, "Godot binary digest mismatch")
    require((root/"project.godot").is_file(), "project unavailable")

def plan(reference,candidate,pairs,profile):
    require((reference,candidate) in (("control","compact"),("compact","adaptive"),("control","adaptive")), "unsupported comparison")
    require(type(pairs) is int and 3<=pairs<=12, "3–12 pairs required")
    require(type(profile) is bool, "profile must be boolean")
    return [(i, variant, profile) for i in range(1,pairs+1)
            for variant in ((reference,candidate) if i%2 else (candidate,reference))]

def command(godot,root):
    return [str(godot),"--path",str(root),"--rendering-method","forward_plus",
            "--rendering-driver","vulkan","--audio-driver","Dummy","--disable-vsync",
            "--fullscreen","--resolution","1920x1080","--script",
            "res://tests/strategy_native_benchmark_047.gd"]

def isolated_env(run_dir,variant,profile):
    env=dict(os.environ)
    for key in list(env):
        if key.startswith(("APEX_","GODOT_","MANGOHUD_")) or key=="MANGOHUD":
            env.pop(key)
    for key,name in (("XDG_DATA_HOME","data"),("XDG_CONFIG_HOME","config"),("XDG_CACHE_HOME","cache"),("XDG_STATE_HOME","state")):
        p=run_dir/name
        p.mkdir()
        env[key]=str(p)
    env.update(APEX_STRATEGY_BENCH_APPROVED="1",APEX_STRATEGY_BENCH_VARIANT=variant,
               APEX_STRATEGY_BENCH_PROFILE="1" if profile else "0",
               APEX_STRATEGY_BENCH_OUTPUT="user://strategy_047_receipt.json")
    return env

def write_json(path,value):
    with path.open("x",encoding="utf-8") as stream:
        json.dump(value,stream,indent=2,ensure_ascii=False,allow_nan=False)
        stream.write("\n")

MANGO_COLUMNS=("fps","frametime","cpu_load","gpu_load","cpu_temp","gpu_temp",
               "gpu_core_clock","gpu_mem_clock","gpu_vram_used","gpu_power","ram_used","elapsed")
MANGO_METADATA=("os","cpu","gpu","ram","kernel","driver","cpuscheduler")
MANGO_VERSION="0.6.9.1-2build1"

def mango_identity():
    exe=Path("/usr/bin/mangohud")
    require(exe.is_file() and os.access(exe,os.X_OK),"MangoHud unavailable")
    version=subprocess.check_output(["dpkg-query","-W","-f=${Version}","mangohud:amd64"],
                                    text=True,timeout=10).strip()
    require(version==MANGO_VERSION,"unvalidated MangoHud package version: "+version)
    return {"path":str(exe),"package_version":version,"launcher_sha256":sha256_file(exe)}

def mango_config(folder):
    require(not any(c in str(folder) for c in ",;\n\r"),"unsupported MangoHud output path")
    return ("fps,frametime,gpu_stats,cpu_stats,gpu_temp,cpu_temp,gpu_core_clock,"
            "gpu_mem_clock,vram,ram,autostart_log=1,log_duration=0,log_interval=100,"
            "permit_upload=0,output_folder="+str(folder))

def mango_summary(folder):
    files=[p for p in folder.glob("*.csv") if not p.name.endswith("_summary.csv")]
    require(len(files)==1,"expected exactly one MangoHud sample CSV")
    path=files[0]
    require(not path.is_symlink() and path.is_file() and 0<path.stat().st_size<=8*1024*1024,
            "invalid MangoHud CSV")
    with path.open(encoding="utf-8",newline="") as stream:
        rows=list(csv.reader(stream))
    require(len(rows)>=53 and tuple(rows[0])==MANGO_METADATA and len(rows[1])==len(MANGO_METADATA)
            and tuple(rows[2])==MANGO_COLUMNS,"MangoHud header or sample count")
    meta=dict(zip(MANGO_METADATA,rows[1]))
    require("gtx 1650" in meta["gpu"].lower(),"MangoHud GPU mismatch")
    samples=[]; last=-1
    for row in rows[3:]:
        require(len(row)==len(MANGO_COLUMNS),"MangoHud row width")
        values=[float(v) for v in row[:-1]]
        require(all(math.isfinite(v) for v in values) and all(v>=0 for v in values),
                "invalid MangoHud numeric value")
        require(values[2]<=100 and values[3]<=100,"invalid MangoHud utilization")
        require(re.fullmatch(r"[0-9]+",row[-1]) is not None,"invalid MangoHud elapsed")
        elapsed=int(row[-1])
        require(elapsed>last,"nonmonotonic MangoHud elapsed")
        last=elapsed
        samples.append((values,elapsed))
    span=(samples[-1][1]-samples[0][1])/1e9
    require(span>=4.0,"MangoHud sample window too short")
    intervals=[(b[1]-a[1])/1e6 for a,b in zip(samples,samples[1:])]
    return {"status":"SAMPLED_TELEMETRY","csv":path.name,"sha256":sha256_file(path),
            "metadata":meta,"samples":len(samples),"first_elapsed_ns":samples[0][1],
            "last_elapsed_ns":samples[-1][1],"span_seconds":span,
            "median_sample_interval_ms":statistics.median(intervals),
            "max_sample_interval_ms":max(intervals),
            "sampled_metrics":{key:{"median":statistics.median(v[0][i] for v in samples),
                                    "max":max(v[0][i] for v in samples)}
                               for i,key in enumerate(MANGO_COLUMNS[:-1])},
            "limitations":["100 ms periodic samples, not individual frames or GPU execution times.",
                           "Logger-relative clock; may include setup/teardown and miss first draw; no tick-level alignment.",
                           "GPU VRAM and system RAM are sampled device/system values; zero may indicate unavailable sensor."]}

def run_one(root,godot,run_dir,variant,profile,prefix,commit,binary_digest,prior_uids,mango=None):
    run_dir.mkdir()
    env=isolated_env(run_dir,variant,profile)
    args=command(godot,root)
    render_env=env.copy()
    if mango is not None:
        require(mango_identity()==mango,"MangoHud launcher or package changed")
        folder=run_dir/"mangohud"
        folder.mkdir()
        render_env["MANGOHUD_CONFIG"]=mango_config(folder)
        args=[mango["path"],*args]
    write_json(run_dir/"invocation.json",{"argv":args,"variant":variant,"profile":profile,
                                        "mangohud":mango,"mangohud_config":render_env.get("MANGOHUD_CONFIG")})
    # Import once per fresh isolated data/cache before timed measurement.
    # The editor import is excluded from all native receipt timings.
    with (run_dir/"import.log").open("x",encoding="utf-8") as log:
        imported=subprocess.run([str(godot),"--headless","--path",str(root),"--editor","--import"],
                                env=env,stdout=log,stderr=subprocess.STDOUT,timeout=300)
    require(imported.returncode==0,"native import failed")
    require(not re.search(r"^ERROR:|SCRIPT ERROR:|Parse Error:",(run_dir/"import.log").read_text(errors="replace"),re.M),"native import error")
    write_json(run_dir/"post_import_status.json",worktree_status(root))
    imported_uids=generated_uids(root)
    require(all(imported_uids.get(k)==v for k,v in prior_uids.items()),
            "previous generated UID changed during import")
    verify(root,godot,commit,binary_digest,imported_uids)
    write_json(run_dir/"generated_uids.json",imported_uids)
    with (run_dir/"run.log").open("x",encoding="utf-8") as log:
        proc=subprocess.run(args,env=render_env,stdout=log,stderr=subprocess.STDOUT,timeout=240)
    write_json(run_dir/"post_run_status.json",worktree_status(root))
    verify(root,godot,commit,binary_digest,imported_uids)
    require(proc.returncode==0,"native benchmark failed")
    log=(run_dir/"run.log").read_text(errors="replace")
    require("STRATEGY_NATIVE_047_OBSERVED " in log and not re.search(r"^ERROR:|SCRIPT ERROR:|Parse Error:|STRATEGY_NATIVE_047_BLOCKED",log,re.M),"native log failed")
    receipts=list(run_dir.joinpath("data").rglob("strategy_047_receipt.json"))
    require(len(receipts)==1,"expected one native receipt")
    receipt,digest=read_report(receipts[0])
    require(receipt.get("schema")==3,"new runs require schema 3")
    require(receipt.get("variant")==variant and receipt.get("profile") is profile,"wrong receipt variant")
    validate(receipt,prefix)
    write_json(run_dir/"receipt_identity.json",{"path":str(receipts[0].relative_to(run_dir)),"sha256":digest})
    if mango is not None:
        write_json(run_dir/"mangohud_report.json",mango_summary(folder))
    return (receipt,digest),imported_uids

def execute(args):
    require(sys.platform.startswith("linux"),"Linux reference host required")
    require(args.approve_idle_hardware,"explicit idle-hardware approval required")
    require(bool(os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")),"physical display required")
    root=ROOT
    godot=args.godot.resolve()
    out=args.output.resolve()
    require(not out.is_relative_to(root),"output must be outside checkout")
    verify(root,godot,args.commit,args.godot_sha256)
    prefix=official_prefix()
    schedule=plan(args.reference,args.candidate,args.pairs,args.profile)
    mango=mango_identity() if args.mangohud else None
    out.mkdir(parents=False,exist_ok=False)
    manifest={"source_commit":args.commit,"godot_sha256":args.godot_sha256,
              "source_clean_at_start":True,"operator_idle_confirmation":True,
              "profile":args.profile,"schedule":schedule,"status":"STARTED","mangohud":mango,
              "note":"Operator confirmation and locally measured provenance; not independent hardware attestation."}
    write_json(out/"manifest.json",manifest)
    collected={}
    allowed_uids={}
    try:
        for i,variant,profile in schedule:
            verify(root,godot,args.commit,args.godot_sha256,allowed_uids)
            result,allowed_uids=run_one(root,godot,out/f"{i:02d}-{variant}",variant,profile,prefix,
                                       args.commit,args.godot_sha256,allowed_uids,mango)
            collected[i,variant]=result
            if (i,args.reference) in collected and (i,args.candidate) in collected:
                a=collected[i,args.reference][0]; b=collected[i,args.candidate][0]
                # Fail early on sporting/environment mismatch; complete multi-pair checks later.
                for key in ("hashes","initial_hash","command_hash","adapter","display","godot","world_viewport"):
                    require(a[key]==b[key],"pair divergence: "+key)
        verify(root,godot,args.commit,args.godot_sha256,allowed_uids)
        pairs=[(collected[i,args.reference][0],collected[i,args.candidate][0]) for i in range(1,args.pairs+1)]
        report=compare(pairs,prefix)
        report["source_commit"]=args.commit
        report["godot_sha256"]=args.godot_sha256
        report["generated_uid_sha256"]=allowed_uids
        report["receipt_sha256"]=[[collected[i,args.reference][1],collected[i,args.candidate][1]] for i in range(1,args.pairs+1)]
        report["external_telemetry"]=None
        if mango is not None:
            require(mango_identity()==mango,"MangoHud launcher or package changed")
            reports=[json.loads((out/f"{i:02d}-{variant}"/"mangohud_report.json").read_text())
                     for i,variant,_ in schedule]
            require(all(x["metadata"]==reports[0]["metadata"] for x in reports),
                    "MangoHud environment changed")
            report["external_telemetry"]={"instrument":mango,"reports":[
                {"pair":i,"variant":variant,**x} for (i,variant,_),x in zip(schedule,reports)],
                "note":"Separate overlay-enabled cohort; no direct clock alignment or performance acceptance."}
        write_json(out/"comparison.json",report)
    except (OSError,ValueError,TypeError,KeyError,subprocess.SubprocessError,KeyboardInterrupt) as exc:
        write_json(out/"blocked.json",{"status":"BLOCKED","reason":str(exc) or type(exc).__name__,"completed_receipts":len(collected)})
        raise
    return out/"comparison.json"

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot",type=Path,required=True)
    p.add_argument("--godot-sha256",required=True,help="independently trusted hash of executable, not ZIP")
    p.add_argument("--commit",required=True,help="exact independently approved candidate commit")
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--reference",choices=("control","compact"),required=True)
    p.add_argument("--candidate",choices=("compact","adaptive"),required=True)
    p.add_argument("--pairs",type=int,default=3)
    p.add_argument("--profile",action="store_true")
    p.add_argument("--mangohud",action="store_true",help="optional separate sampled telemetry cohort")
    p.add_argument("--approve-idle-hardware",action="store_true")
    try:
        print(execute(p.parse_args()))
        return 0
    except (OSError,ValueError,TypeError,KeyError,subprocess.SubprocessError,KeyboardInterrupt) as exc:
        print("BLOCKED:",str(exc) or type(exc).__name__,file=sys.stderr)
        return 2

if __name__=="__main__":
    sys.exit(main())
