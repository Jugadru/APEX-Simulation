"""39A.4: compare pinned archived geometry with historical SVG shapes.

Archive is a 2026 OSM snapshot, not a race-day observation. Raw data stays
in memory. No source is admitted, no missing width is inferred, no source
segment is resampled to pass the previous density screening. Normalized
shape comparison is diagnostic only and cannot establish provenance,
historical identity, geographic registration, physical units or accuracy.
"""
import argparse
from bisect import bisect_right
import hashlib
import json
import math
import re
from pathlib import Path
from urllib.request import Request, build_opener
from audit_metric_recovery_039a import require, screen, distance
from audit_historical_reconstruction_039a3 import reconstruct
from audit_osm_recovery_039a2 import NoRedirect, candidate_file

MAX_BYTES=2_000_000
CODES=["MON","EUR","SIN","KOR","IND"]
ARCHIVE_REPO="chendo/opentrackdata"
SHAPE_REPO="GameDev-Toolkit/global-motorsport-circuits-json"

def validate_ref(repo,commit,path,blob):
    require(repo in (ARCHIVE_REPO,SHAPE_REPO),"unknown source")
    require(isinstance(commit,str) and re.fullmatch(r"[0-9a-f]{40}",commit) is not None,
            f"{path}: invalid pinned commit")
    require(isinstance(blob,str) and re.fullmatch(r"[0-9a-f]{40}",blob) is not None,
            f"{path}: invalid pinned blob")
    require(isinstance(path,str) and re.fullmatch(r"[A-Za-z0-9_./-]+",path) is not None
            and all(part not in ("",".","..") for part in path.split("/")),"invalid source path")
    return True

def manifest_preflight(m):
    archive=m["archive"]
    require([t["code"] for t in archive["tracks"]]==["MON","EUR","SIN","IND"]
            and m["shape"]["code"]=="KOR","source coverage")
    refs=[(archive["repo"],archive["commit"],"LICENSE-DATA",archive["license_blob"])]
    refs.extend((archive["repo"],archive["commit"],t["path"],t["blob"]) for t in archive["tracks"])
    q=m["shape"]
    refs.append((q["repo"],q["commit"],q["path"],q["blob"]))
    for ref in refs:
        validate_ref(*ref)
    return len(refs)

def verified(repo,commit,path,blob):
    validate_ref(repo,commit,path,blob)
    url=f"https://raw.githubusercontent.com/{repo}/{commit}/{path}"
    with build_opener(NoRedirect()).open(Request(url,headers={"User-Agent":"APEX-Simulation-39A/1.4"}),timeout=15) as response:
        require(response.geturl()==url,"redirect")
        raw=response.read(MAX_BYTES+1)
    require(0<len(raw)<=MAX_BYTES,"source size")
    actual=hashlib.sha1(b"blob "+str(len(raw)).encode()+b"\0"+raw).hexdigest()
    require(actual==blob,"Git blob mismatch")
    return raw

def archive_features(doc):
    require(isinstance(doc,dict) and not doc.get("remark"),"invalid archive")
    items=doc.get("elements")
    require(isinstance(items,list) and len(items)<=10000,"archive size")
    fs=[]
    ids=set()
    for item in items:
        if item.get("type")!="way" or item.get("tags",{}).get("highway")!="raceway":
            continue
        ident=item.get("id")
        require(type(ident) is int and ident>0 and ident not in ids,"invalid way identity")
        ids.add(ident)
        raw=item.get("geometry")
        require(isinstance(raw,list) and 2<=len(raw)<=100000,"invalid way")
        pts=[]
        for p in raw:
            a=[p.get("lon"),p.get("lat")]
            require(all(type(v) in (int,float) and math.isfinite(v) for v in a) and -180<=a[0]<=180 and -90<=a[1]<=90,"invalid coordinate")
            pts.append(a)
        fs.append({"type":"Feature","properties":{**item["tags"],"@osmId":"way/"+str(ident)},
                   "geometry":{"type":"LineString","coordinates":pts}})
    return {"type":"FeatureCollection","features":fs}

def ordered_loop(doc,ids):
    require(isinstance(ids,list) and 1<=len(ids)<=64 and len(set(ids))==len(ids),"invalid route hypothesis")
    lookup={int(f["properties"]["@osmId"].split("/")[1]):f for f in doc["features"]}
    points=[]
    for ident in ids:
        require(ident in lookup,"missing selected way")
        f=lookup[ident]
        require(f["properties"].get("oneway")=="yes","direction tag absent")
        p=f["geometry"]["coordinates"]
        require(not points or points[-1]==p[0],"disconnected selected ways")
        points.extend(p if not points else p[1:])
    require(len(points)>=4 and points[0]==points[-1],"open hypothesis")
    require(len(set(map(tuple,points[:-1])))==len(points)-1,"repeated vertex")
    return points

def sample_shape(points,n):
    require(len(points)>=4 and points[0]==points[-1],"closed shape required")
    p=[complex(*v) for v in points]
    lens=[0.0]
    for a,b in zip(p,p[1:]):
        length=abs(b-a)
        require(math.isfinite(length) and length>0,"degenerate shape")
        lens.append(lens[-1]+length)
    out=[]
    for i in range(n):
        s=lens[-1]*i/n
        j=bisect_right(lens,s)-1
        out.append(p[j]+(p[j+1]-p[j])*(s-lens[j])/(lens[j+1]-lens[j]))
    mean=sum(out)/n
    centered=[v-mean for v in out]
    radius=math.sqrt(sum(abs(v)**2 for v in centered)/n)
    require(radius>0 and math.isfinite(radius),"degenerate radius")
    return [v/radius for v in centered],radius

def shape_fit(a,b,n=256):
    # Fit translation, isotropic scale, rotation, phase, direction and
    # reflection ONLY in normalized shape space. No physical registration.
    x,ra=sample_shape(a,n)
    y,rb=sample_shape(b,n)
    best=None
    for reflect in (False,True):
        z=[v.conjugate() for v in y] if reflect else y
        for direction in (1,-1):
            for shift in range(n):
                seq=[z[(shift+direction*i)%n] for i in range(n)]
                corr=sum(p*q.conjugate() for p,q in zip(x,seq))
                rot=corr/abs(corr) if abs(corr)>0 else 1+0j
                residual=[abs(p-rot*q) for p,q in zip(x,seq)]
                score=(math.sqrt(sum(v*v for v in residual)/n),max(residual),reflect,direction,shift)
                if best is None or score<best:
                    best=score
    return {"normalized_rms":best[0],"normalized_max":best[1],"reflected_hypothesis":best[2],
            "direction_hypothesis":best[3],"phase_samples":best[4],"samples":n,
            "reference_rms_radius_m":rb,"shape_residual_reference_scale_m":best[0]*rb,
            "historical_layout_verified":False,"independent_provenance_verified":False}

def local_plane(points,row):
    # Equirectangular local tangent approximation; only shape diagnostic.
    k=math.pi/180*6371008.8
    c=math.cos(math.radians(row["lat"]))
    return [[(x-row["lon"])*k*c,(y-row["lat"])*k] for x,y in points]

def shape_only(raw):
    q=json.loads(raw)
    require(q.get("name")=="Korea International Circuit" and q.get("status")=="historic","wrong shape identity")
    pts=q.get("points")
    require(isinstance(pts,list) and 4<=len(pts)<=10000,"shape size")
    p=[]
    for v in pts:
        require(isinstance(v,dict) and all(type(v.get(k)) in (int,float) and math.isfinite(v[k]) for k in ("x","y")),"invalid shape")
        p.append([v["x"],v["y"]])
    explicit=p[0]==p[-1]
    if not explicit:
        p.append(p[0])
    return p,explicit

def self_test():
    a=[[0,0],[4,0],[4,2],[0,2],[0,0]]
    b=[[10-y*3,20+x*3] for x,y in a]
    q=shape_fit(a,b,64)
    f=lambda i,p:{"type":"way","id":i,"tags":{"highway":"raceway","oneway":"yes"},"geometry":[{"lon":x,"lat":y} for x,y in p]}
    geo=archive_features({"elements":[f(1,a[:3]),f(2,a[2:])]})
    checks=[q["normalized_rms"]<1e-12,shape_fit(a,list(reversed(a)),64)["normalized_rms"]<1e-12,
            shape_fit(a,[[-x,y] for x,y in a],64)["normalized_rms"]<1e-12,
            shape_fit(a,[[x,y*3] for x,y in a],64)["normalized_rms"]>0.1,
            not q["historical_layout_verified"],not q["independent_provenance_verified"],
            ordered_loop(geo,[1,2])==a,len(geo["features"])==2,
            validate_ref(ARCHIVE_REPO,"a"*40,"data/raw/test.json","b"*40)]
    invalid=[lambda:ordered_loop(geo,[1]),lambda:ordered_loop(geo,[1,1]),
             lambda:ordered_loop(geo,[1,3]),lambda:sample_shape(a[:-1],64),
             lambda:sample_shape([[0,0]]*5,64),
             lambda:archive_features({"elements":[f(1,a),f(1,a)]}),
             lambda:validate_ref(SHAPE_REPO,"a"*40,"f1/historic/korea.json","b"*39),
             lambda:validate_ref(SHAPE_REPO,"a"*40,"f1/historic/korea.json","g"*40),
             lambda:validate_ref(SHAPE_REPO,"a"*39,"f1/historic/korea.json","b"*40),
             lambda:validate_ref(SHAPE_REPO,"a"*40,"../korea.json","b"*40)]
    for fn in invalid:
        try: fn()
        except ValueError: checks.append(True)
        else: checks.append(False)
    require(all(checks),"39A.4 self-tests failed "+str([i for i,v in enumerate(checks) if not v]))
    return len(checks)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--manifest",type=Path,required=True)
    p.add_argument("--queries",type=Path,required=True)
    p.add_argument("--prior",type=Path,required=True)
    p.add_argument("--outlines",type=Path,required=True)
    p.add_argument("--output",type=Path,required=True)
    a=p.parse_args()
    m=json.loads(a.manifest.read_text())
    rows={r["code"]:r for r in json.loads(a.queries.read_text())["tracks"]}
    prior=json.loads(a.prior.read_text())
    outlines={r["code"]:r for r in json.loads(a.outlines.read_text())}
    require(list(rows)==CODES and all(m[k] is False for k in ("sporting_ready","motion_authorized","metric_reference_added")),"manifest contract")
    for c in CODES:
        require(outlines[c]["layout"]==rows[c]["layout"] and outlines[c]["declared_m"]==rows[c]["declared_m"] and outlines[c]["historical_layout_verified"] is False,"outline contract")
    tests=self_test()
    preflight=manifest_preflight(m)
    require(preflight==6,"source count")
    archive=m["archive"]
    report={"self_tests":tests,"source_refs_preflight":preflight,"archive_commit":archive["commit"],"archive_license":archive["license"],
            "tracks":[],"metric_reference_added":False,"sporting_ready":False,"motion_authorized":False,"stage39a_status":"BLOCKED"}
    license_raw=verified(archive["repo"],archive["commit"],"LICENSE-DATA",archive["license_blob"])
    require(b"ODbL" in license_raw,"archive license text changed")
    report["license_blob"]=archive["license_blob"]
    refs={q["code"]:q for q in archive["tracks"]}
    for code in CODES:
        row=rows[code]
        out={"code":code,"width_status":"unknown","historical_layout_verified":False,"sporting_ready":False,"metric_reference_added":False}
        ref=outlines[code]["points_m"]
        ref=ref+[ref[0]]
        if code in ("MON","EUR"):
            try:
                old,pts=candidate_file(row,prior)
                out["prior_trace"]=old
                if pts:
                    out["prior_shape_fit"]=[shape_fit(local_plane(pts,row),ref,n) for n in (128,256)]
            except (OSError,ValueError) as e:
                out["prior_status"]=type(e).__name__
        if code in refs:
            entry=refs[code]
            raw=verified(archive["repo"],archive["commit"],entry["path"],entry["blob"])
            doc=json.loads(raw)
            fc=archive_features(doc)
            inventory=reconstruct(fc,row)
            out.update(archive_blob=entry["blob"],archive_sha256=hashlib.sha256(raw).hexdigest(),
                       archive_timestamp=doc["osm3s"]["timestamp_osm_base"],core_inventory=inventory,
                       geographic_node_identity_verified=False)
            all_pts=[v for f in fc["features"] for v in f["geometry"]["coordinates"]]
            require(bool(all_pts),"empty archived raceway set")
            radii=[distance(v,(row["lon"],row["lat"])) for v in all_pts]
            out["archive_min_distance_m"]=min(radii)
            out["archive_max_distance_m"]=max(radii)
            if code=="EUR":
                require(min(radii)>10000,"wrong-venue negative control changed")
                out["archive_status"]="wrong_venue"
            elif code=="IND":
                ids=entry["ordered_way_hypothesis"]
                pts=ordered_loop(fc,ids)
                result=screen(json.dumps({"type":"LineString","coordinates":pts}).encode(),row)
                require(result["points"]==167 and abs(result["open_length_m"]-5135.545419957531)<0.01 and result["screening_reasons"]==["sparse_trace"],"independent archive result changed")
                out["ordered_way_hypothesis"]=ids
                out["ordered_trace_screen"]=result
                out["ordered_shape_fit"]=[shape_fit(local_plane(pts,row),ref,n) for n in (128,256)]
                out["archive_status"]="closed_but_sparse_unverified"
            else:
                require(inventory["screened_candidates"]==0,"archive cycle evidence changed")
                out["archive_status"]="no_screened_cycle"
        else:
            q=m["shape"]
            raw=verified(q["repo"],q["commit"],q["path"],q["blob"])
            pts,explicit=shape_only(raw)
            require(len(pts)==3474 and not explicit,"shape source changed")
            out.update(shape_blob=q["blob"],shape_points=3473,explicit_closed=explicit,
                       closure_hypothesis="one closing chord for shape comparison only",unit="unknown",
                       shape_fit=[shape_fit(pts,ref,n) for n in (128,256)],
                       archive_status="unitless_shape_only")
        report["tracks"].append(out)
    require([r["code"] for r in report["tracks"]]==CODES,"coverage")
    a.output.write_text(json.dumps(report,indent=2,allow_nan=False)+"\n")
    print("METRIC_CROSS_SOURCE_039A4_REPORT",json.dumps(report,allow_nan=False))
    print("METRIC_CROSS_SOURCE_039A4_AUDIT_PASS")
if __name__=="__main__":
    main()
