"""39A.5.4.3: public browser map selection and bounded raster verification.
Only receipts are exported. Never admit historical geometry or publish raw third-party data.
"""
import argparse
import hashlib
import json
import math
import re
import resource
import tempfile
import zipfile
from pathlib import Path, PurePosixPath
from urllib.parse import urlsplit, parse_qsl

import numpy as np
import rasterio
from pyproj import Transformer
from shapely.geometry import shape, box, mapping
from shapely.ops import transform, unary_union
from research_valencia_original_039a54 import AOI, INDEX, PRODUCT
from research_valencia_portal_039a542 import endpoint_candidates

CNIG="https://centrodedescargas.cnig.es/CentroDescargas/buscador.do?BBOX=-0.34975348%2C39.44295983%2C-0.30113613%2C39.47170479&crs=EPSG%3A4258"
ICV_DOWNLOAD="/00/geoprocesos/descarga/servicio/descarga.php"
ICV_SCRIPT="/00/geoprocesos/descarga/js/main_hoja.js"
SCRIPT_SHA="5158c2ab53909189e0314506b27380d870c22c7f339b41f18ef97e35079c0ef0"
PRODUCT_WFS="/0202_2012CVAL0050"
CNIG_CATALOG="https://centrodedescargas.cnig.es/CentroDescargas/catalogo.do?Serie=PNOAH"
MAP_HOOK=r"""
;(() => {
  try {
    if (!window.ol || typeof ol.Map !== 'function') throw Error('OpenLayers Map unavailable');
    const original=ol.Map;
    const wrapped=new Proxy(original,{
      construct(target,args,newTarget) {
        const map=Reflect.construct(target,args,newTarget);
        window.__apex_observed_maps=(window.__apex_observed_maps||[]).concat([map]);
        if(window.__apex_observed_maps.length===1) window.__apex_observed_map=map;
        return map;
      }
    });
    ol.Map=wrapped;
    if(ol.Map!==wrapped) throw Error('Map export not writable');
    window.__apex_map_hook_status='installed';
  } catch(e) { window.__apex_map_hook_status='unavailable'; }
})();
"""
def wfs_request(url):
    p=urlsplit(url)
    if p.scheme!="https" or p.netloc!="terramapas.icv.gva.es" or p.path!=PRODUCT_WFS:
        return None
    values={k.lower():v for k,v in parse_qsl(p.query)}
    if values.get("service","").upper()!="WFS" or values.get("request","").lower()!="getfeature":
        return None
    keys=("service","request","version","typenames","typename","srsname","outputformat")
    return {k:values[k] for k in keys if k in values and len(values[k])<=160 and re.fullmatch(r"[A-Za-z0-9_.:+/ -]+",values[k])}

def wfs_receipt(raw,query):
    from pyproj import CRS
    o=json.loads(raw)
    if o.get("type")!="FeatureCollection" or not isinstance(o.get("features"),list):
        raise ValueError("not WFS feature collection")
    if len(o["features"])>30000: raise ValueError("feature budget")
    declared=(o.get("crs") or {}).get("properties",{}).get("name")
    # RFC7946 default only; do not silently assume the requested projected CRS.
    crs=CRS.from_user_input(declared or "OGC:CRS84")
    convert=Transformer.from_crs(crs,"EPSG:25830",always_xy=True)
    rows=[];keys=set();geoms=[]
    for f in o["features"]:
        props=f.get("properties") or {}
        keys.update(str(k)[:100] for k in props)
        if not f.get("geometry"): continue
        g=shape(f["geometry"])
        if not g.is_valid or g.geom_type not in ("Polygon","MultiPolygon") or g.is_empty: continue
        if crs.is_geographic and not (-180<=g.bounds[0]<=g.bounds[2]<=180 and -90<=g.bounds[1]<=g.bounds[3]<=90):
            raise ValueError("unlabelled projected coordinates")
        g=transform(convert.transform,g)
        if not g.is_valid or g.intersection(AREA).area<=0: continue
        geoms.append(g)
        vals={str(k):str(v)[:160] for k,v in props.items() if isinstance(v,(str,int,float)) and re.search(r"hoja|full|sheet|mtn|codigo|code|nombre|name|file|fichero|archivo|fecha|date|id",str(k),re.I) and re.fullmatch(r"[A-Za-z0-9À-ÿ_. :/-]{1,160}",str(v))}
        rows.append({"feature_id":str(f.get("id"))[:100],"properties":vals,"bounds_epsg25830":list(g.bounds),"identity_candidate":identity({"properties":vals})})
    return {"query":query,"sha256":hashlib.sha256(raw).hexdigest(),"bytes":len(raw),"feature_count":len(o["features"]),"property_keys":sorted(keys),"response_crs":crs.to_string(),"declared_crs":declared,"intersecting_features":rows[:20],"intersecting_count":len(rows),"bounds_polygon_coverage_fraction":unary_union(geoms).intersection(AREA).area/AREA.area if geoms else 0,"not_raster_coverage":True}

OFFICIAL={"descargas.icv.gva.es","icvficherosweb.icv.gva.es","terramapas.icv.gva.es","carto.icv.gva.es","visor.gva.es","www.ign.es","www.idee.es","www.cnig.es","pnoa.ign.es","centrodedescargas.cnig.es","pdcdd.cnig.es","api-features.ign.es","api-maps.ign.es"}
STATIC={"cdn.jsdelivr.net","cdnjs.cloudflare.com","code.jquery.com","unpkg.com","fonts.googleapis.com","fonts.gstatic.com"}
MAX_FILE=256*1024*1024
MAX_TOTAL=512*1024*1024
AREA=box(*AOI)
PIXEL_CAP=250_000_000
PRODUCT_MARK="2012CVAL0050"

def host_ok(url, static=False):
    p=urlsplit(url)
    return p.scheme=="https" and p.netloc in (OFFICIAL|STATIC if static else OFFICIAL)

def receipt_url(url):
    p=urlsplit(url)
    # Deliberately omit query values, cookies, authentication and fragments.
    return {"host":p.netloc,"path":p.path,"query_keys":sorted({k for k,v in parse_qsl(p.query)})}

def hash_file(path):
    h=hashlib.sha256()
    with path.open("rb") as f:
        for b in iter(lambda:f.read(1024*1024),b""): h.update(b)
    return h.hexdigest()

def identity(row):
    props=row.get("properties") or {}
    for k,v in props.items():
        if re.search(r"hoja|full|sheet|mtn10",k,re.I) and isinstance(v,(str,int)) and not isinstance(v,bool):
            s=str(v).strip()
            if 1<=len(s)<=64 and re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_. -]*",s):
                return s
    return None

def candidate(row,crs):
    code=identity(row)
    if not code: return None
    g=shape(row["geometry"])
    if g.geom_type not in ("Polygon","MultiPolygon") or g.is_empty or not g.is_valid: return None
    g=transform(Transformer.from_crs(crs,"EPSG:25830",always_xy=True).transform,g)
    if not g.is_valid or g.intersection(AREA).area<=0: return None
    return code,g

def name_matches(name,code):
    s=Path(name).stem
    parts=re.split(r"[-_. ]+",code)
    if not parts or not all(parts): return False
    return bool(re.search(r"(?<![A-Za-z0-9])"+r"[-_. ]+".join(map(re.escape,parts))+r"(?![A-Za-z0-9])",s,re.I))

def valid_member(name):
    p=PurePosixPath(name)
    return not p.is_absolute() and ".." not in p.parts and "\\" not in name and p.suffix.lower() in (".tif",".tiff")

def cnig_name(s):
    return bool(re.fullmatch(r"PNOA[-_]ANUAL[-_]2012[-_][A-Za-z0-9_-]*[-_]0722[-_][12]\.tif",s,re.I))

def points():
    return [(AOI[0]+(i+.5)*(AOI[2]-AOI[0])/128,AOI[1]+(j+.5)*(AOI[3]-AOI[1])/128) for j in range(128) for i in range(128)]

def raster_receipt(path,source,name,codes):
    if path.stat().st_size>MAX_FILE: raise ValueError("file exceeds budget")
    if source=="ICV":
        if not any(name_matches(name,c) for c in codes):
            raise ValueError("raster name not linked to selected sheet")
    elif not cnig_name(name):
        raise ValueError("not a named 2012 MTN25 candidate")
    with rasterio.open(path) as ds:
        if ds.driver!="GTiff" or ds.crs is None or ds.crs.to_epsg()!=25830:
            raise ValueError("unexpected raster format/CRS")
        if ds.count!=3 or ds.dtypes!=("uint8",)*3:
            raise ValueError("expected RGB uint8")
        t=ds.transform
        if not (all(math.isfinite(v) for v in t) and t.a>0 and t.e<0 and t.b==0 and t.d==0):
            raise ValueError("invalid affine")
        if ds.width*ds.height>PIXEL_CAP or box(*ds.bounds).intersection(AREA).area<=0:
            raise ValueError("outside area or pixel budget")
        for _,w in ds.block_windows(1):
            ds.read(window=w)
            ds.read_masks(window=w)
        samples={}
        for i,(p,v) in enumerate(zip(points(),ds.sample(points(),masked=True))):
            if ds.bounds.left<=p[0]<ds.bounds.right and ds.bounds.bottom<p[1]<=ds.bounds.top and not np.ma.getmaskarray(v).any():
                # Sample only genuine valid RGB pixels on a fixed metric grid.
                samples[i]=[int(x) for x in v]
        if not samples: raise ValueError("no valid sampled area")
        rec={"source":source,"name":name,"sha256":hash_file(path),"bytes":path.stat().st_size,
             "crs":"EPSG:25830","bounds":list(ds.bounds),"dimensions_px":[ds.width,ds.height],
             "pixel_spacing_m":[t.a,-t.e],"affine":list(t)[:6],"layout_tag":ds.tags(ns="IMAGE_STRUCTURE").get("LAYOUT"),
             "tiled":ds.is_tiled,"valid_fixed_grid_samples":len(samples),"fixed_grid_size":16384,
             "capture_date_verified":False,"positional_accuracy_verified":False,"raw_retained":False}
    return rec,samples

def audit_download(path,source,name,codes):
    out=[]; sample={}
    if path.stat().st_size>MAX_FILE: raise ValueError("download exceeds budget")
    archive={"name":name,"bytes":path.stat().st_size,"sha256":hash_file(path)}
    if zipfile.is_zipfile(path):
        with zipfile.ZipFile(path) as z:
            members=[x for x in z.infolist() if valid_member(x.filename) and not x.is_dir()]
            if not 1<=len(members)<=4 or sum(x.file_size for x in members)>MAX_TOTAL:
                raise ValueError("archive TIFF count/expanded budget")
            if any(x.file_size>MAX_FILE for x in members): raise ValueError("member exceeds budget")
            archive["member_names"]=[x.filename for x in members]
            with tempfile.TemporaryDirectory() as td:
                for i,m in enumerate(members):
                    f=Path(td)/f"{i}.tif"
                    n=0
                    with z.open(m) as inp,f.open("wb") as dst:
                        for b in iter(lambda:inp.read(1024*1024),b""):
                            n+=len(b)
                            if n>MAX_FILE: raise ValueError("expanded member exceeds budget")
                            dst.write(b)
                    if n!=m.file_size: raise ValueError("member size mismatch")
                    rec,s=raster_receipt(f,source,PurePosixPath(m.filename).name,codes)
                    out.append(rec);sample.update(s)
    else:
        if not name.lower().endswith((".tif",".tiff")): raise ValueError("not TIFF or ZIP")
        rec,s=raster_receipt(path,source,name,codes);out.append(rec);sample.update(s)
    return archive,out,sample

def tests():
    checks=[]
    def check(name,ok):
        assert ok,name
        checks.append(name)
    check("official",host_ok(INDEX))
    check("unapproved_origin",not host_ok("https://descargas.icv.gva.es.evil.test/a"))
    check("no_http",not host_ok("http://descargas.icv.gva.es/a"))
    check("no_query_values",receipt_url(INDEX)["query_keys"]==["formato","recurso","tipo"])
    check("cnig_exact",cnig_name("PNOA-ANUAL-2012-OF-ETRS89-HU30-H25-0722-2.TIF"))
    check("cnig_wrong_year",not cnig_name("PNOA-ANUAL-2022-OF-ETRS89-HU30-H25-0722-2.TIF"))
    check("cnig_wrong_sheet",not cnig_name("PNOA-ANUAL-2012-OF-ETRS89-HU30-H25-0722-3.TIF"))
    check("member_traversal",not valid_member("../a.tif") and not valid_member("/a.tif"))
    check("member_windows_path",not valid_member("a\\b.tif"))
    check("sheet_identifier",name_matches("ortofoto_0722-2.tif","0722-2") and not name_matches("ortofoto_0722-21.tif","0722-2"))
    row={"geometry":mapping(box(AOI[0],AOI[1],AOI[0]+100,AOI[1]+100)),"properties":{"hoja":"0722-2"}}
    check("intersecting",candidate(row,"EPSG:25830")[0]=="0722-2")
    check("unidentified",candidate({**row,"properties":{"year":2012}},"EPSG:25830") is None)
    check("wrong_area",candidate({**row,"geometry":mapping(box(0,0,100,100))},"EPSG:25830") is None)
    with tempfile.TemporaryDirectory() as d:
        p=Path(d)/"ortofoto_0722-2.tif"
        from rasterio.transform import from_origin
        # Synthetic fixture covers the first two grid sample positions, not a real sheet.
        with rasterio.open(p,"w",driver="GTiff",width=128,height=128,count=3,dtype="uint8",crs="EPSG:25830",transform=from_origin(AOI[0],AOI[1]+64,.5,.5)) as ds:
            ds.write(np.full((3,128,128),42,dtype="uint8"))
        rec,s=raster_receipt(p,"ICV",p.name,["0722-2"])
        check("raster_hash",rec["sha256"]==hash_file(p) and rec["pixel_spacing_m"]==[.5,.5])
        check("no_fake_accuracy",not rec["capture_date_verified"] and not rec["positional_accuracy_verified"] and bool(s))
        z=Path(d)/"sheet.zip"
        with zipfile.ZipFile(z,"w") as a: a.write(p,p.name)
        arc,recs,ss=audit_download(z,"ICV",z.name,["0722-2"])
        check("zip_crc_and_identity",len(recs)==1 and recs[0]["sha256"]==rec["sha256"] and ss==s)
    q=wfs_request("https://terramapas.icv.gva.es/0202_2012CVAL0050?service=WFS&request=GetFeature&Typenames=test&srsName=EPSG:25830")
    check("product_specific_wfs",q["typenames"]=="test" and wfs_request("https://terramapas.icv.gva.es/0104_DistribucionSeries?service=WFS&request=GetFeature") is None)
    fixture={"type":"FeatureCollection","crs":{"properties":{"name":"EPSG:25830"}},"features":[{"id":"synthetic","geometry":mapping(AREA),"properties":{"hoja":"fixture"}}]}
    wr=wfs_receipt(json.dumps(fixture).encode(),q)
    check("product_wfs_polygon_receipt",wr["intersecting_count"]==1 and wr["bounds_polygon_coverage_fraction"]==1 and wr["intersecting_features"][0]["identity_candidate"]=="fixture")
    del fixture["crs"]
    try: wfs_receipt(json.dumps(fixture).encode(),q)
    except ValueError: check("reject_unlabelled_projected_wfs",True)
    else: raise AssertionError("unlabelled projected WFS accepted")
    return checks

# Identify actual public map objects, including top-level lexical declarations from the
# official script. Never evaluate arbitrary source strings as commands.
MAP_FIND=r"""names => {
  const out=[];
  for (const n of new Set([...names,...Object.getOwnPropertyNames(window)])) {
    if (!/^[A-Za-z_$][\w$]*$/.test(n)) continue;
    try {
      let v=window[n];
      if (v===undefined && names.includes(n)) v=(0,eval)(n);
      if (v && typeof v.getView==='function' && typeof v.getLayers==='function' &&
          typeof v.getPixelFromCoordinate==='function') out.push(n);
    } catch (_) {}
  } return out.slice(0,20);
}"""
MAP_INFO=r"""n => {
  const m=window[n] || (0,eval)(n);
  return {crs:m.getView().getProjection().getCode(),size:m.getSize()};
}"""
MAP_FEATURES=r"""n => {
  const m=window[n] || (0,eval)(n), rows=[];
  function walk(layers,prefix) {
    layers.forEach((l,i)=>{
      const key=prefix+'/'+i, title=String(l.get('title')||l.get('name')||l.get('id')||'');
      if(l.getLayers) walk(l.getLayers().getArray(),key);
      const s=l.getSource?.();
      if(!s?.getFeatures || !l.getVisible?.()) return;
      for(const f of s.getFeatures()) {
        if(rows.length>=3000) break;
        const g=f.getGeometry?.();
        if(!g || !['Polygon','MultiPolygon'].includes(g.getType())) continue;
        const props={};
        for(const [k,v] of Object.entries(f.getProperties())) {
          if(/hoja|full|sheet|mtn10|codigo|code|nombre|name|file|fichero|archivo/i.test(k)
             && ['string','number'].includes(typeof v)) props[k]=String(v).slice(0,120);
        }
        rows.push({layer:key,title,feature_id:f.getId()??null,properties:props,
                   geometry:{type:g.getType(),coordinates:g.getCoordinates()}});
      }
    });
  } walk(m.getLayers().getArray(),'');return rows;
}"""
SELECTED=r"""n => {
  const m=window[n] || (0,eval)(n), out=[];
  for(const i of m.getInteractions().getArray()) {
    const c=i.getFeatures?.();
    if(!c?.getArray) continue;
    for(const f of c.getArray()) {
      const p={};
      for(const [k,v] of Object.entries(f.getProperties())) {
        if(/hoja|full|sheet|mtn10/i.test(k) && ['string','number'].includes(typeof v)) p[k]=String(v);
      }
      out.push({properties:p});
    }
  } return out;
}"""

def inspect_icv(page,report,download):
    source=report.get("script_text","")
    names=re.findall(r"\b(?:let|var|const)\s+([A-Za-z_$][\w$]*)\s*=",source)[:300]
    report["map_identifiers"]=page.evaluate(MAP_FIND,names)
    if not report["map_identifiers"]:
        report["map_hook"]=page.evaluate("()=>({status:window.__apex_map_hook_status||'not-installed',count:(window.__apex_observed_maps||[]).length})")
        raise ValueError("no observable OpenLayers map; protocol evidence only")
    hook=page.evaluate("()=>({status:window.__apex_map_hook_status||'not-installed',count:(window.__apex_observed_maps||[]).length})")
    report["map_hook"]=hook
    if hook["count"]>1: raise ValueError("multiple observed maps; selection ambiguous")
    name="__apex_observed_map" if hook["count"]==1 else report["map_identifiers"][0]
    info=page.evaluate(MAP_INFO,name);report["map_info"]=info
    crs=info["crs"]
    tr=Transformer.from_crs("EPSG:25830",crs,always_xy=True)
    extent=tr.transform_bounds(*AOI,densify_pts=21)
    page.evaluate("""({n,e})=>{const m=window[n]||(0,eval)(n);m.getView().fit(e,{size:m.getSize(),padding:[60,60,60,60],duration:0});}""",{"n":name,"e":extent})
    page.wait_for_timeout(2500)
    rows=page.evaluate(MAP_FEATURES,name)
    groups={}
    for row in rows:
        try:
            c=candidate(row,crs)
            if c:
                code,g=c
                groups.setdefault(row["layer"],[]).append((code,g,row))
        except (ValueError,TypeError): continue
    report["sheet_layers"]=[{"layer":k,"title":v[0][2]["title"],"codes":sorted({x[0] for x in v}),
                            "bounds_coverage_fraction":unary_union([x[1] for x in v]).intersection(AREA).area/AREA.area}
                           for k,v in groups.items()]
    # Require one unambiguous polygon layer, every relevant sheet, no guessed IDs.
    eligible=[]
    for k,v in groups.items():
        if len(v)<=4 and len({x[0] for x in v})==len(v) and unary_union([x[1] for x in v]).covers(AREA):
            eligible.append(v)
    if len(eligible)!=1: raise ValueError("ambiguous or incomplete sheet geometry")
    choices=eligible[0]
    report["sheet_candidates"]=[{"code":c,"bounds":list(g.bounds),"layer":row["layer"],"properties":row["properties"]} for c,g,row in choices]
    if page.evaluate(SELECTED,name): raise ValueError("pre-existing selection")
    if "2012" not in page.locator("body").inner_text() and PRODUCT_MARK.lower() not in page.content().lower():
        raise ValueError("historical product not visible")
    expected=set()
    for c,g,row in choices:
        p=g.intersection(AREA).representative_point()
        xy=tr.transform(p.x,p.y)
        pos=page.evaluate("""({n,xy})=>{const m=window[n]||(0,eval)(n);const p=m.getPixelFromCoordinate(xy),r=m.getViewport().getBoundingClientRect();return [p[0]+r.left,p[1]+r.top];}""",{"n":name,"xy":xy})
        page.mouse.click(*pos)
        page.wait_for_timeout(350)
        expected.add(c)
        actual={identity(x) for x in page.evaluate(SELECTED,name)}
        if actual!=expected: raise ValueError("UI selection cannot be verified")
    btn=page.locator("#botonEnviar")
    if btn.count()!=1 or not btn.is_visible() or not btn.is_enabled():
        raise ValueError("download control not enabled")
    download(page,btn,"ICV",sorted(expected))

def inspect_cnig(page,report,download):
    # Existing official bbox URL and the actual PNOAH control observed in the prior report.
    check=page.locator("#treeSerie_FOTOR_PNOAH")
    if check.count()==1 and check.is_visible():
        if not check.is_checked(): check.check(timeout=5000)
        search=page.get_by_role("button",name=re.compile(r"^Buscar$",re.I))
        visible=[search.nth(i) for i in range(search.count()) if search.nth(i).is_visible() and search.nth(i).is_enabled()]
        if len(visible)==1:
            visible[0].click(timeout=5000);page.wait_for_timeout(2500)
    body=page.locator("body").inner_text()
    candidates=sorted({s for s in re.findall(r"PNOA[-_]ANUAL[-_]2012[-_][A-Za-z0-9_-]+\.tif",body,re.I) if cnig_name(s)})
    report["cnig_exact_candidates"]=candidates
    report["cnig_visible_search_controls"]=page.get_by_role("button",name=re.compile(r"Buscar",re.I)).count()
    # A single confirmed row, not an arbitrary download link. Multiple candidate rows are
    # recorded for subsequent explicit sheet coverage reconciliation.
    if len(candidates)!=1: raise ValueError("no unique named 2012 candidate row")
    rows=page.locator("tr").filter(has_text=candidates[0])
    if rows.count()!=1: raise ValueError("ambiguous download row")
    controls=rows.get_by_role("link",name=re.compile(r"descarg",re.I))
    buttons=rows.get_by_role("button",name=re.compile(r"descarg",re.I))
    opts=[x.nth(i) for x in (controls,buttons) for i in range(x.count()) if x.nth(i).is_visible() and x.nth(i).is_enabled()]
    if len(opts)!=1: raise ValueError("no unique public download action")
    download(page,opts[0],"CNIG",[])

def browser_run(report,out):
    from playwright.sync_api import sync_playwright
    # OS-level per-file bound inherited by Chromium, plus CI timeout and ZIP expansion limits.
    resource.setrlimit(resource.RLIMIT_FSIZE,(MAX_FILE,MAX_FILE))
    samples={}
    def save():
        # Never publish the fetched JS, cookies, request bodies or tokens.
        data={k:v for k,v in report.items() if k!="script_text"}
        out.write_text(json.dumps(data,indent=2,ensure_ascii=False),encoding="utf8")
    with tempfile.TemporaryDirectory() as tmp,sync_playwright() as pw:
        browser=pw.chromium.launch(headless=True,downloads_path=tmp)
        report["browser_version"]=browser.version
        for source,url,inspect in (("ICV",INDEX,inspect_icv),("CNIG",CNIG,inspect_cnig)):
            part={"requests":[],"blocked_requests":[],"files":[],"status":"BLOCKED"}
            report["providers"][source]=part
            context=browser.new_context(accept_downloads=True,viewport={"width":1440,"height":1000},service_workers="block")
            page=context.new_page()
            request_count=0
            def route(rt):
                nonlocal request_count
                req=rt.request;request_count+=1
                p=urlsplit(req.url)
                static=req.resource_type in ("script","stylesheet","font")
                allowed=host_ok(req.url,static=static) and request_count<=350
                if req.method not in ("GET","HEAD"):
                    allowed=allowed and req.method=="POST" and ((source=="ICV" and p.netloc=="descargas.icv.gva.es" and p.path==ICV_DOWNLOAD) or (source=="CNIG" and p.netloc=="centrodedescargas.cnig.es" and p.path in ("/CentroDescargas/buscador.do","/CentroDescargas/buscadorCatalogo.do","/CentroDescargas/descargaDir")))
                rec={**receipt_url(req.url),"method":req.method,"resource_type":req.resource_type}
                if allowed:
                    if len(part["requests"])<350: part["requests"].append(rec)
                    if source=="ICV" and p.netloc=="descargas.icv.gva.es" and p.path==ICV_SCRIPT and req.method=="GET":
                        try:
                            # Observe the original public map constructor in this isolated
                            # browser only, without changing the provider or its selection logic.
                            res=rt.fetch(max_redirects=0,timeout=25000)
                            b=res.body()
                            digest=hashlib.sha256(b).hexdigest()
                            part["official_script"]={"bytes":len(b),"sha256":digest,"url":receipt_url(req.url)}
                            part["script_text"]=b.decode("utf8",errors="replace")
                            part["static_endpoints"]=[receipt_url(u) for u in endpoint_candidates(part["script_text"],page.url)]
                            if res.status==200 and len(b)<=1024*1024 and digest==SCRIPT_SHA:
                                headers={k:v for k,v in res.headers.items() if k.lower() not in ("content-length","content-encoding","etag","last-modified")}
                                part["local_observation_hook"]=True
                                rt.fulfill(status=200,headers=headers,body=MAP_HOOK.encode()+b)
                            else:
                                part["local_observation_hook"]=False
                                rt.fulfill(response=res)
                        except Exception as exc:
                            part["hook_transport_error"]=type(exc).__name__
                            rt.abort()
                    else:
                        rt.continue_()
                else:
                    if len(part["blocked_requests"])<40: part["blocked_requests"].append(rec)
                    rt.abort()
            context.route("**/*",route)
            def response(res):
                q=wfs_request(res.url) if source=="ICV" else None
                if q is not None and res.status==200:
                    try:
                        length=int(res.headers.get("content-length","0"))
                        if length>8*1024*1024: raise ValueError("WFS size limit")
                        raw=res.body()
                        if len(raw)>8*1024*1024: raise ValueError("WFS size limit")
                        part["product_wfs_receipt"]=wfs_receipt(raw,q)
                    except Exception as exc:
                        part["product_wfs_error"]={"type":type(exc).__name__,"query":q}
                if source=="ICV" and "official_script" not in part and urlsplit(res.url).netloc=="descargas.icv.gva.es" and urlsplit(res.url).path.endswith("/js/main_hoja.js") and res.status==200:
                    try:
                        b=res.body()
                        if len(b)>1024*1024: return
                        part["official_script"]={"bytes":len(b),"sha256":hashlib.sha256(b).hexdigest(),"url":receipt_url(res.url)}
                        part["script_text"]=b.decode("utf8",errors="replace")
                        part["static_endpoints"]=[receipt_url(u) for u in endpoint_candidates(part["script_text"],res.url)]
                        part["public_parameter_keys"]=sorted(set(re.findall(r"\b([A-Za-z_][A-Za-z0-9_]{1,40})\s*:",part["script_text"])))[:150]
                    except Exception as exc: part["script_error"]=type(exc).__name__
            page.on("response",response)
            def download(page,button,provider,codes):
                # Save the exact sheet identities before interaction. Browser download is one
                # user-equivalent public action; never accept legal/login dialogs automatically.
                part["selected_sheet_ids"]=codes
                part.pop("script_text",None);save()
                with page.expect_download(timeout=30000) as event:
                    button.click(timeout=5000)
                d=event.value
                if not host_ok(d.url): d.cancel();raise ValueError("unapproved download origin")
                path=d.path()
                arc,files,s=audit_download(path,provider,d.suggested_filename,codes)
                part.update(download=arc,files=files,status="candidate_bytes_validated",download_origin=receipt_url(d.url))
                samples[provider]=s
                d.delete()
            try:
                try:
                    page.goto(url,wait_until="domcontentloaded",timeout=35000)
                except Exception as exc:
                    if source!="CNIG": raise
                    part["initial_navigation_error"]={"type":type(exc).__name__,"network_code":(re.findall(r"net::ERR_[A-Z0-9_]+",str(exc)) or [None])[0]}
                    # Official product catalog, not a guessed file link.
                    page.goto(CNIG_CATALOG,wait_until="domcontentloaded",timeout=35000)
                page.wait_for_timeout(2200)
                part["final_url"]=receipt_url(page.url)
                if not host_ok(page.url): raise ValueError("unapproved navigation")
                inspect(page,part,download)
            except Exception as exc:
                # Avoid publishing arbitrary exception URL or session data.
                part.update(error=type(exc).__name__,detail=str(exc).split("\n")[0][:180] if isinstance(exc,ValueError) else "browser or transport error",
                            network_code=(re.findall(r"net::ERR_[A-Z0-9_]+",str(exc)) or [None])[0])
            finally:
                part.pop("script_text",None);context.close();save()
        browser.close()
    common=sorted(set(samples.get("ICV",{}))&set(samples.get("CNIG",{})))
    report["comparison"]={"common_samples":len(common),"rgb_mean_absolute_difference":float(np.mean(np.abs(np.array([samples["ICV"][i] for i in common],dtype=np.int16)-np.array([samples["CNIG"][i] for i in common],dtype=np.int16)))) if common else None,
                          "meaning":"same-coordinate RGB samples only; no accuracy or independence certification"}
    report["icv_original_candidate_received"]=bool(report["providers"]["ICV"]["files"])
    report["cnig_cog_candidate_received"]=bool(report["providers"]["CNIG"]["files"])
    report["original_raster_acquired"]=report["icv_original_candidate_received"]
    save()

def main():
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--self-test-only",action="store_true");a=p.parse_args()
    a.output.parent.mkdir(parents=True,exist_ok=True)
    checks=tests()
    report={"checkpoint":"39A.5.4.3","self_tests":checks,"aoi_epsg25830":AOI,"providers":{},
            "original_raster_acquired":False,"icv_original_candidate_received":False,"cnig_cog_candidate_received":False,
            "aoi_coverage_verified":False,"capture_date_verified":False,"positional_accuracy_verified":False,
            "redistribution_authorized":False,"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED"}
    a.output.write_text(json.dumps(report,indent=2),encoding="utf8")
    print("APEX_039A543_SELF_TEST_PASS",len(checks),flush=True)
    if not a.self_test_only: browser_run(report,a.output)
    print("APEX_039A543_SUMMARY "+json.dumps({k:v for k,v in report.items() if k!="providers"}),flush=True)
if __name__=="__main__": main()
