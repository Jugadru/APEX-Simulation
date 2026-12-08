"""Conservative IGN sheet text extraction. Only candidates, never certified checkpoints."""
import io, re, math, hashlib
from datetime import date
from pypdf import PdfReader
from pyproj import Transformer
from shapely.geometry import Point, box
from research_valencia_original_039a54 import AOI

AREA=box(*AOI)
MONTHS={m:i+1 for i,m in enumerate(("enero","febrero","marzo","abril","mayo","junio","julio","agosto","septiembre","octubre","noviembre","diciembre"))}
DMS=re.compile(r"([-−]?\s*\d{1,3})\s*[°º]\s*(\d{1,2})\s*['′]\s*(\d{1,2}(?:[,.]\d+)?)\s*(?:''|\"|″)")
METRIC=re.compile(r"(?<![\d.,])(\d{6,7}[,.]\d{2,4})\s*m\b")
TR=Transformer.from_crs("EPSG:4258","EPSG:25830",always_xy=True)

def decimal(s):return float(s.replace(",","."))

def dms(m):
    d,minute,second=m.groups()
    v=float(d.replace("−","-").replace(" ",""))
    a,b=int(minute),decimal(second)
    if a>=60 or b>=60:raise ValueError("invalid DMS")
    return (-1 if "-" in d or "−" in d else 1)*(abs(v)+a/60+b/3600)

def extract_layout(text,expected):
    lines=text.splitlines()
    if not re.search(r"\bETRS89\b",text,re.I) or not re.search(r"Coordenadas UTM",text,re.I):raise ValueError("missing reference-system labels")
    def unique_line(label):
        matches=[s for s in lines if re.match(r"\s*"+label,s,re.I)]
        if len(matches)!=1:raise ValueError("ambiguous row "+label)
        return matches[0]
    number=re.search(r"(?<!\d)0?"+re.escape(expected.lstrip("0"))+r"(?!\d)",unique_line(r"N[uú]mero"))
    if not number:raise ValueError("sheet identity mismatch")
    def last_match(pattern,label):
        row=unique_line(label)
        matches=list(pattern.finditer(row))
        if not matches:raise ValueError("unsupported coordinate row "+label+": "+row.strip()[:240])
        return matches[-1]
    lon=dms(last_match(DMS,r"Longitud"))
    lat=dms(last_match(DMS,r"Latitud"))
    if not (-1.0<lon<0.5 and 38.8<lat<40.0):raise ValueError("unexpected geographic coordinate")
    # Independently check the rightmost UTM coordinate against geographic ETRS89;
    # ED50-only or wrong-column numbers must fail this internal consistency test.
    x=decimal(last_match(METRIC,r"X[.\s]*:").group(1))
    y=decimal(last_match(METRIC,r"Y[.\s]*:").group(1))
    xx,yy=TR.transform(lon,lat)
    delta=math.hypot(x-xx,y-yy)
    if not math.isfinite(delta) or delta>1.0:raise ValueError("geographic/projected coordinate disagreement")
    construction=unique_line(r"Fecha de Construcci[oó]n")
    dates=re.findall(r"(\d{1,2})\s+de\s+([a-záéíóú]+)\s+de\s+(\d{4})",construction,re.I)
    built=None
    if len(dates)==1:
        d,m,y_=dates[0]
        if m.lower() in MONTHS:built=date(int(y_),MONTHS[m.lower()],int(d)).isoformat()
    name=re.split(r":\s*",unique_line(r"Nombre"),maxsplit=1)[-1].strip()
    pt=Point(x,y)
    return {"name":name,"sheet_number":expected,"coordinate_system":"ETRS89 / UTM 30N (cross-checked with DMS)","xy_epsg25830":[x,y],"longitude_latitude_deg":[lon,lat],"coordinate_internal_consistency_m":delta,"not_orthophoto_accuracy":True,"construction_date":built,"construction_before_2012":bool(built and built<"2012-01-01"),"inside_aoi":AREA.covers(pt),"distance_to_aoi_m":AREA.distance(pt),"monument_rows":[s.strip()[:500] for s in lines if re.search(r"pilar|situaci[oó]n|estado|observaciones",s,re.I)][:15],"historical_visibility_verified":False,"independence_from_pnoa_control_verified":False,"usable_as_checkpoint":False}

def inspect_pdf(data,expected):
    reader=PdfReader(io.BytesIO(data),strict=False)
    if reader.is_encrypted or not 1<=len(reader.pages)<=10:raise ValueError("unexpected PDF structure")
    text=reader.pages[0].extract_text(extraction_mode="layout") or ""
    if len(text)>100000:raise ValueError("text budget")
    # Preserve a hash of extracted text, and the original acquisition hash separately.
    result=extract_layout(text,expected)
    result["page_count"]=len(reader.pages)
    result["layout_text_sha256"]=hashlib.sha256(text.encode()).hexdigest()
    return result

def tests():
    fixture="""Número.....: 72247
Nombre.....: Miguelete pilar
Fecha de Construcción........: 03 de agosto de 1987
Coordenadas Geográficas:
Sistema de Ref.: ED 50          ETRS89
Longitud...........:              - 0° 22' 32,42965''
Latitud..............:              39° 28' 31,26765''
Coordenadas UTM. Huso :
Sistema de Ref.: ED 50          ETRS89
X........................:        725731,852 m
Y........................:       4372816,907 m
"""
    q=extract_layout(fixture,"072247")
    assert q["xy_epsg25830"]==[725731.852,4372816.907] and q["construction_date"]=="1987-08-03"
    assert not q["inside_aoi"] and not q["usable_as_checkpoint"] and q["not_orthophoto_accuracy"]
    try:extract_layout(fixture.replace("725731,852","725841,852"),"072247")
    except ValueError:pass
    else:raise AssertionError("ED50-like offset accepted")
    try:extract_layout(fixture,"072248")
    except ValueError:pass
    else:raise AssertionError("wrong sheet accepted")
    return ["survey_etrs89_decimal_comma_dms","survey_outside_not_checkpoint","survey_wrong_column_rejected","survey_identity_rejected"]
