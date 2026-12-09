"""Municipal vector lineage screening. No line vertex is a certified checkpoint."""
import argparse, hashlib, json, math, re, time
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, build_opener
from research_valencia_original_039a54 import AOI, NoRedirect

BASE="https://geoportal.valencia.es/server/rest/services/OPENDATA/UrbanismoEInfraestructuras/MapServer/"
LAYERS=(115,112)
CUTOFF="2012-06-25"
FIELDS=("objectid","elemento","creacion","fechacreac","escala")
BBOX={"geometry":",".join(map(str,AOI)),"geometryType":"esriGeometryEnvelope","inSR":25830,"spatialRel":"esriSpatialRelIntersects"}
MAX=16*1024*1024
LIMIT=500

def fetch(layer,params,rec,query=True):
    if layer not in LAYERS:raise ValueError("unapproved layer")
    url=BASE+str(layer)+("/query" if query else "")+"?"+urlencode(params)
    with build_opener(NoRedirect()).open(Request(url,headers={"User-Agent":"APEX historic map research","Accept":"application/json"}),timeout=30) as res:
        if res.status!=200 or res.geturl()!=url:raise ValueError("unexpected HTTP response")
        b=res.read(MAX+1)
        if len(b)>MAX:raise ValueError("response budget")
        rec.update(url=url,http=res.status,bytes=len(b),sha256=hashlib.sha256(b).hexdigest())
    obj=json.loads(b)
    if "error" in obj:raise ValueError(str(obj["error"])[:400])
    if obj.get("exceededTransferLimit"):raise ValueError("truncated response")
    return obj

def explicit_ground_method(v):
    # Unknown code, mixed method or aerial/ortho derivation stays unresolved.
    if not isinstance(v,str):return False
    u=" ".join(v.strip().upper().split())
    return u in {"GNSS","GPS","MEDICIÓN GNSS","MEDICION GNSS","MEDICIÓ GNSS","MEDICIÓN GPS","MEDICION GPS","MEDICIÓ GPS","LEVANTAMIENTO GNSS","LEVANTAMIENTO GPS"}

def quote(v):
    if not isinstance(v,str) or len(v)>100 or any(ord(c)<32 for c in v):raise ValueError("invalid source category")
    return "'"+v.replace("'","''")+"'"

def pre_gp(v):
    if isinstance(v,bool) or not isinstance(v,(int,float)) or not math.isfinite(v):return False
    try:return datetime.fromtimestamp(v/1000,tz=timezone.utc).date().isoformat()<CUTOFF
    except (ValueError,OverflowError,OSError):return False

def candidates(obj,expected_ids,method):
    sr=obj.get("spatialReference",{})
    if sr.get("latestWkid",sr.get("wkid"))!=25830:raise ValueError("wrong returned CRS")
    if obj.get("geometryType")!="esriGeometryPolyline":raise ValueError("wrong geometry type")
    if obj.get("exceededTransferLimit"):raise ValueError("truncated geometry")
    features=obj["features"]
    found=set();out=[]
    for f in features:
        a=f["attributes"];ident=a["objectid"]
        if ident in found or ident not in expected_ids:raise ValueError("unexpected or duplicate identity")
        found.add(ident)
        if a.get("creacion")!=method or not explicit_ground_method(method) or not pre_gp(a.get("fechacreac")):raise ValueError("lineage/date mismatch")
        paths=f["geometry"]["paths"]
        if not paths or any(len(p)<2 for p in paths):raise ValueError("invalid paths")
        if sum(map(len,paths))>20000:raise ValueError("vertex budget")
        if any(len(v)<2 or not all(math.isfinite(float(t)) for t in v[:2]) for p in paths for v in p):raise ValueError("invalid coordinate")
        out.append({"objectid":ident,"attributes":{k:a.get(k) for k in FIELDS},"paths_xy":[[list(v[:2]) for v in p] for p in paths],"observation_date_screened":True,"physical_ground_survey_verified":False,"historical_unchanged_verified":False,"independence_from_pnoa_control_verified":False,"actual_image_correspondence_verified":False,"usable_as_checkpoint":False})
    if found!=expected_ids:raise ValueError("missing geometry IDs")
    return out

def audit_layer(layer,rr):
    m={};rr["metadata"]=m
    md=fetch(layer,{"f":"json"},m,False)
    fields={f["name"]:f for f in md.get("fields",[])}
    if not set(FIELDS).issubset(fields) or md.get("geometryType")!="esriGeometryPolyline":raise ValueError("field/geometry schema mismatch")
    m["field_definitions"]=[fields[f] for f in FIELDS]
    m["description"]=str(md.get("description",""))[:5000]
    count={};rr["count_receipt"]=count
    q=fetch(layer,{**BBOX,"where":"1=1","returnCountOnly":"true","f":"json"},count)
    rr["total_features_intersecting_aoi"]=q["count"]
    d={};rr["method_inventory_receipt"]=d
    q=fetch(layer,{**BBOX,"where":"1=1","outFields":"creacion","returnDistinctValues":"true","returnGeometry":"false","f":"json"},d)
    methods=[f["attributes"]["creacion"] for f in q["features"]]
    if len(methods)>100:raise ValueError("method count budget")
    rr["observed_method_values"]=methods
    rr["ground_method_queries"]=[]
    for method in sorted(set(v for v in methods if explicit_ground_method(v))):
        rec={"method":method};rr["ground_method_queries"].append(rec)
        where="creacion = "+quote(method)+" AND fechacreac < DATE '"+CUTOFF+"'"
        try:
            ids_rec={};rec["ids_receipt"]=ids_rec
            ids=fetch(layer,{**BBOX,"where":where,"returnIdsOnly":"true","f":"json"},ids_rec)["objectIds"]
            if not isinstance(ids,list) or any(not isinstance(i,int) or isinstance(i,bool) for i in ids) or len(set(ids))!=len(ids):raise ValueError("invalid ID inventory")
            rec["pre_gp_ground_method_count"]=len(ids)
            rec["ids"]=sorted(ids)[:LIMIT]
            rec["inventory_truncated_by_research_budget"]=len(ids)>LIMIT
            rec["batches"]=[]
            rec["candidates"]=[]
            selected=sorted(ids)[:LIMIT]
            for start in range(0,len(selected),50):
                batch=selected[start:start+50]
                b={};rec["batches"].append(b)
                obj=fetch(layer,{**BBOX,"where":where,"objectIds":",".join(map(str,batch)),"outFields":",".join(FIELDS),"returnGeometry":"true","returnZ":"false","returnM":"false","outSR":25830,"f":"json"},b)
                rec["candidates"].extend(candidates(obj,set(batch),method))
            rec["status"]="screened_candidates_not_checkpoints"
        except Exception as e:rec.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:400])

def tests():
    assert explicit_ground_method("Medición GNSS") and not explicit_ground_method("GNSS + ortofoto") and not explicit_ground_method("1")
    assert pre_gp(0) and not pre_gp(None) and not pre_gp(1670000000000)
    x,y=AOI[:2]
    q={"spatialReference":{"wkid":25830},"geometryType":"esriGeometryPolyline","features":[{"attributes":{"objectid":1,"creacion":"GNSS","fechacreac":0},"geometry":{"paths":[[[x,y],[x+1,y+1]]]}}]}
    a=candidates(q,{1},"GNSS")
    assert len(a)==1 and not a[0]["usable_as_checkpoint"]
    for change in ({"spatialReference":{"wkid":4326}},{"exceededTransferLimit":True},{"features":q["features"]*2}):
        try:candidates({**q,**change},{1},"GNSS")
        except ValueError:pass
        else:raise AssertionError("invalid geometry receipt accepted")
    return ["vector_explicit_ground_method_only","vector_pre_gp_date","vector_candidate_not_checkpoint","vector_crs_truncation_duplicate_guards"]

def main():
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--self-test-only",action="store_true");a=p.parse_args()
    r={"checkpoint":"39A.5.4.municipal-vector-lineage","self_tests":tests(),"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED","absolute_accuracy":{"status":"BLOCKED","eligible_independent_checkpoints":0,"rmse_x_m":None,"rmse_y_m":None}}
    if not a.self_test_only:
        r["layers"]=[]
        for layer in LAYERS:
            rr={"layer":layer};r["layers"].append(rr)
            try:audit_layer(layer,rr)
            except Exception as e:rr.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:400])
    a.output.parent.mkdir(parents=True,exist_ok=True)
    a.output.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding="utf8")
    # Full geometry remains in the evidence artifact; keep logs bounded.
    print("APEX_039A54_VECTOR_LINEAGE "+json.dumps(r,ensure_ascii=True)[:100000])
if __name__=="__main__":main()
