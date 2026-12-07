"""Acquire actual ICV TIFFs using the product WFS's public download fields.
No WMS substitution, guessed filename, UI bypass of access restrictions, or raw redistribution.
"""
import argparse
import hashlib
import json
import math
import re
import tempfile
from pathlib import Path
from urllib.parse import urlencode, urlsplit, urljoin, unquote
from html.parser import HTMLParser
import numpy as np
import rasterio
from rasterio.windows import Window
from shapely.geometry import shape, box
from shapely.ops import transform, unary_union
from pyproj import Transformer, CRS
from research_valencia_original_039a54 import AOI, PRODUCT
from research_valencia_transport_039a541 import get, approved, MAX_FILE, MAX_TOTAL
from research_valencia_browser_039a543 import raster_receipt, name_matches, cnig_name

BASE="https://terramapas.icv.gva.es/0202_2012CVAL0050"
QUERY={"service":"wfs","request":"GetFeature","version":"2.0.0","Typenames":"distribucion_descargas","srsName":"EPSG:3857","outputformat":"geojsonstream"}
WFS_URL=BASE+"?"+urlencode(QUERY)
EXPECTED={"0722_3-1":"455","0722_3-2":"456"}
AREA=box(*AOI)
CNIG="https://centrodedescargas.cnig.es/CentroDescargas/catalogo.do?Serie=PNOAH"
COLS=8192
ROWS=6144

def filename(s):
    if not isinstance(s,str) or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,180}\.tiff?",s,re.I):
        raise ValueError("invalid declared TIFF filename")
    return s

def safe_public_url(u):
    p=urlsplit(u)
    if not approved(u) or p.query or p.fragment or not p.path or ".." in unquote(p.path).split("/"):
        raise ValueError("unapproved or non-static public TIFF link")
    return u

def source_link(props):
    """Only exact official field values, or explicit directory+name from same record."""
    n=filename(props.get("nom_tiffrgb"))
    raw=props.get("link_tiffrgb")
    if not isinstance(raw,str) or not raw.strip(): raise ValueError("missing published TIFF link")
    raw=raw.strip()
    # An advertised directory is accepted only when it is an absolute official URL.
    if urlsplit(raw).scheme:
        u=raw
    elif raw.startswith("//"):
        u="https:"+raw
    else:
        loc=props.get("location_rgb")
        if not isinstance(loc,str) or not urlsplit(loc).scheme:
            raise ValueError("relative link without explicit official directory")
        u=urljoin(loc.rstrip("/")+"/",raw)
    # Use secure equivalent of explicit public HTTP link; never send requests over HTTP.
    if u.startswith("http://"):
        u="https://"+u[len("http://"):]
    safe_public_url(u)
    if unquote(Path(urlsplit(u).path).name)!=n:
        raise ValueError("download link does not match declared TIFF filename")
    return n,u

def parse_wfs(raw):
    o=json.loads(raw)
    if o.get("type")!="FeatureCollection" or len(o.get("features",[]))>30000:
        raise ValueError("invalid feature collection")
    declared=(o.get("crs") or {}).get("properties",{}).get("name")
    if not declared: raise ValueError("missing declared CRS")
    crs=CRS.from_user_input(declared)
    tr=Transformer.from_crs(crs,"EPSG:25830",always_xy=True)
    rows=[]; geoms=[]
    for f in o["features"]:
        if not f.get("geometry"): continue
        g=shape(f["geometry"])
        if g.geom_type not in ("Polygon","MultiPolygon") or g.is_empty or not g.is_valid: continue
        g=transform(tr.transform,g)
        if not g.is_valid or g.intersection(AREA).area<=0: continue
        props=f.get("properties") or {}
        code=str(props.get("hoja")); id_=str(props.get("id"))
        if EXPECTED.get(code)!=id_: raise ValueError("unexpected intersecting sheet identity")
        rec={"sheet":code,"id":id_,"bounds":list(g.bounds),"declared_pixel_spacing":props.get("escala_pix")}
        for k in ("nom_tiffrgb","link_tiffrgb","location_rgb"):
            v=props.get(k)
            # Retain public source fields only when no credentials, query, or fragment.
            if isinstance(v,str) and len(v)<=500 and not any(c in v for c in ("?","#","@","\n","\r")):
                rec[k]=v
        try:
            n,u=source_link(props)
            rec.update(filename=n,download_url=u,link_status="direct_public_link")
        except ValueError as exc:
            rec.update(link_status="BLOCKED",link_error=str(exc))
        rows.append(rec);geoms.append(g)
    if len(rows)!=2 or {x["sheet"] for x in rows}!=set(EXPECTED): raise ValueError("missing or duplicate expected sheets")
    fraction=unary_union(geoms).intersection(AREA).area/AREA.area
    if fraction<1-1e-9: raise ValueError("sheet polygons do not cover AOI")
    return sorted(rows,key=lambda x:x["sheet"]),fraction

def coverage(path,mask):
    """Exact source mask union on the existing 0.5 m lattice, no resampling."""
    with rasterio.open(path) as ds:
        t=ds.transform
        if ds.crs.to_epsg()!=25830 or abs(t.a-.5)>1e-9 or abs(t.e+.5)>1e-9 or t.b!=0 or t.d!=0:
            raise ValueError("raster not on 0.5m north-up grid")
        c=(t.c-AOI[0])/.5;r=(AOI[3]-t.f)/.5
        if abs(c-round(c))>1e-6 or abs(r-round(r))>1e-6: raise ValueError("unaligned grid")
        c=int(round(c));r=int(round(r))
        x0=max(0,c);y0=max(0,r);x1=min(COLS,c+ds.width);y1=min(ROWS,r+ds.height)
        if x0>=x1 or y0>=y1: raise ValueError("no raster overlap")
        for y in range(y0,y1,128):
            h=min(128,y1-y)
            w=Window(x0-c,y-r,x1-x0,h)
            valid=np.all(ds.read_masks(window=w)>0,axis=0)
            mask[y:y+h,x0:x1]|=valid
        return {"mask_semantics":"all three GDAL band masks valid; absence of declared nodata is not proof of road or seam quality","nodata":ds.nodata,"mask_flags":[[str(x) for x in v] for v in ds.mask_flag_enums]}

class Catalog(HTMLParser):
    def __init__(self,base):
        super().__init__()
        self.base=base
        self.candidates=[]
    def handle_starttag(self,tag,attrs):
        a=dict(attrs)
        if tag!="a" or not a.get("href"): return
        u=urljoin(self.base,a["href"])
        n=unquote(Path(urlsplit(u).path).name)
        if cnig_name(n):
            try: safe_public_url(u)
            except ValueError: return
            self.candidates.append((n,u))

def self_tests():
    checks=[]
    def check(n,ok):
        assert ok,n
        checks.append(n)
    n="2012_0722_3-1.tif"
    p={"nom_tiffrgb":n,"link_tiffrgb":"https://icvficherosweb.icv.gva.es/fixture/"+n}
    check("explicit_public_url",source_link(p)[0]==n)
    check("explicit_directory",source_link({**p,"link_tiffrgb":n,"location_rgb":"https://icvficherosweb.icv.gva.es/fixture"})[1]==p["link_tiffrgb"])
    check("https_upgrade",source_link({**p,"link_tiffrgb":p["link_tiffrgb"].replace("https:","http:")})[1]==p["link_tiffrgb"])
    for label,bad in [("wrong_host","https://evil.test/"+n),("filename_mismatch","https://icvficherosweb.icv.gva.es/other.tif"),("query_rejected",p["link_tiffrgb"]+"?token=1"),("relative_without_origin",n)]:
        try: source_link({**p,"link_tiffrgb":bad})
        except ValueError: check(label,True)
        else: raise AssertionError(label)
    from shapely.geometry import mapping
    fixture={"type":"FeatureCollection","crs":{"properties":{"name":"EPSG:25830"}},"features":[]}
    mid=(AOI[1]+AOI[3])/2
    for (code,id_),g in zip(EXPECTED.items(),[box(AOI[0],mid,AOI[2],AOI[3]),box(AOI[0],AOI[1],AOI[2],mid)]):
        fixture["features"].append({"geometry":mapping(g),"properties":{"hoja":code,"id":id_}})
    rows,f= parse_wfs(json.dumps(fixture).encode())
    check("two_expected_sheets",len(rows)==2 and f==1)
    fixture["features"].pop()
    try: parse_wfs(json.dumps(fixture).encode())
    except ValueError: check("incomplete_coverage_rejected",True)
    else: raise AssertionError("missing sheet")
    with tempfile.TemporaryDirectory() as d:
        path=Path(d)/n
        from rasterio.transform import from_origin
        with rasterio.open(path,"w",driver="GTiff",width=4,height=3,count=3,dtype="uint8",crs="EPSG:25830",transform=from_origin(AOI[0],AOI[3],.5,.5),nodata=0) as ds:
            a=np.ones((3,3,4),dtype="uint8")
            a[:,0,0]=0
            ds.write(a)
        m=np.zeros((ROWS,COLS),dtype=bool)
        coverage(path,m)
        check("exact_mask_union",np.count_nonzero(m)==11 and not m[0,0])
        coverage(path,m)
        check("duplicate_mask_not_counted",np.count_nonzero(m)==11)
    return checks

def main():
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--self-test-only",action="store_true");a=p.parse_args()
    a.output.parent.mkdir(parents=True,exist_ok=True)
    report={"checkpoint":"39A.5.4.direct","self_tests":self_tests(),"requests":{},"sheets":[],"files":[],"cnig_files":[],
            "original_raster_acquired":False,"aoi_coverage_verified":False,"capture_date_verified":False,"positional_accuracy_verified":False,"redistribution_authorized":False,"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED"}
    def save():
        a.output.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding="utf8")
        print("APEX_039A54_DIRECT "+json.dumps(report,ensure_ascii=True),flush=True)
    save()
    if a.self_test_only: return
    mask=np.zeros((ROWS,COLS),dtype=bool)
    samples={}
    total=0
    with tempfile.TemporaryDirectory() as tmp:
        rec={};report["requests"]["wfs"]=rec
        try:
            raw=get(WFS_URL,rec)
            sheets,fraction=parse_wfs(raw)
            report["sheets"]=sheets
            report["sheet_polygon_coverage_fraction"]=fraction
        except Exception as exc:
            rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:250])
        save()
        for sheet in report["sheets"]:
            if sheet["link_status"]!="direct_public_link": continue
            rec={"sheet":sheet["sheet"],"declared_filename":sheet["filename"]}
            report["files"].append(rec)
            f=Path(tmp)/sheet["filename"]
            try:
                if total>=MAX_TOTAL: raise ValueError("total byte budget exhausted")
                get(sheet["download_url"],rec,min(MAX_FILE,MAX_TOTAL-total),f)
                total+=rec["bytes"]
                if unquote(Path(urlsplit(rec["final_url"]).path).name)!=sheet["filename"]:
                    raise ValueError("redirect filename identity mismatch")
                raster,ss=raster_receipt(f,"ICV",sheet["filename"],[sheet["sheet"]])
                if raster["sha256"]!=rec["sha256"]: raise ValueError("transfer and raster hash mismatch")
                rec["raster"]=raster
                rec["coverage"]=coverage(f,mask)
                rec["status"]="original_candidate_received_validated"
                samples.update(ss)
            except Exception as exc:
                rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:250])
            finally:
                f.unlink(missing_ok=True);save()
        good=[x for x in report["files"] if x.get("status")=="original_candidate_received_validated"]
        report["original_raster_acquired"]=bool(good)
        report["original_sheet_count"]=len(good)
        valid=int(np.count_nonzero(mask))
        report["valid_source_mask_pixels"]=valid
        report["aoi_total_pixels"]=ROWS*COLS
        report["valid_source_mask_fraction"]=valid/(ROWS*COLS)
        # Full mask coverage is a necessary but not sufficient geographic evidence.
        report["aoi_coverage_verified"]=len(good)==2 and valid==ROWS*COLS
        save()
        rec={};report["requests"]["cnig_catalog"]=rec
        try:
            raw=get(CNIG,rec)
            h=Catalog(rec["final_url"]);h.feed(raw.decode("utf8",errors="replace"))
            report["cnig_explicit_candidates"]=[{"filename":n,"url":u} for n,u in sorted(set(h.candidates))]
            # A page without exact file links is not a file identifier.
            for n,u in sorted(set(h.candidates))[:2]:
                if total>=MAX_TOTAL: break
                rr={"filename":n};report["cnig_files"].append(rr)
                f=Path(tmp)/n
                try:
                    get(u,rr,min(MAX_FILE,MAX_TOTAL-total),f);total+=rr["bytes"]
                    if unquote(Path(urlsplit(rr["final_url"]).path).name)!=n: raise ValueError("CNIG filename mismatch")
                    raster,ss=raster_receipt(f,"CNIG",n,[])
                    rr.update(raster=raster,status="candidate_received_validated")
                    common=sorted(set(ss)&set(samples))
                    rr["comparison"]={"common_samples":len(common),"rgb_mean_absolute_difference":float(np.mean(np.abs(np.array([ss[i] for i in common],dtype=np.int16)-np.array([samples[i] for i in common],dtype=np.int16)))) if common else None,"not_positional_accuracy":True}
                except Exception as exc: rr.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:250])
                finally: f.unlink(missing_ok=True)
        except Exception as exc: rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:250])
    save()
if __name__=="__main__": main()
