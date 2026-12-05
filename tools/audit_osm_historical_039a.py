"""39A.1 historical OSM discovery, no surveyed data or sporting promotion.
Use exact coordinate adjacency only. Even a unique closed component is
a candidate, not proof of OSM node identity, race configuration or grade.
No inferred links, resampling, widths, or raw geometry redistribution.
"""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
import math
from pathlib import Path
from urllib.parse import urlencode, urlparse
from urllib.request import Request, urlopen
from audit_metric_recovery_039a import screen, require

ENDPOINT="https://api.ohsome.org/v1/elements/geometry"
CODES=["MON","EUR","SIN","KOR","IND"]
MAX_BYTES=8_000_000
MAX_EDGES=100_000

def inventory(doc, row, private_loops=None):
    require(isinstance(doc,dict) and doc.get("type")=="FeatureCollection","invalid collection")
    features=doc.get("features")
    require(isinstance(features,list) and len(features)<=10000,"invalid feature count")
    graph=defaultdict(set)
    edges=set()
    widths=Counter()
    excluded=Counter()
    duplicates=0
    ids=set()
    for f in features:
        require(isinstance(f,dict),"invalid feature")
        p=f.get("properties") or {}
        require(isinstance(p,dict),"invalid properties")
        g=f.get("geometry") or {}
        require(isinstance(g,dict),"invalid geometry")
        if g.get("type")!="LineString":
            excluded["non_linestring"]+=1
            continue
        if p.get("highway")!="raceway":
            excluded["not_tagged_raceway"]+=1
            continue
        ident=p.get("@osmId")
        require(isinstance(ident,str) and ident not in ids,"missing or duplicate OSM identity")
        ids.add(ident)
        widths["width_tag_present" if "width" in p else "width_tag_absent"]+=1
        raw=g.get("coordinates")
        require(isinstance(raw,list) and 2<=len(raw)<=100000,"invalid linestring")
        points=[]
        for a in raw:
            require(isinstance(a,list) and len(a)==2 and all(type(x) in (int,float) and math.isfinite(x) for x in a) and -180<=a[0]<=180 and -90<=a[1]<=90,"invalid coordinate")
            points.append(tuple(a))
        for a,b in zip(points,points[1:]):
            if a==b:
                excluded["collapsed_segment"]+=1
                continue
            key=tuple(sorted((a,b)))
            if key in edges:
                duplicates+=1
                continue
            edges.add(key)
            require(len(edges)<=MAX_EDGES,"edge budget exceeded")
            graph[a].add(b)
            graph[b].add(a)
    remaining=set(graph)
    components=[]
    while remaining:
        start=min(remaining)
        queue=[start]
        seen={start}
        remaining.remove(start)
        while queue:
            u=queue.pop()
            for v in graph[u]:
                if v in remaining:
                    remaining.remove(v)
                    seen.add(v)
                    queue.append(v)
        components.append(seen)
    candidates=[]
    branching=0
    open_components=0
    for comp in components:
        if any(len(graph[v])>2 for v in comp):
            branching+=1
            continue
        if len(comp)<3 or any(len(graph[v])!=2 for v in comp):
            open_components+=1
            continue
        start=min(comp)
        prev=start
        cur=min(graph[start])
        loop=[start,cur]
        while cur!=start and len(loop)<=len(comp)+1:
            nxt=next(iter(graph[cur]-{prev}))
            loop.append(nxt)
            prev,cur=cur,nxt
        require(cur==start and len(loop)==len(comp)+1,"cycle reconstruction mismatch")
        raw=json.dumps({"type":"LineString","coordinates":loop},separators=(",",":")).encode()
        result=screen(raw,row)
        result.pop("sha256",None)
        result.pop("bytes",None)
        candidates.append(result)
        if private_loops is not None and result['status']=='geographic_candidate_unverified':
            private_loops.append(loop)
    return {"features":len(features),"raceway_ways":len(ids),"unique_edges":len(edges),
            "duplicate_edges":duplicates,"excluded":dict(excluded),"width_tag_inventory":dict(widths),
            "components":len(components),"branching_components":branching,"open_components":open_components,
            "closed_candidates":candidates,"screened_candidates":sum(c["status"]=="geographic_candidate_unverified" for c in candidates),
            "status":"candidate_inventory_only","metric_reference_added":False,"historical_layout_verified":False,
            "width_status":"unknown","elevation_verified":False,"sporting_ready":False,"motion_authorized":False}

def self_test():
    row={"code":"TEST","lon":0,"lat":0,"declared_m":444.78032}
    a,b,c,d=[0,0],[.001,0],[.001,.001],[0,.001]
    def feature(i,coords,tags=None):
        return {"type":"Feature","geometry":{"type":"LineString","coordinates":coords},
                "properties":{"@osmId":"way/"+str(i),"highway":"raceway",**(tags or {})}}
    def inv(fs):
        return inventory({"type":"FeatureCollection","features":fs},row)
    ring=[feature(1,[a,b,c],{"width":"12"}),feature(2,[c,d,a])]
    q=inv(ring)
    checks=[
        q["screened_candidates"]==1 and q["unique_edges"]==4,
        inv(list(reversed(ring)))==q,
        inv([feature(1,[c,b,a],{"width":"12"}),feature(2,[a,d,c])])==q,
        inv(ring[:1])["open_components"]==1,
        inv(ring+[feature(3,[a,[-.001,0]])])["branching_components"]==1,
        inv(ring+[feature(3,[a,b])])["duplicate_edges"]==1,
        q["width_tag_inventory"]=={"width_tag_present":1,"width_tag_absent":1},
        q["width_status"]=="unknown" and not q["metric_reference_added"],
        not q["historical_layout_verified"] and not q["elevation_verified"],
        not q["sporting_ready"] and not q["motion_authorized"],
        inv([])["closed_candidates"]==[],
        inv([feature(1,[a,b],{"highway":"service"})])["raceway_ways"]==0,
        inv([feature(1,[a,a,b])])["excluded"]["collapsed_segment"]==1,
    ]
    for bad in ([feature(1,[a,b]),feature(1,[b,c])],[feature(1,[a,[float("nan"),0]])]):
        try:
            inv(bad)
        except ValueError:
            checks.append(True)
        else:
            checks.append(False)
    require(all(checks),"OSM inventory self-test failed "+str([i for i,c in enumerate(checks) if not c]))
    return len(checks)

def query(row):
    params={"bboxes":",".join(map(str,row["bbox"])),"time":row["date"]+"T23:59:59Z",
            "filter":"highway=raceway and type:way","properties":"tags,metadata","clipGeometry":"false"}
    body=urlencode(params).encode()
    req=Request(ENDPOINT,data=body,headers={"User-Agent":"APEX-Simulation-39A/1.1","Content-Type":"application/x-www-form-urlencoded"})
    with urlopen(req,timeout=35) as resp:
        u=urlparse(resp.geturl())
        require(u.scheme=="https" and u.hostname=="api.ohsome.org","unexpected redirect")
        raw=resp.read(MAX_BYTES+1)
        require(0<len(raw)<=MAX_BYTES,"response size")
    return raw,params

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--queries",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    a=p.parse_args()
    m=json.loads(a.queries.read_text())
    require(m["endpoint"]==ENDPOINT and [x["code"] for x in m["tracks"]]==CODES and m["metric_reference_added"] is False,"manifest mismatch")
    checks=self_test()
    results=[]
    for row in m["tracks"]:
        out={"code":row["code"],"date":row["date"],"bbox":row["bbox"]}
        try:
            raw,params=query(row)
            out.update(response_sha256=hashlib.sha256(raw).hexdigest(),response_bytes=len(raw),query=params)
            doc=json.loads(raw)
            require(isinstance(doc,dict),"invalid response")
            out["api_version"]=doc.get("apiVersion")
            out.update(inventory(doc,row))
        except Exception as e:
            out.update(status="unavailable_or_invalid",error=type(e).__name__+": "+str(e)[:300])
        out.update(metric_reference_added=False,sporting_ready=False,motion_authorized=False)
        results.append(out)
    report={"endpoint":ENDPOINT,"license":m["license"],"self_tests":checks,"tracks":results,
            "responses":sum("response_sha256" in t for t in results),
            "screened_candidates":sum(t.get("screened_candidates",0) for t in results),
            "metric_reference_added":False,"stage39a_status":"BLOCKED","sporting_ready":False,"motion_authorized":False}
    a.output.write_text(json.dumps(report,indent=2,allow_nan=False)+"\n")
    print("METRIC_OSM_HISTORICAL_039A_REPORT",json.dumps(report,allow_nan=False))
    print("METRIC_OSM_HISTORICAL_039A_AUDIT_PASS")
if __name__=="__main__":
    main()
