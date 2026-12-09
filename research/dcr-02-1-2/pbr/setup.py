import sys
from pathlib import Path
from hosted import run,verify,INDEX
root=Path(sys.argv[1]);root.mkdir()
for label,version in [('candidate','13.0.0'),('historical','11.3.0')]:
    d=root/label;d.mkdir();w=d/'wheels';w.mkdir()
    run([sys.executable,'-I','-m','pip','download','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--dest',w,'Pillow=='+version],d)
    rows=verify(w,d/'lock')
    if set(rows)!={'pillow'} or (label=='candidate' and rows['pillow']['advisories']):raise ValueError('candidate security')
    v=d/'venv';run([sys.executable,'-I','-m','venv','--without-pip',v],d)
    run([sys.executable,'-I','-m','pip','--python',v/'bin/python','install','--no-index','--no-cache-dir','--only-binary=:all:','--require-hashes','--find-links',w,'-r',d/'lock'],d)
