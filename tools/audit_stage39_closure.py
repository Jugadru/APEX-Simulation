"""Stage39 closure ledger. A successful audit must NOT authorize stage40.

Consumes actual current-job native reports, not a previously saved PASS.
An audit error fails CI. A consistent BLOCKED ledger is a research result,
not sporting approval. This version intentionally has no unlock path.
"""
import argparse
from collections import Counter
from copy import deepcopy
import hashlib
import json
import math
import os
from pathlib import Path
import re

CALENDAR = "AUS MAL CHN BHR ESP MON CAN EUR GBR GER HUN BEL ITA SIN JPN KOR IND UAE USA BRA".split()
MISSING = {"MON", "EUR", "SIN", "KOR", "IND"}
FLAGS = {
    "schematic_runtime_pose": "runtime_metric_pose_verified",
    "uncalibrated_lane_units": "runtime_lane_metric_calibrated",
    "unverified_asset_footprints": "asset_footprints_verified",
    "unverified_elevation_topology": "elevation_topology_verified",
    "unverified_historical_layout": "historical_layout_verified",
    "unverified_timing_line": "timing_line_verified",
    "unverified_direction": "direction_verified",
    "unverified_local_widths": "local_widths_verified",
}
COMMON = set(FLAGS) | {"no_closed_loop_metric_actuation"}
REQUIRED = {
    "schematic_runtime_pose": "independent world-pose correspondence and uncertainty bounds",
    "uncalibrated_lane_units": "independent signed lateral calibration with uncertainty",
    "unverified_asset_footprints": "measured asset dimensions and dynamic occupied envelope",
    "unverified_elevation_topology": "verified elevation and grade separation over occupied branches",
    "unverified_historical_layout": "independent evidence for the actual 2012 layout",
    "unverified_timing_line": "verified timing-line origin and station correspondence",
    "unverified_direction": "verified racing direction in registered source coordinates",
    "unverified_local_widths": "independent local road-edge measurements and uncertainty",
    "no_closed_loop_metric_actuation": "isolated closed-loop controller and full sporting acceptance",
    "registration_is_hypothesis_only": "independent spatial registration anchors and residual bounds",
    "missing_metric_reference": "licensed provenance-pinned metric geometry and width inputs",
}

def require(condition, message):
    if not condition:
        raise ValueError(message)

def exact_int(value, expected, label):
    require(type(value) is int and value == expected, label)

def closed(report, label):
    for key in ("sporting_ready", "motion_authorized"):
        require(report[key] is False, label + ":" + key)

def read_report(path, marker):
    raw = path.read_bytes()
    rows = [line[len(marker)+1:] for line in raw.decode("utf-8").splitlines()
            if line.startswith(marker + " ")]
    require(len(rows) == 1, "missing or duplicate " + marker)
    return json.loads(rows[0]), hashlib.sha256(raw).hexdigest()

def audit(gate, shadow, calendar, missing):
    require(calendar == CALENDAR and set(missing) == MISSING and len(missing) == 5,
            "calendar/source gaps changed")
    closed(gate, "gate")
    closed(shadow, "shadow")
    for k, n in (("count", 20), ("blocked", 20), ("reference_count", 15)):
        exact_int(gate[k], n, "gate " + k)
    for k, n in (("checks", 122), ("failures", 0), ("snapshots", 60), ("ticks_both_engines", 5200)):
        exact_int(shadow[k], n, "shadow " + k)
    require([t["code"] for t in gate["tracks"]] == calendar, "gate calendar mismatch")
    require([t["code"] for t in shadow["tracks"]] == calendar, "shadow calendar mismatch")
    counts = Counter()
    ledger = []
    for t, sh in zip(gate["tracks"], shadow["tracks"]):
        code = t["code"]
        closed(t, code + " gate")
        closed(sh, code + " shadow")
        has_source = code not in MISSING
        require(t["status"] == "blocked" and t["has_metric_reference"] is has_source,
                code + ": source/gate status")
        blockers = COMMON | ({"registration_is_hypothesis_only"} if has_source else {"missing_metric_reference"})
        require(isinstance(t["blockers"], list) and len(t["blockers"]) == len(blockers)
                and set(t["blockers"]) == blockers, code + ": missing/duplicate/unknown blocker")
        for flag in FLAGS.values():
            require(t[flag] is False, code + ": unverified flag promoted " + flag)
        require(("registration" in t) == has_source, code + ": registration coverage")
        if has_source:
            require(t["registration"]["source_width_status"] == "satellite_estimate_unverified",
                    code + ": unsupported width promotion")
        require(sh["same_sporting_hash"] is True and
                re.fullmatch(r"[0-9a-f]{64}", sh["final_hash"]) is not None, code + ": hash evidence")
        exact_int(sh["samples"], 3, code + ": snapshots")
        exact_int(sh["ticks_per_engine"], 130, code + ": ticks")
        for k in ("eligible", "inactive", "missing", "static_cases", "static_vetoes"):
            require(type(sh[k]) is int and sh[k] >= 0, code + ": invalid " + k)
        require(sh["eligible"] > 0 and sh["eligible"] + sh["inactive"] == 72, code + ": roster")
        require(sh["missing"] == (0 if has_source else sh["eligible"]), code + ": missing rows")
        require(sh["static_cases"] == (8*sh["eligible"] if has_source else 0)
                and sh["static_vetoes"] <= sh["static_cases"], code + ": evaluations")
        threshold = t["runtime_longitudinal_threshold_progress_m"]
        require(type(threshold) in (int, float) and math.isfinite(threshold) and threshold > 0,
                code + ": invalid threshold diagnostic")
        counts.update(blockers)
        ledger.append({"code":code, "status":"BLOCKED", "blockers":sorted(blockers),
                       "metric_reference_available":has_source,
                       "passive_hash_equal":True,
                       "static_cases":sh["static_cases"], "static_vetoes":sh["static_vetoes"],
                       "missing_observations":sh["missing"],
                       "legacy_threshold_progress_m":threshold})
    for k in ("eligible", "inactive", "missing", "static_cases", "static_vetoes"):
        exact_int(shadow[k], sum(t[k] for t in shadow["tracks"]), "aggregate " + k)
    require(shadow["eligible"] + shadow["inactive"] == 1440, "aggregate roster")
    require(set(counts) == set(REQUIRED) and sum(counts.values()) == 200, "blocker accounting")
    return {"schema":1, "audit_valid":True, "research_validation":"PASS",
            "stage39_sporting_status":"BLOCKED", "stage40_authorized":False,
            "sporting_ready":False, "motion_authorized":False, "blocked_circuits":20,
            "blocker_instances":sum(counts.values()), "blocker_categories":len(counts),
            "requirements":[{"id":k,"blocked_circuits":counts[k],"required_evidence":REQUIRED[k]}
                            for k in sorted(counts)], "tracks":ledger}

def negative_controls(gate, shadow, calendar, missing):
    # Run against the same native report that is being audited.
    # Each mutation must fail; never accept a missing/forged success.
    mutations = [
        lambda g,s: g.update(sporting_ready=True),
        lambda g,s: g["tracks"][0]["blockers"].pop(),
        lambda g,s: g["tracks"][0]["blockers"].append(g["tracks"][0]["blockers"][0]),
        lambda g,s: g["tracks"][0].update(local_widths_verified=True),
        lambda g,s: g["tracks"][0]["registration"].update(source_width_status="surveyed"),
        lambda g,s: s["tracks"][0].update(same_sporting_hash=False),
        lambda g,s: s["tracks"][5].update(missing=0),
        lambda g,s: s["tracks"].pop(),
        lambda g,s: s.update(static_cases=s["static_cases"]+1),
        lambda g,s: g["tracks"][0].update(has_metric_reference=False),
        lambda g,s: s["tracks"][0].update(motion_authorized=True),
        lambda g,s: g["tracks"][0].update(runtime_metric_pose_verified=0),
    ]
    for index, mutate in enumerate(mutations):
        g, s = deepcopy(gate), deepcopy(shadow)
        mutate(g,s)
        try:
            audit(g,s,calendar,missing)
        except ValueError:
            continue
        raise ValueError(f"negative control {index} accepted")
    return len(mutations)

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--logs", type=Path, required=True)
    p.add_argument("--manifest", type=Path, required=True)
    p.add_argument("--season", type=Path, required=True)
    p.add_argument("--output", type=Path, required=True)
    a = p.parse_args()
    manifest = json.loads(a.manifest.read_text())
    calendar = [t["code"] for t in json.loads(a.season.read_text())["tracks"]]
    missing = manifest["missing"]
    require([t["code"] for t in manifest["tracks"]] == [c for c in calendar if c not in MISSING],
            "metric source manifest mismatch")
    gate, gh = read_report(a.logs/"base.log", "METRIC_SPORTING_GATE_REPORT")
    shadow, sh = read_report(a.logs/"metric-engine-shadow.log", "METRIC_ENGINE_SHADOW_REPORT")
    result = audit(gate, shadow, calendar, missing)
    result["negative_controls_passed"] = negative_controls(gate, shadow, calendar, missing)
    result["input_sha256"] = {"base.log":gh,"metric-engine-shadow.log":sh}
    result["ci_checkout_sha"] = os.environ.get("GITHUB_SHA","")
    result["ci_run_id"] = os.environ.get("GITHUB_RUN_ID","")
    a.output.write_text(json.dumps(result, indent=2, allow_nan=False)+"\n")
    print("METRIC_STAGE39_CLOSURE_SUMMARY",json.dumps({
        k:result[k] for k in ("audit_valid","research_validation","stage39_sporting_status",
                             "stage40_authorized","blocked_circuits","blocker_instances",
                             "blocker_categories","negative_controls_passed")}))
    print("METRIC_STAGE39_CLOSURE_AUDIT_PASS")

if __name__ == "__main__":
    main()
