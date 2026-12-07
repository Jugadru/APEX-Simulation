"""39A.5.4.1: diagnose real 302 and WFS inventory, acquire only identity-linked TIFFs.
No public upload of imagery; hashes and metadata only. Never certify survey accuracy.
"""
import argparse
import hashlib
import json
import re
import tempfile
import time
from pathlib import Path
from urllib.parse import urlsplit, urljoin, urlencode, unquote
from urllib.request import Request, build_opener
from urllib.error import HTTPError
from research_valencia_original_039a54 import (
    AOI, INDEX, META, CATALOG, WFS, PRODUCT, HOSTS, LIMIT,
    NoRedirect, Links, xmlroot, inspect_raster, self_test, allowed,
)

IGN_GRID = "https://www.ign.es/wms-inspire/cuadriculas"
FLIGHT = "https://wms-fototeca.idee.es/fototeca"
CNIG = "https://centrodedescargas.cnig.es/CentroDescargas/catalogo.do?Serie=PNOAH"
LICENSE = "https://www.ign.es/web/ign/portal/politica-datos"
TECH = "https://pnoa.ign.es/pnoa-imagen/especificaciones-tecnicas-pnoa-anual-y-otros-productos"
CKAN = "https://dadesobertes.gva.es/api/3/action/package_show?id=ortofoto-de-2012-pnoa-de-la-comunitat-valenciana-en-rgb-y-50-cm-de-resolucion"
# Explicit public hosts only, no arbitrary redirects, credentials, ports or downgrade.
EXTRA = {"www.ign.es","wms-fototeca.idee.es","centrodedescargas.cnig.es","pnoa.ign.es"}
MAX_FILE=256*1024*1024
MAX_TOTAL=512*1024*1024

def approved(url):
    p=urlsplit(url)
    return p.scheme=="https" and p.netloc in HOSTS|EXTRA and not p.username and not p.password

def get(url, rec, limit=LIMIT, path=None):
    rec.update(url=url, redirects=[])
    start=time.monotonic()
    for _ in range(4):
        if not approved(url):
            raise ValueError("destination not approved")
        try:
            response=build_opener(NoRedirect()).open(Request(url,headers={"User-Agent":"APEX historical cartography research"}),timeout=25)
        except HTTPError as exc:
            if exc.code not in (301,302,303,307,308) or not exc.headers.get("Location"):
                raise
            target=urljoin(url,exc.headers["Location"])
            rec["redirects"].append({"status":exc.code,"from":url,"to":target})
            exc.close()
            if not approved(target):
                raise ValueError("redirect outside HTTPS allowlist")
            url=target
            continue
        with response as res:
            if res.status!=200:
                raise ValueError("unexpected HTTP status")
            rec.update(final_url=url,http=res.status,mime=res.headers.get_content_type())
            h=hashlib.sha256()
            n=0
            chunks=[]
            sink=path.open("wb") if path else None
            try:
                while True:
                    b=res.read(1024*1024)
                    if not b: break
                    n+=len(b)
                    if n>limit or time.monotonic()-start>120:
                        raise ValueError("bounded transfer exceeded")
                    h.update(b)
                    if sink: sink.write(b)
                    else: chunks.append(b)
            finally:
                if sink: sink.close()
            rec.update(bytes=n,sha256=h.hexdigest(),status="received")
            return b"".join(chunks) if not path else None
    raise ValueError("redirect limit")

def local(e):
    return e.tag.rsplit("}",1)[-1]

def layers(raw, tag):
    root=xmlroot(raw)
    if local(root) not in ("WFS_Capabilities","WMS_Capabilities","WMT_MS_Capabilities"):
        raise ValueError("not capabilities")
    rows=[]
    for e in root.iter():
        if local(e)!=tag: continue
        d={local(c):c.text.strip() for c in e if local(c) in ("Name","Title","Abstract","DefaultCRS","DefaultSRS") and c.text}
        if "Name" in d:
            d["queryable"]=e.attrib.get("queryable")
            rows.append(d)
    return rows

def is10(row):
    # Names alone failed. Match scale in title/abstract including punctuation or MTN_10.
    s=" ".join(row.get(k,"") for k in ("Name","Title","Abstract"))
    return bool(re.search(r"\b(?:CV|MTN)[ _.-]*10(?![0-9])|1\s*:\s*10[ .]?000(?![0-9])|\b10000\b|\b10K\b",s,re.I))

def normal(s):
    return re.sub(r"[^A-Z0-9]","",s.upper())

def product_link(url):
    return approved(url) and normal(PRODUCT) in normal(unquote(urlsplit(url).path)) and urlsplit(url).path.lower().endswith((".tif",".tiff"))

def sheet_codes(props):
    # No arbitrary numbers from area, year, scale or IDs.
    out=set()
    for k,v in props.items():
        if re.search(r"(hoja|full|sheet|mtn10)",k,re.I) and isinstance(v,(str,int)) and not isinstance(v,bool):
            s=str(v).strip()
            if re.fullmatch(r"[0-9]{3,5}(?:[-_][0-9]{1,2}){1,2}",s):
                out.add(s)
    return out

def matches_sheet(url, code):
    # Require exact separator-delimited identifier in filename, not substring.
    stem=Path(unquote(urlsplit(url).path)).stem
    pattern=r"(?<![0-9])"+r"[-_]".join(map(re.escape,re.split("[-_]",code)))+r"(?![0-9])"
    return bool(re.search(pattern,stem))

def query(base, **params):
    return base+"?"+urlencode(params)

def feature_polygons(obj):
    from shapely.geometry import shape,box
    from shapely.ops import transform
    from pyproj import Transformer
    if obj.get("type")!="FeatureCollection": raise ValueError("not GeoJSON")
    # RFC7946 absent CRS means longitude/latitude; projected response must declare CRS.
    crs=obj.get("crs")
    name=crs.get("properties",{}).get("name","") if isinstance(crs,dict) else ""
    if crs is None or name in ("urn:ogc:def:crs:OGC:1.3:CRS84","OGC:CRS84","EPSG:4326","urn:ogc:def:crs:EPSG::4326"):
        convert=Transformer.from_crs("OGC:CRS84","EPSG:25830",always_xy=True).transform
    elif name in ("EPSG:25830","urn:ogc:def:crs:EPSG::25830"):
        convert=None
    else:
        raise ValueError("unknown CRS")
    area=box(*AOI)
    result=[]
    for f in obj["features"]:
        g=shape(f["geometry"])
        if not g.is_valid or g.geom_type not in ("Polygon","MultiPolygon") or g.is_empty: continue
        if convert:
            if not (-180<=g.bounds[0]<=g.bounds[2]<=180 and -90<=g.bounds[1]<=g.bounds[3]<=90):
                raise ValueError("unlabelled projected coordinates")
            g=transform(convert,g)
        if g.intersection(area).area>0:
            result.append((f,g))
    return result

def tests():
    assert approved(INDEX) and approved(FLIGHT)
    assert not approved("https://descargas.icv.gva.es.evil.test/a")
    assert not approved("http://descargas.icv.gva.es/a")
    assert not approved("https://descargas.icv.gva.es:444/a")
    assert is10({"Name":"Distribucion.MTN_10"}) and not is10({"Name":"CV100"})
    assert is10({"Title":"Hojas 1:10.000"})
    raw=b'<WFS_Capabilities xmlns="urn:test"><FeatureType><Name>a</Name><Title>1:10.000</Title></FeatureType></WFS_Capabilities>'
    assert layers(raw,"FeatureType")[0]["Name"]=="a"
    assert sheet_codes({"hoja":"0722-3-4","year":2012,"area":"0722-3-4"})=={"0722-3-4"}
    assert matches_sheet("https://descargas.icv.gva.es/x_0722_3_4.tif","0722-3-4")
    assert not matches_sheet("https://descargas.icv.gva.es/x_0722_3_45.tif","0722-3-4")
    assert product_link("https://descargas.icv.gva.es/0202-2012CVAL0050/abc.tif")
    assert not product_link("https://descargas.icv.gva.es/2022/abc.tif")
    from shapely.geometry import box,mapping
    f={"type":"Feature","properties":{},"geometry":mapping(box(AOI[0],AOI[1],AOI[0]+100,AOI[1]+100))}
    data={"type":"FeatureCollection","crs":{"properties":{"name":"EPSG:25830"}},"features":[f]}
    assert len(feature_polygons(data))==1
    del data["crs"]
    try: feature_polygons(data)
    except ValueError: pass
    else: raise AssertionError("unlabelled projected coordinates accepted")
    return 14

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--self-test-only",action="store_true")
    a=p.parse_args()
    report={"checkpoint":"39A.5.4.1","old_self_tests":self_test(),"new_self_tests":tests(),
            "requests":{},"wfs_inventory":[],"sheet_candidates":[],"download_candidates":[],"files":[],
            "original_raster_acquired":False,"aoi_coverage_verified":False,"capture_date_verified":False,
            "positional_accuracy_verified":False,"redistribution_authorized":False,"sporting_ready":False,
            "motion_authorized":False,"source_lineage":"ICV and IGN PNOA; independence not established"}
    def probe(label,url):
        rec={}
        report["requests"][label]=rec
        try: return get(url,rec)
        except Exception as exc:
            rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:250]);return None
    if not a.self_test_only:
        from shapely.geometry import box
        from shapely.ops import unary_union
        all_links=set()
        for name,url in (("index",INDEX),("catalog",CATALOG),("ckan",CKAN),("metadata",META),
                         ("ign_catalog",CNIG),("ign_license",LICENSE),("ign_specs",TECH)):
            raw=probe(name,url)
            if raw is None: continue
            rec=report["requests"][name]
            if name=="ckan":
                try:
                    j=json.loads(raw)["result"]
                    report["ckan_metadata"]={k:j.get(k) for k in ("id","title","license_id","license_title","license_url","metadata_modified")}
                    report["ckan_resources"]=[{k:x.get(k) for k in ("id","name","format","url")} for x in j.get("resources",[])]
                except Exception as exc: rec["parse_error"]=str(exc)[:250]
            elif name in ("index","catalog"):
                h=Links(rec["final_url"]);h.feed(raw.decode("utf8",errors="replace"))
                all_links.update(h.links)
                rec["links"]=sorted(set(h.links))[:200]
            elif name=="metadata":
                try:
                    root=xmlroot(raw)
                    rec["root"]=root.tag
                    rec["candidate_fields"]=[{"tag":local(e),"value":(e.text or "").strip()[:500]} for e in root.iter() if re.search(r"date|accuracy|constraint|license|statement",local(e),re.I) and (e.text or "").strip()][:100]
                except Exception as exc: rec["parse_error"]=str(exc)[:250]
        cap=probe("wfs_caps",query(WFS,service="WFS",request="GetCapabilities",version="2.0.0"))
        polys=[]
        if cap:
            try:
                rows=layers(cap,"FeatureType")
                report["wfs_inventory"]=rows
                for row in [r for r in rows if is10(r)][:3]:
                    name=row["Name"]
                    raw=probe("sheet:"+name,query(WFS,service="WFS",version="2.0.0",request="GetFeature",typeNames=name,srsName="EPSG:25830",bbox=",".join(map(str,AOI))+",EPSG:25830",count=50,outputFormat="application/json"))
                    if not raw: continue
                    try:
                        for f,g in feature_polygons(json.loads(raw)):
                            codes=sorted(sheet_codes(f.get("properties") or {}))
                            report["sheet_candidates"].append({"layer":name,"id":f.get("id"),"codes":codes,"bounds":list(g.bounds),"properties":f.get("properties")})
                            polys.append((codes,g))
                    except Exception as exc: report["requests"]["sheet:"+name]["parse_error"]=str(exc)[:250]
            except Exception as exc: report["wfs_error"]=str(exc)[:250]
        # Separate official grid and flight-footprint discovery. WMS GetFeatureInfo is a point sample,
        # not exhaustive footprint coverage or proven mosaic seam lineage.
        for name,base in (("ign_grid",IGN_GRID),("flight",FLIGHT)):
            raw=probe(name+"_caps",query(base,service="WMS",request="GetCapabilities",version="1.3.0"))
            if not raw: continue
            try:
                rows=layers(raw,"Layer")
                report[name+"_inventory"]=rows
                root=xmlroot(raw)
                formats=[e.text.strip() for parent in root.iter() if local(parent)=="GetFeatureInfo" for e in parent if local(e)=="Format" and e.text]
                fmt=next((f for f in formats if f in ("application/json","text/plain","text/xml","application/vnd.ogc.gml")),None)
                chosen=[r for r in rows if r["queryable"]=="1" and (re.search("2012"," ".join([r.get("Name",""),r.get("Title","")])) if name=="flight" else is10(r) or re.search(r"MTN[ _.-]*25(?![0-9])",r.get("Name",""),re.I))]
                if fmt:
                    for row in chosen[:2]:
                        layer=row["Name"]
                        for i,j in ((512,512),(256,256),(768,768)):
                            label=f"{name}:{layer}:{i}:{j}"
                            b=probe(label,query(base,SERVICE="WMS",VERSION="1.3.0",REQUEST="GetFeatureInfo",LAYERS=layer,QUERY_LAYERS=layer,STYLES="",CRS="EPSG:25830",BBOX=",".join(map(str,AOI)),WIDTH=1024,HEIGHT=1024,I=i,J=j,FORMAT="image/png",INFO_FORMAT=fmt,FEATURE_COUNT=10))
                            if b: report["requests"][label]["candidate_response"]=b.decode("utf8",errors="replace")[:12000]
            except Exception as exc: report[name+"_error"]=str(exc)[:250]
        # Only explicit official links tied to a geometrically intersecting sheet and exact product.
        candidates=[]
        for u in sorted(all_links):
            if not product_link(u): continue
            for codes,g in polys:
                for code in codes:
                    if matches_sheet(u,code):
                        candidates.append((u,code,g))
        report["download_candidates"]=[{"url":u,"sheet":c} for u,c,g in candidates]
        total=0
        good=[]
        seen=set()
        with tempfile.TemporaryDirectory() as tmp:
            for u,c,g in candidates:
                if u in seen or len(seen)>=4 or total>=MAX_TOTAL: continue
                seen.add(u)
                f=Path(tmp)/"candidate.tif"
                rec={"sheet":c}
                report["files"].append(rec)
                try:
                    get(u,rec,min(MAX_FILE,MAX_TOTAL-total),f)
                    total+=rec["bytes"]
                    if not product_link(rec["final_url"]): raise ValueError("final product identity not explicit")
                    raster=inspect_raster(f)
                    import rasterio
                    with rasterio.open(f) as ds:
                        if ds.width*ds.height>250_000_000: raise ValueError("decoded pixel budget")
                        if not box(*ds.bounds).intersects(g): raise ValueError("sheet/raster mismatch")
                        # Read every block to reject corrupt or truncated compressed data.
                        for _,w in ds.block_windows(1): ds.read(window=w)
                    rec.update(raster=raster,status="original_candidate_received_validated",raw_retained=False)
                    good.append(box(*raster["bounds"]))
                except Exception as exc: rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:250])
                finally:
                    f.unlink(missing_ok=True)
        report["original_raster_acquired"]=bool(good)
        # Bounds coverage is not valid-pixel coverage: keep authoritative coverage flag false.
        report["received_bounds_area_fraction"]=unary_union(good).intersection(box(*AOI)).area/box(*AOI).area if good else 0
    report["acquisition_status"]="BLOCKED"
    a.output.parent.mkdir(parents=True,exist_ok=True)
    a.output.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding="utf8")
    print("APEX_039A541_SUMMARY "+json.dumps({k:v for k,v in report.items() if k not in ("requests","wfs_inventory","ign_grid_inventory","flight_inventory")},ensure_ascii=True))
    print("APEX_039A541_SELF_TEST_PASS",report["old_self_tests"],report["new_self_tests"])

if __name__=="__main__":
    main()
