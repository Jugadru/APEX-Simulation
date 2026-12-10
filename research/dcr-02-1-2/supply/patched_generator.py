"""Recover the corrected Ubuntu Jammy wheel distribution without installation."""
import tempfile,subprocess,json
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
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-patched-wheel-') as d:main(Path(d))
