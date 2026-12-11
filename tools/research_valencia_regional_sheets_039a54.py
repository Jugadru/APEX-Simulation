"""Audit only the two source-linked regional vertex sheets, never infer accuracy."""
import argparse
import hashlib
import io
import json
import re
import time
from pathlib import Path
from urllib.request import Request, build_opener
from urllib.parse import urlsplit
from pypdf import PdfReader
from research_valencia_original_039a54 import NoRedirect

ROOT="https://icvficherosweb.icv.gva.es/01/geova/erva/Utilidades/red4orden/"
FAQ="https://icvficherosweb.icv.gva.es/ICV/geova/erva/Utilidades/Documentacion/Red4Orden_FAQ_cas.pdf"
RECEIPT=Path(__file__).resolve().parents[1]/"data/research/circuit_geometry/valencia_2012_regional_receipt.json"
MAX=8*1024*1024

def approved_sheet(n,url):
    return n in ("4016","4100") and url==ROOT+n+".pdf"

def source_data(url,rec):
    if url!=FAQ and not any(approved_sheet(n,url) for n in ("4016","4100")):raise ValueError("not exact published source")
    start=time.monotonic();h=hashlib.sha256();buf=io.BytesIO()
    with build_opener(NoRedirect()).open(Request(url,headers={"User-Agent":"APEX historical cartography research","Accept":"application/pdf"}),timeout=30) as res:
        if res.status!=200 or res.geturl()!=url:raise ValueError("unexpected response")
        while True:
            b=res.read(65536)
            if not b:break
            if buf.tell()+len(b)>MAX or time.monotonic()-start>90:raise ValueError("transfer budget")
            buf.write(b);h.update(b)
        rec.update(url=url,http=res.status,bytes=buf.tell(),sha256=h.hexdigest(),mime=res.headers.get_content_type())
    raw=buf.getvalue()
    if not raw.startswith(b"%PDF-"):raise ValueError("not PDF")
    return raw

def evidence_rows(text,n):
    # An isolated number elsewhere in the PDF is not enough to certify sheet identity.
    lines=[s.strip() for s in text.splitlines() if s.strip()]
    labels=re.compile(r"fecha|observaci[oó]n|observaci[oó]nes|estado|se[nñ]al|clavo|pilar|descripci[oó]n|situaci[oó]n|precisi[oó]n|desviaci[oó]n|ETRS89|ED50|UTM|coordenada|altitud|elipso|v[eé]rtice|n[uú]mero|rese[nñ]a|revisi[oó]n|c[aá]lculo|restauraci[oó]n|Puente Nazaret|Paseo Mar",re.I)
    rows=[]
    for i,s in enumerate(lines):
        if labels.search(s):
            rows.append({"line":i+1,"text":s[:600],"following":lines[i+1][:350] if i+1<len(lines) else None})
    identity=[s[:600] for s in lines if re.search(r"v[eé]rtice|n[uú]mero|c[oó]digo|rese[nñ]a",s,re.I) and re.search(r"(?<!\d)"+re.escape(n)+r"(?!\d)",s)]
    return {"labelled_rows":rows[:70],"explicit_identity_rows":identity[:8],"identity_requires_review":True,"individual_installation_date_verified":False,"pre_2012_stability_verified":False,"independence_from_pnoa_control_verified":False,"image_correspondence_verified":False,"usable_as_checkpoint":False}

def extract_pdf(raw,n):
    r=PdfReader(io.BytesIO(raw),strict=False)
    if r.is_encrypted or not 1<=len(r.pages)<=10:raise ValueError("unexpected PDF structure")
    texts=[p.extract_text(extraction_mode="layout") or "" for p in r.pages]
    if sum(map(len,texts))>180000:raise ValueError("text budget")
    combined="\n".join(texts)
    result=evidence_rows(combined,n)
    result.update(page_count=len(texts),text_chars=len(combined),layout_sha256=hashlib.sha256(combined.encode()).hexdigest(),text_available=bool(combined.strip()))
    return result

def audit(report):
    receipt=json.loads(RECEIPT.read_text(encoding="utf8"))
    candidates=receipt["report"]["layers"][0]["candidates"]
    if {c["attributes"]["numero"] for c in candidates}!={"4016","4100"}:raise ValueError("wrong receipt")
    report["regional_sheet_receipts"]=[]
    for c in candidates:
        n=c["attributes"]["numero"];u=c["attributes"]["ruta"];rr={"point":n,"source_xy_epsg25830":c["xy_epsg25830"]};report["regional_sheet_receipts"].append(rr)
        try:
            if not approved_sheet(n,u):raise ValueError("unexpected sheet URL")
            raw=source_data(u,rr)
            rr["status"]="received_pdf_bytes"
            try:rr["extracted"]=extract_pdf(raw,n)
            except Exception as e:rr["extraction_error"]={"type":type(e).__name__,"detail":str(e)[:240]}
        except Exception as e:rr.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:240])
    rr={};report["faq_receipt"]=rr
    try:
        raw=source_data(FAQ,rr);rr["status"]="received_pdf_bytes"
        rr["extracted"]=extract_pdf(raw,"")
    except Exception as e:rr.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:240])
    report["absolute_accuracy"]={"status":"BLOCKED","eligible_independent_checkpoints":0,"rmse_x_m":None,"rmse_y_m":None}

def tests():
    assert approved_sheet("4016",ROOT+"4016.pdf") and not approved_sheet("4016",ROOT+"4100.pdf")
    assert not approved_sheet("4100",ROOT+"4100.pdf?other=1") and not approved_sheet("4100","https://evil.test/4100.pdf")
    q=evidence_rows("Vértice: 4100\nFecha observación: 2004\nEstado: Bueno\n", "4100")
    assert q["explicit_identity_rows"] and len(q["labelled_rows"])==3
    assert not q["usable_as_checkpoint"] and not q["individual_installation_date_verified"]
    assert not evidence_rows("X 4100\nFecha: 2004","4100")["explicit_identity_rows"]
    return ["regional_sheet_exact_identity_url","regional_sheet_origin_and_query_rejected","regional_sheet_labelled_rows_not_certification","regional_sheet_unlabelled_number_rejected"]

def main():
    a=argparse.ArgumentParser();a.add_argument("--output",type=Path,required=True);a.add_argument("--self-test-only",action="store_true");p=a.parse_args()
    r={"checkpoint":"39A.5.4.regional-sheets","self_tests":tests(),"sporting_ready":False,"motion_authorized":False,"acquisition_status":"BLOCKED"}
    if not p.self_test_only:
        try:audit(r)
        except Exception as e:r["error"]={"type":type(e).__name__,"detail":str(e)[:240]}
    p.output.parent.mkdir(parents=True,exist_ok=True)
    p.output.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding="utf8")
    print("APEX_039A54_REGIONAL_SHEETS "+json.dumps(r,ensure_ascii=True))
if __name__=="__main__":main()
