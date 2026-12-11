"""39A.5.4.2: preserve public ICV session state; inspect actual portal protocol.
No JavaScript execution, no guessed file IDs, no license/accuracy promotion.
"""
import argparse
import hashlib
import json
import re
from html.parser import HTMLParser
from http.cookiejar import CookieJar
from pathlib import Path
from urllib.error import HTTPError
from urllib.parse import urljoin, urlsplit, urlencode
from urllib.request import Request, build_opener, HTTPCookieProcessor
from research_valencia_original_039a54 import INDEX, PRODUCT, AOI, NoRedirect
from research_valencia_transport_039a541 import approved, layers

ICV_HOST="descargas.icv.gva.es"
SCRIPT_ROOT="/00/geoprocesos/descarga/js/"
CNIG_SEARCH="https://centrodedescargas.cnig.es/CentroDescargas/buscador.do"
CAP=4*1024*1024

class Portal(HTMLParser):
    def __init__(self, base):
        super().__init__(convert_charrefs=True)
        self.base=base
        self.forms=[]
        self.controls=[]
        self.scripts=[]
        self.links=[]
        self.inline=[]
        self.in_script=False
        self.select=None
    def handle_starttag(self, tag, attrs):
        a=dict(attrs)
        if tag=="form":
            self.forms.append({"action":urljoin(self.base,a.get("action") or self.base),"method":a.get("method","get").lower()})
        elif tag in ("input","select","button"):
            # Never publish hidden inputs or CSRF values.
            c={k:a[k] for k in ("id","name","type","disabled") if k in a}
            c["tag"]=tag
            self.controls.append(c)
            if tag=="select":
                self.select=c
                c["options"]=[]
        elif tag=="option" and self.select is not None:
            v=a.get("value","")
            if len(v)<=80 and re.fullmatch(r"[A-Za-z0-9_. -]*",v):
                self.select["options"].append(v)
        elif tag=="script":
            self.in_script=True
            if a.get("src"):
                u=urljoin(self.base,a["src"])
                if script_ok(u): self.scripts.append(u)
        elif tag=="a" and a.get("href"):
            u=urljoin(self.base,a["href"])
            if approved(u) and len(u)<2048: self.links.append(u)
    def handle_endtag(self,tag):
        if tag=="script": self.in_script=False
        if tag=="select": self.select=None
    def handle_data(self,data):
        if self.in_script: self.inline.append(data)

def script_ok(u):
    p=urlsplit(u)
    return approved(u) and p.netloc==ICV_HOST and p.path.startswith(SCRIPT_ROOT) and p.path.endswith(".js") and not p.fragment

def endpoint_candidates(text,base):
    # Static literal inventory only: no evaluation and no arbitrary requests.
    out=set()
    for m in re.finditer(r"""['"]([^'"\r\n<>\\]{3,350})['"]""",text):
        s=m.group(1)
        if not re.search(r"(?:\.php(?:\?|$)|wfs(?:\?|/|$)|geoserver|GetCapabilities|GetFeature)",s,re.I): continue
        if not re.match(r"^(?:https://|/|(?:[A-Za-z0-9_-]+/)*[A-Za-z0-9_-]+\.php(?:\?|$))",s): continue
        u=urljoin(base,s)
        if approved(u): out.add(u)
    return sorted(out)[:80]

class Session:
    def __init__(self):
        self.cookies=CookieJar()
        self.opener=build_opener(NoRedirect(),HTTPCookieProcessor(self.cookies))
    def get(self,url,rec):
        rec.update(url=url,redirects=[])
        for _ in range(4):
            if not approved(url): raise ValueError("unapproved HTTPS source")
            try:
                res=self.opener.open(Request(url,headers={"User-Agent":"APEX historical cartography research"}),timeout=25)
            except HTTPError as e:
                if e.code not in (301,302,303,307,308) or not e.headers.get("Location"): raise
                dst=urljoin(url,e.headers["Location"])
                rec["redirects"].append({"status":e.code,"to":dst})
                e.close()
                if not approved(dst): raise ValueError("unapproved redirect")
                url=dst
                continue
            with res:
                b=res.read(CAP+1)
                if res.status!=200 or len(b)>CAP: raise ValueError("unexpected status or byte limit")
                rec.update(final_url=url,bytes=len(b),sha256=hashlib.sha256(b).hexdigest(),mime=res.headers.get_content_type(),status="received",cookie_names=sorted({c.name for c in self.cookies}))
                return b
        raise ValueError("redirect limit")

def self_test():
    n=0
    for u,ok in [("https://descargas.icv.gva.es/00/geoprocesos/descarga/js/main.js",True),
                 ("https://descargas.icv.gva.es.evil.test/00/geoprocesos/descarga/js/main.js",False),
                 ("https://descargas.icv.gva.es/other/main.js",False),
                 ("http://descargas.icv.gva.es/00/geoprocesos/descarga/js/main.js",False)]:
        assert script_ok(u)==ok;n+=1
    p=Portal(INDEX)
    p.feed('<form action="a.php"><input type="hidden" name="token" value="secret"><select name="hoja"><option value="0722-2">A</option></select></form>')
    assert p.controls[0]=={"tag":"input","type":"hidden","name":"token"};n+=1
    assert p.controls[1]["options"]==["0722-2"];n+=1
    assert p.forms[0]["action"].endswith("/a.php");n+=1
    assert endpoint_candidates("""x='fetch.php'; y='https://evil.test/api.php'""",INDEX)==[urljoin(INDEX,"fetch.php")];n+=1
    return n

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--self-test-only",action="store_true")
    a=p.parse_args()
    report={"checkpoint":"39A.5.4.2","self_tests":self_test(),"product":PRODUCT,"requests":{},
            "original_raster_acquired":False,"aoi_coverage_verified":False,"capture_date_verified":False,
            "positional_accuracy_verified":False,"redistribution_authorized":False,"sporting_ready":False,"motion_authorized":False}
    def probe(session,label,url):
        rec={}
        report["requests"][label]=rec
        try: return session.get(url,rec)
        except Exception as e:
            rec.update(status="BLOCKED",error=type(e).__name__,detail=str(e)[:250])
    if not a.self_test_only:
        session=Session()
        b=probe(session,"icv_session_index",INDEX)
        if b is not None:
            base=report["requests"]["icv_session_index"]["final_url"]
            html=b.decode("utf8",errors="replace")
            h=Portal(base);h.feed(html)
            report["icv_forms"]=h.forms
            report["icv_controls"]=h.controls
            report["icv_product_marker_present"]=PRODUCT.lower() in html.lower()
            report["icv_tiff_links"]=[u for u in h.links if urlsplit(u).path.lower().endswith((".tif",".tiff"))]
            endpoints=set(endpoint_candidates("\n".join(h.inline),base))
            for u in sorted(set(h.scripts))[:4]:
                raw=probe(session,"script:"+Path(urlsplit(u).path).name,u)
                if raw is not None:
                    endpoints.update(endpoint_candidates(raw.decode("utf8",errors="replace"),base))
            report["icv_static_endpoint_candidates"]=sorted(endpoints)
            # Probe only literally advertised WFS service base URLs, never PHP actions.
            for u in sorted(endpoints)[:80]:
                path=urlsplit(u).path.lower()
                if not (path.endswith("/wfs") or path.endswith("wfs")) or urlsplit(u).query: continue
                if sum(k.startswith("wfs:") for k in report["requests"])>=2: break
                raw=probe(session,"wfs:"+u,u+"?"+urlencode({"service":"WFS","request":"GetCapabilities","version":"2.0.0"}))
                if raw:
                    try: report["requests"]["wfs:"+u]["layers"]=layers(raw,"FeatureType")
                    except Exception as e: report["requests"]["wfs:"+u]["parse_error"]=str(e)[:200]
        from pyproj import Transformer
        geo=Transformer.from_crs("EPSG:25830","EPSG:4258",always_xy=True).transform_bounds(*AOI,densify_pts=21)
        report["cnig_search_bbox_epsg4258"]=geo
        cnig=Session()
        u=CNIG_SEARCH+"?"+urlencode({"BBOX":",".join(f"{x:.8f}" for x in geo),"crs":"EPSG:4258"})
        raw=probe(cnig,"cnig_spatial_search",u)
        if raw:
            h=Portal(report["requests"]["cnig_spatial_search"]["final_url"])
            html=raw.decode("utf8",errors="replace");h.feed(html)
            report["cnig_forms"]=h.forms
            report["cnig_controls"]=[c for c in h.controls if c.get("name") or c.get("id")][:160]
            report["cnig_2012_0722_filenames"]=sorted(set(re.findall(r"PNOA-ANUAL-2012-[A-Za-z0-9_-]*0722[A-Za-z0-9_-]*\.TIF",html,re.I)))
            report["cnig_detail_links"]=[u for u in h.links if "detalleArchivo" in urlsplit(u).path][:40]
    report["acquisition_status"]="BLOCKED"
    a.output.parent.mkdir(parents=True,exist_ok=True)
    a.output.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding="utf8")
    print("APEX_039A542_SELF_TEST_PASS",report["self_tests"])
    print("APEX_039A542_SUMMARY "+json.dumps(report,ensure_ascii=True))

if __name__=="__main__":
    main()
