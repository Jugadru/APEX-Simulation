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
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-patched-wheel-') as d:main(Path(d))
