"""Municipal survey candidate audit. Source precision is not ortho accuracy."""
import argparse, hashlib, json, math
from datetime import datetime, timezone
from urllib.parse import urlencode
from urllib.request import Request, build_opener
from pathlib import Path
from shapely.geometry import Point, box
from research_valencia_original_039a54 import AOI, NoRedirect
BASE="https://geoportal.valencia.es/server/rest/services/OPENDATA/UrbanismoEInfraestructuras/MapServer/0"
CATALOG="https://opendata.vlci.valencia.es/es/dataset/xarxa-topografica-municipal-red-topografica-municipal"
FIELDS=("objectid","punto","z_etrs89","n_standard","e_standard","hz_standar","desviacia","fecha_obs","tiposenal","situacion","categoria")
AREA=box(*AOI)
def fetch(url,record):
    if not (url==BASE+"?f=json" or url.startswith(BASE+"/query?")):raise ValueError("unexpected endpoint")
    with build_opener(NoRedirect()).open(Request(url,headers={"User-Agent":"APEX historic map research","Accept":"application/json"}),timeout=30) as res:
        if res.status!=200 or res.geturl()!=url:raise ValueError("unexpected HTTP response")
        b=res.read(8*1024*1024+1)
        if len(b)>8*1024*1024:raise ValueError("response limit")
        record.update(url=url,http=res.status,bytes=len(b),sha256=hashlib.sha256(b).hexdigest())
    obj=json.loads(b)
    if "error" in obj:raise ValueError(str(obj["error"])[:240])
    return obj

def inspect_features(obj):
    crs=obj.get("spatialReference",{})
    if crs.get("latestWkid",crs.get("wkid"))!=25830:raise ValueError("missing or incorrect returned CRS")
    if obj.get("geometryType")!="esriGeometryPoint":raise ValueError("unexpected geometry type")
    if obj.get("exceededTransferLimit"):raise ValueError("truncated source response")
    rows=obj.get("features")
    if not isinstance(rows,list) or len(rows)>2000:raise ValueError("feature count limit")
    out=[];seen=set()
    for f in rows:
        a=f["attributes"];g=f["geometry"]
        ident=a["objectid"]
        if ident in seen:raise ValueError("duplicate objectid")
        seen.add(ident)
        x,y=float(g["x"]),float(g["y"])
        if not all(map(math.isfinite,(x,y))) or not AREA.covers(Point(x,y)):raise ValueError("unexpected point outside AOI")
        obs=a.get("fecha_obs")
        observed=None
        if isinstance(obs,(int,float)) and not isinstance(obs,bool):
            observed=datetime.fromtimestamp(obs/1000,tz=timezone.utc).isoformat()
        sigmas={k:a.get(k) for k in ("n_standard","e_standard","hz_standar","desviacia")}
        out.append({"objectid":ident,"xy_epsg25830":[x,y],"attributes":{k:a.get(k) for k in FIELDS},"observation_date_utc":observed,"observed_before_gp":bool(observed and observed[:10]<="2012-06-24"),"published_precision_indicators":sigmas,"units_and_survey_method_verified":False,"physical_identity_in_2012_verified":False,"historical_image_correspondence_verified":False,"independent_of_pnoa_adjustment_verified":False,"usable_as_checkpoint":False})
    return out

def audit(report):
    report["catalog"]=CATALOG
    report["catalog_license"]="CC BY 4.0 (catalog declaration)"
    m={};report["service_metadata"]=m
    md=fetch(BASE+"?f=json",m)
    m["fields"]=[{"name":x.get("name"),"type":x.get("type"),"alias":x.get("alias")} for x in md.get("fields",[])]
    if not set(FIELDS).issubset({x["name"] for x in m["fields"]}):raise ValueError("official field schema mismatch")
    if md.get("geometryType")!="esriGeometryPoint":raise ValueError("unexpected source type")
    params={"where":"1=1","geometry":",".join(map(str,AOI)),"geometryType":"esriGeometryEnvelope","inSR":25830,"outSR":25830,"spatialRel":"esriSpatialRelIntersects","outFields":",".join(FIELDS),"returnGeometry":"true","f":"json"}
    rr={};report["query"]=rr
    obj=fetch(BASE+"/query?"+urlencode(params),rr)
    rows=inspect_features(obj)
    report["municipal_candidates"]=rows
    report["counts"]={"inside_aoi":len(rows),"observed_before_gp":sum(x["observed_before_gp"] for x in rows),"eligible_independent_checkpoints":0}
    report["absolute_accuracy"]={"rmse_x_m":None,"rmse_y_m":None,"status":"BLOCKED"}

def tests():
    q={"spatialReference":{"wkid":25830},"geometryType":"esriGeometryPoint","features":[{"attributes":{"objectid":1,"fecha_obs":0,"hz_standar":.02},"geometry":{"x":AOI[0]+1,"y":AOI[1]+1}}]}
    rows=inspect_features(q)
    assert rows[0]["observed_before_gp"] and not rows[0]["usable_as_checkpoint"]
    for change in ({"spatialReference":{"wkid":4326}},{"exceededTransferLimit":True},{"features":q["features"]*2}):
        try:inspect_features({**q,**change})
        except ValueError:pass
        else:raise AssertionError("invalid survey response accepted")
    return ["municipal_candidate_not_checkpoint","municipal_wrong_crs","municipal_truncation","municipal_duplicate_identity"]

def main():
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--self-test-only",action="store_true");a=p.parse_args()
    r={"checkpoint":"39A.5.4.municipal","self_tests":tests(),"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED"}
    if not a.self_test_only:
        try:audit(r)
        except Exception as e:r["error"]={"type":type(e).__name__,"detail":str(e)[:240]}
    a.output.parent.mkdir(parents=True,exist_ok=True)
    a.output.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding="utf8")
    print("APEX_039A54_MUNICIPAL "+json.dumps(r,ensure_ascii=True))
if __name__=="__main__":main()
