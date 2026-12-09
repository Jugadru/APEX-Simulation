"""Read-only Debian archive corroboration; never install or execute package code."""
import datetime as dt, email.utils, hashlib, json, lzma, re, subprocess, tempfile, urllib.request, urllib.parse
from pathlib import Path
BASE='https://deb.debian.org/debian/'
KEYS={'archive-key-12.asc':'B8B80B5B623EAB6AD8775C45B7C5D7D6350947F8','release-12.asc':'4D64FEC119C2029067D6E791F8D2585B8783D481','archive-key-13.asc':'04B54C3CDCA79751B16BC6B5225629DF75B188BD'}
TARGETS={'svgwrite':('1.4.3-1','a8fbdfd4443302a6619a7f76bc937fc683daf2628d9b737c891ec08b8ce524c3'),'python-colorama':('0.4.6-2','08695f5cb7ed6e0531a20572697297273c47b8cae5a63ffc6d6ed5c201be6e44')}
def sha(b):return hashlib.sha256(b).hexdigest()
def emit(**kw): print(json.dumps(kw,sort_keys=True),flush=True)
def fetch(url,limit):
    with urllib.request.urlopen(url,timeout=40) as r:
        if urllib.parse.urlsplit(r.geturl()).scheme!='https' or urllib.parse.urlsplit(r.geturl()).hostname!=urllib.parse.urlsplit(url).hostname:raise ValueError('redirect')
        b=r.read(limit+1)
    if not b or len(b)>limit:raise ValueError('download size')
    return b
def fields(text):
    d={};key=None
    for line in text.splitlines():
        if not line:continue
        if line[0].isspace():
            if key is None:raise ValueError('orphan continuation')
            d[key]+='\n'+line.strip();continue
        key,sep,val=line.partition(':')
        if not sep or key in d:raise ValueError('duplicate or invalid field')
        d[key]=val.strip()
    return d
def checked(raw,h,size):
    if not re.fullmatch('[a-f0-9]{64}',h) or len(raw)!=int(size) or sha(raw)!=h:raise ValueError('digest or size mismatch')
    return raw
def hash_entry(value,path):
    rows=[l.split() for l in value.splitlines() if l.strip()]; found=[r for r in rows if len(r)==3 and r[2]==path]
    if len(found)!=1:raise ValueError('checksum entry missing/duplicate')
    return found[0][:2]
def verify_release(inrelease,keyring,allowed,root,now):
    output=root/'Release';output.unlink(missing_ok=True)
    p=subprocess.run(['gpgv','--keyring',str(keyring),'--status-fd','1','--output',str(output),str(inrelease)],capture_output=True,text=True,timeout=30)
    valid=[l.split() for l in p.stdout.splitlines() if l.startswith('[GNUPG:] VALIDSIG ')]
    primary={l[-1] for l in valid if len(l)>=12}
    if p.returncode or not primary or not primary<=set(allowed):raise ValueError('signature or signer rejected: '+p.stderr[-500:])
    data=fields(output.read_text())
    if data.get('Origin')!='Debian' or data.get('Codename')!='bookworm':raise ValueError('release identity')
    date=email.utils.parsedate_to_datetime(data['Date']);age=now-date
    if age < -dt.timedelta(hours=24) or age>dt.timedelta(days=180):raise ValueError('release freshness')
    if data.get('Valid-Until') and now>email.utils.parsedate_to_datetime(data['Valid-Until']):raise ValueError('release expired')
    return data,sorted(primary)
def unpack_sources(raw):
    dec=lzma.LZMADecompressor(format=lzma.FORMAT_XZ,memlimit=128*1024**2);data=dec.decompress(raw,max_length=128*1024**2+1)
    if not dec.eof or dec.unused_data or len(data)>128*1024**2:raise ValueError('Sources decompression limit')
    return data.decode('utf-8')
def source_record(text,name,version):
    selected=[]
    for s in text.split('\n\n'):
        if not s:continue
        d=fields(s)
        if d.get('Package')==name and d.get('Version')==version:selected.append(d)
    if len(selected)!=1:raise ValueError('source record selection')
    d=selected[0];directory=d['Directory']
    if not re.fullmatch(r'pool/main/[a-z0-9+.-]+/[a-z0-9+.-]+',directory):raise ValueError('source path')
    entries=[r.split() for r in d['Checksums-Sha256'].splitlines() if r.strip()]
    orig=[r for r in entries if len(r)==3 and re.fullmatch(re.escape(name)+r'_[0-9.]+\.orig\.tar\.(gz|xz|bz2)',r[2])]
    if len(orig)!=1:raise ValueError('orig archive selection')
    return directory,orig[0]
def main(root):
    home=root/'gnupg';home.mkdir(mode=0o700);keyring=root/'trusted.gpg'
    for name,fpr in KEYS.items():
        p=root/name;p.write_bytes(fetch('https://ftp-master.debian.org/keys/'+name,128*1024))
        info=subprocess.check_output(['gpg','--homedir',str(home),'--batch','--with-colons','--show-keys',str(p)],text=True)
        prim=[];pub=False
        for l in info.splitlines():
            f=l.split(':')
            if f[0]=='pub':pub=True
            elif f[0]=='fpr' and pub:prim.append(f[9]);pub=False
        if prim!=[fpr]:raise ValueError('key fingerprint mismatch')
        subprocess.run(['gpg','--homedir',str(home),'--batch','--import',str(p)],check=True,capture_output=True)
    keyring.write_bytes(subprocess.check_output(['gpg','--homedir',str(home),'--batch','--export',*KEYS.values()]))
    rel=root/'InRelease';rel.write_bytes(fetch(BASE+'dists/bookworm/InRelease',2*1024**2))
    data,signers=verify_release(rel,keyring,KEYS.values(),root,dt.datetime.now(dt.timezone.utc))
    emit(kind='debian_signed_release',sha256=sha(rel.read_bytes()),signers=signers,date=data['Date'],valid_until=data.get('Valid-Until'),trust='fingerprints pinned from installed Debian keyring and Debian publications')
    path='main/source/Sources.xz';h,size=hash_entry(data['SHA256'],path)
    raw=checked(fetch(BASE+'dists/bookworm/'+path,32*1024**2),h,size);text=unpack_sources(raw)
    emit(kind='debian_index',path=path,sha256=h,bytes=len(raw))
    for name,(version,pypi_hash) in TARGETS.items():
        directory,(h,size,file)=source_record(text,name,version)
        raw=checked(fetch(BASE+directory+'/'+file,32*1024**2),h,size)
        emit(kind='debian_source',package=name,version=version,filename=file,sha256=h,bytes=len(raw),pypi_sdist_sha256=pypi_hash,archive_equal=h==pypi_hash,authentication='DEBIAN_ARCHIVE_ONLY',promotion='BLOCKED')
        # Independent source bytes, not authentication of original PyPI publisher.
        from graph import source_members
        archive=root/file;archive.write_bytes(raw);members=source_members(archive)
        package='colorama' if name=='python-colorama' else name
        expected=json.loads(Path(__file__).with_name('source-hashes.json').read_text())[package]
        rows=[]
        for p,expected_hash in expected.items():
            candidates=[members[k] for k in (p,'src/'+p) if k in members]
            b=candidates[0] if len(candidates)==1 else None
            exact=b is not None and sha(b)==expected_hash
            lf=b.replace(b'\r\n',b'\n') if b is not None else None
            normalized=not exact and lf is not None and expected_hash in (sha(lf),sha(lf.replace(b'\n',b'\r\n')))
            rows.append(dict(path=p,exact=exact,line_endings_only=normalized,sha256=sha(b) if b is not None else None))
        emit(kind='debian_source_comparison',package=package,checks=rows,exact=sum(x['exact'] for x in rows),line_endings_only=sum(x['line_endings_only'] for x in rows),unresolved=[x['path'] for x in rows if not(x['exact'] or x['line_endings_only'])],promotion='BLOCKED')
    emit(kind='final',promotion='BLOCKED')
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-debian-chain-') as d:main(Path(d))
