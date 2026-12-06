"""39A: fetch and screen historical geographical candidates, NOT a survey.
External acquisition never changes the canonical metric manifest. No raw
third-party geometry is distributed. All results remain blocked pending
license, independent historical layout, local width and elevation evidence.
"""
import argparse
import hashlib
import json
import math
import re
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.parse import urlparse

CODES = ["MON", "EUR", "SIN", "KOR", "IND"]
HOST = "git.novox.be"
SOURCE = "https://git.novox.be/jschoubben/f1-circuits"
MAX_BYTES = 2_000_000
R = 6371008.8

def require(ok, message):
    if not ok:
        raise ValueError(message)

def sha(raw):
    return hashlib.sha256(raw).hexdigest()

def distance(a, b):
    lon1, lat1, lon2, lat2 = map(math.radians, [a[0], a[1], b[0], b[1]])
    v = math.sin((lat2-lat1)/2)**2 + math.cos(lat1)*math.cos(lat2)*math.sin((lon2-lon1)/2)**2
    return 2*R*math.asin(math.sqrt(min(1.0,max(0.0,v))))

def coordinates(doc):
    if not isinstance(doc, dict):
        raise ValueError("not a GeoJSON object")
    if doc.get("type") == "FeatureCollection":
        fs = doc.get("features")
        require(isinstance(fs,list) and len(fs)==1, "not exactly one feature")
        doc = fs[0]
    if isinstance(doc,dict) and doc.get("type") == "Feature":
        doc = doc.get("geometry")
    require(isinstance(doc,dict) and doc.get("type")=="LineString", "not a single LineString")
    rows = doc.get("coordinates")
    require(isinstance(rows,list) and 4<=len(rows)<=100000, "invalid point count")
    out=[]
    for p in rows:
        require(isinstance(p,list) and len(p) in (2,3), "invalid coordinate tuple")
        require(all(type(v) in (int,float) and math.isfinite(v) for v in p), "nonfinite coordinate")
        require(-180<=p[0]<=180 and -90<=p[1]<=90, "invalid WGS84 domain")
        out.append((float(p[0]),float(p[1])))
    return out

def screen(raw, row):
    out={"code":row["code"],"sha256":sha(raw),"bytes":len(raw),
         "status":"invalid_geometry","width_status":"unknown","elevation_verified":False,
         "historical_layout_verified":False,"metric_reference_added":False,
         "sporting_ready":False,"motion_authorized":False}
    try:
        p=coordinates(json.loads(raw))
    except (ValueError, UnicodeError, OverflowError, RecursionError) as e:
        out["reason"]=str(e)
        return out
    segments=[distance(a,b) for a,b in zip(p,p[1:])]
    length=math.fsum(segments)
    closure=distance(p[0],p[-1])
    center=(row["lon"],row["lat"])
    radius=max(distance(x,center) for x in p)
    err=abs(length-row["declared_m"])/row["declared_m"]
    out.update(points=len(p), open_length_m=length, closure_gap_m=closure,
               max_distance_from_reference_m=radius, relative_length_error=err,
               max_segment_m=max(segments), zero_segments=sum(v==0 for v in segments))
    # No rescaling, reversal, stitching, interpolation or fabricated closure.
    # Heuristic checks only, NOT engineering acceptance thresholds.
    reasons=[]
    if radius>10000: reasons.append("location_mismatch")
    if closure>2: reasons.append("open_trace")
    if err>0.03: reasons.append("length_mismatch")
    if max(segments)>250: reasons.append("sparse_trace")
    if any(v==0 for v in segments): reasons.append("collapsed_segment")
    out["screening_reasons"]=reasons
    out["status"]="screen_rejected" if reasons else "geographic_candidate_unverified"
    return out

def fetch(url):
    require(urlparse(url).scheme=="https" and urlparse(url).hostname==HOST,"unexpected URL")
    with urlopen(Request(url,headers={"User-Agent":"APEX-Simulation-39A/1.0"}),timeout=15) as resp:
        final=urlparse(resp.geturl())
        require(final.scheme=="https" and final.hostname==HOST,"unexpected redirect")
        data=resp.read(MAX_BYTES+1)
        require(0<len(data)<=MAX_BYTES,"response size outside bounds")
        return data

def self_test():
    row={"code":"TEST","lon":0,"lat":0,"declared_m":444.78032}
    pts=[[0,0],[.001,0],[.001,.001],[0,.001],[0,0]]
    def run(p):
        return screen(json.dumps({"type":"LineString","coordinates":p}).encode(),row)
    checks=[
        run(pts)["status"]=="geographic_candidate_unverified",
        not run(pts)["metric_reference_added"],
        not run(pts)["sporting_ready"],
        run(pts)["width_status"]=="unknown",
        "open_trace" in run(pts[:-1])["screening_reasons"],
        "location_mismatch" in run([[a+1,b] for a,b in pts])["screening_reasons"],
        "collapsed_segment" in run(pts[:2]+[pts[1]]+pts[2:])["screening_reasons"],
        run([[0,0],[200,0],[1,1],[0,0]])["status"]=="invalid_geometry",
        run([[0,0],[float("nan"),0],[1,1],[0,0]])["status"]=="invalid_geometry",
        screen(b'not-json',row)["status"]=="invalid_geometry",
        screen(b'{"type":"Point","coordinates":[0,0]}',row)["status"]=="invalid_geometry",
        run([[a,b,10] for a,b in pts])["elevation_verified"] is False,
        screen(json.dumps({"type":"FeatureCollection","features":[{"type":"Feature","geometry":{"type":"LineString","coordinates":pts}}]}).encode(),row)["status"]=="geographic_candidate_unverified",
        "length_mismatch" in run([[a*2,b*2] for a,b in pts])["screening_reasons"],
    ]
    require(all(checks), "screening self-test failure: "+str([i for i,c in enumerate(checks) if not c]))
    return len(checks)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--candidates",type=Path,required=True)
    p.add_argument("--canonical",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    a=p.parse_args()
    m=json.loads(a.candidates.read_text())
    canonical=json.loads(a.canonical.read_text())
    require(m["source"]==SOURCE and re.fullmatch(r"[0-9a-f]{40}",m["commit"]) is not None,"source not pinned")
    require([r["code"] for r in m["tracks"]]==canonical["missing"]==CODES,"exact missing calendar")
    require(len(canonical["tracks"])==15 and m["metric_reference_added"] is False,"canonical coverage changed")
    for row in m["tracks"]:
        require(re.fullmatch(r"circuits/[a-z0-9/-]+/[0-9]{4}-[0-9]{4}\.geo\.json",row["path"]) is not None,"unexpected path")
        require(type(row["declared_m"]) is int and row["declared_m"]>0,"invalid declared length")
    checks=self_test()
    prefix=SOURCE+"/raw/commit/"+m["commit"]+"/"
    license_report={"status":"unverified_data_terms","url":prefix+m["license_path"]}
    try:
        raw=fetch(license_report["url"])
        license_report.update(retrieved=True,sha256=sha(raw),bytes=len(raw))
    except Exception as e:
        license_report.update(retrieved=False,error=type(e).__name__+": "+str(e)[:300])
    rows=[]
    for row in m["tracks"]:
        url=prefix+row["path"]
        try:
            result=screen(fetch(url),row)
        except Exception as e:
            result={"code":row["code"],"status":"unavailable","error":type(e).__name__+": "+str(e)[:300],
                    "width_status":"unknown","elevation_verified":False,"historical_layout_verified":False,
                    "metric_reference_added":False,"sporting_ready":False,"motion_authorized":False}
        result["url"]=url
        result["layout_candidate"]=row["layout"]
        rows.append(result)
    report={"source":SOURCE,"commit":m["commit"],"license":license_report,
            "screening_self_tests":checks,"tracks":rows,
            "retrieved":sum("sha256" in r for r in rows),
            "geographic_candidates":sum(r["status"]=="geographic_candidate_unverified" for r in rows),
            "metric_reference_added":False,"missing_metric_references":CODES,
            "stage39a_status":"BLOCKED","sporting_ready":False,"motion_authorized":False}
    a.output.write_text(json.dumps(report,indent=2,allow_nan=False)+"\n")
    print("METRIC_RECOVERY_039A_REPORT",json.dumps(report,allow_nan=False))
    print("METRIC_RECOVERY_039A_AUDIT_PASS (screening only; no admission)")
if __name__=="__main__":
    main()
