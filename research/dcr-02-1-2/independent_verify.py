"""Independent-engine experiment: no pypi-attestations or sigstore Python imports."""
import base64,hashlib,json,re,subprocess,sys,tempfile,urllib.request,urllib.parse
from pathlib import Path
from hosted import verify,run,INDEX
def emit(**x):print(json.dumps(x,sort_keys=True),flush=True)
def load(url):
    with urllib.request.urlopen(url,timeout=40) as r:
        if urllib.parse.urlsplit(r.geturl()).hostname!='pypi.org':raise ValueError('origin')
        b=r.read(4*1024**2+1)
    if len(b)>4*1024**2:raise ValueError('provenance size')
    return json.loads(b)
def convert(a,filename,digest):
    if a['version']!=1:raise ValueError('attestation version')
    v=a['verification_material'];e=a['envelope']
    for x in (v['certificate'],e['statement'],e['signature']):
        if not base64.b64decode(x,validate=True):raise ValueError('empty material')
    statement=json.loads(base64.b64decode(e['statement'],validate=True))
    if statement['_type']!='https://in-toto.io/Statement/v1' or statement['predicateType']!='https://docs.pypi.org/attestations/publish/v1':raise ValueError('statement type')
    subject=statement['subject']
    if len(subject)!=1 or subject[0]['name']!=filename or subject[0]['digest']['sha256']!=digest:raise ValueError('subject mismatch')
    if not v['transparency_entries']:raise ValueError('transparency required')
    return {'mediaType':'application/vnd.dev.sigstore.bundle.v0.3+json','verificationMaterial':{'certificate':{'rawBytes':v['certificate']},'tlogEntries':v['transparency_entries']},'dsseEnvelope':{'payloadType':'application/vnd.in-toto+json','payload':e['statement'],'signatures':[{'sig':e['signature']}]}}
def main(root,cosign):
    receipt=json.loads(Path(__file__).with_name('all-wheel-receipt.json').read_text())
    row=next(x for x in receipt['wheels'] if x['sha256']=='5f56499c1a74d2b862beb0c33b8016f99d095858455df9d21583bbbc1c15b582')
    lock=root/'input.lock';lock.write_text(f"{row['name']}=={row['version']} --hash=sha256:{row['sha256']}\n")
    run([sys.executable,'-I','-m','pip','download','--no-deps','--no-cache-dir','--index-url',INDEX,'--only-binary=:all:','--require-hashes','--dest',root,'-r',lock],root)
    rows=verify(root,root/'verified.lock')
    if rows[row['name']]['sha256']!=row['sha256']:raise ValueError('wheel mismatch')
    p=root/row['filename'];url='https://pypi.org/integrity/'+ '/'.join(urllib.parse.quote(row[k],safe='') for k in ('name','version','filename'))+'/provenance'
    obj=load(url)
    # Policy pins repository independently; no trust in publisher fields supplied by PyPI.
    expected=r'^https://github\.com/python-pillow/Pillow/\.github/workflows/[^@]+@refs/(tags|heads)/[^ ]+$'
    candidates=[]
    for b in obj['attestation_bundles']:
        for a in b['attestations']:
            try:candidates.append(convert(a,p.name,row['sha256']))
            except (KeyError,ValueError):continue
    if not candidates:raise ValueError('no valid-format publish candidate')
    def verify_blob(bundle,artifact,identity):
        q=subprocess.run([cosign,'verify-blob-attestation','--bundle',str(bundle),'--certificate-identity-regexp',identity,'--certificate-oidc-issuer','https://token.actions.githubusercontent.com','--type','https://docs.pypi.org/attestations/publish/v1',str(artifact)],capture_output=True,text=True,timeout=180)
        return q.returncode,(q.stdout+q.stderr)[-2000:]
    for i,b in enumerate(candidates):
        bundle=root/f'{i}.json';bundle.write_text(json.dumps(b))
        rc,msg=verify_blob(bundle,p,expected)
        emit(kind='cosign_candidate',index=i,returncode=rc,output=msg)
        if rc==0:
            bad=root/'tampered.whl';bad.write_bytes(p.read_bytes()+b'altered')
            t,_=verify_blob(bundle,bad,expected);w,_=verify_blob(bundle,p,r'^https://github\.com/pypa/pip/.*$')
            emit(kind='independent_verifier',wheel_sha256=row['sha256'],positive=rc,tampered=t,wrong_identity=w,promotion='BLOCKED',scope='single CP313 wheel; independent implementation, shared Sigstore trust ecosystem')
            if t==0 or w==0:raise ValueError('negative control failed')
            return
    raise ValueError('independent verification not established')
if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='apex-cosign-') as d:main(Path(d),sys.argv[1])
