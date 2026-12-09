#!/usr/bin/env python3
"""Operator-only process-wide perf stat for the existing renderer 047 fixture."""
from __future__ import annotations
import argparse
from decimal import Decimal, InvalidOperation
import math
import os
from pathlib import Path
import re
import signal
import subprocess
import sys
import time

from compare_strategy_native_047 import official_prefix, read_report, require
from run_strategy_native_047 import ROOT, verify, generated_uids, isolated_env, command, sha256_file, write_json
from run_renderer_nvidia_047 import validate_receipt, validate_markers

PERF=Path("/usr/bin/perf")
SOFTWARE=("task-clock","context-switches","cpu-migrations","page-faults")
HARDWARE=("cycles:u","instructions:u","branches:u","branch-misses:u")
EVENTS=SOFTWARE+HARDWARE
EVENT_SPEC=",".join(SOFTWARE)+",{"+",".join(HARDWARE)+"}"
MIN_RUNNING=95.0

def parse_stat(raw):
    """Strict perf stat -x ';' aggregate rows; never coerce unavailable counters to zero."""
    rows={}
    for line in raw.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        fields=[v.strip() for v in line.split(";")]
        if len(fields)>=3 and not any(fields[:3]):
            continue  # optional metric-only continuation
        require(len(fields)>=5,"malformed perf stat row: "+line[:120])
        value,unit,raw_event,runtime,coverage=fields[:5]
        # Unprivileged perf may print software events with an implicit :u suffix.
        # Normalize only these four exact aliases; keep hardware scope strict.
        event=raw_event[:-2] if raw_event.endswith(":u") and raw_event[:-2] in SOFTWARE else raw_event
        require(event in EVENTS and event not in rows,"unexpected or duplicate counter: "+raw_event)
        require(re.fullmatch(r"[0-9]+(?:\.[0-9]+)?",value) is not None,
                "counter unavailable: "+event+" "+value)
        require(re.fullmatch(r"[0-9]+",runtime) is not None and int(runtime)>0,"invalid counter runtime: "+event)
        require(re.fullmatch(r"[0-9]+(?:\.[0-9]+)?",coverage) is not None,"invalid counter coverage: "+event)
        running=float(coverage)
        require(math.isfinite(running) and MIN_RUNNING<=running<=100.0,"insufficient counter coverage: "+event)
        n=Decimal(value)
        if event=="task-clock":
            require(unit=="msec" and n>0,"task-clock unit or value")
            count=float(n)
            require(math.isfinite(count),"nonfinite task-clock")
        else:
            require(unit=="" and n==n.to_integral_value(),"counter unit or fractional count: "+event)
            count=int(n)
            require(count>=0 and (event not in ("cycles:u","instructions:u","branches:u") or count>0),
                    "invalid counter value: "+event)
        rows[event]={"count":count,"unit":unit,"runtime_ns":int(runtime),"running_pct":running,"raw_event":raw_event}
    require(set(rows)==set(EVENTS),"missing perf counters: "+str(sorted(set(EVENTS)-set(rows))))
    require(rows["branch-misses:u"]["count"]<=rows["branches:u"]["count"],"branch count inconsistency")
    return {"counters":rows,"ipc":rows["instructions:u"]["count"]/rows["cycles:u"]["count"],
            "branch_miss_fraction":rows["branch-misses:u"]["count"]/rows["branches:u"]["count"]}

def perf_argv(output,workload):
    return [str(PERF),"stat","--no-big-num","-x",";","-o",str(output),
            "-e",EVENT_SPEC,"--",*workload]

def run_bounded(argv,env,log,seconds):
    # perf is parent of Godot. Terminate its entire private process group on
    # timeout or interruption; never leave the workload running unattended.
    child=subprocess.Popen(argv,env=env,stdout=log,stderr=subprocess.STDOUT,start_new_session=True)
    try:
        return child.wait(timeout=seconds)
    finally:
        if child.poll() is None:
            try: os.killpg(child.pid,signal.SIGKILL)
            except ProcessLookupError: pass
            child.wait(timeout=10)

def execute(args):
    require(sys.platform.startswith("linux") and args.approve_idle_hardware,"explicit Linux idle-hardware approval required")
    require(os.geteuid()!=0,"do not run as root")
    require(bool(os.environ.get("DISPLAY") or os.environ.get("WAYLAND_DISPLAY")),"physical display required")
    root=ROOT; godot=args.godot.resolve(); out=args.output.resolve()
    require(not out.is_relative_to(root),"output must be outside checkout")
    verify(root,godot,args.commit,args.godot_sha256)
    require(PERF.is_file() and os.access(PERF,os.X_OK),"perf unavailable; check kernel-matched package")
    perf_hash=sha256_file(PERF)
    version=subprocess.check_output([str(PERF),"--version"],text=True,timeout=10).strip()
    require(version.startswith("perf version "),"kernel perf launcher not usable")
    out.mkdir(parents=False,exist_ok=False)
    try:
        env=isolated_env(out,"control",False)
        env.update(APEX_RENDERER_BENCH_APPROVED="1",LC_ALL="C",LANG="C")
        # Never change system perf_event_paranoid or install packages here.
        argv=command(godot,root)
        argv[-1]="res://tests/replay_renderer_benchmark_047.gd"
        plan=perf_argv(out/"perf-stat.csv",argv)
        write_json(out/"manifest.json",{"source_commit":args.commit,"godot_sha256":args.godot_sha256,
                   "perf_version":version,"perf_launcher_sha256":perf_hash,"kernel":os.uname().release,
                   "perf_event_paranoid":Path("/proc/sys/kernel/perf_event_paranoid").read_text().strip(),
                   "argv":plan,"events":EVENTS,"min_running_pct":MIN_RUNNING,
                   "scope":"whole child process including setup and teardown, inherited threads",
                   "operator_idle_confirmation":True})
        # A permission/PMU smoke, without launching Godot or changing privileges.
        probe=out/"perf-probe.csv"
        with (out/"perf-probe.log").open("x") as log:
            rc=run_bounded(perf_argv(probe,[sys.executable,"-c","sum(i*i for i in range(500000))"]),env,log,30)
        require(rc==0,"perf permission or PMU probe failed")
        parse_stat(probe.read_text())
        with (out/"import.log").open("x") as log:
            imported=run_bounded([str(godot),"--headless","--path",str(root),"--editor","--import"],env,log,300)
        require(imported==0 and not re.search(r"^ERROR:|SCRIPT ERROR:|Parse Error:",(out/"import.log").read_text(errors="replace"),re.M),"import failed")
        uids=generated_uids(root)
        verify(root,godot,args.commit,args.godot_sha256,uids)
        with (out/"run.log").open("x") as log:
            begin=time.clock_gettime_ns(time.CLOCK_BOOTTIME)
            mono=time.monotonic_ns()
            rc=run_bounded(plan,env,log,420)
            end=time.clock_gettime_ns(time.CLOCK_BOOTTIME)
            elapsed=time.monotonic_ns()-mono
        require(rc==0,"perf or workload failed")
        require(abs((end-begin)-elapsed)<100_000_000,"host suspended or clock skew")
        verify(root,godot,args.commit,args.godot_sha256,uids)
        require(sha256_file(PERF)==perf_hash,"perf launcher changed")
        log=(out/"run.log").read_text(errors="replace")
        require(log.count("RENDERER_047_OBSERVED ")==1 and not re.search(r"^ERROR:|SCRIPT ERROR:|Parse Error:|RENDERER_047_BLOCKED",log,re.M),"renderer log failed")
        receipts=list((out/"data").rglob("renderer_047_receipt.json"))
        require(len(receipts)==1,"expected one renderer receipt")
        receipt,receipt_sha=read_report(receipts[0])
        timing=validate_receipt(receipt,official_prefix())
        require(receipt.get("inspection")=={},"ordinary benchmark cannot include a hold")
        validate_markers(receipt["phase_markers"],begin,end)
        stat=out/"perf-stat.csv"
        metrics=parse_stat(stat.read_text())
        write_json(out/"perf_report.json",{"status":"PROCESS_COUNTERS_OBSERVED","source_commit":args.commit,
                   "godot_sha256":args.godot_sha256,"receipt_sha256":receipt_sha,
                   "perf_stat_sha256":sha256_file(stat),"trace_sha256":receipt["trace_sha256"],
                   "frozen_sporting_hash":receipt["frozen_sporting_hash"],"elapsed_seconds":elapsed/1e9,
                   "phase_markers":receipt["phase_markers"],"renderer_timing":timing,**metrics,
                   "limitations":["Whole process, not simulation-only counters; includes setup, rendering and teardown.",
                                  "Hardware events restricted to user space; inherited threads aggregate CPU work.",
                                  "Software event labels preserved; :u means user-space scope, unqualified labels are not asserted equivalent across hosts.",
                                  "Perf stat values are scaled by perf if multiplexed; minimum running coverage 95%.",
                                  "One instrumented observation; no A/B speedup, function attribution or Tracy session."]})
    except (OSError,ValueError,TypeError,KeyError,AttributeError,InvalidOperation,subprocess.SubprocessError,KeyboardInterrupt) as exc:
        write_json(out/"blocked.json",{"status":"BLOCKED","reason":str(exc) or type(exc).__name__})
        raise
    return out/"perf_report.json"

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
    except (OSError,ValueError,TypeError,KeyError,AttributeError,InvalidOperation,subprocess.SubprocessError,KeyboardInterrupt) as exc:
        print("BLOCKED:",str(exc) or type(exc).__name__,file=sys.stderr)
        return 2

if __name__=="__main__":
    sys.exit(main())
