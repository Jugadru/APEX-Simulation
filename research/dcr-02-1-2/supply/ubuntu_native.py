"""Corroborate runner libraries with exact Ubuntu archive packages; no install."""
import hashlib,json,subprocess,tempfile,re,os,datetime
from pathlib import Path
from debian_chain import fields
TARGETS=('libfribidi.so.0','libc.so.6','libdl.so.2','libgcc_s.so.1','libm.so.6','libpthread.so.0','libstdc++.so.6','libz.so.1','ld-linux-x86-64.so.2')
def sha(p):return hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
def emit(**x):print(json.dumps(x,sort_keys=True),flush=True)
def cmd(args,cwd=None):
    p=subprocess.run([str(a) for a in args],cwd=cwd,capture_output=True,text=True,timeout=240)
    if p.returncode:raise RuntimeError('exit '+str(p.returncode)+': '+(p.stdout+'\n'+p.stderr)[-4000:])
    return p.stdout
def archive(root,key,label,snapshot=None,suites=('noble','noble-updates','noble-security')):
    # Run APT as the ordinary user with isolated lists/cache/status.
    d=root/label;d.mkdir();lists=d/'lists';lists.mkdir();(lists/'partial').mkdir()
    cache=d/'cache';cache.mkdir();(cache/'archives').mkdir();(cache/'archives'/'partial').mkdir()
    status=d/'status';status.touch()
    src=d/'ubuntu.list'
    if snapshot and not re.fullmatch(r'\d{8}T\d{6}Z',snapshot):raise ValueError('snapshot format')
    uri='https://snapshot.ubuntu.com/ubuntu/'+snapshot+'/' if snapshot else 'https://archive.ubuntu.com/ubuntu/'
    components='main' if snapshot else 'main universe'
    src.write_text(''.join(f'deb [arch=amd64 signed-by={key}] {uri} {suite} {components}\n' for suite in suites))
    opts=['-o',f'Dir::Etc::sourcelist={src}','-o','Dir::Etc::sourceparts=-','-o',f'Dir::State::lists={lists}','-o',f'Dir::State::status={status}','-o',f'Dir::Cache={cache}','-o','Dir::Cache::pkgcache=','-o','Dir::Cache::srcpkgcache=','-o','Acquire::Languages=none','-o','Acquire::Retries=1','-o','Acquire::IndexTargets::deb::CNF::DefaultEnabled=false','-o','Acquire::AllowInsecureRepositories=false','-o','Acquire::AllowDowngradeToInsecureRepositories=false','-o','Acquire::Check-Valid-Until=true','-o','APT::Get::AllowUnauthenticated=false','-o','APT::Update::Error-Mode=any']
    cmd(['apt-get',*opts,'update'])
    releases=[dict(name=p.name,sha256=sha(p)) for p in sorted(lists.glob('*InRelease'))]
    if len(releases)!=len(suites):raise ValueError('missing signed pocket metadata')
    emit(kind='ubuntu_archive',label=label,snapshot=snapshot,keyring_sha256=sha(key),inrelease=releases,trust='runner Ubuntu keyring; APT signature validation; independent keyring origin not proven')
    return opts
def package_record(opts,owner,version):
    q=subprocess.run(['apt-cache',*opts,'show',owner+'='+version],capture_output=True,text=True,timeout=60)
    if q.returncode:return None
    rows=[]
    for para in q.stdout.strip().split('\n\n'):
        m=fields(para)
        if m.get('Version')==version and m.get('Architecture')=='amd64' and m.get('SHA256') and m.get('Filename'):rows.append(m)
    pairs={(m['SHA256'],m['Size']) for m in rows}
    if len(pairs)>1:raise ValueError('ambiguous signed package record')
    if not pairs:return None
    digest,size=next(iter(pairs))
    if not re.fullmatch('[0-9a-f]{64}',digest) or not 0<int(size)<128*1024**2:raise ValueError('archive digest or size')
    return digest,size
def snapshot_hints():
    # Runner image label encodes its build day, not proof of package version.
    # Fixed previous CI date plus runner image date if present; never disable expiry checks.
    labels=['20261113T120000Z','20261116T120000Z','20261129T120000Z','20261111T120000Z']
    image=os.environ.get('ImageVersion','')
    m=re.search(r'(20\d{6})',image)
    if m:
        try:
            dt=datetime.datetime.strptime(m[1],'%Y%m%d')
            if dt<=datetime.datetime.now():labels.insert(0,m[1]+'T120000Z')
        except ValueError:pass
    return list(dict.fromkeys(labels))
def acquire_deb(root,opts,owner,version):
    rec=package_record(opts,owner,version)
    if rec is None:raise ValueError('exact package absent from signed index: '+owner+'='+version)
    digest,size=rec
    d=root/owner.replace(':','-');d.mkdir()
    cmd(['apt-get',*opts,'download',owner+'='+version],d)
    packages=list(d.glob('*.deb'))
    if len(packages)!=1:raise ValueError('deb count')
    deb=packages[0]
    if deb.stat().st_size!=int(size) or sha(deb)!=digest:raise ValueError('deb digest')
    dest=d/'data';dest.mkdir();cmd(['dpkg-deb','-x',deb,dest])
    return dest,digest
def gcc_license(root,opts,version,cache):
    if version not in cache:
        dest,digest=acquire_deb(root,opts,'gcc-14-base:amd64',version)
        p=dest/'usr/share/doc/gcc-14-base/copyright'
        if not p.is_file() or p.is_symlink() or p.stat().st_size>2*1024**2:raise ValueError('base copyright absent')
        raw=p.read_bytes()
        cache[version]={'sha256':hashlib.sha256(raw).hexdigest(),'package':'gcc-14-base:amd64','version':version,'deb_sha256':digest,
          'declared':sorted({l.strip() for l in raw.decode(errors='replace').splitlines() if l.startswith('License:')}),
          'runtime_exception_mentioned':b'GCC RUNTIME LIBRARY EXCEPTION' in raw.upper(),
          'scope':'package-level copyright; per-object license conclusion pending'}
    return cache[version]
def main(root):
    root=Path(root);key=Path('/usr/share/keyrings/ubuntu-archive-keyring.gpg')
    if not key.is_file():raise ValueError('Ubuntu archive keyring absent')
    opts=archive(root,key,'current')
    indexes={'current':opts};index_errors={};failed_packages={}
    links={}
    for line in cmd(['/sbin/ldconfig','-p']).splitlines():
        m=re.match(r'\s*(\S+)\s+\(.*x86-64.*\)\s+=>\s+(\S+)',line)
        if m and m[1] in TARGETS:links.setdefault(m[1],Path(m[2]))
    results={};cache={};license_cache={}
    for name in TARGETS:
        owner=None
        try:
            p=links.get(name)
            if p is None:
                p=Path('/usr/lib/x86_64-linux-gnu')/name
            real=p.resolve(strict=True)
            owner=None
            for alias in (str(real),str(real).removeprefix('/usr'),str(p),str(p).removeprefix('/usr')):
                q=subprocess.run(['dpkg-query','-S',alias],text=True,capture_output=True,timeout=15)
                if q.returncode==0:
                    lines=q.stdout.strip().splitlines()
                    if len(lines)==1:
                        owner=lines[0].split(': ',1)[0];break
            if owner is None or not re.fullmatch(r'[a-z0-9+.-]+(?::amd64)?',owner):raise ValueError('package ownership')
            version=cmd(['dpkg-query','-W','-f=${Version}',owner]).strip()
            if not re.fullmatch(r'[A-Za-z0-9.+:~\-]+',version):raise ValueError('version')
            emit(kind='installed_library',library=name,owner=owner,version=version,path=str(real),sha256=sha(real))
            if owner in failed_packages:raise ValueError('same package blocked: '+failed_packages[owner])
            if owner not in cache:
                try:
                    chosen=None
                    for label in ['current',*snapshot_hints()]:
                        if label in index_errors:continue
                        if label not in indexes:
                            try:indexes[label]=archive(root,key,'snapshot-'+label,label,suites=('noble-security',))
                            except Exception as e:
                                index_errors[label]=str(e)[-4000:];emit(kind='snapshot_blocked',snapshot=label,error=index_errors[label]);continue
                        record=package_record(indexes[label],owner,version)
                        if record is not None:
                            chosen=(label,indexes[label],record);break
                    if chosen is None:raise ValueError('exact version absent from verified indexes: '+owner+'='+version)
                    label,selected_opts,(digest,size)=chosen
                    d=root/owner.replace(':','-');d.mkdir()
                    cmd(['apt-get',*selected_opts,'download',owner+'='+version],d)
                except Exception as e:
                    failed_packages[owner]=str(e)[:1000];raise
                packages=list(d.glob('*.deb'))
                if len(packages)!=1:raise ValueError('deb count')
                deb=packages[0]
                if deb.stat().st_size!=int(size) or sha(deb)!=digest:raise ValueError('deb digest')
                dest=d/'data';dest.mkdir();cmd(['dpkg-deb','-x',deb,dest])
                cache[owner]=(dest,digest,label)
            dest,digest,label=cache[owner]
            candidates=[q for q in (dest/'usr/lib/x86_64-linux-gnu'/real.name,dest/'lib/x86_64-linux-gnu'/real.name,dest/'lib64'/real.name,dest/'usr/lib64'/real.name) if q.is_file() and not q.is_symlink()]
            if not candidates:raise ValueError('exact regular library not found')
            local_hash=sha(real);hashes={sha(q) for q in candidates}
            if hashes!={local_hash}:raise ValueError('loaded host library bytes differ')
            license_path=dest/'usr/share/doc'/owner.split(':')[0]/'copyright'
            lic=None
            if license_path.is_file() and not license_path.is_symlink() and license_path.stat().st_size<=2*1024**2:
                raw=license_path.read_bytes();lic=dict(sha256=hashlib.sha256(raw).hexdigest(),declared=sorted({l.strip() for l in raw.decode(errors='replace').splitlines() if l.startswith('License:')}))
            if lic is None and owner in ('libgcc-s1:amd64','libstdc++6:amd64'):
                try:lic=gcc_license(root,indexes[label],version,license_cache)
                except Exception as e:emit(kind='gcc_license_blocked',owner=owner,version=version,error=str(e)[:2000])
            results[name]='MATCH';emit(kind='host_library',library=name,path=str(real),owner=owner,version=version,sha256=local_hash,deb_sha256=digest,archive_index=label,license_receipt=lic,status='MATCH',promotion='BLOCKED')
        except Exception as e:
            if owner is not None and owner not in cache:failed_packages.setdefault(owner,str(e)[:1000])
            results[name]='BLOCKED';emit(kind='host_library',library=name,status='BLOCKED',error=str(e)[:1000],promotion='BLOCKED')
    emit(kind='final',results=results,promotion='BLOCKED')
    if any(v!='MATCH' for v in results.values()):raise ValueError('host library corroboration incomplete')
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-ubuntu-archive-') as d:main(d)
