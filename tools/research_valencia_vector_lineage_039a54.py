"""Municipal vector lineage screening. No line vertex is a certified checkpoint."""
import argparse, hashlib, json, math, re, time
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, build_opener
from research_valencia_original_039a54 import AOI, NoRedirect

BASE="https://geoportal.valencia.es/server/rest/services/OPENDATA/UrbanismoEInfraestructuras/MapServer/"
LEGACY_LAYERS=(115,112)
NEW_LAYERS=(114,113)
LAYERS=LEGACY_LAYERS+NEW_LAYERS
# Completed inventory is historical evidence, not a live snapshot or accuracy proof.
PRIOR_INVENTORY={
    "commit":"e090d0cf999d756157ebb18a795f0d15b92e685c",
    "run":48209714134,"job":147982512152,"artifact":16244126151,
    "artifact_sha256":"ee124dbc2cd7342a03ae8f529af27086ba26c0c02ca22cb90b7b25ecd0f7ac9a",
    "layers":[
        {"layer":115,"rows":2835,"batches":8,"methods":[["Restitucion vuelo fotogrametrico",2835]]},
        {"layer":112,"rows":56287,"batches":141,"methods":[["Restitucion fotogrametrica Vue",7413],["Datos vectoriales SEC",40285],["Restitucion vuelo fotogrametri",8589]]}
    ],
    "explicit_ground_candidates":0,"eligible_independent_checkpoints":0
}

COMPLETED_CONSTRUCTIONS={
    "commit":"7629fec96a4199b12fabb027d0fe204c28bd8c8e",
    "run":48318595627,"job":148354671127,"artifact":16300375642,
    "artifact_sha256":"5ba9478609bf12187a8f7351afbdbe2f2c09d3a89ea477843c518b8f3be5af5e",
    "layer":114,"rows":1768,"method_counts":[
        {"method":"Restitucion Vuelo Fotogrametric","count":1724},
        {"method":"Datos vectoriales SEC","count":44}],
    "after_event":1768,"explicit_ground_candidates":0,
    "eligible_independent_checkpoints":0
}

def research_layers(repeat_completed=False):
    return LAYERS if repeat_completed else (113,)

def date_bucket(v):
    if isinstance(v,bool) or not isinstance(v,(int,float)) or not math.isfinite(v):return "unknown"
    try:d=datetime.fromtimestamp(v/1000,tz=timezone.utc).date().isoformat()
    except (ValueError,OverflowError,OSError):return "unknown"
    if d<"2012-06-22":return "before_event"
    if d<CUTOFF:return "during_event"
    return "after_event"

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
        out.append({"objectid":ident,"attributes":{k:a.get(k) for k in FIELDS},"paths_xy":[[list(v[:2]) for v in p] for p in paths],"observation_date_screened":True,"event_period":event_period(a.get("fechacreac")),"physical_ground_survey_verified":False,"historical_unchanged_verified":False,"independence_from_pnoa_control_verified":False,"actual_image_correspondence_verified":False,"usable_as_checkpoint":False})
    if found!=expected_ids:raise ValueError("missing geometry IDs")
    return out


def checked_ids(obj,expected_count):
    if obj.get('error') or obj.get('exceededTransferLimit'):raise ValueError('invalid ID response')
    ids=obj['objectIds']
    if ids is None and type(expected_count) is int and expected_count==0 and obj.get('objectIdFieldName')=='objectid':
        ids=[]
    if not isinstance(ids,list) or any(type(i) is not int for i in ids) or len(set(ids))!=len(ids) or len(ids)!=expected_count:
        raise ValueError("incomplete or duplicate object ID inventory")
    return sorted(ids)

def attribute_rows(obj,expected_ids):
    if obj.get("exceededTransferLimit"):raise ValueError("truncated attribute response")
    found={}
    for f in obj["features"]:
        a=f["attributes"];ident=a["objectid"]
        if type(ident) is not int or ident not in expected_ids or ident in found or not set(FIELDS).issubset(a):
            raise ValueError("unexpected, duplicate or incomplete attribute row")
        method=a["creacion"]
        if method is not None and not isinstance(method,str):raise ValueError("invalid method value")
        found[ident]={k:a[k] for k in FIELDS}
    if set(found)!=expected_ids:raise ValueError("missing attribute IDs")
    return found

def inventory_by_ids(layer,rr,md,fetcher=fetch):
    rec={"status":"BLOCKED","batches":[],"method_counts":{},"rows_scanned":0}
    rr["id_inventory_fallback"]=rec
    n=rr["total_features_intersecting_aoi"]
    if type(n) is not int or not 0<=n<=60000:raise ValueError("attribute inventory budget")
    rec["ids_receipt"]={}
    id_response=fetcher(layer,{**BBOX,"where":"1=1","returnIdsOnly":"true","f":"json"},rec["ids_receipt"])
    ids=checked_ids(id_response,n)
    rec["null_ids_normalized"]=id_response["objectIds"] is None
    if not ids:
        # An independent feature query must also confirm no rows; null alone is not evidence.
        rec["empty_features_receipt"]={}
        empty=fetcher(layer,{**BBOX,"where":"1=1","outFields":",".join(FIELDS),"returnGeometry":"false","f":"json"},rec["empty_features_receipt"])
        if empty.get("error"):raise ValueError("invalid empty feature response")
        attribute_rows(empty,set())
        rec["empty_inventory_confirmed"]=True
    rec["inventory_ids"]=ids
    selected={};counts={};chronology={};deadline=time.monotonic()+240
    size=min(400,max(1,int(md.get("maxRecordCount") or 400)))
    for start in range(0,len(ids),size):
        if time.monotonic()>deadline:raise ValueError("attribute scan time budget")
        batch=ids[start:start+size];b={};rec["batches"].append(b)
        obj=fetcher(layer,{**BBOX,"where":"1=1","objectIds":",".join(map(str,batch)),"outFields":",".join(FIELDS),"returnGeometry":"false","f":"json"},b)
        rows=attribute_rows(obj,set(batch))
        for ident,a in rows.items():
            method=a["creacion"];counts[method]=counts.get(method,0)+1
            bucket=date_bucket(a["fechacreac"]);key=(method,bucket);chronology[key]=chronology.get(key,0)+1
            if explicit_ground_method(method) and pre_gp(a["fechacreac"]):
                selected.setdefault(method,[]).append(ident)
        rec["rows_scanned"]+=len(rows)
        rec["method_counts"]=[{"method":m,"count":c} for m,c in counts.items()]
        rec["pre_gp_ground_ids"]={k:sorted(v) for k,v in selected.items()}
        rec["method_date_counts"]=[{"method":m,"period":p,"count":c} for (m,p),c in chronology.items()]
    if rec["rows_scanned"]!=n:raise ValueError("incomplete scan")
    rec["status"]="complete_attribute_inventory"
    return list(counts),selected

def event_period(v):
    if not pre_gp(v):return "outside_original_date_screen_or_unknown"
    return "before_event" if datetime.fromtimestamp(v/1000,tz=timezone.utc).date().isoformat()<"2012-06-22" else "during_event"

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
    fallback_ids=None
    if layer in NEW_LAYERS:
        d.update(status="NOT_RUN",reason="complete ID inventory supplies methods and dates without repeating known failing distinct query")
        methods,fallback_ids=inventory_by_ids(layer,rr,md)
    else:
        try:
            q=fetch(layer,{**BBOX,"where":"1=1","outFields":"creacion","returnDistinctValues":"true","returnGeometry":"false","f":"json"},d)
            methods=[f["attributes"]["creacion"] for f in q["features"]]
        except ValueError as e:
            d.update(status="BLOCKED",detail=str(e)[:400])
            methods,fallback_ids=inventory_by_ids(layer,rr,md)
    if len(methods)>100:raise ValueError("method count budget")
    rr["observed_method_values"]=methods
    rr["ground_method_queries"]=[]
    for method in sorted(set(v for v in methods if explicit_ground_method(v))):
        rec={"method":method};rr["ground_method_queries"].append(rec)
        where="creacion = "+quote(method)+" AND fechacreac < DATE '"+CUTOFF+"'"
        try:
            ids_rec={};rec["ids_receipt"]=ids_rec
            ids=(fallback_ids.get(method,[]) if fallback_ids is not None else fetch(layer,{**BBOX,"where":where,"returnIdsOnly":"true","f":"json"},ids_rec)["objectIds"])
            if fallback_ids is not None:ids_rec["source"]="complete_client_attribute_inventory"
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
                obj=fetch(layer,{**BBOX,"where":("1=1" if fallback_ids is not None else where),"objectIds":",".join(map(str,batch)),"outFields":",".join(FIELDS),"returnGeometry":"true","returnZ":"false","returnM":"false","outSR":25830,"f":"json"},b)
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
    assert event_period(0)=="before_event" and event_period(1340323200000)=="during_event" and event_period(None)=="outside_original_date_screen_or_unknown"
    rows={"features":[{"attributes":{"objectid":1,"elemento":"wall","creacion":"GNSS","fechacreac":0,"escala":500}}]}
    assert attribute_rows(rows,{1})[1]["creacion"]=="GNSS"
    for fn in (lambda:checked_ids({"objectIds":[1,1]},2),lambda:checked_ids({"objectIds":[1]},2),lambda:attribute_rows(rows,{1,2}),lambda:attribute_rows({"features":rows["features"]*2},{1}),lambda:attribute_rows({**rows,"exceededTransferLimit":True},{1})):
        try:fn()
        except ValueError:pass
        else:raise AssertionError("incomplete or duplicate inventory accepted")
    def fake(layer,params,receipt):
        return {"objectIds":[1]} if params.get("returnIdsOnly") else rows
    rr={"total_features_intersecting_aoi":1}
    assert inventory_by_ids(115,rr,{"maxRecordCount":1},fake)==(["GNSS"],{"GNSS":[1]})
    assert rr["id_inventory_fallback"]["status"]=="complete_attribute_inventory"
    assert research_layers()==(113,) and research_layers(True)==(115,112,114,113)
    assert sum(x["count"] for x in COMPLETED_CONSTRUCTIONS["method_counts"])==COMPLETED_CONSTRUCTIONS["rows"]==COMPLETED_CONSTRUCTIONS["after_event"]
    assert COMPLETED_CONSTRUCTIONS["explicit_ground_candidates"]==0
    zero={"objectIdFieldName":"objectid","objectIds":None}
    assert checked_ids(zero,0)==[] and checked_ids({"objectIds":[]},0)==[]
    for obj,n in ((zero,1),({"objectIdFieldName":"other","objectIds":None},0),({"objectIds":None},0),({"objectIds":[],"exceededTransferLimit":True},0),({"objectIds":[],"error":{"code":400}},0)):
        try:checked_ids(obj,n)
        except ValueError:pass
        else:raise AssertionError("invalid null or error accepted")
    def empty_fake(layer,params,receipt):
        return zero if params.get("returnIdsOnly") else {"features":[]}
    empty_rr={"total_features_intersecting_aoi":0}
    assert inventory_by_ids(113,empty_rr,{"maxRecordCount":1},empty_fake)==([],{})
    assert empty_rr["id_inventory_fallback"]["empty_inventory_confirmed"]
    def inconsistent_fake(layer,params,receipt):
        return zero if params.get("returnIdsOnly") else rows
    try:inventory_by_ids(113,{"total_features_intersecting_aoi":0},{"maxRecordCount":1},inconsistent_fake)
    except ValueError:pass
    else:raise AssertionError("nonempty contradictory response accepted")
    assert all(sum(c for _,c in x["methods"])==x["rows"] for x in PRIOR_INVENTORY["layers"])
    assert sum(x["rows"] for x in PRIOR_INVENTORY["layers"])==59122 and PRIOR_INVENTORY["explicit_ground_candidates"]==0
    assert date_bucket(0)=="before_event" and date_bucket(1340323200000)=="during_event" and date_bucket(1670000000000)=="after_event" and date_bucket(None)=="unknown"
    assert rr["id_inventory_fallback"]["method_date_counts"]==[{"method":"GNSS","period":"before_event","count":1}]
    return ["vector_exact_empty_id_contract","vector_independent_empty_confirmation","vector_construction_receipt_totals","vector_completed_scope_not_repeated","vector_archived_inventory_totals","vector_method_date_histogram","vector_event_period_separation","vector_attribute_inventory_integrity","vector_id_fallback_fixture","vector_explicit_ground_method_only","vector_pre_gp_date","vector_candidate_not_checkpoint","vector_crs_truncation_duplicate_guards"]

def main():
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--self-test-only",action="store_true");p.add_argument("--repeat-completed-layers",action="store_true");a=p.parse_args()
    r={"checkpoint":"39A.5.4.municipal-vector-lineage","self_tests":tests(),"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED","absolute_accuracy":{"status":"BLOCKED","eligible_independent_checkpoints":0,"rmse_x_m":None,"rmse_y_m":None}}
    if not a.self_test_only:
        r["prior_completed_inventory"]=PRIOR_INVENTORY
        r["prior_completed_constructions"]=COMPLETED_CONSTRUCTIONS
        r["layers"]=[]
        for layer in research_layers(a.repeat_completed_layers):
            rr={"layer":layer};r["layers"].append(rr)
            try:audit_layer(layer,rr)
            except Exception as e:rr.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:400])
    a.output.parent.mkdir(parents=True,exist_ok=True)
    a.output.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding="utf8")
    # Full geometry remains in the evidence artifact; keep logs bounded.
    print("APEX_039A54_VECTOR_LINEAGE "+json.dumps(r,ensure_ascii=True)[:100000])
if __name__=="__main__":main()
