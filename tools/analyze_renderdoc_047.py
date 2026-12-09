#!/usr/bin/env python3
"""Inspect one operator-supplied RenderDoc capture; never launch a game."""
from __future__ import annotations
import argparse
from collections import Counter
from pathlib import Path
import sys

from compare_strategy_native_047 import digest, read_report, require, official_prefix
from run_strategy_native_047 import sha256_file, write_json
from run_renderer_nvidia_047 import EXPECTED_TRACE, EXPECTED_FINAL

TARGETS=(1,21,66,285,446)
MAX_ACTIONS=200000
MAX_CAPTURE_BYTES=2*1024**3

def validate_inspection(receipt):
    require(receipt.get("schema")==2 and receipt.get("mode")=="renderdoc_inspection","inspection-only receipt required")
    require(receipt.get("fixture")=="fixed_tick_renderer_047" and receipt.get("ticks")==640 and receipt.get("frozen_tick")==640 and receipt.get("cars")==24 and receipt.get("models_after_playback")==24 and receipt.get("commands_consumed")==2,"fixture coverage")
    require(receipt.get("renderer")=="forward_plus" and "gtx 1650" in receipt.get("adapter","").lower() and receipt.get("world_viewport")==[1920,1080],"reference renderer")
    require(receipt.get("trace_sha256")==EXPECTED_TRACE and receipt.get("frozen_sporting_hash")==EXPECTED_FINAL,"physical reference mismatch")
    hashes=receipt.get("sporting_hashes",[])
    require(len(hashes)==640 and all(map(digest,hashes)) and hashes[:144]==official_prefix() and hashes[-1]==EXPECTED_FINAL,"sporting history")
    i=receipt.get("inspection",{})
    require(type(i.get("snapshot")) is int and i["snapshot"] in TARGETS and digest(i.get("pose_sha256")) and i.get("trace_sha256")==EXPECTED_TRACE and i.get("hold_seconds")==25.0,"inspection identity")
    expected={"host_processing":False,"race_running":False,"same_session":True,"tick":640,"cursor":2,
              "root_size":[1920,1080],"world_size":[1920,1080],"world_visible":True,
              "game_visible":True,"render_mode":1,"model_count":24}
    require(i.get("state_before_hold")==expected and i.get("state_after_hold")==expected,
            "complete held-state evidence required")
    require(type(i.get("held_draws")) is int and i["held_draws"]>0 and
            type(i.get("hold_elapsed_us")) is int and i["hold_elapsed_us"]>=25_000_000,
            "complete held draw coverage required")
    rows=receipt.get("draw_rows",[])
    require(len(rows)==640 and all(len(row)==3 and row[0]==n+1 and all(type(x) is int and x>0 for x in row) for n,row in enumerate(rows)),"draw coverage")
    require(i.get("draw_calls_before_hold")==rows[i["snapshot"]-1][2],"snapshot draw identity")
    return i

def summarize_actions(roots, flags, name_of):
    """Pure traversal, also exercised with synthetic action trees in CI."""
    stack=[(a,()) for a in reversed(list(roots))]
    counts=Counter(); groups=Counter(); rows=[]
    while stack:
        a,parents=stack.pop()
        require(len(rows)<MAX_ACTIONS and len(parents)<128,"action tree bound")
        event=int(a.eventId)
        require(event>=0,"invalid action")
        # Duplicate numeric event IDs can be legitimate marker hierarchy.
        name=str(name_of(a))[:512]
        kinds=[k for k in ("Drawcall","Dispatch","Copy","Clear","Resolve","Present") if a.flags & getattr(flags,k)]
        if not kinds: kinds=["Other"]
        counts.update(kinds)
        if "Drawcall" in kinds:
            groups[" / ".join(parents) or "(root)"]+=1
        rows.append({"event_id":event,"name":name,"parents":list(parents),"kinds":kinds,
                     "indices_or_vertices":int(a.numIndices),"instances":int(a.numInstances)})
        children=list(a.children)
        stack.extend((child,(*parents,name)) for child in reversed(children))
    require(counts["Drawcall"]>0,"no draw actions")
    return {"action_count":len(rows),"counts":dict(counts),"draw_groups":dict(groups.most_common()),"actions":rows}

def inspect(path):
    import renderdoc as rd
    rd.InitialiseReplay(rd.GlobalEnvironment(),[])
    cap=None;controller=None
    try:
        cap=rd.OpenCaptureFile()
        result=cap.OpenFile(str(path),"",None)
        require(result==rd.ResultCode.Succeeded,"RenderDoc open failed: "+str(result))
        require(bool(cap.LocalReplaySupport()),"capture cannot replay locally")
        result,controller=cap.OpenCapture(rd.ReplayOptions(),None)
        require(result==rd.ResultCode.Succeeded and controller is not None,"RenderDoc replay failed: "+str(result))
        require(controller.GetAPIProperties().pipelineType==rd.GraphicsAPI.Vulkan,"Vulkan capture required")
        structured=controller.GetStructuredFile()
        return summarize_actions(controller.GetRootActions(),rd.ActionFlags,lambda a:a.GetName(structured))
    finally:
        if controller is not None: controller.Shutdown()
        if cap is not None: cap.Shutdown()
        rd.ShutdownReplay()

def execute(args):
    require(args.approve_local_replay,"explicit local replay approval required")
    path=args.capture.resolve()
    require(path.suffix.lower()==".rdc" and path.is_file() and 0<path.stat().st_size<=MAX_CAPTURE_BYTES,"invalid capture")
    require(not args.output.exists(),"unused report required")
    receipt,receipt_sha=read_report(args.receipt)
    inspection=validate_inspection(receipt)
    before=sha256_file(path)
    report=inspect(path)
    require(sha256_file(path)==before,"capture changed during replay")
    write_json(args.output,{"status":"VULKAN_ACTIONS_OBSERVED","capture_sha256":before,
                "capture_bytes":path.stat().st_size,"receipt_sha256":receipt_sha,"inspection":inspection,
                "association":"operator-selected capture during hold; not cryptographic linkage to snapshot",
                "limitations":["Subsequent held frame, not original stall or benchmark timing.",
                               "Draw actions are RenderDoc event counts, not necessarily Godot viewport draw counts.",
                               "No inferred redundancy, GPU duration, visual equivalence or optimization claim."],**report})
    return args.output

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--capture",type=Path,required=True)
    p.add_argument("--receipt",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--approve-local-replay",action="store_true")
    try:
        print(execute(p.parse_args()))
        return 0
    except (OSError,ValueError,TypeError,KeyError,AttributeError,RuntimeError,ImportError) as exc:
        print("BLOCKED:",str(exc),file=sys.stderr)
        return 2

if __name__=="__main__":
    sys.exit(main())
