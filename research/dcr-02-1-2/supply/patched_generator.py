"""Recover the corrected Ubuntu Jammy wheel distribution without installation."""
import tempfile,subprocess,json,sys,hashlib
from pathlib import Path
from ubuntu_native import archive,acquire_deb,sha,emit
def main(root):
    key=Path('/usr/share/keyrings/ubuntu-archive-keyring.gpg')
    opts=archive(root,key,'jammy',suites=('jammy','jammy-updates','jammy-security'))
    # python3-wheel is Architecture: all; query signed index explicitly, no substitution.
    from ubuntu_native import fields,cmd
    version='0.37.1-2ubuntu0.22.04.1'
    records=[fields(x) for x in cmd(['apt-cache',*opts,'show','python3-wheel='+version]).strip().split('\n\n')]
    pairs={(x['SHA256'],x['Size']) for x in records if x.get('Version')==version and x.get('Architecture')=='all' and x.get('SHA256') and x.get('Filename')}
    if len(pairs)!=1:raise ValueError('exact corrected package not uniquely in signed index')
    digest,size=next(iter(pairs));d=root/'pkg';d.mkdir();cmd(['apt-get',*opts,'download','python3-wheel='+version],d)
    debs=list(d.glob('*.deb'))
    if len(debs)!=1 or sha(debs[0])!=digest or debs[0].stat().st_size!=int(size):raise ValueError('corrected package digest')
    dest=d/'data';dest.mkdir();cmd(['dpkg-deb','-x',debs[0],dest])
    module=dest/'usr/lib/python3/dist-packages/wheel/bdist_wheel.py'
    if not module.is_file() or module.is_symlink():raise ValueError('generator module absent')
    docs=dest/'usr/share/doc/python3-wheel'
    changelogs=[p for p in docs.glob('changelog*') if p.is_file() and not p.is_symlink()]
    import gzip
    evidence=[]
    for p in changelogs:
        raw=gzip.decompress(p.read_bytes()) if p.suffix=='.gz' else p.read_bytes()
        evidence.append({'file':p.name,'sha256':sha(p),'mentions_cve':b'CVE-2022-40898' in raw})
    emit(kind='patched_generator_receipt',version=version,deb_sha256=digest,generator_sha256=sha(module),changelogs=evidence,executed=False,promotion='BLOCKED')
    if not any(x['mentions_cve'] for x in evidence):raise ValueError('patch evidence absent')
    if digest!='ff6c017b52946026b88898483925996b584e75d598ae52c72fc3e1ab6d3412f6' or sha(module)!='daf7efde0fdbf01bd9e43a3d6e92c405dbbd75011cbe8310d5f957a4a6052435':raise ValueError('corrected package differs from prior verified receipt')
    reproduce(root,dest/'usr/lib/python3/dist-packages')
def inspect_wheel(path):
    """Read-only strict SHA256 RECORD validation for the two svgwrite wheels."""
    import base64, csv, email.parser, io, zipfile
    with zipfile.ZipFile(path) as z:
        names=[i.filename for i in z.infolist() if not i.is_dir()]
        if len(names)!=len(set(names)):raise ValueError('duplicate members')
        ms=[n for n in names if n.endswith('.dist-info/METADATA')]
        if len(ms)!=1:raise ValueError('METADATA count')
        rec=ms[0].rsplit('/',1)[0]+'/RECORD'
        rows=list(csv.reader(io.StringIO(z.read(rec).decode('utf-8'),newline='')))
        if any(len(r)!=3 for r in rows):raise ValueError('RECORD shape')
        if len({r[0] for r in rows})!=len(rows) or {r[0] for r in rows}!=set(names):raise ValueError('RECORD coverage')
        for name,digest,size in rows:
            if name==rec:
                if digest or size:raise ValueError('RECORD self entry')
                continue
            b=z.read(name);expected='sha256='+base64.urlsafe_b64encode(hashlib.sha256(b).digest()).rstrip(b'=').decode('ascii')
            if digest!=expected or size!=str(len(b)):raise ValueError('RECORD mismatch: '+name)
        m=email.parser.BytesParser().parsebytes(z.read(ms[0]))
        if m.defects or m.is_multipart():raise ValueError('METADATA structure')
        fields={k:sorted(m.get_all(k)) for k in sorted({k.lower() for k in m.keys()})}
        body=m.get_payload()
        return {'fields':fields,'body_sha256':hashlib.sha256(body.encode('utf-8','surrogateescape')).hexdigest(),'record_entries':len(rows)}

def compare_metadata(a,b):
    x,y=inspect_wheel(a),inspect_wheel(b)
    keys=set(x['fields'])|set(y['fields'])
    diff={k:{'built':x['fields'].get(k,[]),'official':y['fields'].get(k,[])} for k in sorted(keys) if x['fields'].get(k)!=y['fields'].get(k)}
    return {'field_differences':diff,'body_equal':x['body_sha256']==y['body_sha256'],'record_entries':[x['record_entries'],y['record_entries']], 'record_valid':[True,True]}

def package_diagnostics(a,b):
    """Compare originals read-only, including description and ZIP envelope."""
    import email.parser,zipfile
    def inspect(path):
        with zipfile.ZipFile(path) as z:
            entries=z.infolist()
            if len({x.filename for x in entries})!=len(entries):raise ValueError('duplicate ZIP entry')
            metadata=[x for x in entries if x.filename.endswith('.dist-info/METADATA')]
            if len(metadata)!=1:raise ValueError('METADATA count')
            raw=z.read(metadata[0]);m=email.parser.BytesParser().parsebytes(raw)
            body=m.get_payload().encode('utf-8','surrogateescape')
            normalized=body.replace(b'\r\n',b'\n').replace(b'\r',b'\n')
            return {'body_sha256':hashlib.sha256(body).hexdigest(),'body_bytes':len(body),'body_crlf':body.count(b'\r\n'),
                'body_lf':body.count(b'\n'),'body_cr':body.count(b'\r'),
                'body_normalized_sha256':hashlib.sha256(normalized).hexdigest(),
                'body_normalized_rstrip_sha256':hashlib.sha256(normalized.rstrip()).hexdigest(),
                'metadata_bytes':len(raw),'metadata_version':m['Metadata-Version'],
                'archive_comment_sha256':hashlib.sha256(z.comment).hexdigest(),
                'members':{x.filename:{'timestamp':list(x.date_time),'create_system':x.create_system,'create_version':x.create_version,
                    'extract_version':x.extract_version,'volume':x.volume,'external_attr':x.external_attr,'internal_attr':x.internal_attr,
                    'flag_bits':x.flag_bits,'compression_method':x.compress_type,'compressed_size':x.compress_size,
                    'size':x.file_size,'crc32':x.CRC,'extra_sha256':hashlib.sha256(x.extra).hexdigest(),
                    'comment_sha256':hashlib.sha256(x.comment).hexdigest(),'header_offset':x.header_offset,
                    'content_sha256':hashlib.sha256(z.read(x)).hexdigest()} for x in entries}}
    x,y=inspect(a),inspect(b);p=x.pop('members');q=y.pop('members')
    common=sorted(set(p)&set(q));diff={}
    for key in next(iter(p.values())):
        names=[n for n in common if p[n][key]!=q[n][key]]
        diff[key]={'count':len(names),'sample':[{'member':n,'built':p[n][key],'official':q[n][key]} for n in names[:3]]}
    return {'built':x,'official':y,'changed_fields':diff,'only_built':sorted(set(p)-set(q)),'only_official':sorted(set(q)-set(p)),
        'normalized_body_equal':x['body_normalized_sha256']==y['body_normalized_sha256'],
        'normalized_rstrip_body_equal':x['body_normalized_rstrip_sha256']==y['body_normalized_rstrip_sha256'],
        'scope':'diagnostic comparison only; no rewriting or normalized acceptance'}


def reproduce(root,patched):
    from hosted import run,verify,INDEX
    from graph import source_members,download_source
    from audit import offline,execute,wheel_diff,generator
    source=source_members(download_source('svgwrite','1.4.3','a8fbdfd4443302a6619a7f76bc937fc683daf2628d9b737c891ec08b8ce524c3',root))
    frozen=json.loads(Path(__file__).with_name('source-hashes.json').read_text())['svgwrite']
    if len(frozen)!=32 or any(hashlib.sha256(source[k]).hexdigest()!=h for k,h in frozen.items()):raise ValueError('source identity')
    official=root/'official';official.mkdir();lock=official/'expected.lock'
    expected='bb6b2b5450f1edbfa597d924f9ac2dd099e625562e492021d7dd614f65f8a22d'
    lock.write_text('svgwrite==1.4.3 --hash=sha256:'+expected+'\n')
    run([sys.executable,'-I','-m','pip','download','--no-deps','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--require-hashes','--dest',official,'-r',lock],official)
    rows=verify(official,official/'verified.lock')
    if rows['svgwrite']['sha256']!=expected:raise ValueError('official identity')
    reference=official/rows['svgwrite']['filename']
    tools=root/'tools';tools.mkdir()
    run([sys.executable,'-I','-m','pip','download','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--dest',tools,'setuptools==84.2.1'],tools)
    deps=verify(tools,root/'tools.lock')
    if any(r['advisories'] for r in deps.values()):raise ValueError('build dependency advisory')
    # Explicit command class injection selects the corrected historical generator
    # instead of the modern setuptools command. No source or output rewriting.
    code="""import sys, pathlib, runpy, types
import setuptools
# Experimental adapter restricted to the frozen dependency-free svgwrite 1.4.3.
# This is not the historical environment and never enables promotion.
if 'pkg_resources' in sys.modules or 'wheel' in sys.modules:
    raise RuntimeError('unexpected existing compatibility module')
def safe_name(value):
    if value != 'svgwrite':
        raise ValueError('outside frozen svgwrite name')
    return value
def safe_version(value):
    if value != '1.4.3':
        raise ValueError('outside frozen svgwrite version')
    return value
def split_sections(value):
    if value.strip():
        raise ValueError('dependencies are outside this experiment')
    return []
shim=types.ModuleType('pkg_resources')
shim.safe_name=safe_name
shim.safe_version=safe_version
shim.split_sections=split_sections
sys.modules['pkg_resources']=shim
sys.path.insert(0,sys.argv[1])
from wheel.bdist_wheel import bdist_wheel
import wheel
assert wheel.__version__=='0.37.1' and pathlib.Path(wheel.__file__).resolve().is_relative_to(pathlib.Path(sys.argv[1]).resolve())
original=setuptools.setup
def setup(*args,**kw):
    if args or kw.get('name')!='svgwrite' or kw.get('version')!='1.4.3' or 'cmdclass' in kw or any(kw.get(k) for k in ('install_requires','extras_require','setup_requires','tests_require','dependency_links')):
        raise ValueError('setup outside restricted experiment')
    return original(cmdclass={'bdist_wheel':bdist_wheel},**kw)
setuptools.setup=setup
sys.argv=['setup.py','bdist_wheel','--dist-dir',sys.argv[2]]
runpy.run_path('setup.py',run_name='__main__')
"""
    built=[]
    for i in (0,1):
        d=root/f'build-{i}';d.mkdir();src=d/'src';src.mkdir();home=d/'home';home.mkdir();out=d/'out';out.mkdir();v=d/'venv'
        for name,b in source.items():
            q=src/name;q.parent.mkdir(parents=True,exist_ok=True);q.write_bytes(b)
        run([sys.executable,'-I','-m','venv','--without-pip',v],d)
        execute(offline([sys.executable,'-I','-m','pip','--python',v/'bin/python','install','--no-index','--no-cache-dir','--require-hashes','--find-links',tools,'-r',root/'tools.lock'],home),d)
        # Offline network namespace, unprivileged. This is not filesystem isolation.
        execute(offline([v/'bin/python','-I','-c',code,patched,out],home),src)
        files=list(out.glob('*.whl'))
        if len(files)!=1:raise ValueError('output count')
        built.append(files[0])
    emit(kind='patched_generator_build',hashes=[sha(x) for x in built],official_sha256=expected,repeat_equal=sha(built[0])==sha(built[1]),official_equal=sha(built[0])==sha(built[1])==expected,generators=[generator(x) for x in built],repeat=wheel_diff(*built),official=wheel_diff(built[0],reference),scope='corrected Ubuntu generator, restricted experimental pkg_resources shim, Linux, modern setuptools; not original Windows environment',promotion='BLOCKED')
    if sha(built[0])!=sha(built[1]):raise ValueError('independent corrected builds differ')
    emit(kind='patched_metadata_diagnostics',comparison=compare_metadata(built[0],reference),second_record_entries=inspect_wheel(built[1])['record_entries'],promotion='BLOCKED')
    emit(kind='patched_packaging_diagnostics',comparison=package_diagnostics(built[0],reference),promotion='BLOCKED')
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-patched-wheel-') as d:main(Path(d))
