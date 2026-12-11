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

COMPLETED_HYDROGRAPHY={
    "commit":"8be4e28f3cadccacb566b9ce571217a16870775f",
    "run":48337396695,"job":148422101591,"artifact":16302863110,
    "artifact_sha256":"3ca9bf95795f0f441ecfde2add6bc67a0a0446770757244fc91bf26630fc73b5",
    "layer":113,"rows":0,"empty_inventory_confirmed":True,
    "count_sha256":"618de7d9f46f3f697d827a1b6d84974760d5deda62e4e592adaa3c646602a94c",
    "ids_sha256":"8b3c6001f3eaae9ca5a2e7a13513ce33c6e9d51bf7fd1346c4da2c821f924d41",
    "features_sha256":"f63d8cb9fcd1821e90118aeac1e6052db6d963af3e7475d2c92e7685c381deb1",
    "eligible_independent_checkpoints":0
}
PORT_PDF="https://www.eib.org/attachments/registers/291311799.pdf"
PORT_GRID="https://cdn.proj.org/es_ign_SPED2ETV2.tif"
PORT_CATALOG="https://cdn.proj.org/files.geojson"
# Provisional indexed text transcription, not verified against original PDF page.
PORT_STATIONS=[
    ("9005",732214.880,4368620.160,13.089),("9006",732267.020,4368967.090,13.940),
    ("E6",732254.720,4369446.940,11.626),("E7",732243.940,4369926.160,11.616),
    ("E8",732122.250,4370345.230,4.887),("E9",731799.600,4370469.010,4.799),
    ("E12",731419.190,4370479.560,5.257),("E11",731083.650,4370987.030,1.340),
    ("E10-E4",730784.020,4371556.290,4.260),("E1",730644.930,4371789.790,2.976),
    ("E2",730347.700,4372388.340,1.756),("E3",730272.020,4373048.400,1.385),
    ("VERT.PINEDO",729396.810,4367143.359,24.800),("E20",729531.429,4367373.915,2.150),
    ("E21",729610.737,4367052.775,2.069),("E22",729719.223,4366329.296,2.089),
    ("E23",729859.470,4365722.642,2.369),("E24",730146.346,4364542.137,1.119)]

PORT_PDF_SHA256="5c2bb7b5afd92d31d298f206cba0980bc81de201ccf4becb6159a1f44c7aba3a"
PORT_GRID_SHA256="61896f5d74bdc7c1d5850839ae743b08e19f9a627e8febb4ac93353ded835961"

def number_forms(v):
    raw=f"{v:.3f}"
    grouped=f"{v:,.3f}"
    return {raw,raw.replace(".",","),grouped,grouped.translate(str.maketrans(",.",".,"))}

def exact_row(line,station):
    ident,*values=station
    # Require a full same-line row, not arbitrary coordinates elsewhere in a page.
    tokens=line.strip().split()
    if len(tokens)!=4 or tokens[0].upper()!=ident.upper():return False
    return all(token in number_forms(value) for token,value in zip(tokens[1:],values))

def audit_port_pages(pages):
    if not pages or len(pages)>3000:raise ValueError("PDF page budget")
    matches={p[0]:[] for p in PORT_STATIONS}
    context=[]
    for i,page in enumerate(pages,1):
        digest=hashlib.sha256(page.encode("utf8")).hexdigest()
        low=page.casefold()
        tags=[k for k in ("hayford","potsdam","leica","batimetr","estaciones","cero del puerto","etrs89","ed50") if k in low]
        if tags:context.append({"page":i,"tags":tags,"text_sha256":digest})
        for line in page.splitlines():
            for station in PORT_STATIONS:
                if exact_row(line,station):matches[station[0]].append({"page":i,"text_sha256":digest})
    unique=sum(len(v)==1 for v in matches.values())
    all_unique=unique==len(PORT_STATIONS)
    return {"pdf_pages":len(pages),"unique_exact_rows":unique,"rows":matches,
        "all_rows_unique":all_unique,"all_rows_same_page":all_unique and len({v[0]["page"] for v in matches.values()})==1,
        "context_page_candidates":context,"visual_page_review_verified":False,
        "source_crs_verified":False,"survey_epoch_verified":False,
        "usable_as_checkpoint":False}


def diagnostic_number_forms(v):
    # Only remove trailing decimal zeros; never change numerical value.
    forms=set(number_forms(v))
    for form in tuple(forms):
        trimmed=form.rstrip("0")
        if trimmed.endswith((".",",")):trimmed=trimmed[:-1]
        forms.add(trimmed)
    return forms

def table_orientation(rows):
    # Every station must obey one common coordinate frame and column order.
    import itertools
    if len(rows)<2: return []
    result=[]
    for axis in (0,1):
        cross=1-axis
        for direction in (1,-1):
            def interval(b,a,d=1):
                return (b[a],b[a+2]) if d==1 else (-b[a+2],-b[a])
            for order in itertools.permutations(range(4)):
                spans=[]; columns=[[] for _ in range(4)]; ok=True
                for boxes in rows.values():
                    along=[interval(boxes[j],axis,direction) for j in order]
                    across=[interval(b,cross) for b in boxes]
                    if not all(a[1]<=b[0] for a,b in zip(along,along[1:])) or min(b[1] for b in across)<=max(b[0] for b in across):
                        ok=False;break
                    spans.append((min(b[0] for b in across),max(b[1] for b in across)))
                    for k,iv in enumerate(along): columns[k].append(iv)
                if not ok:continue
                spans.sort()
                if any(a[1]>b[0] for a,b in zip(spans,spans[1:])):continue
                if any(min(x[1] for x in col)<=max(x[0] for x in col) for col in columns):continue
                result.append({'axis':'x' if axis==0 else 'y','direction':direction,'field_order':list(order),'rows':len(rows)})
    return result

def audit_port_word_boxes(raw_xml,stations=PORT_STATIONS):
    import xml.etree.ElementTree as ET
    if len(raw_xml)>64*1024*1024:raise ValueError("PDF word box budget")
    root=ET.fromstring(raw_xml)
    def tag(e):return e.tag.rsplit("}",1)[-1]
    pages=[e for e in root.iter() if tag(e)=="page"]
    if not pages or len(pages)>3000:raise ValueError("word box page budget")
    targets={}
    for ident,*values in stations:
        for index,forms in enumerate(({ident.upper()},*(diagnostic_number_forms(v) for v in values))):
            for form in forms:targets.setdefault(form,[]).append((ident,index))
    candidates={p[0]:[] for p in stations}
    density=[]
    table_diagnostics=[]
    for i,page in enumerate(pages,1):
        words=[e for e in page.iter() if tag(e)=="word"]
        if len(words)>100000:raise ValueError("word count budget")
        density.append({"page":i,"words":len(words)})
        hits={}
        for word in words:
            token="".join(word.itertext()).strip().upper()
            if token not in targets:continue
            b=[float(word.attrib[k]) for k in ("xMin","yMin","xMax","yMax")]
            if not all(map(math.isfinite,b)) or b[0]>b[2] or b[1]>b[3]:raise ValueError("invalid word rectangle")
            for ident,field in targets[token]:
                row=hits.setdefault(ident,[[],[],[],[]])
                if len(row[field])>=1000:raise ValueError("ambiguous token budget")
                row[field].append(b)
        complete_rows={}
        for ident,fields in hits.items():
            # Report coordinate token presence; no fuzzy matches, no inferred values.
            if not fields[0] and not (fields[1] or fields[2]):continue
            entry={"page":i,"counts":[len(v) for v in fields],"unique_aligned_ordered_boxes":None}
            if all(len(v)==1 for v in fields):
                boxes=[v[0] for v in fields]
                entry["unique_token_boxes_unordered"]=boxes
                complete_rows[ident]=boxes
                overlap=min(b[3] for b in boxes)-max(b[1] for b in boxes)
                if overlap>0 and all(a[2]<=b[0] for a,b in zip(boxes,boxes[1:])):
                    entry["unique_aligned_ordered_boxes"]=boxes
            candidates[ident].append(entry)
        if len(complete_rows)==len(stations) and len(stations)>1:
            # Shared orientations are hypotheses, not document or checkpoint admission.
            table_diagnostics.append({"page":i,"unique_station_token_sets":len(complete_rows),
                "shared_layout_hypotheses":table_orientation(complete_rows),
                "usable_as_checkpoint":False})
    return {"page_word_counts":density,"complete_table_layout_diagnostics":table_diagnostics,"station_token_diagnostics":candidates,
        "unique_aligned_station_candidates":sum(sum(x["unique_aligned_ordered_boxes"] is not None for x in rows)==1 for rows in candidates.values()),
        "xml_sha256":hashlib.sha256(raw_xml).hexdigest(),
        "diagnostic_only":True,"visual_page_review_verified":False,"usable_as_checkpoint":False}

def fixed_port_table(word_report, station_ids):
    """Pinned page and observed column order; machine evidence, never admission."""
    ids=set(station_ids)
    result={'page':52,'field_order':['x','y','z','id'],'associated_rows':0,
            'machine_association_verified':False,'visual_page_review_verified':False,
            'usable_as_checkpoint':False}
    if len(ids)!=18 or set(word_report.get('station_token_diagnostics',{}))!=ids:
        return {**result,'reason':'station identity coverage'}
    rows={}; used=set(); spans=[]; columns=[[] for _ in range(4)]
    for ident,entries in word_report['station_token_diagnostics'].items():
        matches=[e for e in entries if e.get('page')==52]
        if len(matches)!=1 or matches[0].get('counts')!=[1,1,1,1]:
            return {**result,'reason':'missing or ambiguous tokens'}
        boxes=matches[0].get('unique_token_boxes_unordered')
        if not isinstance(boxes,list) or len(boxes)!=4:
            return {**result,'reason':'missing rectangles'}
        if any(not isinstance(b,list) or len(b)!=4 or not all(type(v) in (int,float) and math.isfinite(v) for v in b) or b[0]>=b[2] or b[1]>=b[3] for b in boxes):
            return {**result,'reason':'invalid rectangle'}
        ordered=[boxes[k] for k in (1,2,3,0)]
        if min(b[3] for b in ordered)<=max(b[1] for b in ordered) or any(a[2]>b[0] for a,b in zip(ordered,ordered[1:])):
            return {**result,'reason':'fixed order or row alignment mismatch'}
        for k,b in enumerate(ordered):
            key=tuple(b)
            if key in used:return {**result,'reason':'reused token rectangle'}
            used.add(key);columns[k].append((b[0],b[2]))
        spans.append((min(b[1] for b in ordered),max(b[3] for b in ordered)))
        rows[ident]=ordered
    spans.sort()
    if any(a[1]>b[0] for a,b in zip(spans,spans[1:])):
        return {**result,'reason':'overlapping station rows'}
    if any(min(b for a,b in c)<=max(a for a,b in c) for c in columns):
        return {**result,'reason':'inconsistent column bands'}
    return {**result,'associated_rows':len(rows),'unique_token_rectangles':len(used),
            'machine_association_verified':True,'rectangles_by_station':rows}


def port_context_candidates(pages):
    """Record narrow factual keyword/date candidates, not full source text."""
    out=[]
    for page_number in (1,2,3,40,41,42,43,50,51,52):
        if page_number>len(pages):continue
        page=pages[page_number-1];low=page.casefold()
        tags=[k for k in ('hayford','potsdam','ed50','etrs89','utm','huso','leica','tc-605','estaciones','cero del puerto','levantamiento','fecha','campaña','topograf') if k in low]
        dates=sorted(set(re.findall(r'\b(?:19\d{2}|20\d{2})\b',page)))
        out.append({'page':page_number,'tags':tags,'year_tokens':dates[:80],
                    'text_sha256':hashlib.sha256(page.encode('utf8')).hexdigest()})
    return {'pages':out,'survey_epoch_verified':False,'source_crs_verified':False,'diagnostic_only':True}



# Indexed factual observations from the same public EIB annex, pages 53-54.
# These are separately numbered survey observations, not the page 52 bases.
# E4 -> E10-E4 is a possible code association only, not an identity assertion.
FIELD_ROWS=((1003,'E2','E2',730349.596,4372391.063,1.77),
            (3001,'E2','E2',730349.917,4372390.405,1.75),
            (2003,'E1','E1',730647.459,4371791.240,2.96),
            (1040,'E4','E10-E4',730785.887,4371558.966,4.26))

def field_point_audit(stations, rows=FIELD_ROWS):
    if len({r[0] for r in rows})!=len(rows):raise ValueError('duplicate field point number')
    result=[]
    for num,code,base,x,y,z in rows:
        if base not in stations or not all(math.isfinite(v) for v in (x,y,z,*stations[base])):raise ValueError('invalid source coordinate')
        sx,sy,sz=stations[base]
        result.append({'point_number':num,'field_code':code,'station_candidate':base,'field_xyz':[x,y,z],
                       'station_xyz':[sx,sy,sz],'planar_offset_m':math.hypot(x-sx,y-sy),'vertical_offset_m':z-sz,
                       'same_physical_point_verified':False,'independent_checkpoint':False})
    return {'rows':result,'eligible_independent_checkpoints':0,'absolute_rmse':None,'indexed_source_only':True}

def field_row_receipts(pages):
    # Additional exact layout checks are separate from indexed numeric comparisons.
    out=[]
    for num,code,base,x,y,z in FIELD_ROWS:
        found=[]
        for page in (53,54):
            if page>len(pages):continue
            for line in pages[page-1].splitlines():
                tokens=line.split()
                if len(tokens)==5 and tokens[0]==str(num) and tokens[4].upper()==code and all(token in diagnostic_number_forms(value) for token,value in zip(tokens[1:4],(x,y,z))):
                    found.append(page)
        out.append({'point_number':num,'matching_pages':found,'unique_exact_row':len(found)==1})
    return {'rows':out,'unique_exact_rows':sum(r['unique_exact_row'] for r in out),
            'visual_review_verified':False,'usable_as_checkpoint':False}

def extract_port_pdf(raw):
    import subprocess, shutil
    from tempfile import TemporaryDirectory
    if hashlib.sha256(raw).hexdigest()!=PORT_PDF_SHA256:raise ValueError("PDF differs from prior receipt")
    exe=shutil.which("pdftotext")
    if not exe:raise ValueError("pdftotext unavailable")
    with TemporaryDirectory() as temp:
        p=Path(temp)/"source.pdf"; out=Path(temp)/"source.txt"
        p.write_bytes(raw)
        version=subprocess.run([exe,"-v"],capture_output=True,timeout=10,check=True)
        subprocess.run([exe,"-layout","-enc","UTF-8",str(p),str(out)],capture_output=True,timeout=120,check=True)
        if not out.is_file() or out.stat().st_size>32*1024*1024:raise ValueError("PDF text budget")
        pages=out.read_text(encoding="utf8").split("\f")
        if pages and not pages[-1].strip():pages.pop()
        report=audit_port_pages(pages)
        report["source_context_diagnostics"]=port_context_candidates(pages)
        report["field_point_code_ambiguity"]=field_point_audit({p[0]:p[1:] for p in PORT_STATIONS})
        report["field_point_exact_row_receipts"]=field_row_receipts(pages)
        report["indexed_context_review"]={"source":PORT_PDF,"section":"5.2 and 6","tide_graph_2001_is_sample_index":True,"maritime_campaign_2003_not_land_survey_epoch":True,"horizontal_description":"UTM zone 30, Hayford ellipsoid, Potsdam datum","station_survey_epoch_verified":False,"source_crs_authenticated":False,"visual_review_verified":False}
        report["extractor_version"]=version.stderr.decode("utf8",errors="replace").splitlines()[0][:160]
        try:
            xml=Path(temp)/"source.xhtml"
            subprocess.run([exe,"-bbox-layout","-enc","UTF-8",str(p),str(xml)],capture_output=True,timeout=120,check=True)
            if not xml.is_file() or xml.stat().st_size>64*1024*1024:raise ValueError("word box XML budget")
            report["word_box_diagnostics"]=audit_port_word_boxes(xml.read_bytes())
            report["fixed_page52_association"]=fixed_port_table(report["word_box_diagnostics"],[p[0] for p in PORT_STATIONS])
        except Exception as e:
            report["word_box_diagnostics"]={"status":"BLOCKED","detail":str(e)[:400],"usable_as_checkpoint":False}
        return report

def research_layers(repeat_completed=False):
    return LAYERS if repeat_completed else ()

def port_fetch(url,limit,rec):
    if url not in (PORT_PDF,PORT_GRID,PORT_CATALOG):raise ValueError("unapproved archival source")
    with build_opener(NoRedirect()).open(Request(url,headers={"User-Agent":"APEX historical cartographic research"}),timeout=30) as response:
        if response.status!=200 or response.geturl()!=url:raise ValueError("unexpected response")
        raw=response.read(limit+1)
        if len(raw)>limit:raise ValueError("archival byte limit")
    rec.update(url=url,bytes=len(raw),sha256=hashlib.sha256(raw).hexdigest())
    return raw

def grid_digest(catalog):
    rows=[f["properties"] for f in catalog["features"] if f.get("properties",{}).get("name")=="es_ign_SPED2ETV2.tif"]
    if len(rows)!=1:raise ValueError("ambiguous grid catalog entry")
    digest=rows[0].get("sha256sum")
    if not isinstance(digest,str) or not re.fullmatch("[0-9a-f]{64}",digest):raise ValueError("missing grid checksum")
    return digest

def valid_grid_magic(raw):
    return raw[:4] in (bytes.fromhex("49492a00"),bytes.fromhex("4d4d002a"))

def screen_port_stations(transformer):
    out=[]
    for ident,x,y,z in PORT_STATIONS:
        a,b=transformer.transform(x,y,errcheck=True)
        if not all(map(math.isfinite,(a,b))):raise ValueError("invalid transformed coordinate")
        out.append({"id":ident,"source_xyz":[x,y,z],"provisional_xy":[a,b],
            "in_aoi":AOI[0]<=a<=AOI[2] and AOI[1]<=b<=AOI[3],
            "source_crs_verified":False,"station_identity_verified":False,
            "historical_unchanged_verified":False,"actual_image_correspondence_verified":False,
            "usable_as_checkpoint":False})
    return out

def port_archive_research():
    from tempfile import TemporaryDirectory
    from pyproj import datadir, network
    from pyproj.transformer import TransformerGroup, AreaOfInterest
    result={"source":PORT_PDF,"source_table":"Anexo 1, listado de estaciones p.1/7",
        "source_crs_assumed":"EPSG:23030 (Hayford/Potsdam/UTM30; not authenticated)",
        "vertical_datum":"Cero del Puerto de Valencia; not transformed",
        "pdf_page_transcription_verified":False,"source_license_verified":False,
        "eligible_independent_checkpoints":0,"absolute_rmse":None,"status":"BLOCKED"}
    rec={};result["pdf_receipt"]=rec
    try:
        raw=port_fetch(PORT_PDF,64*1024*1024,rec)
        if not raw.startswith(b"%PDF-"):raise ValueError("not a PDF")
        rec["status"]="pdf_bytes_received_not_page_verified"
        result["pdf_text_audit"]=extract_port_pdf(raw)
        result["pdf_text_rows_verified"]=result["pdf_text_audit"]["all_rows_unique"]
    except Exception as e:rec.update(status="BLOCKED",detail=str(e)[:400])
    network.set_network_enabled(False)
    with TemporaryDirectory() as temp:
        rec={};result["grid_receipt"]=rec
        try:
            catalog_receipt={};rec["catalog"]=catalog_receipt
            catalog=json.loads(port_fetch(PORT_CATALOG,32*1024*1024,catalog_receipt))
            expected=grid_digest(catalog)
            grid=port_fetch(PORT_GRID,32*1024*1024,rec)
            if expected!=PORT_GRID_SHA256 or hashlib.sha256(grid).hexdigest()!=expected:raise ValueError("grid checksum differs from verified prior receipt")
            if not valid_grid_magic(grid):raise ValueError("grid not TIFF")
            (Path(temp)/"es_ign_SPED2ETV2.tif").write_bytes(grid)
            datadir.append_data_dir(temp)
            rec.update(status="catalog_checksum_verified",expected_sha256=expected)
        except Exception as e:rec.update(status="BLOCKED",detail=str(e)[:400])
        try:
            group=TransformerGroup("EPSG:23030","EPSG:25830",always_xy=True,
                area_of_interest=AreaOfInterest(-0.5,39.3,-0.1,39.6),allow_ballpark=False)
            if not group.transformers:raise ValueError("no non-ballpark operation")
            t=group.transformers[0]
            result.update(operation=t.description,nominal_operation_accuracy_m=t.accuracy,
                best_available=group.best_available,grid_used="es_ign_SPED2ETV2.tif" in t.definition)
            result["stations"]=screen_port_stations(t)
            result["in_aoi"]=sum(p["in_aoi"] for p in result["stations"])
        except Exception as e:result["transform_error"]=str(e)[:400]
    return result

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
    assert research_layers()==() and research_layers(True)==(115,112,114,113)
    assert COMPLETED_HYDROGRAPHY["rows"]==0 and COMPLETED_HYDROGRAPHY["empty_inventory_confirmed"]
    assert sum(x["rows"] for x in PRIOR_INVENTORY["layers"])+COMPLETED_CONSTRUCTIONS["rows"]+COMPLETED_HYDROGRAPHY["rows"]==60890
    assert len(PORT_STATIONS)==len({p[0] for p in PORT_STATIONS})==18
    class DummyTransformer:
        def transform(self,x,y,errcheck):return x,y
    assert len(screen_port_stations(DummyTransformer()))==18 and not any(p["usable_as_checkpoint"] for p in screen_port_stations(DummyTransformer()))
    fake_catalog={"features":[{"properties":{"name":"es_ign_SPED2ETV2.tif","sha256sum":"a"*64}}]}
    assert grid_digest(fake_catalog)=="a"*64
    assert valid_grid_magic(bytes.fromhex("49492a00")) and valid_grid_magic(bytes.fromhex("4d4d002a"))
    assert not valid_grid_magic(b"HTML") and not valid_grid_magic(b"II*")
    for bad in ({"features":[]},{"features":fake_catalog["features"]*2},{"features":[{"properties":{"name":"es_ign_SPED2ETV2.tif"}}]}):
        try:grid_digest(bad)
        except ValueError:pass
        else:raise AssertionError("unverified grid catalog accepted")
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
    text_rows="\n".join(" ".join([p[0],*(f"{v:,.3f}".translate(str.maketrans(",.",".,")) for v in p[1:])]) for p in PORT_STATIONS)
    matched=audit_port_pages(["context Hayford Potsdam",text_rows])
    assert matched["unique_exact_rows"]==18 and matched["all_rows_same_page"] and not matched["usable_as_checkpoint"]
    assert audit_port_pages([text_rows,text_rows])["unique_exact_rows"]==0
    assert not audit_port_pages([text_rows.replace("732.214,880","732.214,881")])["all_rows_unique"]
    assert not exact_row("extra "+text_rows.splitlines()[0],PORT_STATIONS[0])
    def xml_fixture(tokens):
        words="".join(f'<word xMin="{i*100}" yMin="10" xMax="{i*100+90}" yMax="20">{v}</word>' for i,v in enumerate(tokens))
        return ("<html><body><doc><page>"+words+"</page></doc></body></html>").encode()
    fixture=xml_fixture(["9005","732214.88","4368620.16","13.089"])
    word_audit=audit_port_word_boxes(fixture,[PORT_STATIONS[0]])
    assert word_audit["unique_aligned_station_candidates"]==1 and not word_audit["usable_as_checkpoint"]
    for bad in (["9005","732214.89","4368620.16","13.089"],["9005","732214.88","4368620.16","13.089","13.089"],["9005","4368620.16","732214.88","13.089"]):
        assert audit_port_word_boxes(xml_fixture(bad),[PORT_STATIONS[0]])["unique_aligned_station_candidates"]==0
    def layout_fixture(axis=0,permutation=(0,1,2,3)):
        rows={}
        for i in range(3):
            b=[None]*4
            for k,j in enumerate(permutation):
                x,y=k*100,i*20
                b[j]=[x,y,x+60,y+10] if axis==0 else [y,x,y+10,x+60]
            rows[str(i)]=b
        return rows
    assert {"axis":"x","direction":1,"field_order":[0,1,2,3],"rows":3} in table_orientation(layout_fixture())
    assert {"axis":"y","direction":1,"field_order":[0,1,2,3],"rows":3} in table_orientation(layout_fixture(1))
    assert {"axis":"x","direction":1,"field_order":[0,3,1,2],"rows":3} in table_orientation(layout_fixture(0,(0,3,1,2)))
    mixed=layout_fixture();mixed["1"][1],mixed["1"][2]=mixed["1"][2],mixed["1"][1]
    assert not table_orientation(mixed)
    cross=layout_fixture();cross["1"][1]=[100,65,160,75]
    assert not table_orientation(cross)
    col=layout_fixture();col["1"][3]=[400,20,460,30]
    assert not table_orientation(col) and not table_orientation({"0":layout_fixture()["0"]})
    import copy
    station_ids=[p[0] for p in PORT_STATIONS]
    fixed_fixture={"station_token_diagnostics":{}}
    for i,ident in enumerate(station_ids):
        y=20*i
        fixed_fixture["station_token_diagnostics"][ident]=[{"page":52,"counts":[1,1,1,1],
            "unique_token_boxes_unordered":[[300,y,350,y+10],[0,y,50,y+10],[100,y,150,y+10],[200,y,250,y+10]]}]
    fixed=fixed_port_table(fixed_fixture,station_ids)
    assert fixed["machine_association_verified"] and fixed["associated_rows"]==18 and fixed["unique_token_rectangles"]==72 and not fixed["usable_as_checkpoint"]
    for mutation in ("wrong_page","duplicate","missing","order","cross_row","nonfinite"):
        bad=copy.deepcopy(fixed_fixture)
        table=bad["station_token_diagnostics"];entry=table[station_ids[0]][0]
        if mutation=="wrong_page":entry["page"]=51
        elif mutation=="duplicate":table[station_ids[0]].append(copy.deepcopy(entry))
        elif mutation=="missing":table.pop(station_ids[0])
        elif mutation=="order":entry["unique_token_boxes_unordered"][1],entry["unique_token_boxes_unordered"][2]=entry["unique_token_boxes_unordered"][2],entry["unique_token_boxes_unordered"][1]
        elif mutation=="cross_row":entry["unique_token_boxes_unordered"][1]=table[station_ids[1]][0]["unique_token_boxes_unordered"][1]
        else:entry["unique_token_boxes_unordered"][1][0]=float("nan")
        assert not fixed_port_table(bad,station_ids)["machine_association_verified"]
    ctx=port_context_candidates(["Hayford 2006 Leica"]*65)
    assert "2006" in ctx["pages"][0]["year_tokens"] and not ctx["survey_epoch_verified"] and not ctx["source_crs_verified"]
    field_stations={p[0]:p[1:] for p in PORT_STATIONS}
    fa=field_point_audit(field_stations)
    assert len(fa["rows"])==4 and all(2.9<r["planar_offset_m"]<3.4 for r in fa["rows"]) and fa["eligible_independent_checkpoints"]==0
    same=field_point_audit(field_stations,[(1,"E2","E2",*field_stations["E2"])])
    assert same["rows"][0]["planar_offset_m"]==0 and not same["rows"][0]["same_physical_point_verified"]
    for invalid_stations,invalid_rows in ((field_stations,(FIELD_ROWS[0],FIELD_ROWS[0])),({},FIELD_ROWS),({**field_stations,"E2":(float("nan"),1,2)},FIELD_ROWS)):
        try:field_point_audit(invalid_stations,invalid_rows)
        except ValueError:pass
        else:raise AssertionError("invalid field observation accepted")
    field_lines=[" ".join([str(n),*(str(v) for v in (x,y,z)),c]) for n,c,b,x,y,z in FIELD_ROWS]
    field_pages=[""]*52+["\n".join(field_lines[:2]),"\n".join(field_lines[2:])]
    assert field_row_receipts(field_pages)["unique_exact_rows"]==4
    field_pages[52]+="\n"+field_lines[0]
    assert field_row_receipts(field_pages)["unique_exact_rows"]==3
    return ["port_field_code_not_identity","port_field_exact_row_receipt","port_page52_fixed_association","port_page52_reject_invalid_associations","port_context_candidates_not_certification","port_shared_table_orientation","port_shared_layout_rejects_mixed_rows","port_word_box_exact_value_alignment","port_word_box_ambiguity_rejection","port_pdf_exact_row_layout","port_pdf_duplicate_and_mismatch_guard","vector_hydrography_receipt_preserved","port_station_no_admission","port_grid_catalog_checksum","vector_exact_empty_id_contract","vector_independent_empty_confirmation","vector_construction_receipt_totals","vector_completed_scope_not_repeated","vector_archived_inventory_totals","vector_method_date_histogram","vector_event_period_separation","vector_attribute_inventory_integrity","vector_id_fallback_fixture","vector_explicit_ground_method_only","vector_pre_gp_date","vector_candidate_not_checkpoint","vector_crs_truncation_duplicate_guards"]

import hashlib, json, math, re
from datetime import datetime
from urllib.request import Request, build_opener, HTTPRedirectHandler

FLIGHT_API='https://api-processes.idee.es/processes/bsq-fotogramas/execution'
FLIGHT_AOI=(728064,4369408,732160,4372480)
FLIGHT_ORIENTATION=('x_fotocentro_at','y_fotocentro_at','z_fotocentro_at','giro_w_at','giro_phi_at','giro_k_at')

class FlightNoRedirect(HTTPRedirectHandler):
    def redirect_request(self,*args,**kwargs):
        raise ValueError('flight redirect rejected')

def flight_payload(years=(2012,2012)):
    if years not in ((2012,2012),(2009,2011)):raise ValueError('unapproved flight range')
    from pyproj import Transformer
    bb=Transformer.from_crs(25830,3857,always_xy=True).transform_bounds(*FLIGHT_AOI,densify_pts=21)
    return {'inputs':{'completo':True,'fecha':f'{years[0]}-{years[1]}','formatogeom':'bbox','geom':list(bb)}}

def flight_date(value,years=(2012,2012)):
    if not isinstance(value,str):raise ValueError('missing frame date')
    if years not in ((2012,2012),(2009,2011)):raise ValueError('unapproved flight range')
    if not re.search(r'(?:^|/)[0-9]{4}$',value) or not years[0]<=int(value[-4:])<=years[1]:raise ValueError('out-of-range frame date')
    if re.fullmatch(r'\d{1,2}/\d{1,2}/\d{4}',value):
        d=datetime.strptime(value,'%d/%m/%Y').date().isoformat()
        return d,'before_gp' if d<'2012-06-22' else 'during_gp' if d<='2012-06-24' else 'after_gp'
    if re.fullmatch(r'(?:0?[1-9]|1[0-2])/\d{4}|\d{4}',value):return value,'partial_date'
    raise ValueError('invalid or out-of-range frame date')

def parse_flight_inventory(obj,years=(2012,2012)):
    if not isinstance(obj,dict) or obj.get('id')!='BsqFotogramas' or 'error' in obj or obj.get('exceededTransferLimit') or obj.get('next'):
        raise ValueError('unexpected or incomplete flight response')
    rows=obj.get('fotogramas')
    if not isinstance(rows,list) or len(rows)>10000:raise ValueError('frame inventory budget/schema')
    seen=set();names=set();out=[]
    for row in rows:
        ident=row.get('id_copia_digital');name=row.get('nom_fichero')
        if type(ident) is not int or ident<=0 or ident in seen or not isinstance(name,str) or not re.fullmatch(r'[A-Za-z0-9_.-]{1,200}',name) or name in names:raise ValueError('invalid or duplicate frame identity')
        seen.add(ident);names.add(name)
        date,period=flight_date(row.get('fecha_fotograma'),years)
        orientation={k:row.get(k) for k in FLIGHT_ORIENTATION}
        if any(v is not None and (type(v) not in (int,float) or not math.isfinite(v)) for v in orientation.values()):raise ValueError('invalid orientation parameter')
        out.append({'id':ident,'name':name,'date':date,'period':period,'orientation':orientation,'orientation_complete':all(v is not None for v in orientation.values()),'mosaic_membership_verified':False})
    return {'frames':sorted(out,key=lambda r:r['id']),'frame_count':len(out),'orientation_complete_count':sum(r['orientation_complete'] for r in out),'period_counts':{p:sum(r['period']==p for r in out) for p in ('before_gp','during_gp','after_gp','partial_date')}}

def flight_research(years=(2012,2012)):
    result={'endpoint':FLIGHT_API,'source_crs':'EPSG:25830','query_crs':'EPSG:3857','status':'BLOCKED','capture_date_verified':False,'mosaic_membership_verified':False,'eligible_independent_checkpoints':0,'absolute_rmse':None}
    try:
        payload=flight_payload(years);body=json.dumps(payload,separators=(',',':')).encode();result['request']=payload;result['request_sha256']=hashlib.sha256(body).hexdigest()
        req=Request(FLIGHT_API,data=body,headers={'Content-Type':'application/json','Accept':'application/json','User-Agent':'APEX cartographic research'},method='POST')
        with build_opener(FlightNoRedirect()).open(req,timeout=45) as response:
            if response.status!=200 or response.geturl()!=FLIGHT_API:raise ValueError('unexpected flight HTTP response')
            raw=response.read(8*1024*1024+1)
            if len(raw)>8*1024*1024:raise ValueError('flight response budget')
            result.update(http=response.status,bytes=len(raw),sha256=hashlib.sha256(raw).hexdigest())
        result.update(parse_flight_inventory(json.loads(raw),years));result['status']='inventory_received_not_mosaic_certified'
    except Exception as e:result.update(error=type(e).__name__,detail=str(e)[:300])
    return result

def flight_tests():
    from copy import deepcopy
    p=flight_payload()['inputs'];b=p['geom'];assert p['fecha']=='2012-2012' and p['completo'] and -40000<b[0]<b[2]<-32000 and 4780000<b[1]<b[3]<4800000
    a={'id_copia_digital':1,'nom_fichero':'frame1','fecha_fotograma':'22/06/2012',**dict.fromkeys(FLIGHT_ORIENTATION,1.0)}
    fixture={'id':'BsqFotogramas','fotogramas':[a]};q=parse_flight_inventory(fixture);assert q['frame_count']==q['orientation_complete_count']==1 and q['period_counts']['during_gp']==1 and not q['frames'][0]['mosaic_membership_verified']
    assert flight_date('21/06/2012')[1]=='before_gp' and flight_date('24/06/2012')[1]=='during_gp' and flight_date('25/06/2012')[1]=='after_gp' and flight_date('06/2012')[1]=='partial_date' and flight_date('2012')[1]=='partial_date'
    for bad in ({'id':'BsqFotogramas','fotogramas':[a,a]},{**fixture,'next':'url'},{**fixture,'error':'bad'}, {'id':'BsqFotogramas','fotogramas':[{**a,'fecha_fotograma':'31/02/2012'}]}, {'id':'BsqFotogramas','fotogramas':[{**a,'fecha_fotograma':'01/01/2013'}]}, {'id':'BsqFotogramas','fotogramas':[{**a,'giro_w_at':float('nan')}]}, {'id':'BsqFotogramas','fotogramas':[{**a,'nom_fichero':'../file'}]}):
        try:parse_flight_inventory(bad)
        except ValueError:pass
        else:raise AssertionError('invalid flight inventory accepted')
    partial=deepcopy(fixture);partial['fotogramas'][0]['giro_w_at']=None;assert parse_flight_inventory(partial)['orientation_complete_count']==0
    assert parse_flight_inventory({'id':'BsqFotogramas','fotogramas':[]})['frame_count']==0
    return ['flight_aoi_epsg3857','flight_inventory_identity_orientation','flight_date_precision_gp_periods','flight_invalid_inventory_rejected','flight_missing_orientation_not_complete','flight_empty_inventory_not_certified']


def earlier_flight_tests():
    years=(2009,2011)
    assert flight_payload(years)['inputs']['fecha']=='2009-2011'
    assert flight_payload(years)['inputs']['geom']==flight_payload()['inputs']['geom']
    fixture={'id':'BsqFotogramas','fotogramas':[{'id_copia_digital':1,'nom_fichero':'frame2010','fecha_fotograma':'01/07/2010',**dict.fromkeys(FLIGHT_ORIENTATION,1.0)}]}
    assert parse_flight_inventory(fixture,years)['period_counts']['before_gp']==1
    assert flight_date('2011',years)[1]=='partial_date' and flight_date('06/2010',years)[1]=='partial_date'
    for value in ('01/01/2012','01/01/2008','29/02/2009','13/2010','2012'):
        try:flight_date(value,years)
        except ValueError:pass
        else:raise AssertionError('invalid earlier frame date accepted')
    try:parse_flight_inventory(fixture)
    except ValueError:pass
    else:raise AssertionError('2012 parser admitted earlier frame')
    return ['earlier_flight_range_same_aoi','earlier_flight_date_precision','earlier_flight_range_isolation']

def main():
    p=argparse.ArgumentParser();p.add_argument("--output",type=Path,required=True);p.add_argument("--self-test-only",action="store_true");p.add_argument("--repeat-completed-layers",action="store_true");a=p.parse_args()
    r={"checkpoint":"39A.5.4.municipal-vector-lineage","self_tests":tests()+flight_tests()+earlier_flight_tests(),"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED","absolute_accuracy":{"status":"BLOCKED","eligible_independent_checkpoints":0,"rmse_x_m":None,"rmse_y_m":None}}
    if not a.self_test_only:
        r["prior_completed_inventory"]=PRIOR_INVENTORY
        r["prior_completed_constructions"]=COMPLETED_CONSTRUCTIONS
        r["prior_completed_hydrography"]=COMPLETED_HYDROGRAPHY
        r["port_archive_research"]=port_archive_research()
        r["cnig_flight_inventory"]=flight_research()
        r["cnig_earlier_flight_inventory"]=flight_research((2009,2011))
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
