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

PINNED={"0722_3-1":"0a3bc4456c027bde8b37feb73ecc6994a3c0fb073526da6594ebf6fb3c51d62d","0722_3-2":"7cfe387e4ba88dd44c4686983bc72a04a4e7c8a8adc3386b8bdd294117846896"}
CSW="https://catalogo.icv.gva.es/geonetwork/srv/spa/csw"
CKAN="https://dadesobertes.gva.es/api/3/action/package_show?id=ortofoto-de-2012-pnoa-de-la-comunitat-valenciana-en-rgb-y-50-cm-de-resolucion"
CNIG_SPATIAL="https://centrodedescargas.cnig.es/CentroDescargas/buscador.do"
def overlap_audit(first,second):
    """Compare exact matching original pixel centers within the AOI, no interpolation."""
    with rasterio.open(first) as a,rasterio.open(second) as b:
        bounds=box(*a.bounds).intersection(box(*b.bounds)).intersection(AREA).bounds
        if len(bounds)!=4: raise ValueError("no overlap")
        windows=[]
        for ds in (a,b):
            t=ds.transform
            if ds.crs.to_epsg()!=25830 or (t.a,t.b,t.d,t.e)!=(.5,0,0,-.5): raise ValueError("unaligned CRS/grid")
            w=rasterio.windows.from_bounds(*bounds,transform=t)
            vals=[w.col_off,w.row_off,w.width,w.height]
            if any(abs(x-round(x))>1e-6 for x in vals): raise ValueError("fractional overlap")
            windows.append(Window(*map(round,vals)))
        wa,wb=windows
        if (wa.width,wa.height)!=(wb.width,wb.height): raise ValueError("unequal overlap windows")
        count=0; equal=0; sums=np.zeros(3,dtype=np.int64); squares=np.zeros(3,dtype=np.int64); maximum=np.zeros(3,dtype=np.int64)
        for y in range(0,int(wa.height),128):
            h=min(128,int(wa.height)-y)
            aw=Window(wa.col_off,wa.row_off+y,wa.width,h)
            bw=Window(wb.col_off,wb.row_off+y,wb.width,h)
            valid=np.all(a.read_masks(window=aw)>0,axis=0)&np.all(b.read_masks(window=bw)>0,axis=0)
            d=a.read(window=aw).astype(np.int16)-b.read(window=bw).astype(np.int16)
            v=d[:,valid].astype(np.int64)
            if not v.shape[1]: continue
            count+=v.shape[1];equal+=int(np.count_nonzero(np.all(v==0,axis=0)))
            sums+=np.abs(v).sum(axis=1);squares+=(v*v).sum(axis=1);maximum=np.maximum(maximum,np.abs(v).max(axis=1))
        return {"bounds_epsg25830":list(bounds),"width_px":int(wa.width),"height_px":int(wa.height),"valid_pairs":count,"equal_rgb_pixels":equal,"mae_rgb":(sums/count).tolist() if count else None,"rmse_rgb":np.sqrt(squares/count).tolist() if count else None,"max_abs_rgb":maximum.tolist(),"not_positional_accuracy":True}


# Provisional positions from exact checkpoint 3f35e89, vector artifact 16381811249.
# No survey datum/epoch or physical marker has yet been authenticated.
PORT_WINDOW_SOURCE={"commit":"3f35e89aa1dc2760ee46eda1081125884e48c736",
    "artifact":16381811249,"artifact_sha256":"1901461370eb2313807b150b0650d07539e40baf179b343c1204f95fd2e2a548"}
PORT_WINDOW_POINTS={
    "E7":(732134.2880308353,4369716.886043458),
    "E8":(732012.5992270848,4370135.977709006),
    "E9":(731689.9524482077,4370259.788700429),
    "E12":(731309.5462495072,4370270.371661424),
    "E11":(730974.0100464501,4370777.8796694),
    "E10-E4":(730674.3837793454,4371347.173445106),
    "E1":(730535.2955630973,4371580.6878363555),
    "E2":(730238.0696749153,4372179.268385144)}

def station_window(ds, xy, radius=16):
    t=ds.transform
    if ds.crs is None or ds.crs.to_epsg()!=25830 or (t.a,t.b,t.d,t.e)!=(.5,0,0,-.5) or ds.count!=3 or tuple(ds.dtypes)!=('uint8',)*3:
        raise ValueError('unexpected station raster grid or format')
    if type(radius) is not int or not 1<=radius<=64 or len(xy)!=2 or not all(math.isfinite(v) for v in xy):
        raise ValueError('invalid station window')
    c,r=(~t)*tuple(xy)
    col,row=math.floor(c),math.floor(r)
    if not (0<=col<ds.width and 0<=row<ds.height):return None
    x0,y0=max(0,col-radius),max(0,row-radius)
    x1,y1=min(ds.width,col+radius+1),min(ds.height,row+radius+1)
    w=Window(x0,y0,x1-x0,y1-y0)
    rgb=ds.read(window=w);valid=np.all(ds.read_masks(window=w)>0,axis=0)
    if rgb.shape!=(3,y1-y0,x1-x0) or valid.shape!=(y1-y0,x1-x0):raise ValueError('unexpected window shape')
    return {'pixel_xy_corner_frame':[c,r],'center_cell_col_row':[col,row],
        'window_col_row_width_height':[x0,y0,x1-x0,y1-y0],
        'full_window':(x1-x0,y1-y0)==(2*radius+1,2*radius+1),
        'pixel_count':int(valid.size),'valid_pixel_count':int(np.count_nonzero(valid)),
        'central_cell_valid':bool(valid[row-y0,col-x0]),
        'rgb_band_major_sha256':hashlib.sha256(rgb.tobytes(order='C')).hexdigest(),
        'mask_sha256':hashlib.sha256(valid.astype(np.uint8).tobytes(order='C')).hexdigest(),
        'physical_marker_identified':False,'usable_as_checkpoint':False}

def port_window_audit(retained):
    if set(retained)!=set(PINNED):raise ValueError('both validated original sheets required')
    result={"source":PORT_WINDOW_SOURCE,"source_crs_authenticated":False,
        "survey_epoch_verified":False,"physical_marker_identified":False,
        "eligible_independent_checkpoints":0,"absolute_rmse":None,
        "diagnostic_only":True,"station_windows":{}}
    for sheet,path in retained.items():
        with rasterio.open(path) as ds:
            for ident,xy in PORT_WINDOW_POINTS.items():
                w=station_window(ds,xy)
                if w is not None:
                    result["station_windows"].setdefault(ident,[]).append({"sheet":sheet,"source_sha256":PINNED[sheet],**w})
    result["stations_with_windows"]=len(result["station_windows"])
    result["full_valid_station_windows"]=sum(any(w["full_window"] and w["central_cell_valid"] and w["pixel_count"]==w["valid_pixel_count"] for w in windows) for windows in result["station_windows"].values())
    return result

def station_window_tests():
    from rasterio.transform import from_origin
    checks=[]
    with tempfile.TemporaryDirectory() as d:
        p=Path(d)/'window.tif'
        a=np.full((3,40,40),17,dtype=np.uint8);a[:,20,20]=0
        with rasterio.open(p,'w',driver='GTiff',width=40,height=40,count=3,dtype='uint8',crs='EPSG:25830',transform=from_origin(100,200,.5,.5),nodata=0) as ds:ds.write(a)
        with rasterio.open(p) as ds:
            q=station_window(ds,(110.25,189.75));assert q['center_cell_col_row']==[20,20] and q['pixel_count']==1089 and q['valid_pixel_count']==1088 and not q['central_cell_valid'] and not q['usable_as_checkpoint'];checks.append('native_mask_and_pixel_convention')
            assert q==station_window(ds,(110.25,189.75));checks.append('deterministic_window_hashes')
            edge=station_window(ds,(100.25,199.75));assert not edge['full_window'] and edge['pixel_count']==289;checks.append('clipped_window_not_full')
            assert station_window(ds,(99.99,199.75)) is None and station_window(ds,(120,199.75)) is None;checks.append('outside_not_sampled')
            for xy,rad in [((float('nan'),1),16),((110,190),0),((110,190),65)]:
                try:station_window(ds,xy,rad)
                except ValueError:pass
                else:raise AssertionError('invalid request accepted')
            checks.append('invalid_request_rejected')
        with rasterio.open(p,'r+') as ds:ds.crs='EPSG:4326'
        with rasterio.open(p) as ds:
            try:station_window(ds,(110,190))
            except ValueError:checks.append('wrong_crs_rejected')
            else:raise AssertionError('wrong CRS accepted')
    return checks

def metadata_audit(report):
    import xml.etree.ElementTree as ET
    for label,u in [("ckan",CKAN),("icv_csw",CSW+"?"+urlencode({"service":"CSW","version":"2.0.2","request":"GetRecordById","id":"spaicv0202_2012CVAL0050","elementSetName":"full","outputSchema":"http://www.isotc211.org/2005/gmd"}))]:
        rec={};report["requests"][label]=rec
        try:
            raw=get(u,rec)
            if label=="ckan":
                d=json.loads(raw)["result"]
                rec["license_fields"]={k:d.get(k) for k in ("id","license_id","license_title","license_url","metadata_modified")}
                rec["resource_urls"]=[x.get("url") for x in d.get("resources",[]) if isinstance(x.get("url"),str) and approved(x["url"])]
            else:
                if b"<!DOCTYPE" in raw.upper() or b"<!ENTITY" in raw.upper(): raise ValueError("unsafe XML")
                root=ET.fromstring(raw)
                names={"fileIdentifier","title","dateStamp","beginPosition","endPosition","useLimitation","otherConstraints","accessConstraints","useConstraints","DQ_AbsoluteExternalPositionalAccuracy","DQ_QuantitativeResult","lineage","statement","MD_LegalConstraints"}
                selected=[]
                for el in root.iter():
                    k=el.tag.split("}")[-1]
                    if k not in names: continue
                    text=" ".join(" ".join(el.itertext()).split())
                    if text and len(text)<=5000: selected.append({"element":k,"text":text})
                rec["metadata_elements"]=selected[:120]
                rec["metadata_record_found"]=any(e["element"]=="fileIdentifier" and "spaicv0202_2012CVAL0050" in e["text"] for e in selected)
        except Exception as exc: rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:250])

class SearchForms(HTMLParser):
    """Inspect public search controls; never submit passwords, consent or unknown actions."""
    def __init__(self,base):
        super().__init__();self.base=base;self.forms=[];self.current=None;self.links=[]
    def handle_starttag(self,tag,attrs):
        a=dict(attrs)
        if tag=="form":
            self.current={"action":urljoin(self.base,a.get("action") or self.base),"method":a.get("method","get").lower(),"controls":[]}
            self.forms.append(self.current)
        elif self.current is not None and tag in ("input","select","button"):
            n=a.get("name")
            if n: self.current["controls"].append({"name":n,"tag":tag,"type":a.get("type",""),"disabled":"disabled" in a})
        elif tag=="a" and a.get("href"):
            u=urljoin(self.base,a["href"])
            if approved(u) and "detalleArchivo" in urlsplit(u).path: self.links.append(u)
    def handle_endtag(self,tag):
        if tag=="form":self.current=None

def cnig_inventory(report):
    tr=Transformer.from_crs("EPSG:25830","EPSG:4258",always_xy=True)
    bb=tr.transform_bounds(*AOI,densify_pts=21)
    # Actual official spatial entrypoint and known BBOX protocol.
    u=CNIG_SPATIAL+"?"+urlencode({"BBOX":",".join(f"{x:.8f}" for x in bb),"crs":"EPSG:4258"})
    rec={};report["requests"]["cnig_spatial"]=rec
    try:
        raw=get(u,rec)
        h=SearchForms(rec["final_url"]);h.feed(raw.decode("utf8",errors="replace"))
        rec["forms"]=[f for f in h.forms if approved(f["action"])][:20]
        rec["detail_links_observed"]=sorted(set(h.links))[:40]
        rec["named_2012_candidates"]=sorted(set(re.findall(r"PNOA[-_]ANUAL[-_]2012[-_][A-Za-z0-9_-]+\.tif",raw.decode("utf8",errors="replace"),re.I)))
        # Deliberately no guess of servlet parameter semantics or synthetic file IDs.
    except Exception as exc: rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:250])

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
    with tempfile.TemporaryDirectory() as d:
        from rasterio.transform import from_origin
        p1,p2=Path(d)/"a.tif",Path(d)/"b.tif"
        for p,v in ((p1,20),(p2,25)):
            with rasterio.open(p,"w",driver="GTiff",width=4,height=3,count=3,dtype="uint8",crs="EPSG:25830",transform=from_origin(AOI[0],AOI[3],.5,.5)) as ds:
                ds.write(np.full((3,3,4),v,dtype="uint8"))
        o=overlap_audit(p1,p2)
        check("overlap_exact_pairs",o["valid_pairs"]==12 and o["equal_rgb_pixels"]==0)
        check("overlap_rgb_difference",o["mae_rgb"]==[5.,5.,5.] and o["rmse_rgb"]==[5.,5.,5.] and o["not_positional_accuracy"])
    return checks

def main():
    from research_valencia_remaining_039a54 import self_tests as remaining_tests, cnig_search, legal_terms
    from research_valencia_reference_039a54 import self_tests as reference_tests, pinned_transfer, geodetic_inventory
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--self-test-only",action="store_true");a=p.parse_args()
    a.output.parent.mkdir(parents=True,exist_ok=True)
    report={"checkpoint":"39A.5.4.direct","self_tests":self_tests()+remaining_tests()+reference_tests()+station_window_tests(),"requests":{},"sheets":[],"files":[],"cnig_files":[],
            "original_raster_acquired":False,"aoi_coverage_verified":False,"capture_date_verified":False,"positional_accuracy_verified":False,"redistribution_authorized":False,"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED"}
    def save():
        a.output.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding="utf8")
        print("APEX_039A54_DIRECT "+json.dumps(report,ensure_ascii=True),flush=True)
    save()
    if a.self_test_only: return
    mask=np.zeros((ROWS,COLS),dtype=bool)
    samples={}
    retained={}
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
                pinned_transfer(sheet["download_url"],rec,f,sheet["sheet"])
                total+=rec["bytes"]
                if rec["sha256"]!=PINNED[sheet["sheet"]]: raise ValueError("source changed since validated receipt")
                if unquote(Path(urlsplit(rec["final_url"]).path).name)!=sheet["filename"]:
                    raise ValueError("redirect filename identity mismatch")
                raster,ss=raster_receipt(f,"ICV",sheet["filename"],[sheet["sheet"]])
                if raster["sha256"]!=rec["sha256"]: raise ValueError("transfer and raster hash mismatch")
                rec["raster"]=raster
                rec["coverage"]=coverage(f,mask)
                rec["status"]="original_candidate_received_validated"
                samples.update(ss)
                retained[sheet["sheet"]]=f
                with rasterio.open(f) as ds:
                    rec["source_metadata"]={"tags":{k:str(v)[:1000] for k,v in ds.tags().items() if re.search(r"date|time|copyright|author|software|description|source|accuracy",k,re.I)},"compression":str(ds.compression),"overviews":ds.overviews(1),"colorinterp":[str(v) for v in ds.colorinterp]}
            except Exception as exc:
                rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:250])
            finally:
                if sheet["sheet"] not in retained: f.unlink(missing_ok=True)
                save()
        if len(retained)==2:
            try: report["overlap_audit"]=overlap_audit(retained["0722_3-1"],retained["0722_3-2"])
            except Exception as exc: report["overlap_audit"]={"status":"BLOCKED","error":type(exc).__name__,"detail":str(exc)[:250]}
        try: report["port_station_window_audit"]=port_window_audit(retained)
        except Exception as exc: report["port_station_window_audit"]={"status":"BLOCKED","error":type(exc).__name__,"detail":str(exc)[:250],"eligible_independent_checkpoints":0,"absolute_rmse":None}
        for f in retained.values(): f.unlink(missing_ok=True)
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
        # Use source samples already acquired in this run, no repeated original download.
        cnig_search(report,tmp,samples,total,MAX_FILE,MAX_TOTAL)
    metadata_audit(report)
    legal_terms(report)
    geodetic_inventory(report)
    # Product-specific CC BY evidence is independent of publication approval.
    csw=report["requests"].get("icv_csw",{})
    report["product_license_cc_by_4_0_confirmed"]=bool(csw.get("metadata_record_found") and any(x.get("text")=="CC BY 4.0" for x in csw.get("metadata_elements",[])))
    save()
if __name__=="__main__": main()
