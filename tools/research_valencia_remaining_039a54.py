"""Remaining Valencia source evidence: public CNIG sheet search and ICV legal terms.
No raw image publication, no login or acceptance of agreements, no invented file IDs.
"""
import hashlib
import json
import re
import time
from pathlib import Path
from html.parser import HTMLParser
from http.cookiejar import CookieJar
from urllib.parse import urlsplit, urljoin, urlencode, unquote
from urllib.request import Request, build_opener, HTTPCookieProcessor
from urllib.error import HTTPError

from research_valencia_original_039a54 import NoRedirect
from research_valencia_transport_039a541 import approved
from research_valencia_browser_039a543 import cnig_name, raster_receipt

CNIG_FAMILY="https://centrodedescargas.cnig.es/CentroDescargas/buscadorCatalogo.do?codFamilia=PNOAH"
CNIG_LIST="https://centrodedescargas.cnig.es/CentroDescargas/ortofotos-historicas-pnoa"
ICV_TERMS="https://www.icv.gva.es/condiciones-de-uso-de-la-geoinformacion-icv"
ICV_TERMS_ES="https://icv.gva.es/es/condiciones-de-uso-de-la-geoinformacion-icv"
CNIG_HOST="centrodedescargas.cnig.es"
TERMS_HOSTS={"www.icv.gva.es","icv.gva.es","www.gva.es","gva.es"}
MAX_META=8*1024*1024

def allowed_url(url):
    p=urlsplit(url)
    return p.scheme=="https" and not p.username and not p.password and (approved(url) or p.netloc in TERMS_HOSTS)

def search_action(url):
    p=urlsplit(url)
    return allowed_url(url) and p.netloc==CNIG_HOST and p.path in ("/CentroDescargas/buscador.do","/CentroDescargas/buscadorCatalogo.do","/CentroDescargas/buscar.do") and not p.fragment

class PublicSession:
    def __init__(self):
        self.opener=build_opener(NoRedirect(),HTTPCookieProcessor(CookieJar()))
    def request(self,url,record,fields=None,path=None,limit=MAX_META):
        start=time.monotonic()
        record.update(url=url,redirects=[],method="POST" if fields is not None else "GET")
        body=urlencode(fields).encode() if fields is not None else None
        for _ in range(4):
            if not allowed_url(url): raise ValueError("unapproved source")
            if body is not None and not search_action(url): raise ValueError("unapproved search action")
            headers={"User-Agent":"APEX historical cartography research","Accept":"*/*"}
            if body is not None: headers["Content-Type"]="application/x-www-form-urlencoded"
            try: res=self.opener.open(Request(url,data=body,headers=headers),timeout=25)
            except HTTPError as e:
                if e.code not in (301,302,303,307,308) or not e.headers.get("Location"): raise
                dst=urljoin(url,e.headers["Location"])
                record["redirects"].append({"status":e.code,"to":urlsplit(dst).path,"host":urlsplit(dst).netloc})
                code=e.code;e.close()
                if not allowed_url(dst): raise ValueError("unapproved redirect")
                if body is not None and code not in (307,308): body=None
                url=dst;continue
            with res:
                if res.status!=200: raise ValueError("unexpected HTTP status")
                h=hashlib.sha256();n=0;chunks=[]
                sink=path.open("wb") if path else None
                try:
                    while True:
                        b=res.read(1024*1024)
                        if not b: break
                        n+=len(b)
                        if n>limit or time.monotonic()-start>120: raise ValueError("transfer budget exceeded")
                        h.update(b)
                        if sink:sink.write(b)
                        else:chunks.append(b)
                finally:
                    if sink:sink.close()
                record.update(status="received",http=res.status,final_url=url,bytes=n,sha256=h.hexdigest(),mime=res.headers.get_content_type())
                return b"".join(chunks) if path is None else None
        raise ValueError("redirect limit")

class CatalogPage(HTMLParser):
    def __init__(self,base):
        super().__init__(convert_charrefs=True);self.base=base;self.forms=[];self.current=None;self.links=[];self.text=[];self.skip=0;self.anchors=[];self.anchor=None;self.scripts=[]
    def handle_starttag(self,tag,attrs):
        a=dict(attrs)
        if tag in ("script","style"):self.skip+=1
        if tag=="script" and a.get("src"):
            u=urljoin(self.base,a["src"])
            if allowed_url(u) and urlsplit(u).netloc==CNIG_HOST:self.scripts.append(u)
        if tag=="form":
            self.current={"action":urljoin(self.base,a.get("action") or self.base),"method":a.get("method","get").lower(),"fields":{}}
            self.forms.append(self.current)
        elif self.current is not None and tag=="input" and a.get("name") and "disabled" not in a:
            typ=a.get("type","text").lower()
            if typ in ("text","hidden","search"):
                self.current["fields"][a["name"]]=a.get("value","")
        elif tag=="a":
            u=urljoin(self.base,a.get("href",""))
            self.anchor={"url":u if allowed_url(u) else None,"text":"","handler":bool(a.get("onclick"))}
            if a.get("href") and allowed_url(u):self.links.append(u)
    def handle_endtag(self,tag):
        if tag in ("script","style"):self.skip=max(0,self.skip-1)
        if tag=="form":self.current=None
        if tag=="a" and self.anchor is not None:
            self.anchors.append(self.anchor);self.anchor=None
    def handle_data(self,s):
        if not self.skip:
            self.text.append(s)
            if self.anchor is not None:self.anchor["text"]+=s

def parse(raw,url):
    p=CatalogPage(url);p.feed(raw.decode("utf8",errors="replace"));return p

def query_fields(p):
    # Sheet number and family are the public search controls observed in the
    # official form, not a private request identifier. Preserve normal blank
    # search defaults; refuse any nonblank authentication/consent fields.
    candidates=[f for f in p.forms if f["method"]=="post" and search_action(f["action"]) and {"numHoja","codSerie","series"}.issubset(f["fields"])]
    if len(candidates)!=1:raise ValueError("no unique declared sheet search form")
    f=candidates[0]
    fields=f["fields"]
    public={"codSerie","series","numHoja","coordenadas","codComAutonoma","codProvincia","codIne","nomComAutonoma","nomProvincia","nomPoblacion","todaEspania","todoMundo","referCatastral","idProductor","rutaNombre","keySearchTotSer","urlProd","secuencial","numSeries","tipoReport","idProcesoShape","unProducto","codAgr","lang"}
    if any(v and k not in public for k,v in fields.items()):raise ValueError("unrecognized nonblank form value")
    # Do not forward internal state fields (secuencial/idProcesoShape), only
    # explicitly named public search dimensions. Two bounded search variants
    # distinguish the portal's series controls without inventing a file ID.
    result={"numHoja":"0722","codSerie":"PNOAH","series":"PNOAH"}
    return f["action"],result

def exact_links(p):
    found={}
    for u in p.links:
        q=urlsplit(u);name=unquote(Path(q.path).name)
        if cnig_name(name) and not q.query and not q.fragment and q.netloc==CNIG_HOST:
            found[name]=u
    return sorted(found.items())

def candidate_names(p):
    return sorted({n if n.lower().endswith(".tif") else n+".TIF" for n in re.findall(r"PNOA[-_]ANUAL[-_]2012[-_][A-Za-z0-9_-]+[-_]0722[-_][12](?:\.tif)?(?![A-Za-z0-9_-])"," ".join(p.text),re.I) if cnig_name(n if n.lower().endswith(".tif") else n+".TIF")})

def legal_terms(report):
    for label,url in (("icv_terms",ICV_TERMS),("icv_terms_es",ICV_TERMS_ES)):
        rec={};report["requests"][label]=rec
        try:
            raw=PublicSession().request(url,rec)
            p=parse(raw,rec["final_url"])
            # Store the relevant text fragments rather than claiming the generic
            # source page alone proves the product-specific license.
            lines=[" ".join(s.split()) for s in p.text]
            rec["license_fragments"]=[s[:1000] for s in lines if re.search(r"CC\s*BY\s*4\.0|atribuci[oó]n|atribució|reutiliza|copyright|citar|fuente",s,re.I)][:25]
            rec["cc_by_4_0_explicit"]=any(re.search(r"CC\s*BY\s*4\.0",s,re.I) for s in lines)
            if rec["cc_by_4_0_explicit"]:break
        except Exception as exc:rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:200])

def auxiliary_inventory(pages,report,tmp,session):
    """Follow only labelled, official public archive links; no guessed file IDs."""
    import zipfile
    anchors=[]
    for p in pages:
        for a in p.anchors:
            if re.search(r"informaci[oó]n auxiliar|informació auxiliar|auxiliar|fecha.{0,20}vuelo|fecha.{0,20}toma",a["text"],re.I):
                u=a["url"]
                anchors.append({"text":" ".join(a["text"].split())[:200],"url":u if u and not urlsplit(u).query else None,"has_handler":a["handler"]})
    report["cnig_auxiliary_anchors"]=anchors[:30]
    report["cnig_auxiliary_archives"]=[]
    urls=sorted({a["url"] for a in anchors if a["url"] and urlsplit(a["url"]).path.lower().endswith(".zip")})
    for i,u in enumerate(urls[:2]):
        rr={};report["cnig_auxiliary_archives"].append(rr);f=Path(tmp)/f"auxiliary-{i}.zip"
        try:
            session.request(u,rr,path=f,limit=64*1024*1024)
            with zipfile.ZipFile(f) as z:
                members=z.infolist()
                if len(members)>4000 or sum(x.file_size for x in members)>256*1024*1024:raise ValueError("archive expansion budget")
                if any(Path(x.filename).is_absolute() or ".." in Path(x.filename).parts or "\\" in x.filename for x in members):raise ValueError("unsafe archive path")
                rr["member_count"]=len(members)
                rr["2012_members"]=[{"name":x.filename,"bytes":x.file_size} for x in members if "2012" in x.filename][:100]
                rr["crc_ok"]=z.testzip() is None
                if not rr["crc_ok"]:raise ValueError("CRC mismatch")
                rr["status"]="archive_received_inventory_only"
                # Dates must be derived from actual attributed geometries, never filenames.
                rr["capture_date_verified"]=False
        except Exception as exc:rr.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:200])
        finally:f.unlink(missing_ok=True)

def cnig_search(report,tmp,samples,total,max_file,max_total):
    import numpy as np
    session=PublicSession()
    pages=[]
    for label,url in (("cnig_family",CNIG_FAMILY),("cnig_named_listing",CNIG_LIST)):
        rec={};report["requests"][label]=rec
        try:
            raw=session.request(url,rec);p=parse(raw,rec["final_url"])
            pages.append(p)
            rec["public_forms"]=[{"action":urlsplit(f["action"]).path,"method":f["method"],"field_names":sorted(f["fields"])} for f in p.forms if search_action(f["action"])][:12]
            rec["named_candidates"]=candidate_names(p)
        except Exception as exc:rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:200])
    # Prefer the actual family search form, once per run. If the form does
    # not exist, do not guess endpoints or try undocumented download methods.
    for p in pages[:]:
        try:action,fields=query_fields(p)
        except ValueError:continue
        rec={};report["requests"]["cnig_sheet_search"]=rec
        try:
            raw=session.request(action,rec,fields=fields);q=parse(raw,rec["final_url"]);pages.append(q)
            rec["submitted_public_fields"]=fields
            rec["named_candidates"]=candidate_names(q)
            rec["result_count_hint"]=re.findall(r"\d[\d. ]{0,12}\s+ficheros"," ".join(q.text),re.I)[:4]
        except Exception as exc:rec.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:200])
        break
    auxiliary_inventory(pages,report,tmp,session)
    links=dict(pair for p in pages for pair in exact_links(p))
    report["cnig_public_search_candidates"]=sorted({n for p in pages for n in candidate_names(p)})
    report["cnig_public_direct_links"]=[{"filename":n,"url":u} for n,u in sorted(links.items())]
    for n,u in sorted(links.items())[:2]:
        if total>=max_total:break
        rr={"filename":n};report["cnig_files"].append(rr);path=Path(tmp)/n
        try:
            session.request(u,rr,path=path,limit=min(max_file,max_total-total));total+=rr["bytes"]
            if unquote(Path(urlsplit(rr["final_url"]).path).name)!=n:raise ValueError("CNIG filename mismatch")
            raster,ss=raster_receipt(path,"CNIG",n,[])
            if raster["sha256"]!=rr["sha256"]:raise ValueError("CNIG hash mismatch")
            common=sorted(set(ss)&set(samples))
            rr.update(raster=raster,status="candidate_received_validated",comparison={"common_samples":len(common),"rgb_mean_absolute_difference":float(np.mean(np.abs(np.array([ss[i] for i in common],dtype=np.int16)-np.array([samples[i] for i in common],dtype=np.int16)))) if common else None,"not_positional_accuracy":True})
        except Exception as exc:rr.update(status="BLOCKED",error=type(exc).__name__,detail=str(exc)[:200])
        finally:path.unlink(missing_ok=True)

def self_tests():
    checks=[]
    def check(n,v):
        assert v,n;checks.append(n)
    base=CNIG_FAMILY
    p=parse(b'<form method="post" action="buscador.do"><input name="codSerie"><input name="series"><input name="numHoja"></form>',base)
    action,fields=query_fields(p)
    check("public_sheet_search_form",search_action(action) and fields["numHoja"]=="0722" and fields["codSerie"]=="PNOAH")
    p.forms[0]["fields"]["password"]="unexpected"
    try:query_fields(p)
    except ValueError:check("unknown_nonblank_form_rejected",True)
    else:raise AssertionError("unknown state")
    name="PNOA-ANUAL-2012-OF-ETRS89-HU30-H25-0722-2.TIF"
    p=parse(('<a href="/CentroDescargas/'+name+'">'+name+'</a><a href="https://evil.test/'+name+'">bad</a>').encode(),base)
    check("exact_named_link",len(exact_links(p))==1 and candidate_names(p)==[name])
    check("terms_origin_restricted",allowed_url(ICV_TERMS) and not allowed_url("https://icv.gva.es.evil.test/a"))
    p=parse(b'<a href="/aux.zip">Informaci\xc3\xb3n auxiliar</a>',base)
    check("auxiliary_label_observed",p.anchors[0]["text"]=="Información auxiliar" and p.anchors[0]["url"].endswith("/aux.zip"))
    p=parse(name.removesuffix(".TIF").encode(),base)
    check("catalog_name_without_extension",candidate_names(p)==[name])
    return checks
