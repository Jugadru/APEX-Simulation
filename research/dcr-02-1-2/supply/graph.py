"""Research only: compare source bytes, reconstruct historical generator when safe, build SBOM edges."""
import hashlib,json,os,sys,tempfile,urllib.request,urllib.parse,zipfile,tarfile,stat
from pathlib import Path,PurePosixPath
from hosted import verify,run,metadata,INDEX
from pip._vendor.packaging.requirements import Requirement
from pip._vendor.packaging.markers import default_environment
from pip._vendor.packaging.utils import canonicalize_name
from pip._vendor.packaging.version import Version
from audit import offline,execute,wheel_diff,generator
def emit(**data): print(json.dumps(data,sort_keys=True),flush=True)
def digest(b):return hashlib.sha256(b).hexdigest()
def download_source(name,version,expected,out):
    md=metadata(name,version)
    a=[x for x in md['urls'] if x['packagetype']=='sdist' and x['digests']['sha256']==expected and not x['yanked']]
    if len(a)!=1: raise ValueError('source selection')
    a=a[0]
    if not a['url'].startswith('https://files.pythonhosted.org/') or a['size']>32*1024**2:raise ValueError('source origin or size')
    with urllib.request.urlopen(a['url'],timeout=60) as r:
        if not r.geturl().startswith('https://files.pythonhosted.org/'):raise ValueError('redirect')
        b=r.read(32*1024**2+1)
    if len(b)!=a['size'] or digest(b)!=expected:raise ValueError('source integrity')
    p=out/a['filename'];p.write_bytes(b);return p
def source_members(path):
    out={}
    def put(n,b):
        p=PurePosixPath(n)
        if p.is_absolute() or '..' in p.parts or '\\' in n or ':' in n or len(p.parts)<2:raise ValueError('unsafe source path')
        key='/'.join(p.parts[1:])
        if key in out:raise ValueError('duplicate source path')
        out[key]=b
    if path.suffix=='.zip':
        with zipfile.ZipFile(path) as z:
            entries=z.infolist()
            if len(entries)>20000 or sum(x.file_size for x in entries)>128*1024**2:raise ValueError('source size')
            for x in entries:
                if x.is_dir():continue
                if stat.S_ISLNK(x.external_attr>>16):raise ValueError('source symlink')
                put(x.filename,z.read(x))
    else:
        with tarfile.open(path) as z:
            entries=z.getmembers()
            if len(entries)>20000 or sum(x.size for x in entries)>128*1024**2:raise ValueError('source size')
            for x in entries:
                if x.isdir():continue
                if not x.isfile():raise ValueError('source member type')
                put(x.name,z.extractfile(x).read())
    return out
def closure(entries,roots):
    env=default_environment()
    active={};edges=set();pending=[]
    def add(req,parent):
        n=canonicalize_name(req.name)
        if req.url or n not in entries or Version(entries[n]['version']) not in req.specifier:raise ValueError('unsatisfied '+str(req))
        if parent:edges.add((parent,n))
        extras=set(req.extras)
        if n not in active or not extras<=active[n]:
            active.setdefault(n,set()).update(extras);pending.append(n)
    for line in roots.splitlines():add(Requirement(line),None)
    while pending:
        n=pending.pop()
        for raw in entries[n]['requires_dist']:
            req=Requirement(raw)
            if req.marker is None or any(req.marker.evaluate({**env,'extra':e}) for e in active[n]|{''}):add(req,n)
    if set(active)!=set(entries):raise ValueError('unreachable '+str(set(entries)-set(active)))
    return sorted(edges)
ROOTS={'asset-factory-image':'Pillow','engineering-lab-outline':'svgpathtools==1.7.1','simulation-gdscript':'gdtoolkit==4.5.0','simulation-native':'SCons==4.10.1\npsutil==7.2.2','simulation-outline':'svgpathtools==1.6.1','simulation-security':'bandit==1.9.4','simulation-visual':'Pillow==11.3.0'}
def inventory(root):
    frozen=json.loads(Path(__file__).parents[1].joinpath('historical-locks.json').read_text())['.'.join(map(str,sys.version_info[:3]))]
    allw={}
    for profile,expected in frozen.items():
        wh=root/profile;wh.mkdir();lock=wh/'expected.lock'
        lock.write_text(''.join(f"{n}=={r['version']} --hash=sha256:{r['sha256']}\n" for n,r in sorted(expected.items())))
        run([sys.executable,'-I','-m','pip','download','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--require-hashes','--dest',wh,'-r',lock],wh)
        rows=verify(wh,wh/'verified.lock')
        if {n:{k:r[k] for k in ('version','filename','sha256')} for n,r in rows.items()}!=expected:raise ValueError('frozen mismatch')
        edges=closure(rows,ROOTS[profile])
        emit(kind='dependency_edges',python=sys.version.split()[0],profile=profile,components={n:{'version':v['version'],'sha256':v['sha256'],'license_sha256':v.get('license_sha256',{})} for n,v in rows.items()},edges=edges,roots=ROOTS[profile].splitlines())
        for n,r in rows.items():allw[n]=(r,wh/r['filename'])
    return allw
def compare_sources(root,allw,refs):
    for name,version,sha,ref in [('colorama','0.4.6','08695f5cb7ed6e0531a20572697297273c47b8cae5a63ffc6d6ed5c201be6e44',refs[0]),('svgwrite','1.4.3','a8fbdfd4443302a6619a7f76bc937fc683daf2628d9b737c891ec08b8ce524c3',refs[1])]:
        d=root/('source-'+name);d.mkdir()
        src=source_members(download_source(name,version,sha,d))
        ref=Path(ref)
        with zipfile.ZipFile(allw[name][1]) as z:
            wheel={x:z.read(x) for x in z.namelist() if x.startswith(name+'/') and x.endswith('.py')}
        checks=[]
        for n,b in sorted(wheel.items()):
            candidates=[ref/n,ref/'src'/n]
            found=[p for p in candidates if p.is_file()]
            sb=[src[k] for k in (n,'src/'+n) if k in src]
            raw=found[0].read_bytes() if len(found)==1 else None
            # Preserve exact comparison. Diagnose only CRLF/LF; do not normalize the artifact.
            git_equal=raw is not None and raw==b
            line_endings_only=raw is not None and not git_equal and raw.replace(b'\r\n',b'\n')==b.replace(b'\r\n',b'\n')
            checks.append(dict(path=n,sha256=digest(b),sdist_equal=len(sb)==1 and sb[0]==b,git_equal=git_equal,
                               git_sha256=digest(raw) if raw is not None else None,
                               wheel_crlf=b.count(b'\r\n'),git_crlf=raw.count(b'\r\n') if raw is not None else None,
                               line_endings_only=line_endings_only))
        emit(kind='source_comparison',package=name,source_sha256=sha,checks=checks,all_equal=bool(checks) and all(x['sdist_equal'] and x['git_equal'] for x in checks),authentication='UNSIGNED_REFERENCE_NOT_AUTHENTICATED')
        emit(kind='source_diagnosis',package=name,exact=sum(x['git_equal'] for x in checks),
             line_endings_only=sum(x['line_endings_only'] for x in checks),
             unresolved=[x['path'] for x in checks if not(x['git_equal'] or x['line_endings_only'])],
             promotion='BLOCKED')
def historical_colorama(root,allw):
    # Never execute historical build tools with known advisories. This is not a production bootstrap.
    d=root/'historical-colorama';d.mkdir();wh=d/'tools';wh.mkdir()
    run([sys.executable,'-I','-m','pip','download','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--dest',wh,'hatchling==1.11.1','build==1.6.1'],d)
    rows=verify(wh,d/'tools.lock')
    bad={n:r['advisories'] for n,r in rows.items() if r['advisories']}
    if bad:emit(kind='historical_generator',package='colorama',status='BLOCKED_ADVISORY',advisories=bad);return
    source=source_members(download_source('colorama','0.4.6','08695f5cb7ed6e0531a20572697297273c47b8cae5a63ffc6d6ed5c201be6e44',d))
    results=[]
    for i in (0,1):
        q=d/str(i);q.mkdir();home=q/'home';home.mkdir();tree=q/'src';tree.mkdir();out=q/'out';out.mkdir();v=q/'venv'
        for n,b in source.items():
            p=tree/n;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(b)
        run([sys.executable,'-I','-m','venv','--without-pip',v],q)
        execute(offline([sys.executable,'-I','-m','pip','--python',v/'bin/python','install','--no-index','--require-hashes','--find-links',wh,'-r',d/'tools.lock'],home),q)
        cmd=offline([v/'bin/python','-m','build','--wheel','--no-isolation','--outdir',out,tree],home)
        cmd[cmd.index('SOURCE_DATE_EPOCH=1700000000')]='SOURCE_DATE_EPOCH=1580601600'
        execute(cmd,q)
        wheels=list(out.glob('*.whl'))
        if len(wheels)!=1:raise ValueError('wheel count')
        results.append(wheels[0])
    official=allw['colorama'][1];a,b=results
    emit(kind='historical_generator',package='colorama',generator=generator(a),hashes=[digest(x.read_bytes()) for x in results],official_sha256=digest(official.read_bytes()),repeat_equal=a.read_bytes()==b.read_bytes(),official_equal=a.read_bytes()==b.read_bytes()==official.read_bytes(),diff=wheel_diff(a,official),promotion='BLOCKED_PENDING_SOURCE_AUTHENTICATION')
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-dependency-graph-') as d:
        root=Path(d);allw=inventory(root)
        if len(sys.argv)==3:
            compare_sources(root,allw,sys.argv[1:])
            emit(kind='historical_generator',package='svgwrite',status='BLOCKED_KNOWN_ADVISORY',generator='wheel 0.37.1',advisory='GHSA-qwmp-2cf2-g9g6')
            try:historical_colorama(root,allw)
            except Exception as e:emit(kind='historical_generator',package='colorama',status='BLOCKED',error=str(e))
        emit(kind='final',promotion='BLOCKED')
