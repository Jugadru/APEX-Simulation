"""Corroborate runner libraries with exact Ubuntu archive packages; no install."""
import hashlib,json,subprocess,tempfile,re,os
from pathlib import Path
from debian_chain import fields
TARGETS=('libfribidi.so.0','libc.so.6','libdl.so.2','libgcc_s.so.1','libm.so.6','libpthread.so.0','libstdc++.so.6','libz.so.1','ld-linux-x86-64.so.2')
def sha(p):return hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
def emit(**x):print(json.dumps(x,sort_keys=True),flush=True)
def cmd(args,cwd=None):
    return subprocess.run([str(a) for a in args],cwd=cwd,check=True,capture_output=True,text=True,timeout=240).stdout
def main(root):
    root=Path(root);key=Path('/usr/share/keyrings/ubuntu-archive-keyring.gpg')
    if not key.is_file():raise ValueError('Ubuntu archive keyring absent')
    src=root/'ubuntu.list';src.write_text(''.join(f'deb [arch=amd64 signed-by={key}] https://archive.ubuntu.com/ubuntu {suite} main universe\n' for suite in ('noble','noble-updates','noble-security')))
    lists=root/'lists';lists.mkdir();(lists/'partial').mkdir()
    # Use isolated list state, not unrelated third-party runner repositories.
    root.chmod(0o755)
    opts=['-o',f'Dir::Etc::sourcelist={src}','-o','Dir::Etc::sourceparts=-','-o',f'Dir::State::lists={lists}','-o','Acquire::AllowInsecureRepositories=false','-o','Acquire::AllowDowngradeToInsecureRepositories=false','-o','Acquire::Check-Valid-Until=true','-o','APT::Get::AllowUnauthenticated=false','-o','APT::Update::Error-Mode=any']
    cmd(['sudo','apt-get',*opts,'update'])
    emit(kind='ubuntu_archive',keyring_sha256=sha(key),inrelease=[dict(name=p.name,sha256=sha(p)) for p in sorted(lists.glob('*InRelease'))],trust='runner Ubuntu keyring; APT signature validation; independent keyring origin not proven')
    links={}
    for line in cmd(['/sbin/ldconfig','-p']).splitlines():
        m=re.match(r'\s*(\S+)\s+\(.*x86-64.*\)\s+=>\s+(\S+)',line)
        if m and m[1] in TARGETS:links.setdefault(m[1],Path(m[2]))
    results={};cache={}
    for name in TARGETS:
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
            if owner not in cache:
                d=root/owner.replace(':','-');d.mkdir()
                records=[]
                for para in cmd(['apt-cache',*opts,'show',owner+'='+version]).strip().split('\n\n'):
                    m=fields(para)
                    if m.get('Version')==version and m.get('Architecture')=='amd64' and m.get('SHA256') and m.get('Filename'):records.append(m)
                pairs={(m['SHA256'],m['Size']) for m in records}
                if len(pairs)!=1:raise ValueError('exact installed version not uniquely present in signed index')
                digest,size=next(iter(pairs))
                if not re.fullmatch('[0-9a-f]{64}',digest) or not 0<int(size)<128*1024**2:raise ValueError('archive digest or size')
                cmd(['apt-get',*opts,'download',owner+'='+version],d)
                packages=list(d.glob('*.deb'))
                if len(packages)!=1:raise ValueError('deb count')
                deb=packages[0]
                if deb.stat().st_size!=int(size) or sha(deb)!=digest:raise ValueError('deb digest')
                dest=d/'data';dest.mkdir();cmd(['dpkg-deb','-x',deb,dest])
                cache[owner]=(dest,digest)
            dest,digest=cache[owner]
            candidates=[q for q in (dest/'usr/lib/x86_64-linux-gnu'/real.name,dest/'lib/x86_64-linux-gnu'/real.name,dest/'lib64'/real.name,dest/'usr/lib64'/real.name) if q.is_file() and not q.is_symlink()]
            if not candidates:raise ValueError('exact regular library not found')
            local_hash=sha(real);hashes={sha(q) for q in candidates}
            if hashes!={local_hash}:raise ValueError('loaded host library bytes differ')
            license_path=dest/'usr/share/doc'/owner.split(':')[0]/'copyright'
            lic=None
            if license_path.is_file() and not license_path.is_symlink() and license_path.stat().st_size<=2*1024**2:
                raw=license_path.read_bytes();lic=dict(sha256=hashlib.sha256(raw).hexdigest(),declared=sorted({l.strip() for l in raw.decode(errors='replace').splitlines() if l.startswith('License:')}))
            results[name]='MATCH';emit(kind='host_library',library=name,path=str(real),owner=owner,version=version,sha256=local_hash,deb_sha256=digest,license_receipt=lic,status='MATCH',promotion='BLOCKED')
        except Exception as e:
            results[name]='BLOCKED';emit(kind='host_library',library=name,status='BLOCKED',error=str(e)[:1000],promotion='BLOCKED')
    emit(kind='final',results=results,promotion='BLOCKED')
    if any(v!='MATCH' for v in results.values()):raise ValueError('host library corroboration incomplete')
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-ubuntu-archive-') as d:main(d)
