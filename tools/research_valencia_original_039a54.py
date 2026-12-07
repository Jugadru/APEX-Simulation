"""39A.5.4: bounded official-source discovery; never promote WMS or catalog claims."""
import argparse
import hashlib
import json
import re
from pathlib import Path
from html.parser import HTMLParser
from urllib.parse import urljoin, urlsplit, urlencode
from urllib.request import Request, build_opener, HTTPRedirectHandler
from xml.etree import ElementTree as ET

AOI = (728064, 4369408, 732160, 4372480)
PRODUCT = "0202_2012CVAL0050"
INDEX = "https://descargas.icv.gva.es/00/geoprocesos/descarga/index.php?tipo=hoja&formato=tiffrgb&recurso=" + PRODUCT
META = "https://catalogo.icv.gva.es/geonetwork/srv/api/records/spaicv0202_2012CVAL0050/formatters/xml"
CATALOG = "https://dadesobertes.gva.es/dataset/ortofoto-de-2012-pnoa-de-la-comunitat-valenciana-en-rgb-y-50-cm-de-resolucion"
WFS = "https://terramapas.icv.gva.es/0104_DistribucionSeries"
HOSTS = {"descargas.icv.gva.es","catalogo.icv.gva.es","dadesobertes.gva.es","terramapas.icv.gva.es","icvficherosweb.icv.gva.es"}
LIMIT = 8 * 1024 * 1024

def allowed(url):
    p = urlsplit(url)
    return p.scheme == "https" and p.netloc in HOSTS and not p.username and not p.password

class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None

def fetch(url, limit=LIMIT):
    if not allowed(url):
        raise ValueError("unapproved source")
    with build_opener(NoRedirect()).open(Request(url, headers={"User-Agent":"APEX historical cartography research"}), timeout=25) as res:
        raw = res.read(limit+1)
        if len(raw)>limit:
            raise ValueError("response size limit")
        return raw, {"url":url,"sha256":hashlib.sha256(raw).hexdigest(),"bytes":len(raw),"mime":res.headers.get_content_type(),"http":res.status}

class Links(HTMLParser):
    def __init__(self, base):
        super().__init__()
        self.base=base
        self.links=[]
    def handle_starttag(self, tag, attrs):
        for k,v in attrs:
            if k in ("href","src","action") and v:
                u=urljoin(self.base,v)
                if allowed(u):
                    self.links.append(u)

def xmlroot(raw):
    if b"<!DOCTYPE" in raw.upper() or b"<!ENTITY" in raw.upper():
        raise ValueError("DTD not accepted")
    return ET.fromstring(raw)

def sheet_types(raw):
    root=xmlroot(raw)
    if root.tag.rsplit("}",1)[-1]!="WFS_Capabilities":
        raise ValueError("not WFS capabilities")
    return sorted({e.text for f in root.iter() if f.tag.rsplit("}",1)[-1]=="FeatureType" for e in f if e.tag.rsplit("}",1)[-1]=="Name" and e.text and re.search(r"(?:CV10|MTN10|10000|10K)(?![0-9])",e.text,re.I)})

def inspect_raster(path):
    import rasterio
    from shapely.geometry import box
    with rasterio.open(path) as ds:
        if ds.driver!="GTiff" or ds.crs is None or ds.crs.to_epsg()!=25830:
            raise ValueError("not original-candidate GeoTIFF in expected CRS")
        if ds.count!=3 or ds.dtypes!=("uint8",)*3:
            raise ValueError("not declared RGB 8 bit product")
        t=ds.transform
        if not (t.a>0 and t.e<0 and t.b==0 and t.d==0):
            raise ValueError("unexpected affine")
        if not box(*ds.bounds).intersects(box(*AOI)):
            raise ValueError("outside research envelope")
        return {"crs":"EPSG:25830","width":ds.width,"height":ds.height,"pixel_spacing_m":[t.a,-t.e],"bounds":list(ds.bounds),"transform":list(t),"tags":ds.tags(),"capture_date_verified":False,"positional_accuracy_verified":False}

def self_test():
    checks=0
    for u,expected in [(INDEX,True),("http://descargas.icv.gva.es/x",False),("https://descargas.icv.gva.es.evil.test/x",False),("https://descargas.icv.gva.es@evil.test/x",False)]:
        assert allowed(u)==expected; checks+=1
    h=Links(INDEX);h.feed('<a href="/a.tif">a</a><a href="https://evil.test/a.tif">b</a>')
    assert h.links==["https://descargas.icv.gva.es/a.tif"]; checks+=1
    fixture=b"<WFS_Capabilities><FeatureType><Name>CV10</Name></FeatureType><FeatureType><Name>CV100</Name></FeatureType></WFS_Capabilities>"
    assert sheet_types(fixture)==["CV10"];checks+=1
    try: xmlroot(b'<!DOCTYPE x><x/>')
    except ValueError: checks+=1
    else: raise AssertionError("DTD accepted")
    import tempfile
    import numpy as np
    import rasterio
    from rasterio.transform import from_origin
    with tempfile.TemporaryDirectory() as tmp:
        f=Path(tmp)/"synthetic.tif"
        with rasterio.open(f,"w",driver="GTiff",width=2,height=2,count=3,dtype="uint8",crs="EPSG:25830",transform=from_origin(AOI[0],AOI[3],.5,.5)) as ds:
            ds.write(np.zeros((3,2,2),dtype="uint8"))
        a=inspect_raster(f)
        assert a["pixel_spacing_m"]==[.5,.5] and not a["capture_date_verified"];checks+=1
        try: inspect_raster(Path(tmp)/"missing.tif")
        except rasterio.errors.RasterioIOError: checks+=1
        else: raise AssertionError("missing raster accepted")
    return checks

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--self-test-only",action="store_true")
    args=parser.parse_args()
    report={"checkpoint":"39A.5.4","self_tests":self_test(),"aoi_epsg25830":AOI,"product":PRODUCT,"original_raster_acquired":False,"capture_date_verified":False,"positional_accuracy_verified":False,"redistribution_authorized":False,"sporting_ready":False,"motion_authorized":False,"requests":{},"sheet_candidates":[],"original_tiff_candidates":[]}
    if not args.self_test_only:
        raw_res={}
        cap=WFS+"?"+urlencode({"service":"WFS","request":"GetCapabilities","version":"2.0.0"})
        for key,url in (("catalog",CATALOG),("index",INDEX),("metadata",META),("sheet_capabilities",cap)):
            try:
                raw,rec=fetch(url);raw_res[key]=raw
                report["requests"][key]=rec
            except Exception as exc:
                report["requests"][key]={"url":url,"status":"BLOCKED","error":type(exc).__name__,"detail":str(exc)[:350]}
        if "index" in raw_res:
            h=Links(INDEX);h.feed(raw_res["index"].decode("utf8",errors="replace"))
            report["index_links"]=sorted(set(h.links))[:150]
            report["original_tiff_candidates"]=[u for u in sorted(set(h.links)) if PRODUCT.lower() in u.lower() and urlsplit(u).path.lower().endswith((".tif",".tiff"))][:150]
        if "metadata" in raw_res:
            try:
                root=xmlroot(raw_res["metadata"])
                report["metadata_root"]=root.tag
                report["metadata_candidates"]=[{"tag":e.tag.rsplit("}",1)[-1],"value":e.text.strip()[:400]} for e in root.iter() if e.text and e.text.strip() and re.search(r"date|time|accuracy|constraint|license|distance|statement",e.tag,re.I)][:100]
            except Exception as exc: report["metadata_parse_error"]=str(exc)[:300]
        if "sheet_capabilities" in raw_res:
            try:
                types=sheet_types(raw_res["sheet_capabilities"])
                report["sheet_types"]=types
                # Query only actual advertised candidate layers; preserve attributes for manual identity check.
                for layer in types[:3]:
                    u=WFS+"?"+urlencode({"service":"WFS","version":"2.0.0","request":"GetFeature","typeNames":layer,"srsName":"EPSG:25830","bbox":",".join(map(str,AOI))+",EPSG:25830","count":50,"outputFormat":"application/json"})
                    try:
                        b,rec=fetch(u); obj=json.loads(b)
                        if obj.get("type")!="FeatureCollection": raise ValueError("not GeoJSON")
                        rec["features_returned"]=len(obj["features"])
                        rec["numberMatched"]=obj.get("numberMatched")
                        report["requests"]["sheet:"+layer]=rec
                        from shapely.geometry import shape,box
                        for f in obj["features"]:
                            g=shape(f["geometry"])
                            if not g.is_valid or not g.intersects(box(*AOI)): continue
                            report["sheet_candidates"].append({"layer":layer,"id":f.get("id"),"bounds":list(g.bounds),"properties":f.get("properties")})
                    except Exception as exc: report["requests"]["sheet:"+layer]={"url":u,"status":"BLOCKED","detail":str(exc)[:350]}
            except Exception as exc: report["sheet_parse_error"]=str(exc)[:300]
    report["acquisition_status"]="BLOCKED" if not report["original_raster_acquired"] else "RESEARCH_ONLY"
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding="utf8")
    print("APEX_039A54_DISCOVERY "+json.dumps(report,ensure_ascii=True))
    print("APEX_039A54_SELF_TEST_PASS",report["self_tests"])

if __name__=="__main__":
    main()
