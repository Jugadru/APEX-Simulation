#!/usr/bin/env python3
"""Explicit operator-only NVIDIA device telemetry for fixed renderer 047."""
from __future__ import annotations
import argparse
import csv
import math
import os
from pathlib import Path
import re
import statistics
import subprocess
import sys
import time

from compare_strategy_native_047 import digest, integer, official_prefix, read_report, require, percentile
from run_strategy_native_047 import ROOT, verify, generated_uids, isolated_env, command, sha256_file, write_json

PHASES=("setup","capture","trace_validation","playback","first_update_done",
        "first_iteration_done","iteration27_done","playback_done")
METRICS=("memory.total","memory.used","utilization.gpu","utilization.memory",
         "temperature.gpu","clocks.current.graphics","clocks.current.memory","power.draw")
FIELDS=("uuid","name","driver_version",*METRICS,"pstate")
SMI=Path("/usr/bin/nvidia-smi")
PERIOD=0.5
GUARD_NS=20_000_000
UTIL_WINDOW_NS=1_000_000_000
EXPECTED_TRACE="b0892f5a69e32152754db221a80a6e9d59f96210778e07c74ba786c35d0f7d51"
EXPECTED_FINAL="32e9d672a6cdc13aadd4f0f117180be7a605fc8da9dd92651b82ff55945b8c6d"

def boot_ns():
    return time.clock_gettime_ns(time.CLOCK_BOOTTIME)

def parse_query(raw):
    rows=list(csv.reader(raw.splitlines(),skipinitialspace=True))
    require(len(rows)==1 and len(rows[0])==len(FIELDS),"expected one NVIDIA GPU row")
    row=dict(zip(FIELDS,(v.strip() for v in rows[0])))
    require(re.fullmatch(r"GPU-[0-9a-fA-F-]{36}",row["uuid"]) is not None and
            "gtx 1650" in row["name"].lower() and bool(row["driver_version"]),"NVIDIA identity")
    for k in METRICS:
        value=row[k]
        if value in ("N/A","[N/A]","[Not Supported]","Not Supported"):
            require(k in ("power.draw","clocks.current.graphics","clocks.current.memory"),"required sensor unavailable: "+k)
            row[k]=None
        else:
            v=float(value)
            require(math.isfinite(v) and v>=0,"invalid NVIDIA metric: "+k)
            row[k]=v
    require(row["memory.total"]==4096 and row["memory.used"]<=row["memory.total"],"VRAM capacity")
    require(row["utilization.gpu"]<=100 and row["utilization.memory"]<=100 and row["temperature.gpu"]<=125,"sensor range")
    require(re.fullmatch(r"P[0-9]+",row["pstate"]) is not None or row["pstate"] in ("N/A","[N/A]"),"pstate")
    return row

def query(uuid=None):
    args=[str(SMI),"--query-gpu="+",".join(FIELDS),"--format=csv,noheader,nounits"]
    if uuid: args+=["-i",uuid]
    begin=boot_ns()
    raw=subprocess.check_output(args,text=True,timeout=5,env={**os.environ,"LC_ALL":"C"})
    end=boot_ns()
    return {"start_ns":begin,"end_ns":end,"raw":raw,"metrics":parse_query(raw)}

def identity(row):
    return {k:row[k] for k in ("uuid","name","driver_version","memory.total")}

def validate_markers(markers,begin,end):
    require(isinstance(markers,list) and len(markers)==len(PHASES),"phase count")
    previous=-1; ticks=-1
    for name,m in zip(PHASES,markers):
        require(m.get("name")==name and integer(m.get("uptime_ms")) and
                integer(m.get("ticks_usec")),"phase marker")
        stamp=m["uptime_ms"]*1_000_000
        require(begin-GUARD_NS<=stamp<=end+GUARD_NS and stamp>=previous and m["ticks_usec"]>=ticks,"phase clock order or domain")
        previous=stamp; ticks=m["ticks_usec"]
    require(markers[-1]["uptime_ms"]>markers[0]["uptime_ms"],"empty phase window")
    # Godot monotonic clock vs /proc/uptime (boot clock); reject suspension or large skew.
    for a,b in zip(markers,markers[1:]):
        require(abs((b["uptime_ms"]-a["uptime_ms"])*1000-(b["ticks_usec"]-a["ticks_usec"]))<=40_000,"phase clock skew")
    return [m["uptime_ms"]*1_000_000 for m in markers]

def summarize(samples,markers,begin,end):
    stamps=validate_markers(markers,begin,end)
    require(isinstance(samples,list) and len(samples)>=10,"too few NVIDIA samples")
    ident=identity(samples[0]["metrics"])
    previous=-1
    for s in samples:
        require(integer(s["start_ns"]) and integer(s["end_ns"]) and previous<=s["start_ns"]<s["end_ns"],"sample clock order")
        require(identity(s["metrics"])==ident,"GPU identity changed")
        previous=s["end_ns"]
    phases={}
    for i,name in enumerate(PHASES[:-1]):
        lo,hi=stamps[i],stamps[i+1]
        selected=[s for s in samples if s["start_ns"]>=lo+GUARD_NS and s["end_ns"]<=hi-GUARD_NS]
        metrics={}
        for k in METRICS:
            # Utilization is a backwards-looking sensor window, not an instant.
            usable=[s for s in selected if not k.startswith("utilization.") or s["start_ns"]>=lo+GUARD_NS+UTIL_WINDOW_NS]
            vals=[s["metrics"][k] for s in usable if s["metrics"][k] is not None]
            metrics[k]={"samples":len(vals),"median":statistics.median(vals) if vals else None,
                        "max":max(vals) if vals else None}
        phases[name]={"duration_ms":(hi-lo)/1e6,"queries":len(selected),
                      "status":"SAMPLED" if len(selected)>=3 else "INSUFFICIENT_SAMPLES","metrics":metrics}
    require(all(phases[k]["queries"]>=3 for k in ("capture","iteration27_done")),"essential phase coverage")
    return {"identity":ident,"samples":len(samples),"phase_metrics":phases,
            "max_query_ms":max((s["end_ns"]-s["start_ns"])/1e6 for s in samples),
            "max_sample_gap_ms":max((b["start_ns"]-a["start_ns"])/1e6 for a,b in zip(samples,samples[1:])),
            "limitations":["Device-wide readings, not per-process or GPU execution duration.",
                "500 ms target polling, query brackets and 20 ms boundary guard; /proc/uptime is centisecond resolution.",
                "Utilization excludes an additional 1 s after phase start; driver sampling cadence and freshness are not independently attested.",
                "Missing sensors remain null; short phases can have no samples; polling adds CPU overhead."]}

def validate_receipt(r,prefix):
    for k,v in {"schema":2,"fixture":"fixed_tick_renderer_047","mode":"physical","ticks":640,"cars":24,
                "track":"ITA","seed":660,"official_prefix_checked":144,"frozen_tick":640,"commands_consumed":2,
                "models_after_playback":24,"models_before_playback":0,"renderer":"forward_plus","world_viewport":[1920,1080]}.items():
        require(type(r.get(k)) is type(v) and r[k]==v,"renderer receipt "+k)
    require("gtx 1650" in r["adapter"].lower() and r["godot"].startswith("4.7.2"),"renderer environment")
    hashes=r["sporting_hashes"]
    require(len(hashes)==640 and all(map(digest,hashes)) and hashes[:144]==prefix and
            hashes[-1]==r["frozen_sporting_hash"]==EXPECTED_FINAL,"sporting trace mismatch")
    require(r["trace_sha256"]==EXPECTED_TRACE,"physical reference trace mismatch")
    for k in ("simulation_tick_us","capture_us","renderer_update_us"):
        require(len(r[k])==640 and all(integer(v,1) for v in r[k]),"timing coverage "+k)
    require(len(r["draw_rows"])==640 and all(isinstance(v,list) and len(v)==3 and
            all(integer(x,1) for x in v) and v[0]==i+1 for i,v in enumerate(r["draw_rows"])),"draw coverage")
    require(integer(r["capture_elapsed_us"],1) and integer(r["renderer_elapsed_us"],1) and
            sum(r["simulation_tick_us"])+sum(r["capture_us"])<=r["capture_elapsed_us"] and
            sum(v[1] for v in r["draw_rows"])<=r["renderer_elapsed_us"],"timing consistency")
    return {k:{"p50_ms":percentile(v,.5),"p95_ms":percentile(v,.95),"p99_ms":percentile(v,.99)}
            for k,v in (("simulation_tick",r["simulation_tick_us"]),("renderer_update",r["renderer_update_us"]),
                        ("draw_all",[v[1] for v in r["draw_rows"]]),("draw_28_640",[v[1] for v in r["draw_rows"][27:]]))}

def execute(args):
    require(sys.platform.startswith("linux") and args.approve_idle_hardware,"explicit Linux idle-hardware approval required")
    require(bool(os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")),"physical display required")
    root=ROOT; godot=args.godot.resolve(); out=args.output.resolve()
    require(not out.is_relative_to(root),"output must be outside checkout")
    verify(root,godot,args.commit,args.godot_sha256)
    require(SMI.is_file() and os.access(SMI,os.X_OK),"nvidia-smi unavailable")
    prefix=official_prefix()
    out.mkdir(parents=False,exist_ok=False)
    try:
        env=isolated_env(out,"control",False)
        env["APEX_RENDERER_BENCH_APPROVED"]="1"
        argv=command(godot,root)
        argv[-1]="res://tests/replay_renderer_benchmark_047.gd"
        smi_hash=sha256_file(SMI)
        write_json(out/"manifest.json",{"source_commit":args.commit,"godot_sha256":args.godot_sha256,
                   "nvidia_smi_sha256":smi_hash,"argv":argv,"fields":FIELDS,"target_period_s":PERIOD,
                   "operator_idle_confirmation":True})
        with (out/"import.log").open("x") as log:
            imported=subprocess.run([str(godot),"--headless","--path",str(root),"--editor","--import"],
                                    env=env,stdout=log,stderr=subprocess.STDOUT,timeout=300)
        require(imported.returncode==0 and not re.search(r"^ERROR:|SCRIPT ERROR:|Parse Error:",(out/"import.log").read_text(errors="replace"),re.M),"import failed")
        uids=generated_uids(root)
        verify(root,godot,args.commit,args.godot_sha256,uids)
        samples=[]
        with (out/"nvidia_samples.jsonl").open("x",encoding="utf-8") as raw, (out/"run.log").open("x") as log:
            import json
            def retain(sample):
                samples.append(sample)
                raw.write(json.dumps(sample,allow_nan=False)+"\n")
                raw.flush()
            first=query()
            retain(first)
            uuid=first["metrics"]["uuid"]
            begin=boot_ns()
            monotonic_begin=time.monotonic_ns()
            child=subprocess.Popen(argv,env=env,stdout=log,stderr=subprocess.STDOUT)
            try:
                while child.poll() is None:
                    require(boot_ns()-begin<420_000_000_000,"renderer deadline")
                    start=time.monotonic()
                    retain(query(uuid))
                    time.sleep(max(0,PERIOD-(time.monotonic()-start)))
                end=boot_ns()
                require(child.returncode==0,"renderer failed")
                require(abs((end-begin)-(time.monotonic_ns()-monotonic_begin))<100_000_000,"host suspended or clock skew")
                retain(query(uuid))
            finally:
                if child.poll() is None:
                    child.kill()
                    child.wait(timeout=10)
        verify(root,godot,args.commit,args.godot_sha256,uids)
        require(sha256_file(SMI)==smi_hash,"NVIDIA launcher changed")
        log=(out/"run.log").read_text(errors="replace")
        require(log.count("RENDERER_047_OBSERVED ")==1 and not re.search(r"^ERROR:|SCRIPT ERROR:|Parse Error:|RENDERER_047_BLOCKED",log,re.M),"renderer log failed")
        receipts=list((out/"data").rglob("renderer_047_receipt.json"))
        require(len(receipts)==1,"expected one renderer receipt")
        receipt,receipt_sha=read_report(receipts[0])
        timing=validate_receipt(receipt,prefix)
        result=summarize(samples,receipt["phase_markers"],begin,end)
        write_json(out/"nvidia_report.json",{"status":"SAMPLED_PHASE_TELEMETRY","source_commit":args.commit,
                   "godot_sha256":args.godot_sha256,"receipt_sha256":receipt_sha,"samples_sha256":sha256_file(out/"nvidia_samples.jsonl"),
                   "trace_sha256":receipt["trace_sha256"],"phase_markers":receipt["phase_markers"],
                   "renderer_timing":timing,**result})
    except (OSError,ValueError,TypeError,KeyError,AttributeError,subprocess.SubprocessError,KeyboardInterrupt) as exc:
        write_json(out/"blocked.json",{"status":"BLOCKED","reason":str(exc) or type(exc).__name__})
        raise
    return out/"nvidia_report.json"

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot",type=Path,required=True)
    p.add_argument("--godot-sha256",required=True)
    p.add_argument("--commit",required=True)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--approve-idle-hardware",action="store_true")
    try:
        print(execute(p.parse_args()))
        return 0
    except (OSError,ValueError,TypeError,KeyError,AttributeError,subprocess.SubprocessError,KeyboardInterrupt) as exc:
        print("BLOCKED:",str(exc) or type(exc).__name__,file=sys.stderr)
        return 2

if __name__=="__main__":
    sys.exit(main())
