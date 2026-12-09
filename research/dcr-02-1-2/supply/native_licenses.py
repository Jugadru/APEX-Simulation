"""Audit embedded SBOMs and native license evidence without executing wheel binaries."""
import hashlib,json,sys,tempfile,zipfile,subprocess,re
from pathlib import Path
from hosted import verify,run,INDEX
def emit(**x):print(json.dumps(x,sort_keys=True),flush=True)
def elf_inventory(z,root):
    rows=[]
    for p in z.infolist():
        if p.is_dir():continue
        with z.open(p) as f:
            if f.read(4)!=b'\x7fELF':continue
        if p.file_size>256*1024**2:raise ValueError('ELF limit')
        b=z.read(p);f=root/'elf-probe';f.write_bytes(b)
        try:
            q=subprocess.run(['readelf','-d',str(f)],capture_output=True,text=True,timeout=30,check=True).stdout
            syms=subprocess.run(['readelf','--dyn-syms','--wide',str(f)],capture_output=True,text=True,timeout=30,check=True).stdout
            needed=re.findall(r'\(NEEDED\).*?\[([^\]]+)\]',q)
            soname=re.findall(r'\(SONAME\).*?\[([^\]]+)\]',q)
            optional=sorted({l.split()[-1] for l in syms.splitlines() if re.search(r'\b(?:liq_|fribidi_)',l)})
            rows.append({'path':p.filename,'sha256':hashlib.sha256(b).hexdigest(),'needed':needed,'soname':soname,'optional_dynamic_symbols':optional})
        finally:f.unlink()
    return rows
def feature_probe(wheel,root,lock):
    # Exact previously PEP740-verified CP313 Pillow only; never execute historical vulnerable Pillow.
    if hashlib.sha256(wheel.read_bytes()).hexdigest()!='5f56499c1a74d2b862beb0c33b8016f99d095858455df9d21583bbbc1c15b582':raise ValueError('candidate identity')
    import os
    v=root/'feature-venv';run([sys.executable,'-I','-m','venv','--without-pip',v],root)
    prefix=['sudo','unshare','--net','--','setpriv','--reuid',str(os.getuid()),'--regid',str(os.getgid()),'--clear-groups','--no-new-privs','--']
    run(prefix+[sys.executable,'-I','-m','pip','--python',v/'bin/python','install','--no-index','--no-cache-dir','--require-hashes','--find-links',wheel.parent,'-r',lock],root)
    code="import json; from PIL import features,__version__; print(json.dumps({'pillow':__version__,'libimagequant':features.check_feature('libimagequant'),'raqm':features.check_feature('raqm'),'fribidi':features.check_feature('fribidi'),'supported':features.get_supported()}))"
    obj=json.loads(run(prefix+[v/'bin/python','-I','-c',code],root))
    # Feature reporting alone does not establish the shared object provenance.
    mapping_code = """import json,os
from PIL import ImageFont,features
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',24,layout_engine=ImageFont.Layout.RAQM)
assert font.getlength('APEX العربية')>0
paths=sorted({os.path.realpath(l.split(maxsplit=5)[5].strip()) for l in open('/proc/self/maps') if len(l.split(maxsplit=5))==6 and '/libfribidi' in l})
print(json.dumps({'fribidi_feature':features.check_feature('fribidi'),'mapped_fribidi':paths}))
"""
    mapped=json.loads(run(prefix+[v/'bin/python','-I','-c',mapping_code],root))
    owners=[]
    for path in mapped['mapped_fribidi']:
        p=Path(path)
        result=subprocess.run(['dpkg-query','-S',path],capture_output=True,text=True,timeout=10)
        owners.append({'path':path,'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'dpkg_owner':result.stdout.strip() if result.returncode==0 else None})
    emit(kind='fribidi_origin',mapping=mapped,owners=owners,promotion='BLOCKED',scope='runtime mapping after actual RAQM shaping; license obligations pending')
    emit(kind='candidate_features',values=obj,scope='runtime feature test in network namespace, not proof of static absence',promotion='BLOCKED')
    if obj['pillow']!='13.0.0' or obj['libimagequant'] is not False:raise ValueError('unexpected candidate optional GPL feature')
def main(root):
    locks=json.loads(Path(__file__).parents[1].joinpath('historical-locks.json').read_text())['3.13.18']
    requested=[('pillow',locks['asset-factory-image']['pillow']),('scipy',locks['engineering-lab-outline']['scipy']),('numpy',locks['engineering-lab-outline']['numpy'])]
    count=0
    for name,expected in requested:
        d=root/name;d.mkdir();lock=d/'expected.lock';lock.write_text(f"{name}=={expected['version']} --hash=sha256:{expected['sha256']}\n")
        run([sys.executable,'-I','-m','pip','download','--no-deps','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--require-hashes','--dest',d,'-r',lock],d)
        rows=verify(d,d/'lock');r=rows[name]
        if {k:r[k] for k in ('version','filename','sha256')}!=expected:raise ValueError('wheel changed')
        wheel=d/r['filename']
        with zipfile.ZipFile(wheel) as z:
            elf=elf_inventory(z,d)
            internal={Path(x['path']).name for x in elf}|{v for x in elf for v in x['soname']}
            external=sorted({v for x in elf for v in x['needed'] if v not in internal})
            emit(kind='elf_dependency_inventory',wheel=name,version=r['version'],elf=elf,external=external,scope='DT_NEEDED and dynamic symbols; static components remain review pending',promotion='BLOCKED')
            for p in z.infolist():
                if '/sboms/' not in p.filename.lower() or not p.filename.endswith('.json'):continue
                if p.file_size>16*1024**2:raise ValueError('embedded SBOM limit')
                raw=z.read(p);j=json.loads(raw);count+=1
                cs=j.get('components',[])
                emit(kind='embedded_bom',wheel=name,filename=p.filename,sha256=hashlib.sha256(raw).hexdigest(),format=j.get('bomFormat'),spec=j.get('specVersion'),components=[{k:c[k] for k in ('name','version','purl','bom-ref','licenses','hashes','type') if k in c} for c in cs],dependency_count=len(j.get('dependencies',[])),license_components=sum(bool(c.get('licenses')) for c in cs),promotion='BLOCKED')
            emit(kind='wheel_license_receipt',wheel=name,version=r['version'],license_hashes=r['license_sha256'],native_files=[p.filename for p in z.infolist() if '.so' in p.filename.rsplit('/',1)[-1]],promotion='BLOCKED')
        if name=='pillow':
            if r['advisories']:raise ValueError('candidate advisories')
            feature_probe(wheel,d,d/'lock')
    emit(kind='final',embedded_boms=count,promotion='BLOCKED')
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-native-licenses-') as d:main(Path(d))
