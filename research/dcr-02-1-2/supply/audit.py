"""Inventory actual frozen wheels, then test reproducible source builds; no publication."""
import hashlib,json,os, pathlib, subprocess,sys,tarfile,tempfile,urllib.request,zipfile,stat
from pathlib import Path
from hosted import run,verify,metadata,INDEX,ENV
def emit(**kw):print(json.dumps(kw,sort_keys=True),flush=True)
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def execute(cmd,cwd,env=None):
    p=subprocess.run([str(x) for x in cmd],cwd=cwd,env=env or ENV,text=True,capture_output=True,timeout=300)
    if p.returncode:raise RuntimeError((p.stdout+p.stderr)[-3000:])
    return p.stdout
def offline(cmd,home):
    # Set the controlled environment after sudo, not before its environment reset.
    return ['sudo','unshare','--net','--','setpriv','--reuid',str(os.getuid()),'--regid',str(os.getgid()),'--clear-groups','--no-new-privs','--',
            '/usr/bin/env','-i','PATH=/usr/bin:/bin','LANG=C.UTF-8','LC_ALL=C.UTF-8','TZ=UTC',
            'SOURCE_DATE_EPOCH=1700000000','PYTHONHASHSEED=0','PIP_CONFIG_FILE=/dev/null',
            'PIP_DISABLE_PIP_VERSION_CHECK=1','PIP_NO_INDEX=1','PYTHONNOUSERSITE=1','HOME='+str(home),*cmd]
def wheel_members(path):
    with zipfile.ZipFile(path) as z:
        return {x.filename:{"sha256":hashlib.sha256(z.read(x)).hexdigest(),
                            "timestamp":list(x.date_time),"attributes":x.external_attr,
                            "compression":x.compress_type,"size":x.file_size}
                for x in z.infolist()}
def wheel_diff(a,b):
    x,y=wheel_members(a),wheel_members(b)
    common=set(x)&set(y)
    return {"only_a":sorted(set(x)-set(y)),"only_b":sorted(set(y)-set(x)),
            "content_diff":sorted(k for k in common if x[k]["sha256"]!=y[k]["sha256"]),
            "metadata_diff":sorted(k for k in common if any(x[k][f]!=y[k][f] for f in ("timestamp","attributes","compression"))),
            "entry_order_equal":list(x)==list(y),
            "timestamps_a":sorted(set(tuple(v["timestamp"]) for v in x.values())),
            "timestamps_b":sorted(set(tuple(v["timestamp"]) for v in y.values()))}
def generator(path):
    with zipfile.ZipFile(path) as z:
        candidates=[x for x in z.namelist() if x.endswith('.dist-info/WHEEL')]
        if len(candidates)!=1:raise ValueError('WHEEL metadata count')
        return [l for l in z.read(candidates[0]).decode().splitlines() if l.startswith(('Generator:','Wheel-Version:','Tag:','Root-Is-Purelib:'))]
def main(root):
    root=Path(root);seed=sys.executable
    lock_data=json.loads(Path(__file__).parents[1].joinpath('historical-locks.json').read_text())['3.13.18']
    unique={}
    for profile,entries in lock_data.items():
        d=root/profile;d.mkdir();lock=d/'expected.lock'
        lock.write_text(''.join(f"{n}=={r['version']} --hash=sha256:{r['sha256']}\n" for n,r in sorted(entries.items())))
        run([seed,'-I','-m','pip','download','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--require-hashes','--dest',d,'-r',lock],d)
        rows=verify(d,d/'verified.lock')
        if {n:{k:r[k] for k in ('version','filename','sha256')} for n,r in rows.items()}!=entries:raise ValueError('lock changed')
        for n,r in rows.items():unique[r['sha256']]=(n,r,d/r['filename'])
    for digest,(n,r,p) in sorted(unique.items()):
        elves=[];embedded=[]
        with zipfile.ZipFile(p) as z:
            for info in z.infolist():
                if info.is_dir():continue
                if '/sboms/' in info.filename.lower():embedded.append({'path':info.filename,'sha256':hashlib.sha256(z.read(info)).hexdigest()})
                with z.open(info) as f: head=f.read(4)
                if head!=b'\x7fELF':continue
                if info.file_size>256*1024**2:raise ValueError('native limit')
                b=z.read(info);f=root/'elf-inspect';f.write_bytes(b)
                details=execute(['readelf','-d',f],root)
                elves.append({'path':info.filename,'sha256':hashlib.sha256(b).hexdigest(),'needed':[l.strip() for l in details.splitlines() if '(NEEDED)' in l]});f.unlink()
        emit(kind='native_inventory',package=n,version=r['version'],wheel_sha256=digest,elf_count=len(elves),elf=elves,embedded_sboms=embedded,license_files=r['license_sha256'],native_license_status='REVIEW_PENDING')
    # Two independent builds of a real, unsigned wheel from the official sdist.
    # Hash validation of sdist is integrity, not independent publisher authentication.
    tool=root/'buildtools';tool.mkdir()
    run([seed,'-I','-m','pip','download','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--dest',tool,'setuptools==84.2.1','wheel==0.48.0','build==1.6.1','hatchling==1.28.0'],tool)
    tr=verify(tool,tool/'lock')
    if any(x['advisories'] for x in tr.values()):raise ValueError('build tools advisories')
    v=root/'builder';run([seed,'-I','-m','venv','--without-pip',v],root)
    run([seed,'-I','-m','pip','--python',v/'bin/python','install','--no-index','--require-hashes','--find-links',tool,'-r',tool/'lock'],root)
    py=v/'bin/python'
    for name,version in [('svgwrite','1.4.3'),('colorama','0.4.6')]:
        try:
            md=metadata(name,version); sd=[x for x in md['urls'] if x['packagetype']=='sdist' and x['filename'].endswith(('.tar.gz','.zip')) and not x['yanked']]
            if len(sd)!=1:raise ValueError('sdist selection')
            a=sd[0]
            if not a['url'].startswith('https://files.pythonhosted.org/') or a['size']>32*1024**2:raise ValueError('source limits')
            with urllib.request.urlopen(a['url'],timeout=60) as f:
                if not f.geturl().startswith('https://files.pythonhosted.org/'):raise ValueError('source redirect')
                b=f.read(32*1024**2+1)
            if len(b)!=a['size'] or hashlib.sha256(b).hexdigest()!=a['digests']['sha256']:raise ValueError('source integrity')
            tar=root/a['filename'];tar.write_bytes(b);digests=[]; built=[]
            env={**ENV,'SOURCE_DATE_EPOCH':'1700000000','PYTHONHASHSEED':'0','TZ':'UTC','LC_ALL':'C.UTF-8'}
            for i in (0,1):
                d=root/f'{name}-build-{i}';d.mkdir()
                if tar.suffix=='.zip':
                    with zipfile.ZipFile(tar) as z:
                        members=z.infolist()
                        if len(members)>20000 or sum(x.file_size for x in members)>128*1024**2:raise ValueError('archive limits')
                        seen=set()
                        for x in members:
                            pp=pathlib.PurePosixPath(x.filename)
                            if pp.is_absolute() or '..' in pp.parts or '\\' in x.filename or ':' in x.filename or stat.S_ISLNK(x.external_attr>>16) or x.filename in seen:raise ValueError('unsafe source zip')
                            seen.add(x.filename)
                        z.extractall(d)
                else:
                    with tarfile.open(tar) as z:
                        members=z.getmembers()
                        if len(members)>20000 or sum(x.size for x in members)>128*1024**2 or any(not(x.isfile() or x.isdir()) for x in members):raise ValueError('archive limits')
                        z.extractall(d,filter='data')
                dirs=[x for x in d.iterdir() if x.is_dir()]
                if len(dirs)!=1:raise ValueError('source root')
                out=d/'out';out.mkdir()
                home=d/'home';home.mkdir();fresh=d/'builder';run([seed,'-I','-m','venv','--without-pip',fresh],d)
                probe=execute(offline([seed,'-I','-S','-c','import os,json; assert os.geteuid()!=0; assert os.environ.get("SOURCE_DATE_EPOCH")=="1700000000"; assert os.environ.get("PYTHONHASHSEED")=="0"; print(json.dumps({"epoch":os.environ["SOURCE_DATE_EPOCH"],"hashseed":os.environ["PYTHONHASHSEED"]}))'],home),d,env)
                emit(kind='build_environment',package=name,attempt=i,values=json.loads(probe))
                execute(offline([seed,'-I','-m','pip','--python',fresh/'bin/python','install','--no-index','--no-cache-dir','--require-hashes','--find-links',tool,'-r',tool/'lock'],home),d,env)
                execute(offline([fresh/'bin/python','-m','build','--wheel','--no-isolation','--outdir',out,dirs[0]],home),d,env)
                wheels=list(out.glob('*.whl'))
                if len(wheels)!=1:raise ValueError('output count')
                digests.append(sha(wheels[0]));built.append(wheels[0])
            official=[digest for digest,(n,r,p) in unique.items() if n==name and r['version']==version]
            official_paths=[p for digest,(n,r,p) in unique.items() if n==name and r['version']==version]
            emit(kind='wheel_diff',package=name,repeat=wheel_diff(*built),official=[wheel_diff(built[0],p) for p in official_paths],built_generators=[generator(p) for p in built],official_generators=[generator(p) for p in official_paths])
            emit(kind='source_rebuild',package=name,version=version,sdist_sha256=a['digests']['sha256'],build_sha256=digests,official_sha256=official,repeat_equal=digests[0]==digests[1],official_equal=digests[0] in official and digests[0]==digests[1],promotion='BLOCKED_PENDING_INDEPENDENT_SOURCE_AUTHENTICATION')
        except Exception as e:
            emit(kind='source_rebuild',package=name,status='BLOCKED',error=str(e))
    emit(kind='final',promotion='BLOCKED',native_wheels=len(unique))
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-supply-') as d: main(d)
