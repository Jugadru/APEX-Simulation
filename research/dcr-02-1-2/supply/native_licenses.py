"""Audit embedded SBOMs and native license evidence without executing wheel binaries."""
import hashlib,json,sys,tempfile,zipfile
from pathlib import Path
from hosted import verify,run,INDEX
def emit(**x):print(json.dumps(x,sort_keys=True),flush=True)
def main(root):
    locks=json.loads(Path(__file__).parents[1].joinpath('historical-locks.json').read_text())['3.13.18']
    requested=[('pillow',locks['asset-factory-image']['pillow']),('scipy',locks['engineering-lab-outline']['scipy']),('numpy',locks['engineering-lab-outline']['numpy'])]
    count=0
    for name,expected in requested:
        d=root/name;d.mkdir();lock=d/'expected.lock';lock.write_text(f"{name}=={expected['version']} --hash=sha256:{expected['sha256']}\n")
        run([sys.executable,'-I','-m','pip','download','--no-deps','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--require-hashes','--dest',d,'-r',lock],d)
        rows=verify(d,d/'lock');r=rows[name]
        if {k:r[k] for k in ('version','filename','sha256')}!=expected:raise ValueError('wheel changed')
        with zipfile.ZipFile(d/r['filename']) as z:
            for p in z.infolist():
                if '/sboms/' not in p.filename.lower() or not p.filename.endswith('.json'):continue
                if p.file_size>16*1024**2:raise ValueError('embedded SBOM limit')
                raw=z.read(p);j=json.loads(raw);count+=1
                cs=j.get('components',[])
                emit(kind='embedded_bom',wheel=name,filename=p.filename,sha256=hashlib.sha256(raw).hexdigest(),format=j.get('bomFormat'),spec=j.get('specVersion'),components=[{k:c[k] for k in ('name','version','purl','bom-ref','licenses','hashes','type') if k in c} for c in cs],dependency_count=len(j.get('dependencies',[])),license_components=sum(bool(c.get('licenses')) for c in cs),promotion='BLOCKED')
            emit(kind='wheel_license_receipt',wheel=name,version=r['version'],license_hashes=r['license_sha256'],native_files=[p.filename for p in z.infolist() if '.so' in p.filename.rsplit('/',1)[-1]],promotion='BLOCKED')
    emit(kind='final',embedded_boms=count,promotion='BLOCKED')
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-native-licenses-') as d:main(Path(d))
