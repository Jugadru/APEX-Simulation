"""39A.5.4: pinned source transport, independently surveyed point candidates.
Do not infer positional accuracy from catalog coordinates or source agreement.
"""
import hashlib
import json
import math
import re
import time
from urllib.request import Request, build_opener
from urllib.parse import urlencode, urlsplit, unquote
from pathlib import Path
from pyproj import CRS, Transformer
from shapely.geometry import Point, box
from research_valencia_original_039a54 import AOI, NoRedirect
from research_valencia_transport_039a541 import get, layers, approved

WFS="https://www.ign.es/wfs/redes-geodesicas"
SIZES={"0722_3-1":104962773,"0722_3-2":92456510}
HASHES={"0722_3-1":"0a3bc4456c027bde8b37feb73ecc6994a3c0fb073526da6594ebf6fb3c51d62d","0722_3-2":"7cfe387e4ba88dd44c4686983bc72a04a4e7c8a8adc3386b8bdd294117846896"}
AREA=box(*AOI)

def pinned_transfer(url,rec,path,sheet):
    """One bounded retry of a partial/slow transfer; never accept changed bytes."""
    if not approved(url) or urlsplit(url).netloc!="descargas.icv.gva.es":raise ValueError("not original ICV host")
    expected=SIZES[sheet]
    attempts=[];rec.update(url=url,final_url=url,attempts=attempts)
    for attempt in range(2):
        row={"attempt":attempt+1,"bytes_received":0};attempts.append(row)
        start=time.monotonic()
        h=hashlib.sha256()
        try:
            with build_opener(NoRedirect()).open(Request(url,headers={"User-Agent":"APEX historical cartography research","Accept-Encoding":"identity"}),timeout=30) as res:
                row.update(http=res.status,mime=res.headers.get_content_type())
                if res.status!=200 or res.headers.get_content_type() not in ("image/tiff","application/octet-stream"):
                    raise ValueError("unexpected source response")
                declared=res.headers.get("Content-Length")
                if declared is not None and int(declared)!=expected:raise ValueError("pinned source size changed")
                with path.open("wb") as dst:
                    while True:
                        chunk=res.read(min(1024*1024,expected-row["bytes_received"]+1))
                        if not chunk:break
                        row["bytes_received"]+=len(chunk)
                        if row["bytes_received"]>expected:raise ValueError("pinned byte budget exceeded")
                        if time.monotonic()-start>240:raise TimeoutError("bounded 240 second transfer exceeded")
                        h.update(chunk);dst.write(chunk)
                if row["bytes_received"]!=expected:raise EOFError("incomplete pinned source")
                digest=h.hexdigest()
                if digest!=HASHES[sheet]:raise ValueError("pinned SHA256 changed")
                row["status"]="complete"
                rec.update(http=200,mime=row["mime"],bytes=expected,sha256=digest,status="received",total_attempt_bytes=sum(x["bytes_received"] for x in attempts))
                return
        except (TimeoutError,EOFError,ConnectionError) as exc:
            row.update(status="partial",error=type(exc).__name__,detail=str(exc)[:200])
            path.unlink(missing_ok=True)
            if attempt==1:raise
        except Exception as exc:
            row.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:200])
            path.unlink(missing_ok=True)
            raise
        finally:
            row["elapsed_seconds"]=round(time.monotonic()-start,3)
            rec["total_attempt_bytes"]=sum(x["bytes_received"] for x in attempts)

def points_receipt(raw,layer):
    o=json.loads(raw)
    if o.get("type")!="FeatureCollection" or not isinstance(o.get("features"),list) or len(o["features"])>1000:
        raise ValueError("unexpected feature collection")
    declared=(o.get("crs") or {}).get("properties",{}).get("name")
    crs=CRS.from_user_input(declared or "OGC:CRS84")
    tr=Transformer.from_crs(crs,"EPSG:25830",always_xy=True)
    out=[]
    for feature in o["features"]:
        g=feature.get("geometry") or {}
        if g.get("type")!="Point":continue
        c=g.get("coordinates")
        if not isinstance(c,list) or len(c)<2:continue
        x,y=map(float,c[:2])
        if not all(map(math.isfinite,(x,y))):continue
        if crs.is_geographic and not (-180<=x<=180 and -90<=y<=90):raise ValueError("unlabelled projected coordinates")
        x,y=tr.transform(x,y)
        if not all(map(math.isfinite,(x,y))):continue
        pt=Point(x,y);distance=AREA.distance(pt)
        if distance>2000:continue
        props=feature.get("properties") or {}
        attributes={k:str(v)[:300] for k,v in props.items() if isinstance(v,(str,int,float)) and re.search(r"nombre|name|codigo|code|fecha|date|exact|precision|precisi|sigma|estado|status|id|rese[nñ]a",k,re.I)}
        out.append({"feature_id":str(feature.get("id"))[:100],"xy_epsg25830":[x,y],"inside_aoi":AREA.covers(pt),"distance_to_aoi_m":distance,"attributes":attributes,"visible_in_2012_confirmed":False,"independence_from_pnoa_control_confirmed":False,"usable_as_checkpoint":False})
    return {"layer":layer,"response_crs":crs.to_string(),"declared_crs":declared,"feature_count":len(o["features"]),"nearby_candidates":out,"sha256":hashlib.sha256(raw).hexdigest(),"bytes":len(raw)}

def geodetic_inventory(report):
    rec={};report["requests"]["ign_geodetic_capabilities"]=rec
    try:
        raw=get(WFS+"?"+urlencode({"service":"WFS","request":"GetCapabilities","version":"2.0.0"}),rec)
        inv=layers(raw,"FeatureType")
        rec["layers"]=[x for x in inv if re.search(r"REGENTE|ROI",x.get("Name",""),re.I)]
    except Exception as exc:
        rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:200]);return
    bb=(AOI[0]-2000,AOI[1]-2000,AOI[2]+2000,AOI[3]+2000)
    report["geodetic_reference_candidates"]=[]
    for item in rec["layers"][:3]:
        name=item["Name"]
        rr={};report["requests"]["ign_geodetic_"+name]=rr
        try:
            q={"service":"WFS","version":"2.0.0","request":"GetFeature","typeNames":name,"srsName":"EPSG:25830","bbox":",".join(map(str,bb))+",EPSG:25830","outputFormat":"application/json","count":"1000"}
            raw=get(WFS+"?"+urlencode(q),rr)
            result=points_receipt(raw,name)
            report["geodetic_reference_candidates"].append(result)
        except Exception as exc:rr.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:200])
    report["absolute_accuracy_evidence"]={"eligible_independent_checkpoints":0,"rmse_x_m":None,"rmse_y_m":None,"status":"BLOCKED","reason":"no measured image correspondences, historical visibility or exclusion from original aerotriangulation control established"}

def self_tests():
    checks=[]
    def check(n,v):assert v,n;checks.append(n)
    check("pinned_sizes_and_hashes",sum(SIZES.values())==197419283 and all(re.fullmatch(r"[0-9a-f]{64}",s) for s in HASHES.values()))
    fixture={"type":"FeatureCollection","crs":{"properties":{"name":"EPSG:25830"}},"features":[{"id":"fixture","geometry":{"type":"Point","coordinates":[AOI[0]+10,AOI[1]+10]},"properties":{"nombre":"fixture"}}]}
    r=points_receipt(json.dumps(fixture).encode(),"fixture")
    check("survey_candidate_inside",len(r["nearby_candidates"])==1 and r["nearby_candidates"][0]["inside_aoi"])
    check("candidate_not_certified",not r["nearby_candidates"][0]["usable_as_checkpoint"] and not r["nearby_candidates"][0]["independence_from_pnoa_control_confirmed"])
    del fixture["crs"]
    try:points_receipt(json.dumps(fixture).encode(),"fixture")
    except ValueError:check("reject_unlabelled_geodetic_coordinates",True)
    else:raise AssertionError("unlabelled projected coordinates")
    return checks
