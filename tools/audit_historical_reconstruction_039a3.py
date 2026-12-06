"""39A.3: conservative leaf-pruned cycle candidates from historical raceways.

A degree-two connected component of the remaining 2-core is a candidate,
not an official layout. Never add edges, select among branching cores,
or turn OSM tags into surveyed road widths. All coordinates stay in memory.
"""
from collections import defaultdict, deque
import json
import math
from audit_metric_recovery_039a import require, screen

MIRROR="https://overpass.private.coffee/api/interpreter"
TRANSIENT={502,503,504}
MAX_EDGES=100000

def fallback_allowed(report):
    # Respect quota and authorization errors; no mirror on 429, 403,
    # malformed response, absent credential, or historical date exclusion.
    return (report.get("provider")=="overpass"
            and report.get("status")=="unavailable_or_invalid"
            and report.get("error_type")=="HTTPError"
            and report.get("http_status") in TRANSIENT)

def reconstruct(doc,row,private_loops=None):
    require(isinstance(doc,dict) and doc.get("type")=="FeatureCollection","invalid collection")
    fs=doc.get("features")
    require(isinstance(fs,list) and len(fs)<=10000,"invalid features")
    g=defaultdict(set)
    seen=set()
    ids=set()
    duplicates=0
    collapsed=0
    for f in fs:
        require(isinstance(f,dict),"invalid feature")
        props=f.get("properties") or {}
        geom=f.get("geometry") or {}
        require(isinstance(props,dict) and isinstance(geom,dict),"invalid feature fields")
        if props.get("highway")!="raceway" or geom.get("type")!="LineString":
            continue
        ident=props.get("@osmId")
        require(isinstance(ident,str) and ident not in ids,"invalid way identity")
        ids.add(ident)
        raw=geom.get("coordinates")
        require(isinstance(raw,list) and 2<=len(raw)<=100000,"invalid linestring")
        pts=[]
        for p in raw:
            require(isinstance(p,list) and len(p)==2 and all(type(v) in (int,float) and math.isfinite(v) for v in p)
                    and -180<=p[0]<=180 and -90<=p[1]<=90,"invalid coordinate")
            pts.append(tuple(p))
        for a,b in zip(pts,pts[1:]):
            if a==b:
                collapsed+=1
                continue
            edge=tuple(sorted((a,b)))
            if edge in seen:
                duplicates+=1
                continue
            seen.add(edge)
            require(len(seen)<=MAX_EDGES,"edge budget")
            g[a].add(b)
            g[b].add(a)
    out={"status":"core_inventory_only","original_edges":len(seen),"duplicate_edges":duplicates,
         "collapsed_edges":collapsed,"pruned_edges":0,"core_edges":len(seen),
         "unresolved_core_components":0,"closed_candidates":[],"screened_candidates":0,
         "width_status":"unknown","historical_layout_verified":False,"elevation_verified":False,
         "metric_reference_added":False,"sporting_ready":False,"motion_authorized":False}
    # A simple graph would hide edge multiplicity. Do not certify cycles
    # in a response containing repeated or degenerate source edges.
    if duplicates or collapsed:
        out["status"]="ambiguous_source_edges"
        return out
    queue=deque(sorted(v for v in g if len(g[v])<2))
    removed=0
    while queue:
        v=queue.popleft()
        if v not in g or len(g[v])>=2:
            continue
        for n in list(g[v]):
            g[n].remove(v)
            removed+=1
            if len(g[n])<2:
                queue.append(n)
        del g[v]
    out["pruned_edges"]=removed
    out["core_edges"]=sum(map(len,g.values()))//2
    require(out["core_edges"]+removed==len(seen),"edge accounting")
    remaining=set(g)
    while remaining:
        start=min(remaining)
        stack=[start]
        comp={start}
        remaining.remove(start)
        while stack:
            v=stack.pop()
            for n in g[v]:
                if n in remaining:
                    remaining.remove(n)
                    comp.add(n)
                    stack.append(n)
        if len(comp)<3 or any(len(g[v])!=2 for v in comp):
            out["unresolved_core_components"]+=1
            continue
        prev=start
        cur=min(g[start])
        loop=[start,cur]
        while cur!=start and len(loop)<=len(comp)+1:
            nxt=next(iter(g[cur]-{prev}))
            require(tuple(sorted((cur,nxt))) in seen,"invented edge")
            loop.append(nxt)
            prev,cur=cur,nxt
        require(cur==start and len(loop)==len(comp)+1,"invalid cycle")
        result=screen(json.dumps({"type":"LineString","coordinates":loop}).encode(),row)
        result.pop("sha256",None)
        result.pop("bytes",None)
        out["closed_candidates"].append(result)
        if result["status"]=="geographic_candidate_unverified":
            out["screened_candidates"]+=1
            if private_loops is not None:
                private_loops.append(loop)
    return out

def self_test():
    row={"code":"TEST","lon":0,"lat":0,"declared_m":444.78032}
    a,b,c,d=[0,0],[.001,0],[.001,.001],[0,.001]
    x,y=[-.001,0],[-.002,0]
    def f(i,p):
        return {"type":"Feature","properties":{"@osmId":"way/"+str(i),"highway":"raceway"},
                "geometry":{"type":"LineString","coordinates":p}}
    def run(fs,loops=None):
        return reconstruct({"type":"FeatureCollection","features":fs},row,loops)
    ring=[f(1,[a,b,c]),f(2,[c,d,a])]
    spur=ring+[f(3,[a,x,y])]
    plain=run(ring)
    loops=[]
    branch=run(spur,loops)
    ambiguous=run(ring+[f(3,[a,c])])
    second=[f(4,[x,[-.002,0],[-.002,.001],[-.001,.001],x])]
    two=run(ring+second)
    connected=run(ring+second+[f(5,[a,x])])
    base={"provider":"overpass","status":"unavailable_or_invalid","error_type":"HTTPError","http_status":502}
    checks=[
        plain["screened_candidates"]==1 and plain["pruned_edges"]==0,
        branch["screened_candidates"]==1 and branch["pruned_edges"]==2 and branch["core_edges"]==4,
        len(loops)==1 and loops[0][0]==loops[0][-1] and len(loops[0])==5,
        run(list(reversed(spur)))==branch,
        run([f(1,[c,b,a]),f(2,[a,d,c]),f(3,[y,x,a])])==branch,
        run([f(1,[a,b,c,d])])["core_edges"]==0,
        ambiguous["unresolved_core_components"]==1 and not ambiguous["closed_candidates"],
        two["screened_candidates"]==2,
        connected["unresolved_core_components"]==1 and not connected["closed_candidates"],
        run(ring+[f(3,[a,b])])["status"]=="ambiguous_source_edges",
        run(ring+[f(3,[a,a])])["status"]=="ambiguous_source_edges",
        branch["original_edges"]==branch["pruned_edges"]+branch["core_edges"],
        all(branch[k] is False for k in ("metric_reference_added","sporting_ready","motion_authorized","historical_layout_verified","elevation_verified")),
        fallback_allowed(base),
        all(fallback_allowed({**base,"http_status":v}) for v in (503,504)),
        all(not fallback_allowed({**base,"http_status":v}) for v in (400,401,403,404,429,500)),
        not fallback_allowed({**base,"error_type":"ValueError"}),
        not fallback_allowed({**base,"provider":"overpass_mirror"}),
    ]
    require(all(checks),"39A.3 self-test failure "+str([i for i,v in enumerate(checks) if not v]))
    return len(checks)
