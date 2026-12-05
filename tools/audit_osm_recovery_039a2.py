"""39A.2: current ohsome GeoParquet and historical Overpass, no admission.

Both services use OSM; agreement between them is NOT independent evidence.
No credential is needed for Overpass; never forward credentials on redirects.
Only derived statistics are emitted, never raw OSM coordinates or secrets.
"""
import argparse
from datetime import datetime, timezone
import hashlib
from io import BytesIO
import json
import math
import os
from pathlib import Path
import struct
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import Request, build_opener, HTTPRedirectHandler

from audit_metric_recovery_039a import require, screen, coordinates, fetch, distance
from audit_osm_historical_039a import inventory, self_test as prior_self_test
from audit_historical_reconstruction_039a3 import MIRROR, fallback_allowed, reconstruct, self_test as reconstruction_self_test

OHSOME="https://api.heigit.org/ohsome-api/v2/extraction/features.parquet"
OVERPASS="https://overpass-api.de/api/interpreter"
CODES=["MON","EUR","SIN","KOR","IND"]
ATTIC_START="2012-09-12T06:55:00Z"
MAX_BYTES=8_000_000
PINNED={
    "MON":"9a44a0755e7e6fdc41b3f27456160c8a7d799c42fa58e545fa93196af9a47e9d",
    "EUR":"16da77373891afb1300b38f5049d37e688e840a6af0003c42f30fc2ccb2e74a9",
    "SIN":"9a1af02cbb250cb17d75f63ac317368637b8f90ec8abeb55f900600088dd5ee6",
    "KOR":"d90b3b762e28914dd5500b7014f27eb9790e248a21b888e94051f69539890b64",
    "IND":"db15563cef5f11fda398543a851d11175870f95bd9d00277b1e3650473b5f586",
}

class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self,req,fp,code,msg,headers,newurl):
        raise ValueError("redirect refused")

def request(url,body,headers):
    require(url in (OHSOME,OVERPASS,MIRROR),"endpoint not allowlisted")
    req=Request(url,data=body,headers={"User-Agent":"APEX-Simulation-39A/1.2",**headers})
    with build_opener(NoRedirect()).open(req,timeout=40) as resp:
        require(resp.geturl()==url,"unexpected endpoint")
        raw=resp.read(MAX_BYTES+1)
        require(0<len(raw)<=MAX_BYTES,"response size outside bounds")
        return raw

def ohsome_params(row):
    return {"aoi":row["bbox"],"filter":"highway=raceway and type:way and geometry:line",
            "time":row["date"]+"T23:59:59Z","clip":False}

def overpass_query(row):
    stamp=row["date"]+"T23:59:59Z"
    if stamp<ATTIC_START:
        return None
    west,south,east,north=row["bbox"]
    return f'[out:json][timeout:25][date:"{stamp}"];way["highway"="raceway"]({south},{west},{north},{east});out meta geom;'

def wkb_line(raw):
    require(isinstance(raw,bytes) and len(raw)>=9 and raw[0] in (0,1),"invalid WKB")
    endian="<" if raw[0]==1 else ">"
    typ,n=struct.unpack_from(endian+"II",raw,1)
    require(typ==2 and 2<=n<=100000 and len(raw)==9+16*n,"not bounded 2D LineString WKB")
    return [list(p) for p in struct.iter_unpack(endian+"dd",raw[9:])]

def parquet_features(rows, row):
    features=[]
    stamp=datetime.fromisoformat(row["date"]+"T23:59:59+00:00")
    for item in rows:
        require(item["osm_type"]=="way" and type(item["osm_id"]) is int and item["osm_id"]>0,"invalid OSM way")
        require(item["clipped"] is False,"clipped geometry")
        require(item["geom_type"]=="LineString","unexpected geometry type")
        start,end=item["edit_timestamp"],item["valid_to_timestamp"]
        require(isinstance(start,datetime) and isinstance(end,datetime) and start.tzinfo is not None and end.tzinfo is not None and start<=stamp<end,"historical validity mismatch")
        tags=dict(item["tags"] or [])
        require(tags.get("highway")=="raceway","filter mismatch")
        features.append({"type":"Feature","properties":{"@osmId":"way/"+str(item["osm_id"]),**tags},
                         "geometry":{"type":"LineString","coordinates":wkb_line(item["geom"])}})
    return {"type":"FeatureCollection","features":features}

def decode_parquet(raw,row):
    import pyarrow.parquet as pq
    columns=["osm_type","osm_id","clipped","geom_type","geom","tags","edit_timestamp","valid_to_timestamp"]
    pf=pq.ParquetFile(BytesIO(raw))
    require(pf.metadata.num_rows<=10000,"row budget exceeded")
    require(all(c in pf.schema_arrow.names for c in columns),"unexpected parquet schema")
    require(sum(pf.metadata.row_group(i).total_byte_size for i in range(pf.num_row_groups))<=64_000_000,"expanded parquet budget")
    return parquet_features(pf.read(columns=columns).to_pylist(),row)

def overpass_features(doc,row):
    require(isinstance(doc,dict) and not doc.get("remark"),"partial or failed Overpass response")
    items=doc.get("elements")
    require(isinstance(items,list) and len(items)<=10000,"invalid elements")
    nodes={}
    coords={}
    features=[]
    stamp=row["date"]+"T23:59:59Z"
    for item in items:
        require(item.get("type")=="way" and type(item.get("id")) is int and item["id"]>0,"invalid way identity")
        require(isinstance(item.get("timestamp"),str) and item["timestamp"]<=stamp,"way version after requested time")
        tags=item.get("tags",{})
        require(tags.get("highway")=="raceway","filter mismatch")
        ids,geom=item.get("nodes"),item.get("geometry")
        require(isinstance(ids,list) and isinstance(geom,list) and 2<=len(ids)==len(geom)<=100000,"node/geometry mismatch")
        points=[]
        for n,g in zip(ids,geom):
            require(type(n) is int and n>0 and isinstance(g,dict),"invalid node")
            p=(g.get("lon"),g.get("lat"))
            require(all(type(v) in (float,int) and math.isfinite(v) for v in p) and -180<=p[0]<=180 and -90<=p[1]<=90,"invalid coordinate")
            require(n not in nodes or nodes[n]==p,"inconsistent node coordinate")
            require(p not in coords or coords[p]==n,"coincident distinct nodes: topology ambiguous")
            nodes[n]=p
            coords[p]=n
            points.append(list(p))
        features.append({"type":"Feature","properties":{"@osmId":"way/"+str(item["id"]),**tags},
                         "geometry":{"type":"LineString","coordinates":points}})
    return {"type":"FeatureCollection","features":features}

def resample(points,n=128):
    lens=[distance(a,b) for a,b in zip(points,points[1:])]
    require(all(v>0 for v in lens),"collapsed segments")
    length=math.fsum(lens)
    out=[]
    j=0
    s=0.0
    for i in range(n):
        target=length*i/n
        while j<len(lens)-1 and s+lens[j]<target:
            s+=lens[j]
            j+=1
        u=(target-s)/lens[j]
        out.append(tuple(points[j][k]+u*(points[j+1][k]-points[j][k]) for k in (0,1)))
    return out

def compare(a,b):
    # Fixed georeferenced coordinates; no translation, scaling or rotation.
    # Cyclic sample phase and direction are hypotheses, not timing evidence.
    x,y=resample(a),resample(b)
    best=None
    for direction in (1,-1):
        for shift in range(len(y)):
            ds=[distance(p,y[(shift+direction*i)%len(y)]) for i,p in enumerate(x)]
            rms=math.sqrt(math.fsum(v*v for v in ds)/len(ds))
            score=(rms,max(ds),direction,shift)
            if best is None or score<best:
                best=score
    return {"sampled_rms_m":best[0],"sampled_max_m":best[1],"direction_hypothesis":best[2],"phase_samples":best[3],
            "samples":128,"independent_provenance_verified":False,"historical_layout_verified":False}

def self_test():
    row={"code":"TEST","date":"2012-10-01","bbox":[-1,-1,1,1],"lon":0,"lat":0,"declared_m":444.78032}
    pts=[[0,0],[.001,0],[.001,.001],[0,.001],[0,0]]
    def wkb(endian):
        return bytes([1 if endian=="<" else 0])+struct.pack(endian+"II",2,len(pts))+b"".join(struct.pack(endian+"dd",*p) for p in pts)
    item={"osm_type":"way","osm_id":1,"clipped":False,"geom_type":"LineString","geom":wkb("<"),
          "tags":[("highway","raceway"),("width","12")],
          "edit_timestamp":datetime(2012,9,1,tzinfo=timezone.utc),
          "valid_to_timestamp":datetime(2013,1,1,tzinfo=timezone.utc)}
    way={"type":"way","id":1,"timestamp":"2012-09-30T00:00:00Z","tags":{"highway":"raceway"},
         "nodes":[1,2,3,4,1],"geometry":[{"lon":x,"lat":y} for x,y in pts]}
    q=overpass_features({"elements":[way]},row)
    a=inventory(q,row)
    checks=[
        wkb_line(wkb("<"))==pts,
        wkb_line(wkb(">"))==pts,
        inventory(parquet_features([item],row),row)["screened_candidates"]==1,
        a["screened_candidates"]==1,
        not a["metric_reference_added"],
        overpass_query({**row,"date":"2012-05-27"}) is None,
        '[date:"2012-10-01T23:59:59Z"]' in overpass_query(row),
        ohsome_params(row)["clip"] is False and ohsome_params(row)["aoi"]==row["bbox"],
        compare(pts,pts)["sampled_rms_m"]<1e-8,
        compare(pts,list(reversed(pts)))["sampled_rms_m"]<1e-8,
        compare(pts,[[x+.001,y] for x,y in pts])["sampled_rms_m"]>50,
        not compare(pts,pts)["independent_provenance_verified"],
    ]
    invalid=[
        lambda:wkb_line(wkb("<")[:-1]),
        lambda:parquet_features([{**item,"clipped":True}],row),
        lambda:parquet_features([{**item,"valid_to_timestamp":item["edit_timestamp"]}],row),
        lambda:overpass_features({"elements":[way],"remark":"timeout"},row),
        lambda:overpass_features({"elements":[{**way,"nodes":[1,2,3,4,5]}]},row),
        lambda:overpass_features({"elements":[{**way,"timestamp":"2013-01-01T00:00:00Z"}]},row),
        lambda:overpass_features({"elements":[{**way,"nodes":[1,2]}]},row),
        lambda:NoRedirect().redirect_request(None,None,302,"",{},OHSOME),
    ]
    for fn in invalid:
        try:
            fn()
        except ValueError:
            checks.append(True)
        else:
            checks.append(False)
    require(all(checks),"39A.2 self-test failure "+str([i for i,v in enumerate(checks) if not v]))
    return len(checks)

def candidate_file(row, prior):
    prefix=prior["source"]+"/raw/commit/"+prior["commit"]+"/"
    raw=fetch(prefix+next(x["path"] for x in prior["tracks"] if x["code"]==row["code"]))
    require(hashlib.sha256(raw).hexdigest()==PINNED[row["code"]],"pinned historic candidate changed")
    report=screen(raw,row)
    return report, coordinates(json.loads(raw)) if report["status"]=="geographic_candidate_unverified" else None

def error_status(e):
    # No response bodies, request headers, credential text or exception URLs in reports.
    return {"status":"unavailable_or_invalid","error_type":type(e).__name__,
            **({"http_status":e.code} if isinstance(e,HTTPError) else {})}

def attempt(row,provider,key,trace):
    require(provider in ("ohsome_v2","overpass","overpass_mirror"),"unknown provider")
    out={"provider":provider,"metric_reference_added":False,"sporting_ready":False,"motion_authorized":False}
    try:
        if provider=="ohsome_v2":
            if not key:
                return {**out,"status":"credential_not_configured"}
            params=ohsome_params(row)
            raw=request(OHSOME,json.dumps(params).encode(),{"Authorization":key,"Content-Type":"application/json"})
            doc=decode_parquet(raw,row)
        else:
            params=overpass_query(row)
            if params is None:
                return {**out,"status":"before_attic_history"}
            raw=request(MIRROR if provider=="overpass_mirror" else OVERPASS,urlencode({"data":params}).encode(),{"Content-Type":"application/x-www-form-urlencoded"})
            doc=overpass_features(json.loads(raw),row)
        out.update(response_sha256=hashlib.sha256(raw).hexdigest(),response_bytes=len(raw),query=params)
        loops=[]
        out.update(inventory(doc,row,loops))
        out["comparisons"]=[compare(trace,p) for p in loops] if trace else []
        out["comparison_basis"]="pinned traced file vs OSM; provenance independence unverified"
        core_loops=[]
        out["reconstruction"]=reconstruct(doc,row,core_loops)
        out["reconstruction"]["comparisons"]=[compare(trace,p) for p in core_loops] if trace else []
    except Exception as e:
        out.update(error_status(e))
    return out

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--queries",type=Path,required=True)
    p.add_argument("--candidates",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--self-test-only",action="store_true")
    a=p.parse_args()
    m=json.loads(a.queries.read_text())
    prior=json.loads(a.candidates.read_text())
    require(m["endpoint_v2"]==OHSOME and m["overpass_endpoint"]==OVERPASS and m["overpass_mirror_endpoint"]==MIRROR and [x["code"] for x in m["tracks"]]==CODES,"manifest mismatch")
    require(m["metric_reference_added"] is False and prior["commit"]=="4c4a5611412331c0f1ca8cda4f804a588ad9b211","source mismatch")
    tests=self_test()
    old_tests=prior_self_test()
    reconstruction_tests=reconstruction_self_test()
    rows=[]
    if not a.self_test_only:
        for row in m["tracks"]:
            out={"code":row["code"],"date":row["date"]}
            trace=None
            try:
                out["pinned_trace"],trace=candidate_file(row,prior)
            except Exception as e:
                out["pinned_trace"]=error_status(e)
            key=os.environ.get("OHSOME_API_KEY","").strip()
            out["providers"]=[attempt(row,p,key,trace) for p in ("ohsome_v2","overpass")]
            if fallback_allowed(out["providers"][-1]):
                out["providers"].append(attempt(row,"overpass_mirror","",trace))
            rows.append(out)
    report={"self_tests":tests,"prior_self_tests":old_tests,"reconstruction_self_tests":reconstruction_tests,"tracks":rows,
            "self_test_only":a.self_test_only,"metric_reference_added":False,"stage39a_status":"BLOCKED",
            "sporting_ready":False,"motion_authorized":False}
    a.output.write_text(json.dumps(report,indent=2,allow_nan=False)+"\n")
    print("METRIC_OSM_RECOVERY_039A2_REPORT",json.dumps(report,allow_nan=False))
    print("METRIC_OSM_RECOVERY_039A2_AUDIT_PASS")
    print("METRIC_HISTORICAL_RECONSTRUCTION_039A3_AUDIT_PASS")
if __name__=="__main__":
    main()
