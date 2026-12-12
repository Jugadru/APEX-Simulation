#!/usr/bin/env python3
"""Fail-closed comparison of native 047 receipts, not a physical attestation."""
from __future__ import annotations

import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import statistics
import sys

MAX_BYTES = 32 * 1024 * 1024
FIXTURE = Path(__file__).resolve().parents[1] / "tests/strategy_native_fixture_047.gd"
HEX = re.compile(r"[0-9a-f]{64}")
VARIANTS = ("control", "compact", "adaptive")
HISTORICAL_TICKS = (446, 461, 502)
PIPELINES = ("canvas", "mesh", "surface", "draw", "specialization")

class InvalidReport(ValueError):
    pass

def require(condition, reason):
    if not condition:
        raise InvalidReport(reason)

def integer(value, minimum=0):
    return type(value) is int and value >= minimum

def digest(value):
    return isinstance(value, str) and HEX.fullmatch(value) is not None

def official_prefix():
    lines = [line for line in FIXTURE.read_text(encoding="utf-8").splitlines()
             if line.startswith("const EXPECTED_PREFIX :=")]
    require(len(lines) == 1, "official prefix source")
    values = json.loads(lines[0].split(":=", 1)[1])
    require(len(values) == 144 and all(map(digest, values)), "official prefix format")
    return values

def read_report(path):
    with Path(path).open("rb") as handle:
        raw = handle.read(MAX_BYTES + 1)
    require(len(raw) <= MAX_BYTES, "oversized receipt")
    def unique(pairs):
        obj = {}
        for k, v in pairs:
            require(k not in obj, "duplicate JSON key")
            obj[k] = v
        return obj
    def reject_constant(value):
        raise InvalidReport("nonfinite JSON constant: " + value)
    return json.loads(raw, object_pairs_hook=unique, parse_constant=reject_constant), hashlib.sha256(raw).hexdigest()

def percentile(values, p):
    ordered = sorted(values)
    return ordered[max(0, math.ceil(len(ordered)*p)-1)] / 1000.0

def validate_scope(item, tick, interval):
    require(isinstance(item,dict) and integer(item.get("tick")) and
            integer(item.get("interval_us"),1) and
            (item["tick"],item["interval_us"])==(tick,interval), "spike identity")
    sections=item.get("sections")
    require(isinstance(sections,dict) and len(sections)<=64, "scope table")
    for s in sections.values():
        require(isinstance(s,dict) and all(integer(s.get(k)) for k in
                ("calls","total_us","max_us","min_us")) and s["calls"]>0 and
                s["min_us"]<=s["max_us"]<=s["total_us"], "scope counters")
    counters=item.get("counters")
    require(isinstance(counters,dict) and len(counters)<=64 and
            all(integer(v) for v in counters.values()), "scope diagnostic counters")

def pipeline_values(values):
    require(isinstance(values,list) and len(values)==len(PIPELINES) and
            all(integer(v) for v in values), "pipeline counters")
    return values

def pipeline_delta(before, after):
    # Do not invent a delta if a monitor resets or is non-monotonic.
    return {name:(b-a if b>=a else None) for name,a,b in zip(PIPELINES,before,after)}

def validate(r, prefix):
    require(isinstance(r, dict), "report object")
    schema=r.get("schema")
    require(type(schema) is int and schema in (2,3), "incompatible schema")
    for k, v in {"fixture":"stock_ui_v1","mode":"render","full_race":False,
                 "track":"ITA","seed":660,"laps":53,"cars":24,"requested_ticks":640,
                 "observed_ticks":640,"exact_endpoint":True,"official_prefix_checked":144,
                 "commands_consumed":2,"sync_mismatches":0,"renderer":"forward_plus",
                 "viewport":[1920,1080]}.items():
        require(type(r.get(k)) is type(v) and r[k] == v, "incompatible " + k)
    require(r.get("variant") in VARIANTS and type(r.get("profile")) is bool, "variant/profile")
    require(r.get("compact_exercised") is (r["variant"] != "control"), "compact exercise")
    require(isinstance(r.get("godot"),str) and re.match(r"^4\.7\.2(?:[.\-]|$)",r["godot"]), "Godot version")
    require(isinstance(r.get("display"),str) and r["display"].lower() != "headless" and bool(r["display"]), "display")
    require(isinstance(r.get("adapter"),str) and "gtx 1650" in r["adapter"].lower(), "adapter")
    viewport = r.get("world_viewport")
    require(isinstance(viewport,list) and len(viewport)==2 and all(integer(v,1) for v in viewport), "world viewport")
    hashes = r.get("hashes")
    require(isinstance(hashes,list) and len(hashes)==640 and all(map(digest,hashes)), "hash sequence")
    require(hashes[:144]==prefix, "official sporting prefix")
    require(digest(r.get("initial_hash")) and digest(r.get("command_hash")), "initial/command hash")
    for k in ("pid","process_start_ticks","elapsed_usec","end_uptime_ms"):
        require(integer(r.get(k),1), "invalid "+k)
    require(integer(r.get("start_uptime_ms")) and r["end_uptime_ms"] >= r["start_uptime_ms"], "uptime interval")
    require(r["elapsed_usec"]<=180000000, "wall deadline")
    frames = r.get("frames")
    require(isinstance(frames,list) and 1<=len(frames)<=20000, "frame count")
    first = r.get("first_draw_tick")
    require(integer(first) and first<=640, "first draw tick")
    last = first
    for row in frames:
        require(isinstance(row,list) and len(row)==3 and integer(row[0],1) and integer(row[1]) and last<=row[1]<=640 and integer(row[2],1), "invalid frame row")
        last = row[1]
    require(r.get("world_draw_frames")==len(frames)+1, "world draw coverage")
    require(r.get("sync_checked")==int(first>0)+sum(row[1]>0 for row in frames) and r["sync_checked"]>0, "sync coverage")
    total = sum(row[0] for row in frames)
    # Schema 2 explicitly measures both boundaries. Never infer the missing
    # startup interval from elapsed minus sum, or hide it in steady draw FPS.
    startup = r.get("first_draw_elapsed_usec")
    last_draw = r.get("last_draw_elapsed_usec")
    require(integer(startup,1) and integer(last_draw,1) and
            startup<=last_draw<=r["elapsed_usec"], "invalid draw timestamps")
    require(last_draw-startup==total, "draw interval accounting mismatch")
    tail = r["elapsed_usec"]-last_draw
    draw_coverage = total/r["elapsed_usec"]
    coverage = (startup+total)/r["elapsed_usec"]
    # Same 95% floor for the explicitly measured start-to-last-draw window.
    # A large unobserved tail remains a hard failure; startup stays in latency.
    require(0.95<=coverage<=1.0,
            f"frame time coverage below 95% or exceeds window: startup_us={startup} draw_us={total} tail_us={tail}")
    require(first<=16 and last>=624, "incomplete tick window")
    memory = r.get("memory_samples")
    require(isinstance(memory,list) and 2<=len(memory)<=3602, "memory samples")
    previous = -1
    hwm = 0
    for m in memory:
        require(isinstance(m,dict) and integer(m.get("elapsed_usec")) and previous<=m["elapsed_usec"]<=r["elapsed_usec"], "memory time")
        require(integer(m.get("rss_kib"),1) and integer(m.get("hwm_kib"),1) and m["rss_kib"]<=m["hwm_kib"] and m["hwm_kib"]>=hwm, "RSS/HWM")
        previous,hwm=m["elapsed_usec"],m["hwm_kib"]
    require(memory[0]["elapsed_usec"]==0 and previous==r["elapsed_usec"], "memory endpoint coverage")
    spikes = r.get("spike_rows")
    require(isinstance(spikes,list), "spike rows")
    indices=[i for i,row in enumerate(frames)
             if (400<=row[1]<=530 or (schema==3 and (row[1]<=160 or row[0]>=100000)))] if r["profile"] else []
    require(len(spikes)==len(indices) and (not r["profile"] or bool(indices)), "profile window mismatch")
    critical={}
    scoped={}
    for i,item in zip(indices,spikes):
        interval,tick,_=frames[i]
        validate_scope(item,tick,interval)
        scoped[i]=item
        if tick in HISTORICAL_TICKS and (tick not in critical or interval>critical[tick]["interval_us"]):
            critical[tick]=item
    first_profile={}
    top_frames=[]
    pipeline_summary={}
    if schema==3:
        baseline=r.get("pipeline_baseline")
        samples=r.get("pipeline_samples")
        first_profile=r.get("first_draw_profile")
        if r["profile"]:
            pipeline_values(baseline)
            require(isinstance(samples,list) and len(samples)==len(frames)+1, "pipeline sample coverage")
            for sample in samples: pipeline_values(sample)
            validate_scope(first_profile,first,startup)
            first_profile=dict(first_profile,pipeline_delta=pipeline_delta(baseline,samples[0]))
            pipeline_summary={"names":list(PIPELINES),"baseline":baseline,"first_draw":samples[0],
                              "last_draw":samples[-1],"window_delta":pipeline_delta(baseline,samples[-1])}
        else:
            require(baseline==[] and samples==[] and first_profile=={}, "unexpected disabled diagnostics")
        for i in sorted(range(len(frames)),key=lambda j:(-frames[j][0],j))[:5]:
            interval,tick,draws=frames[i]
            item={"frame_index":i+1,"tick":tick,"interval_us":interval,"draw_calls":draws,
                  "scope":scoped.get(i)}
            if r["profile"]: item["pipeline_delta"]=pipeline_delta(samples[i],samples[i+1])
            top_frames.append(item)
    steady=[row[0] for row in frames]
    values=[startup]+steady
    return {"elapsed_ms":r["elapsed_usec"]/1000,
            "fps_intervals":len(steady)*1e6/total,
            "fps_window":len(values)*1e6/r["elapsed_usec"],
            "p50_ms":percentile(values,.5),"p95_ms":percentile(values,.95),
            "p99_ms":percentile(values,.99),"max_ms":max(values)/1000,
            "steady_p50_ms":percentile(steady,.5),"steady_p95_ms":percentile(steady,.95),
            "steady_p99_ms":percentile(steady,.99),"steady_max_ms":max(steady)/1000,
            "first_draw_ms":startup/1000,"tail_ms":tail/1000,
            "frame_count":len(steady),"observed_draw_count":len(values),
            "coverage_percent":100*coverage,"draw_to_draw_coverage_percent":100*draw_coverage,
            "peak_rss_kib":max(m["rss_kib"] for m in memory),"peak_hwm_kib":hwm,
            "historical_ticks":{str(t):critical.get(t) for t in HISTORICAL_TICKS} if r["profile"] else {},
            "first_draw_profile":first_profile,"top_frames":top_frames,"pipeline_summary":pipeline_summary,
            "steady_hitches":{str(t):{"count":sum(v>=t for v in steady),
                                      "total_ms":sum(v for v in steady if v>=t)/1000}
                              for t in (33334,50000,100000)}}

def compare(pairs, prefix):
    require(len(pairs)>=3 and len(pairs)<=12, "require 3–12 independent pairs")
    results=[]
    identity=None
    previous_end=-1
    seen=set()
    orders=[]
    for a,b in pairs:
        ma,mb=validate(a,prefix),validate(b,prefix)
        require(a["variant"]!=b["variant"], "same variant")
        key=(a["variant"],b["variant"],a["profile"],a["initial_hash"],a["command_hash"],
             tuple(a["hashes"]),a["adapter"],a["godot"],a["display"],tuple(a["world_viewport"]),a["schema"])
        other=(a["variant"],b["variant"],b["profile"],b["initial_hash"],b["command_hash"],
               tuple(b["hashes"]),b["adapter"],b["godot"],b["display"],tuple(b["world_viewport"]),b["schema"])
        require(key==other, "pair sporting or environment divergence")
        if identity is None: identity=key
        require(key==identity, "repetition sporting or environment divergence")
        ordered=sorted((a,b),key=lambda r:r["start_uptime_ms"])
        for r in ordered:
            process=(r["pid"],r["process_start_ticks"])
            require(process not in seen and r["start_uptime_ms"]>=previous_end, "reused process or overlapping/out-of-order windows")
            seen.add(process)
            previous_end=r["end_uptime_ms"]
        orders.append(ordered[0]["variant"])
        results.append({"reference":ma,"candidate":mb})
    require(all(x!=y for x,y in zip(orders,orders[1:])), "execution order must alternate")
    names=("elapsed_ms","fps_intervals","fps_window","p50_ms","p95_ms","p99_ms","max_ms",
           "steady_p50_ms","steady_p95_ms","steady_p99_ms","steady_max_ms",
           "first_draw_ms","tail_ms","peak_rss_kib","peak_hwm_kib","coverage_percent","draw_to_draw_coverage_percent")
    medians={side:{k:statistics.median(p[side][k] for p in results) for k in names} for side in ("reference","candidate")}
    changes={k:100*(medians["candidate"][k]/medians["reference"][k]-1)
             if medians["reference"][k]>0 else None for k in names}
    return {"status":"COMPARABLE_RECEIPTS","reference":identity[0],"candidate":identity[1],
            "profile":identity[2],"receipt_schema":identity[-1],"pairs":len(pairs),"hashes_per_run":640,"divergences":0,
            "medians":medians,"candidate_delta_percent":changes,"observations":results,
            "limitations":["Receipt consistency only; source/executable provenance, same physical host and idle approval require independent verification.",
                           "Schema 2/3 primary latency includes measured time to first draw after race activation; setup before activation is excluded. Steady metrics exclude first draw. FPS window includes all measured elapsed time; FPS intervals is draw-to-draw only. Neither measures GPU duration. Scopes overlap.",
                           "Schema 3 pipeline deltas are sampled engine monitor counts, not compile durations or proof of causation; updates may be delayed. Null delta indicates a counter decrease. Driver cache state is not attested.",
                           "RSS/HWM are sampled process memory; no independent VRAM or full-race evidence.",
                           "No automatic release or performance acceptance decision."]}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pair",nargs=2,action="append",required=True,metavar=("REFERENCE","CANDIDATE"))
    args=parser.parse_args()
    try:
        pairs=[]; receipts=[]
        for paths in args.pair:
            a,ha=read_report(paths[0]); b,hb=read_report(paths[1])
            pairs.append((a,b)); receipts.append([ha,hb])
        result=compare(pairs,official_prefix())
        result["receipt_sha256"]=receipts
        print(json.dumps(result,ensure_ascii=False,indent=2,allow_nan=False))
        return 0
    except (OSError,ValueError,TypeError,KeyError,OverflowError) as exc:
        print(json.dumps({"status":"BLOCKED","reason":str(exc)},ensure_ascii=False),file=sys.stderr)
        return 2

if __name__=="__main__":
    sys.exit(main())
