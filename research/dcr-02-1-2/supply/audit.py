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
def version_nodes(path):
    """Static GNU ELF version-node evidence only; never invokes the loader."""
    import re
    p=subprocess.run(['readelf','-W','--version-info',str(path)],capture_output=True,text=True,timeout=60,env={**ENV,'LC_ALL':'C'})
    if p.returncode or p.stderr.strip():raise ValueError('readelf version info failed: '+p.stderr[-1000:])
    mode=None; provider=None; needs={}; definitions=set()
    for line in p.stdout.splitlines():
        if line.startswith('Version '):
            mode='needs' if line.startswith('Version needs section') else 'definitions' if line.startswith('Version definition section') else None
            provider=None
        if mode=='needs':
            m=re.search(r'\bFile: (\S+)\s+Cnt:',line)
            if m:provider=m[1];needs.setdefault(provider,set())
            m=re.search(r'\bName: (\S+)\s+Flags:',line)
            if m:
                if provider is None:raise ValueError('version need without provider')
                needs[provider].add(m[1])
        elif mode=='definitions':
            m=re.search(r'\bRev:.*\bName: (\S+)',line)
            if m:definitions.add(m[1])
    return {'needs':{k:sorted(v) for k,v in sorted(needs.items())},'definitions':sorted(definitions)}

def host_version_inventory():
    # Use the exact previously corroborated host bytes; no silent substitution.
    receipt=json.loads(Path(__file__).with_name('recovered-ci-receipt-20261211.json').read_text())
    host={}
    for row in receipt['host']:
        p=Path(row['path'])
        actual=sha(p) if p.is_file() else None
        if actual!=row['sha256']:
            host[row['library']]={'status':'HOST_BYTES_DIFFER','expected_sha256':row['sha256'],'observed_sha256':actual}
        else:
            host[row['library']]={'status':'EXACT_HASH_MATCH','sha256':actual,**version_nodes(p)}
    emit(kind='native_host_versions',host=host,promotion='BLOCKED')
    return host

def compare_version_nodes(objects,host):
    # Basename candidates are NOT loader resolution. Record ambiguities and
    # exact host-byte drift explicitly; retain promotion BLOCKED regardless.
    by_name={}
    for obj in objects:by_name.setdefault(obj['path'].rsplit('/',1)[-1],[]).append(obj)
    checks=[]
    for obj in objects:
        for name,required in obj['versions']['needs'].items():
            candidates=by_name.get(name,[])
            if len(candidates)==1:
                provider=candidates[0];scope='BUNDLED_BASENAME_CANDIDATE';available=provider['versions']['definitions'];digest=provider['sha256']
            elif len(candidates)>1:
                checks.append({'consumer':obj['path'],'provider':name,'required':required,'status':'AMBIGUOUS'});continue
            elif name in host and host[name]['status']=='EXACT_HASH_MATCH':
                scope='EXACT_HOST_BYTES';available=host[name]['definitions'];digest=host[name]['sha256']
            else:
                checks.append({'consumer':obj['path'],'provider':name,'required':required,'status':'PROVIDER_NOT_CORROBORATED'});continue
            missing=sorted(set(required)-set(available))
            checks.append({'consumer':obj['path'],'provider':name,'provider_sha256':digest,'scope':scope,'required':required,'missing':missing,'status':'MISSING_NODES' if missing else 'NODES_PRESENT'})
    return checks

def parse_symbols(dyn, versions):
    """Version-index-aware symbol evidence; not a loader certificate."""
    import re
    indices={}; provider=None; mode=False
    for line in versions.splitlines():
        if line.startswith('Version '):
            mode=line.startswith('Version needs section');provider=None
        if not mode:continue
        m=re.search(r'\bFile: (\S+)\s+Cnt:',line)
        if m:provider=m[1]
        m=re.search(r'\bName: (\S+)\s+Flags:.*\bVersion: (\d+)',line)
        if m:
            if provider is None or int(m[2]) in indices:raise ValueError('invalid version index')
            indices[int(m[2])]=(provider,m[1])
    exports=set(); needs=[]; unversioned=0
    for line in dyn.splitlines():
        m=re.match(r'^\s*(\d+):\s+[0-9a-fA-F]+\s+\d+\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s*(.*)$',line)
        if not m:continue
        _,typ,bind,vis,ndx,name=m.groups()
        if not name:continue
        name=name.strip();ix=re.search(r'\s+\((\d+)\)$',name)
        if ix:name=name[:ix.start()]
        sym,sep,ver=name.partition('@');ver=ver.lstrip('@')
        if ndx=='UND':
            if not sep:unversioned+=1;continue
            if ix is None or int(ix[1]) not in indices:raise ValueError('unmapped versioned import: '+name)
            lib,expected=indices[int(ix[1])]
            if expected!=ver:raise ValueError('version label mismatch')
            needs.append((lib,sym,ver,bind))
        elif sep and bind in ('GLOBAL','WEAK','UNIQUE') and vis in ('DEFAULT','PROTECTED') and ndx!='ABS':
            exports.add((sym,ver))
    return {'exports':exports,'needs':needs,'unversioned':unversioned}

def symbol_inventory(path):
    def read(flag):
        p=subprocess.run(['readelf','-W',flag,str(path)],capture_output=True,text=True,timeout=60,env={**ENV,'LC_ALL':'C'})
        if p.returncode or p.stderr.strip():raise ValueError('readelf failed: '+p.stderr[-1000:])
        return p.stdout
    dyn=read('--dyn-syms')
    return {**parse_symbols(dyn,read('--version-info')),**plain_inventory(dyn)}

def check_symbols(consumer,providers):
    rows=[]
    for lib,sym,ver,bind in consumer['needs']:
        if lib not in providers:status='PROVIDER_UNCORROBORATED'
        elif (sym,ver) in providers[lib]['exports']:status='VERSIONED_SYMBOL_CANDIDATE'
        elif bind=='WEAK':status='WEAK_SYMBOL_ABSENT'
        else:status='SYMBOL_ABSENT'
        rows.append((lib,sym,ver,bind,status))
    return rows

def host_symbols(host_versions):
    receipt=json.loads(Path(__file__).with_name('recovered-ci-receipt-20261211.json').read_text())
    result={}
    for row in receipt['host']:
        p=Path(row['path'])
        if host_versions[row['library']]['status']=='EXACT_HASH_MATCH' and sha(p)==row['sha256']:
            result[row['library']]=symbol_inventory(p)
    return result

def symbol_receipts(objects,host):
    by_name={}
    for obj in objects:by_name.setdefault(obj['path'].rsplit('/',1)[-1],[]).append(obj)
    providers={k:v for k,v in host.items() if k not in by_name}
    providers.update({k:v[0]['symbols'] for k,v in by_name.items() if len(v)==1})
    results=[]
    from collections import Counter
    for obj in objects:
        rows=check_symbols(obj['symbols'],providers)
        results.append({'path':obj['path'],'sha256':obj['sha256'],'versioned_imports':len(rows),
            'unversioned_imports_not_resolved':obj['symbols']['unversioned'],
            'counts':dict(Counter(r[-1] for r in rows)),
            'checks_sha256':hashlib.sha256(json.dumps(rows,separators=(',',':')).encode()).hexdigest(),
            'noncandidate_sample':[r for r in rows if r[-1]!='VERSIONED_SYMBOL_CANDIDATE'][:20]})
    return results


def fallback(lib, sym, ver, direct_status, providers, trusted_host_names, required_provider_nodes):
    # Only the documented glibc migration. Do not overwrite the original result.
    import re
    if direct_status not in ('SYMBOL_ABSENT','WEAK_SYMBOL_ABSENT'):
        return 'NOT_APPLICABLE'
    if lib not in ('libpthread.so.0','libdl.so.2') or not re.fullmatch(r'GLIBC_[0-9]+(?:\.[0-9]+)+',ver):
        return 'NOT_APPLICABLE'
    if not {lib,'libc.so.6'} <= set(trusted_host_names) or ver not in required_provider_nodes.get(lib,()):
        return 'MIGRATION_EVIDENCE_MISSING'
    if (sym,ver) in providers.get('libc.so.6',{}).get('exports',set()):
        return 'GLIBC_COMPATIBILITY_CANDIDATE'
    return 'MIGRATION_SYMBOL_ABSENT'

def plain_inventory(dyn):
    import re
    imports=[]; exports=set()
    for line in dyn.splitlines():
        m=re.match(r'^\s*(\d+):\s+[0-9a-fA-F]+\s+\d+\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s*(.*)$',line)
        if not m:continue
        _,typ,bind,vis,ndx,name=m.groups()
        name=name.strip()
        if not name:continue
        name=re.sub(r'\s+\(\d+\)$','',name)
        if ndx=='UND' and '@' not in name:
            imports.append((name,bind,typ,vis))
        elif ndx!='UND' and bind in ('GLOBAL','WEAK','UNIQUE') and vis in ('DEFAULT','PROTECTED') and ndx!='ABS':
            if '@' not in name or '@@' in name:exports.add(name.split('@',1)[0])
    return {'plain_imports':imports,'plain_exports':exports}

def plain_candidates(imports, providers):
    result=[]
    for name,bind,typ,vis in imports:
        candidates=sorted(k for k,v in providers.items() if name in v.get('plain_exports',set()))
        status=('NAME_CANDIDATE' if len(candidates)==1 else 'MULTIPLE_NAME_CANDIDATES' if candidates else 'WEAK_UNRESOLVED' if bind=='WEAK' else 'STRONG_UNRESOLVED')
        result.append((name,bind,typ,vis,status,candidates))
    return result

def scope_receipts(objects,host,host_versions):
    # Deliberately a wheel-local candidate pool, not a process-global loader scope.
    from collections import Counter
    by_name={}
    for obj in objects:by_name.setdefault(obj['path'].rsplit('/',1)[-1],[]).append(obj)
    providers={k:v for k,v in host.items() if k not in by_name}
    providers.update({k:v[0]['symbols'] for k,v in by_name.items() if len(v)==1})
    trusted=set(host)-set(by_name)
    nodes={k:host_versions[k]['definitions'] for k in trusted}
    results=[]
    for obj in objects:
        direct=check_symbols(obj['symbols'],providers)
        migration=[(*r,fallback(r[0],r[1],r[2],r[4],providers,trusted,nodes)) for r in direct if r[4] in ('SYMBOL_ABSENT','WEAK_SYMBOL_ABSENT')]
        plain=plain_candidates(obj['symbols']['plain_imports'],providers)
        if len(plain)!=obj['symbols']['unversioned']:raise ValueError('unversioned count mismatch')
        results.append({'path':obj['path'],'sha256':obj['sha256'],'migration_checks':migration,
            'migration_counts':dict(Counter(r[-1] for r in migration)),
            'plain_imports':len(plain),'plain_counts':dict(Counter(r[4] for r in plain)),
            'plain_rows_sha256':hashlib.sha256(json.dumps(plain,separators=(',',':')).encode()).hexdigest(),
            'plain_unresolved_sample':[r for r in plain if r[4] in ('STRONG_UNRESOLVED','WEAK_UNRESOLVED')][:20]})
    return results


def correlate_sbom(elfs, documents):
    """Exact digest correlation; component declarations are not legal conclusions."""
    import re
    links={}
    for path,raw in documents:
        if len(raw)>16*1024**2:raise ValueError('SBOM size')
        obj=json.loads(raw)
        if obj.get('bomFormat')!='CycloneDX':raise ValueError('unexpected SBOM format')
        stack=list(obj.get('components',[]))
        if isinstance(obj.get('metadata',{}).get('component'),dict):stack.append(obj['metadata']['component'])
        count=0
        while stack:
            c=stack.pop();count+=1
            if count>100000:raise ValueError('SBOM component limit')
            stack.extend(c.get('components',[]))
            for h in c.get('hashes',[]):
                if h.get('alg')!='SHA-256':continue
                digest=h.get('content','').lower()
                if not re.fullmatch(r'[0-9a-f]{64}',digest):raise ValueError('invalid SHA-256')
                links.setdefault(digest,[]).append({'sbom':path,'ref':c.get('bom-ref'),'name':c.get('name'),'version':c.get('version'),'declared_licenses':c.get('licenses',[])})
    return [{'path':e['path'],'sha256':e['sha256'],'matches':links.get(e['sha256'],[]),'license_concluded':'NOASSERTION'} for e in elfs]


def runtime_scope_inventory():
    """Observed CPython executable and mapped libpython, not authenticated historical runtime."""
    import re
    paths={Path(sys.executable).resolve()}
    for line in Path('/proc/self/maps').read_text().splitlines():
        fields=line.split(maxsplit=5)
        if len(fields)!=6:continue
        p=fields[5]
        if not p.startswith('/') or p.endswith(' (deleted)'):continue
        if re.fullmatch(r'libpython\d+\.\d+[a-z]*\.so(?:\.\d+)*',Path(p).name):paths.add(Path(p).resolve())
    result={}
    for p in sorted(paths):
        digest=sha(p);symbols=symbol_inventory(p)
        if sha(p)!=digest:raise ValueError('runtime changed during inventory')
        result[str(p)]={'sha256':digest,'plain_exports':symbols['plain_exports']}
    emit(kind='observed_cpython_scope',version=sys.version,providers={p:{'sha256':v['sha256'],'export_count':len(v['plain_exports'])} for p,v in result.items()},scope='observed runner process only; historical runtime authentication pending',promotion='BLOCKED')
    return result

def named_relocations(path):
    """Named x86-64 ELF relocation rows, not a complete relocation validator."""
    import re
    p=subprocess.run(['readelf','-W','-r',str(path)],capture_output=True,text=True,timeout=60,env={**ENV,'LC_ALL':'C'})
    if p.returncode or p.stderr.strip():raise ValueError('readelf relocation info failed: '+p.stderr[-1000:])
    result=[]
    for line in p.stdout.splitlines():
        m=re.match(r'^\s*([0-9a-fA-F]+)\s+([0-9a-fA-F]+)\s+(R_\S+)\s+([0-9a-fA-F]+)\s+(\S+)\s+[+-]\s+\S+\s*$',line)
        if m:
            offset,info,kind,val,name=m.groups()
            if int(info,16)>>32:result.append((offset,kind,name))
    return result

def cpython_scope_receipts(objects,host,runtime):
    from collections import Counter
    by_name={}
    for obj in objects:by_name.setdefault(obj['path'].rsplit('/',1)[-1],[]).append(obj)
    providers={k:v for k,v in host.items() if k not in by_name}
    providers.update({k:v[0]['symbols'] for k,v in by_name.items() if len(v)==1})
    result=[]
    for obj in objects:
        rows=plain_candidates(obj['symbols']['plain_imports'],providers)
        unresolved=[r for r in rows if r[4] in ('STRONG_UNRESOLVED','WEAK_UNRESOLVED')]
        candidates=[]
        for name,bind,typ,vis,status,_ in unresolved:
            matches=sorted(p for p,v in runtime.items() if name in v['plain_exports'])
            candidates.append((name,bind,status,matches))
        counts=Counter('RUNTIME_NAME_CANDIDATE' if r[3] else r[2] for r in candidates)
        relocs=obj['named_relocations']
        result.append({'path':obj['path'],'sha256':obj['sha256'],'prior_unresolved':len(unresolved),'runtime_counts':dict(counts),
            'runtime_rows_sha256':hashlib.sha256(json.dumps(candidates,separators=(',',':')).encode()).hexdigest(),
            'named_relocations':len(relocs),'named_relocation_types':dict(Counter(r[1] for r in relocs)),
            'named_relocations_sha256':hashlib.sha256(json.dumps(relocs,separators=(',',':')).encode()).hexdigest(),
            'remaining_sample':[r for r in candidates if not r[3]][:20]})
    return result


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
    host_versions=host_version_inventory()
    host_symbol_data=host_symbols(host_versions)
    observed_runtime=runtime_scope_inventory()
    for digest,(n,r,p) in sorted(unique.items()):
        elves=[];embedded=[];abi=[];symbol_objects=[];sbom_documents=[]
        with zipfile.ZipFile(p) as z:
            for info in z.infolist():
                if info.is_dir():continue
                if '/sboms/' in info.filename.lower():embedded.append({'path':info.filename,'sha256':hashlib.sha256(z.read(info)).hexdigest()})
                if '/sboms/' in info.filename.lower() and info.filename.lower().endswith('.cdx.json'):
                    if info.file_size>16*1024**2:raise ValueError('SBOM size')
                    sbom_documents.append((info.filename,z.read(info)))
                with z.open(info) as f: head=f.read(4)
                if head!=b'\x7fELF':continue
                if info.file_size>256*1024**2:raise ValueError('native limit')
                b=z.read(info);f=root/'elf-inspect';f.write_bytes(b)
                details=execute(['readelf','-d',f],root)
                elves.append({'path':info.filename,'sha256':hashlib.sha256(b).hexdigest(),'needed':[l.strip() for l in details.splitlines() if '(NEEDED)' in l]})
                abi.append({'path':info.filename,'sha256':hashlib.sha256(b).hexdigest(),'versions':version_nodes(f),'dynamic_paths':[l.strip() for l in details.splitlines() if any(t in l for t in ('(SONAME)','(RPATH)','(RUNPATH)'))]})
                symbol_objects.append({'path':info.filename,'sha256':hashlib.sha256(b).hexdigest(),'symbols':symbol_inventory(f),'named_relocations':named_relocations(f)});f.unlink()
        emit(kind='native_inventory',package=n,version=r['version'],wheel_sha256=digest,elf_count=len(elves),elf=elves,embedded_sboms=embedded,license_files=r['license_sha256'],native_license_status='REVIEW_PENDING')
        checks=compare_version_nodes(abi,host_versions)
        emit(kind='native_version_nodes',package=n,wheel_sha256=digest,objects=abi,checks=checks,all_nodes_present=all(c['status']=='NODES_PRESENT' for c in checks),scope='static candidates, not loader or symbol binding',promotion='BLOCKED')
        emit(kind='native_symbol_candidates',package=n,wheel_sha256=digest,objects=symbol_receipts(symbol_objects,host_symbol_data),scope='versioned name candidates only; no loader, relocation, type or unversioned binding proof',promotion='BLOCKED')
        emit(kind='native_symbol_scope',package=n,wheel_sha256=digest,objects=scope_receipts(symbol_objects,host_symbol_data,host_versions),scope='static wheel-local candidates; no actual loader scope, CPython exports or relocation proof',promotion='BLOCKED')
        emit(kind='native_cpython_scope',package=n,wheel_sha256=digest,objects=cpython_scope_receipts(symbol_objects,host_symbol_data,observed_runtime),scope='additional observed CPython candidates and named relocations; no historical runtime trust or loader proof',promotion='BLOCKED')
        emit(kind='native_sbom_links',package=n,wheel_sha256=digest,objects=correlate_sbom(elves,sbom_documents),scope='exact ELF digest links only; component declarations not legal conclusions',promotion='BLOCKED')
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
