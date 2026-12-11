"""Regional fourth-order network: independent source receipts, no checkpoint promotion."""
import argparse
import hashlib
import json
import math
import re
import tempfile
from pathlib import Path
from urllib.request import Request, build_opener
from urllib.parse import urlsplit
import fiona
from pyproj import CRS, Transformer
from shapely.geometry import Point, box
from research_valencia_original_039a54 import AOI, NoRedirect

CATALOG="https://dadesobertes.gva.es/es/dataset/red-de-cuarto-orden-de-la-comunitat-valenciana1"
GPKG="https://terramapas.icv.gva.es/0102_Red4Orden?outputformat=gpkg&request=GetFeature&service=WFS&typename=VerticesRed4Orden&version=2.0.0"
CSV="https://terramapas.icv.gva.es/0102_Red4Orden?outputformat=csv&request=GetFeature&service=WFS&typename=VerticesRed4Orden&version=2.0.0"
AREA=box(*AOI)
MAX_BYTES=32*1024*1024
RECEIPT=Path(__file__).resolve().parents[1]/"data/research/circuit_geometry/valencia_2012_municipal_receipt.json"

def acquire(url,rec,path):
    if url not in (GPKG,CSV):raise ValueError("unapproved source")
    h=hashlib.sha256();n=0
    with build_opener(NoRedirect()).open(Request(url,headers={"User-Agent":"APEX historical cartography research"}),timeout=40) as res:
        if res.status!=200 or res.geturl()!=url:raise ValueError("unexpected HTTP response")
        with path.open("wb") as f:
            while True:
                b=res.read(65536)
                if not b:break
                n+=len(b)
                if n>MAX_BYTES:raise ValueError("transfer budget exceeded")
                h.update(b);f.write(b)
        rec.update(url=url,http=res.status,bytes=n,sha256=h.hexdigest(),mime=res.headers.get_content_type())

def primitive(v):
    if v is None or isinstance(v,(str,int,bool)):return v
    if isinstance(v,float):
        return v if math.isfinite(v) else None
    return str(v)[:1000]

def candidate(x,y,props,municipal):
    if not all(map(math.isfinite,(x,y))):raise ValueError("nonfinite point")
    p=Point(x,y)
    if not AREA.covers(p):return None
    distances=sorted((math.hypot(x-m["xy_epsg25830"][0],y-m["xy_epsg25830"][1]),m["attributes"]["punto"]) for m in municipal)
    return {"xy_epsg25830":[x,y],"attributes":{str(k):primitive(v) for k,v in props.items()},"nearest_municipal":({"point":distances[0][1],"distance_m":distances[0][0]} if distances else None),"same_physical_mark_verified":False,"pre_2012_stability_verified":False,"independent_of_pnoa_adjustment_verified":False,"image_correspondence_verified":False,"usable_as_checkpoint":False}

def inspect(path,municipal):
    with path.open("rb") as f:
        if f.read(16)!=b"SQLite format 3\x00":raise ValueError("not a GeoPackage/SQLite source")
    out=[]
    layers=fiona.listlayers(path)
    if not 1<=len(layers)<=20:raise ValueError("unexpected layer count")
    for name in layers:
        with fiona.open(path,layer=name) as src:
            if src.driver!="GPKG":raise ValueError("not GeoPackage")
            if len(src)>10000:raise ValueError("feature budget")
            if not src.crs_wkt:raise ValueError("missing source CRS")
            crs=CRS.from_wkt(src.crs_wkt)
            tr=Transformer.from_crs(crs,"EPSG:25830",always_xy=True)
            rr={"layer":name,"source_crs":crs.to_string(),"schema":dict(src.schema["properties"]),"features":len(src),"nonpoint_or_null":0,"candidates":[]}
            for f in src:
                g=f.geometry
                if g is None or g.type!="Point":
                    rr["nonpoint_or_null"]+=1;continue
                x,y=tr.transform(*g.coordinates[:2])
                q=candidate(x,y,dict(f.properties),municipal)
                if q is not None:rr["candidates"].append(q)
            out.append(rr)
    return out

def audit(r):
    r["source_catalog"]=CATALOG
    r["network_historical_context"]="Established 1995-1997, recalculated 2004; individual marker dates not inferred."
    municipal=json.loads(RECEIPT.read_text(encoding="utf8"))["report"]["municipal_candidates"]
    if len(municipal)!=9:raise ValueError("municipal receipt mismatch")
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp)/"regional.gpkg";rr={};r["gpkg_transfer"]=rr
        try:
            acquire(GPKG,rr,p)
            r["layers"]=inspect(p,municipal)
        except Exception as e:
            rr.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:240])
            # Official alternative representation, inventory only; never guess column CRS.
            rec={};r["csv_transfer"]=rec
            try:
                import csv
                c=Path(tmp)/"regional.csv";acquire(CSV,rec,c)
                with c.open(encoding="utf-8-sig",newline="") as f:
                    reader=csv.reader(f)
                    rec["header"]=next(reader)
                    rec["row_count"]=sum(1 for row in reader)
                rec["status"]="inventory_only"
            except Exception as e2:rec.update(status="BLOCKED",error=type(e2).__name__,detail=str(e2)[:240])
    r["regional_points_inside_aoi"]=sum(len(x["candidates"]) for x in r.get("layers",[]))
    r["absolute_accuracy"]={"status":"BLOCKED","eligible_independent_checkpoints":0,"rmse_x_m":None,"rmse_y_m":None}

def tests():
    m=[{"xy_epsg25830":[AOI[0]+2,AOI[1]+2],"attributes":{"punto":"test"}}]
    q=candidate(AOI[0]+2,AOI[1]+2,{"id":1},m)
    assert q["nearest_municipal"]["distance_m"]==0 and not q["same_physical_mark_verified"] and not q["usable_as_checkpoint"]
    assert candidate(AOI[0]-1,AOI[1],{},m) is None
    try:candidate(float("nan"),AOI[1],{},m)
    except ValueError:pass
    else:raise AssertionError("nonfinite point accepted")
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp)/"fixture.gpkg"
        with fiona.open(p,"w",driver="GPKG",layer="fixture",crs="EPSG:25830",schema={"geometry":"Point","properties":{"id":"int"}}) as dst:
            dst.write({"geometry":{"type":"Point","coordinates":(AOI[0]+2,AOI[1]+2)},"properties":{"id":1}})
        rows=inspect(p,m)
        assert len(rows)==1 and len(rows[0]["candidates"])==1
    return ["regional_coincident_not_identity","regional_outside_excluded","regional_nonfinite_rejected","regional_gpkg_native_fixture"]

def main():
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--self-test-only",action="store_true");a=p.parse_args()
    r={"checkpoint":"39A.5.4.regional","self_tests":tests(),"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED"}
    if not a.self_test_only:
        try:audit(r)
        except Exception as e:r["error"]={"type":type(e).__name__,"detail":str(e)[:240]}
    a.output.parent.mkdir(parents=True,exist_ok=True)
    a.output.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding="utf8")
    print("APEX_039A54_REGIONAL "+json.dumps(r,ensure_ascii=True))
if __name__=="__main__":main()
