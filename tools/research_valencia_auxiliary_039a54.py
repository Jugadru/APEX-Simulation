"""Targeted 39A.5.4 auxiliary polygon and geodetic reference audit.
CNIG mosaic lineage is not automatically ICV lineage. No raw imagery publication.
"""
import argparse
import datetime
import hashlib
import io
import json
import re
import zipfile
from pathlib import PurePosixPath, Path
from urllib.parse import urlencode, urlsplit
import shapefile
from shapely.geometry import shape, box
from shapely.ops import transform, unary_union
from pyproj import CRS, Transformer
from research_valencia_original_039a54 import AOI
from research_valencia_remaining_039a54 import PublicSession, parse, CNIG_FAMILY
from research_valencia_transport_039a541 import get
from research_valencia_reference_039a54 import WFS, points_receipt

AUX="https://centrodedescargas.cnig.es/CentroDescargas/documentos/PNOA_Historico_documentacion.zip"
AUX_HASH="296d4a9177ca6f4fb28d9e00562a108fada94094d2917e23283b86bfec4679bf"
INNER="Resoluciones_y_Fechas_PNOA2012.zip"
AREA=box(*AOI)
LAYERS=("RED_REGENTE","RED_ROI")

def digest(b):return hashlib.sha256(b).hexdigest()

def archive(raw,limit=64*1024*1024):
    z=zipfile.ZipFile(io.BytesIO(raw))
    members=z.infolist()
    if len(members)>4000 or sum(x.file_size for x in members)>limit:
        z.close();raise ValueError("expanded archive exceeds budget")
    names=[x.filename for x in members]
    if len(names)!=len(set(names)) or any(PurePosixPath(n).is_absolute() or ".." in PurePosixPath(n).parts or "\\" in n for n in names):
        z.close();raise ValueError("unsafe or duplicate archive path")
    if z.testzip() is not None:
        z.close();raise ValueError("archive CRC mismatch")
    return z

def value(v):
    if isinstance(v,(datetime.date,datetime.datetime)):return v.isoformat()
    if v is None or isinstance(v,(str,int,float,bool)):return v
    return str(v)

def inspect_inner(raw):
    result={"inner_sha256":digest(raw),"inner_bytes":len(raw),"layers":[]}
    with archive(raw) as z:
        members=z.namelist()
        result["members"]=[{"name":n,"bytes":z.getinfo(n).file_size,"sha256":digest(z.read(n))} for n in members if not n.endswith("/")]
        for n in members:
            if not n.lower().endswith(".shp"):continue
            stem=n[:-4]
            paths={x.rsplit(".",1)[-1].lower():x for x in members if x.rsplit(".",1)[0].lower()==stem.lower()}
            row={"name":n,"status":"BLOCKED"}
            result["layers"].append(row)
            try:
                if not {"shp","shx","dbf","prj"}.issubset(paths):raise ValueError("missing mandatory shapefile components or CRS")
                crs=CRS.from_wkt(z.read(paths["prj"]).decode("utf-8-sig"))
                tr=Transformer.from_crs(crs,"EPSG:25830",always_xy=True)
                encoding=z.read(paths["cpg"]).decode("ascii").strip() if "cpg" in paths else "latin1"
                if encoding=="65001":encoding="utf-8"
                if encoding=="1252":encoding="cp1252"
                with shapefile.Reader(shp=io.BytesIO(z.read(n)),shx=io.BytesIO(z.read(paths["shx"])),dbf=io.BytesIO(z.read(paths["dbf"])),encoding=encoding) as sf:
                    if len(sf)>100000:raise ValueError("feature count budget")
                    row.update(crs=crs.to_string(),field_schema=[list(f) for f in sf.fields[1:]],feature_count=len(sf),encoding=encoding,records=[])
                    allg=[]
                    for sr in sf.iterShapeRecords():
                        g=shape(sr.shape.__geo_interface__)
                        if g.geom_type not in ("Polygon","MultiPolygon") or g.is_empty or not g.is_valid:continue
                        g=transform(tr.transform,g)
                        if not g.is_valid:continue
                        q=g.intersection(AREA)
                        if q.area<=0:continue
                        allg.append(q)
                        attrs={k:value(v) for k,v in sr.record.as_dict().items()}
                        row["records"].append({"record_index":sr.record.oid,"attributes":attrs,"intersection_area_m2":q.area,"aoi_fraction":q.area/AREA.area,"bounds_epsg25830":list(q.bounds)})
                    row["covered_area_fraction"]=unary_union(allg).area/AREA.area if allg else 0
                    row["status"]="parsed"
            except Exception as e:row.update(error=type(e).__name__,detail=str(e)[:240])
    result["cnig_dates_require_field_semantic_review"]=True
    result["icv_pixel_lineage_verified"]=False
    return result

def inspect_aux(report):
    rr={};report["auxiliary_transfer"]=rr
    raw=PublicSession().request(AUX,rr,limit=8*1024*1024)
    if digest(raw)!=AUX_HASH:raise ValueError("official auxiliary archive changed; review new source before acceptance")
    with archive(raw) as z:
        if INNER not in z.namelist():raise ValueError("missing verified 2012 member")
        report["auxiliary_2012"]=inspect_inner(z.read(INNER))

def geodetic_alternative(report):
    t=Transformer.from_crs("EPSG:25830","OGC:CRS84",always_xy=True)
    bb=t.transform_bounds(AOI[0]-2000,AOI[1]-2000,AOI[2]+2000,AOI[3]+2000,densify_pts=21)
    report["geodetic_geographic_bbox"]=list(bb)
    results=[]
    for layer in LAYERS:
        rr={"layer":layer};results.append(rr)
        try:
            q={"service":"WFS","version":"2.0.0","request":"GetFeature","typeNames":layer,"srsName":"urn:ogc:def:crs:OGC:1.3:CRS84","bbox":",".join(map(str,bb))+",urn:ogc:def:crs:OGC:1.3:CRS84","outputFormat":"application/json","count":1000}
            raw=get(WFS+"?"+urlencode(q),rr)
            rr["receipt"]=points_receipt(raw,layer)
        except Exception as e:rr.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:240])
    report["geodetic_alternative_queries"]=results
    # No point is promoted simply because it occurs in a geodetic catalogue.
    report["absolute_accuracy"]={"status":"BLOCKED","eligible_independent_checkpoints":0,"rmse_x_m":None,"rmse_y_m":None}

def roi_catalog(report):
    """Historical survey catalogue; never treat sheet membership as independence."""
    rr={};report["roi_2012_catalog"]=rr
    url="https://centrodedescargas.cnig.es/CentroDescargas/detalleArchivo?sec=9000002"
    s=PublicSession()
    raw=s.request(url,rr)
    p=parse(raw,rr["final_url"])
    rr["spreadsheet_links"]=[u for u in sorted(set(p.links)) if urlsplit(u).path.lower().endswith((".xls",".xlsx",".zip")) and not urlsplit(u).query and urlsplit(u).netloc=="centrodedescargas.cnig.es"][:20]
    rr["catalog_reference"]="https://datos.gob.es/es/catalogo/e00125901-spaignroi201307150000"
    rr["catalog_fragments"]=[" ".join(t.split())[:400] for t in p.text if re.search(r"octubre|v[eé]rtices|ETRS89|MTN50",t,re.I)][:15]
    rr["independent_checkpoint_count"]=0
    rr["catalog_replacement"]="REDGE; detail 9000002 is ROI.ZIP, publication date 2023-11-01, not verified historical 2012 survey export"
    rr["named_archive_observed"]="ROI.ZIP" in " ".join(p.text)

# Exact filenames observed in the successful auxiliary report.
SEARCH_SCRIPTS=("funciones.js","hojas50.js","configVisor.js","wicket_new.js","menunew.js","arriba.js")
def select_search_scripts(urls):
    by_name={}
    for u in urls:
        q=urlsplit(u)
        n=PurePosixPath(q.path).name
        if q.scheme=="https" and q.netloc=="centrodedescargas.cnig.es" and q.path=="/CentroDescargas/js/"+n and not q.query and not q.fragment and n in SEARCH_SCRIPTS:
            by_name[n]=u
    return [by_name[n] for n in SEARCH_SCRIPTS if n in by_name]

def cnig_protocol(report):
    """Inspect real public search JS, rather than resubmit the known ineffective form."""
    s=PublicSession();rec={};report["cnig_search_protocol"]=rec
    raw=s.request(CNIG_FAMILY,rec)
    p=parse(raw,rec["final_url"])
    rec["public_script_paths"]=[urlsplit(u).path for u in p.scripts]
    selected=select_search_scripts(p.scripts)
    rec["relevant_public_scripts"]=[]
    for u in selected[:6]:
        rr={};rec["relevant_public_scripts"].append(rr)
        try:
            js=s.request(u,rr,limit=2*1024*1024).decode("utf8",errors="replace")
            # Only code excerpts surrounding public sheet search field or submit logic;
            # do not log session values, cookies or request tokens.
            matches=list(re.finditer(r"\b(?:numHoja|codSerie|codFamilia|filtroTodaEsp|buscarCatalogo|buscadorCatalogo)\b",js,re.I))
            rr["public_search_occurrences"]=len(matches)
            rr["public_search_excerpts"]=[js[max(0,m.start()-100):min(len(js),m.end()+130)] for m in matches[:12]]
        except Exception as e:rr.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:240])
    # Only inspect an observed public search route, not hidden download identifiers.
    rr={};report["cnig_listing_probe"]=rr
    try:
        # Same public catalog route family pattern published by the CNIG for PNOAP.
        # PNOAH is confirmed product code; this is a query hypothesis, not a file URL.
        url="https://centrodedescargas.cnig.es/CentroDescargas/buscar.do?"+urlencode({"filtro.codFamilia":"PNOAH"})
        raw=s.request(url,rr)
        q=parse(raw,rr["final_url"])
        from research_valencia_remaining_039a54 import candidate_names, exact_links
        rr["named_candidates"]=candidate_names(q)
        rr["exact_direct_links"]=[{"filename":n,"url":u} for n,u in exact_links(q)]
        rr["public_forms"]=[{"action":urlsplit(f["action"]).path,"method":f["method"],"field_names":sorted(f["fields"])} for f in q.forms][:20]
        rr["search_filter_names"]=sorted(set(re.findall(r'\bname\s*=\s*["\x27](filtro\.[A-Za-z0-9_.]+)["\x27]',raw.decode("utf8",errors="replace"))))[:60]
        # The actual listing form (observed in dce1ddc) includes both sheet filters.
        # Use its declared action, no hidden download identifiers or state.
        forms=[f for f in q.forms if f["method"]=="post" and urlsplit(f["action"]).path=="/CentroDescargas/buscar.do" and {"codSerie","numHoja","filtroNumHoja","numHoja25","keySearch"}.issubset(f["fields"])]
        if len(forms)==1:
            search={};report["cnig_listing_sheet_query"]=search
            fields={"codSerie":"PNOAH","numHoja":"722","filtroNumHoja":"722","keySearch":"2012"}
            raw=s.request(forms[0]["action"],search,fields=fields)
            result=parse(raw,search["final_url"])
            search["submitted_public_fields"]=fields
            search["named_candidates"]=candidate_names(result)
            search["exact_direct_links"]=[{"filename":n,"url":u} for n,u in exact_links(result)]
            search["body_changed_from_listing"]=search["sha256"]!=rr["sha256"]
            # Only public literal TIFF links, never construct a download ID.
            import tempfile
            from research_valencia_browser_039a543 import raster_receipt
            report["cnig_listing_originals"]=[]
            for n,u in exact_links(result)[:2]:
                rec={"filename":n};report["cnig_listing_originals"].append(rec)
                with tempfile.TemporaryDirectory() as tmp:
                    path=Path(tmp)/n
                    try:
                        s.request(u,rec,path=path,limit=256*1024*1024)
                        if PurePosixPath(urlsplit(rec["final_url"]).path).name!=n:raise ValueError("filename mismatch")
                        raster,_=raster_receipt(path,"CNIG",n,[])
                        if raster["sha256"]!=rec["sha256"]:raise ValueError("transfer hash mismatch")
                        rec.update(status="received_validated_candidate",raster=raster)
                    except Exception as e:rec.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:240])
        # No claim of successful filtering merely from HTTP200.
    except Exception as e:rr.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:240])
    report["cnig_cog_acquired"]=any(x.get("status")=="received_validated_candidate" and x.get("raster",{}).get("layout_tag")=="COG" for x in report.get("cnig_listing_originals",[]))

def survey_sheet_inventory(report):
    """Public IGN monument sheets: source bytes only, no automatic checkpoint promotion."""
    from urllib.request import Request,build_opener
    from urllib.parse import urljoin
    from html.parser import HTMLParser
    from research_valencia_original_039a54 import NoRedirect
    root="https://datos-geodesia.ign.es/Red_Geodesica/Hoja0722/"
    def acquire(url,limit):
        q=urlsplit(url)
        if q.scheme!="https" or q.netloc!="datos-geodesia.ign.es" or q.query or q.fragment or not (url==root or re.fullmatch(re.escape(root)+r"0722[0-9]{2}\.pdf",url)):
            raise ValueError("not an observed official sheet resource")
        with build_opener(NoRedirect()).open(Request(url,headers={"User-Agent":"APEX historical cartography research"}),timeout=25) as res:
            if res.status!=200 or res.geturl()!=url:raise ValueError("unexpected response")
            data=res.read(limit+1)
            if len(data)>limit:raise ValueError("resource exceeds budget")
            return data,{"url":url,"bytes":len(data),"sha256":digest(data),"http":res.status}
    class Links(HTMLParser):
        def __init__(self):super().__init__();self.links=[]
        def handle_starttag(self,tag,attrs):
            if tag=="a" and dict(attrs).get("href"):
                u=urljoin(root,dict(attrs)["href"])
                if re.fullmatch(re.escape(root)+r"0722[0-9]{2}\.pdf",u):self.links.append(u)
    raw,rr=acquire(root,1024*1024)
    p=Links();p.feed(raw.decode("utf8",errors="replace"))
    report["survey_sheet_directory"]=rr
    urls=sorted(set(p.links))
    report["survey_sheet_pdf_inventory"]=urls
    report["survey_sheet_pdf_receipts"]=[]
    if len(urls)>20:raise ValueError("unexpected sheet inventory")
    for u in urls:
        rec={"url":u}
        try:
            data,rec=acquire(u,4*1024*1024)
            if not data.startswith(b"%PDF-"):raise ValueError("not PDF")
            rec["status"]="received_pdf_bytes"
            try:
                from research_valencia_survey_039a54 import inspect_pdf
                rec["survey_candidate"]=inspect_pdf(data,PurePosixPath(urlsplit(u).path).stem)
            except Exception as exc:
                rec["survey_parse_status"]="BLOCKED"
                rec["survey_parse_error"]={"type":type(exc).__name__,"detail":str(exc)[:240]}
        except Exception as e:rec.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:200])
        report["survey_sheet_pdf_receipts"].append(rec)
    report["survey_checkpoint_gate"]={"eligible":0,"status":"BLOCKED","reason":"document acquisition does not establish image correspondence or independence"}

def tests():
    checks=[]
    def check(n,v):assert v,n;checks.append(n)
    b=io.BytesIO()
    with zipfile.ZipFile(b,"w") as z:z.writestr("../escape.txt","fixture")
    try:archive(b.getvalue())
    except ValueError:check("archive_path_guard",True)
    else:raise AssertionError("path guard")
    shp,shx,dbf=io.BytesIO(),io.BytesIO(),io.BytesIO()
    with shapefile.Writer(shp=shp,shx=shx,dbf=dbf,shapeType=shapefile.POLYGON) as w:
        w.field("FECHA","D");w.field("GSD","N",decimal=2)
        x,y,X,Y=AOI
        w.poly([[(x,y),(x,Y),(X,Y),(X,y),(x,y)]])
        w.record(datetime.date(2012,7,20),.5)
    b=io.BytesIO()
    with zipfile.ZipFile(b,"w") as z:
        for k,v in [("shp",shp.getvalue()),("shx",shx.getvalue()),("dbf",dbf.getvalue()),("prj",CRS.from_epsg(25830).to_wkt().encode("utf-8-sig"))]:z.writestr("fixture."+k,v)
    q=inspect_inner(b.getvalue())
    assert q["layers"] and q["layers"][0]["status"]=="parsed", q["layers"]
    check("nested_shapefile_intersection",q["layers"][0]["covered_area_fraction"]==1)
    check("date_attribute_preserved",q["layers"][0]["records"][0]["attributes"]["FECHA"]=="2012-07-20")
    check("no_icv_lineage_assumption",not q["icv_pixel_lineage_verified"])
    base="https://centrodedescargas.cnig.es/CentroDescargas/"
    check("select_actual_search_scripts",select_search_scripts([base+"proj4js/proj4.js",base+"js/funciones.js",base+"js/hojas50.js",base+"js/funciones.js"])==[base+"js/funciones.js",base+"js/hojas50.js"])
    check("reject_unapproved_script_origin",not select_search_scripts(["https://evil.test/CentroDescargas/js/funciones.js",base+"js/funciones.js?x=1"]))
    from research_valencia_survey_039a54 import tests as survey_tests
    return checks+survey_tests()

def main():
    a=argparse.ArgumentParser();a.add_argument("--output",type=Path,required=True);a.add_argument("--self-test-only",action="store_true");p=a.parse_args()
    p.output.parent.mkdir(parents=True,exist_ok=True)
    r={"checkpoint":"39A.5.4.auxiliary","self_tests":tests(),"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED"}
    def save():
        p.output.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding="utf8")
        print("APEX_039A54_AUXILIARY "+json.dumps(r,ensure_ascii=True),flush=True)
    save()
    if p.self_test_only:return
    for name,fn in [("auxiliary",inspect_aux),("geodetic",geodetic_alternative),("roi_catalog",roi_catalog),("survey_sheet",survey_sheet_inventory),("cnig_protocol",cnig_protocol)]:
        try:fn(r)
        except Exception as e:r[name+"_error"]={"type":type(e).__name__,"detail":str(e)[:240]}
        save()
if __name__=="__main__":main()
