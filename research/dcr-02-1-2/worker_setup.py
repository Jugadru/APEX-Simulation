import json, os, sys
from pathlib import Path
from hosted import run, verify, INDEX
p=Path(sys.argv[1]); p.mkdir()
wh=p/"wheelhouse"; wh.mkdir()
run([sys.executable,"-I","-m","pip","download","--no-cache-dir","--index-url",INDEX,"--only-binary=:all:","--dest",wh,"Pillow==13.0.0"],p)
rows=verify(wh,p/"verified.lock")
if set(rows)!={"pillow"} or rows["pillow"]["advisories"]: raise ValueError("unexpected Pillow closure")
print(json.dumps(rows,sort_keys=True))
for name in ("a","b"):
    run([sys.executable,"-I","-m","venv","--without-pip",p/name],p)
