"""Compare actual pinned upstream tools, not a second implementation."""
import hashlib,json,os,pathlib,shutil,struct,subprocess,sys,tempfile,zlib
from pathlib import Path
SRC=Path(sys.argv[1]).resolve()
BRIDGE=Path(__file__).with_name('pbr_bridge.py').resolve()
CAND=Path(sys.argv[2]).absolute()
OLD=Path(sys.argv[3]).absolute()
ASSETS=('gt','monoposto-2012','monoposto-moderno','endurance')
def run(cmd,**kw):
    p=subprocess.run([str(x) for x in cmd],capture_output=True,timeout=240,**kw)
    if p.returncode: raise RuntimeError(str(cmd[:3])+': '+(p.stdout+p.stderr).decode(errors='replace')[-2000:])
    return p.stdout
def emit(**kw): print(json.dumps(kw,sort_keys=True),flush=True)
def isolated(job,op,asset=None,expect=True):
    # Only the staged working directory is writable. No home, /etc, or repository root.
    cmd=['sudo','unshare','--net','--','setpriv','--reuid',str(os.getuid()),'--regid',str(os.getgid()),'--clear-groups','--','bwrap','--unshare-all','--share-net','--die-with-parent','--new-session','--clearenv',
         '--ro-bind','/usr','/usr','--ro-bind','/lib','/lib','--ro-bind','/lib64','/lib64',
         '--ro-bind','/opt/hostedtoolcache','/opt/hostedtoolcache',
         '--ro-bind',str(CAND.parent.parent),str(CAND.parent.parent),
         '--ro-bind',str(SRC),'/source','--ro-bind',str(BRIDGE.parent),'/bridge',
         '--bind',str(job),'/job','--proc','/proc','--dev','/dev','--tmpfs','/tmp',
         '--chdir','/job','--setenv','PATH','/usr/bin:/bin','--setenv','LANG','C.UTF-8',
         str(CAND),'-I','-B','/bridge/pbr_bridge.py']
    req={'protocol':'apex-pbr-v1','op':op}
    if asset is not None:req['asset']=asset
    p=subprocess.run(cmd,input=json.dumps(req).encode(),capture_output=True,timeout=240)
    if expect:
        if p.returncode: raise RuntimeError('isolated failure '+(p.stdout+p.stderr).decode(errors='replace')[-2000:])
        result=json.loads(p.stdout);assert result['ok'] is True;return result
    if p.returncode==0: raise ValueError('expected rejection')
    return p.stderr.decode(errors='replace')[-1000:]
def png(path,w,h,channels,rows):
    def chunk(k,b):return struct.pack('>I',len(b))+k+b+struct.pack('>I',zlib.crc32(k+b))
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6 if channels==4 else 2,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(b'\0'+r for r in rows)))+chunk(b'IEND',b''))
def fixture(job,asset='gt',bad=None):
    b=job/'bakes';t=job/'source'/'textures';b.mkdir(parents=True);t.mkdir(parents=True)
    w=h=2048
    for level in range(4):
        stem=f'apex-{asset}-lod{level}'
        (b/(stem+'.json')).write_text('{"fixture":true}\n')
        for name,rgb in [('albedo',(55,100,155)),('normal-projected',(127,128,255)),('normal-self',(128,127,255)),('roughness',(64,64,64)),('metallic',(200,200,200)),('emissive',(12,23,34))]:
            c=4 if name=='albedo' else 3
            pix=bytes(rgb+((0 if bad=='coverage' and level==0 else 255,) if c==4 else ()))
            row=pix*w; rows=[row]*h
            if name=='normal-projected':
                count=1024 if bad=='normal' and level==0 else 16
                rows=rows[:]; invalid=bytes((127,128,0))*count+row[count*3:]
                for y in range(128,128+(1024 if bad=='normal' and level==0 else 16)): rows[y]=invalid
            png(b/(stem+'-'+name+'.png'),w,h,c,rows)
        png(t/f'fixture-lod{level}-ao.png',w,h,3,[bytes((180,181,182))*w]*h)
def files(job,sub):return {p.relative_to(job/sub).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in (job/sub).rglob('*') if p.is_file()}
def direct(py,job,op,asset):
    if op=='package':args=[job/'source',job/'bakes',asset,'fixture'];script='package_pbr.py'
    else:args=[job/'textures','--asset',asset];script='textures.py'
    return run([py,'-I','-B','-c','import runpy,sys; p=sys.argv.pop(1); sys.path.insert(0,sys.argv.pop(1));sys.argv[0]=p;runpy.run_path(p,run_name="__main__")',SRC/script,SRC,*args])
def cross(a,b,sub):
    # Decode both in the candidate, compare native mode, dimensions and raw pixels; no tolerance.
    prog='''import pathlib,sys,json,hashlib
from PIL import Image
def pixels(root):
 out={}
 for p in pathlib.Path(root).rglob("*.png"):
  with Image.open(p) as i: out[str(p.relative_to(root))]=[i.mode,list(i.size),hashlib.sha256(i.tobytes()).hexdigest()]
 return out
a,b=map(pixels,sys.argv[1:]);print(json.dumps({"count":len(a),"equal":a==b,"different":[k for k in a if a[k]!=b.get(k)]}));'''
    return json.loads(run([CAND,'-I','-c',prog,a/sub,b/sub]))
def main():
    with tempfile.TemporaryDirectory(prefix='apex-pbr-research-') as d:
        d=Path(d);probe=d/'probe';probe.mkdir();emit(kind='sandbox',**isolated(probe,'probe'))
        for op,assets in [('package',('gt',)),('textures',ASSETS)]:
            sub='bakes' if op=='package' else 'textures'
            for asset in assets:
                group=d/(op+'-'+asset);group.mkdir()
                a,b,c=[group/n for n in ('direct','isolated','historical')]
                for p in (a,b,c):p.mkdir()
                if op=='package':
                    fixture(a,asset);shutil.copytree(a,b,dirs_exist_ok=True);shutil.copytree(a,c,dirs_exist_ok=True)
                direct(CAND,a,op,asset);isolated(b,op,asset);direct(OLD,c,op,asset)
                same=files(a,sub)==files(b,sub)
                pix=cross(c,b,sub)
                emit(kind='comparison',op=op,asset=asset,exact_bytes=same,files=len(files(b,sub)),cross_version=pix)
                if not same or not pix['equal']:raise ValueError('equivalence regression')
        for reason,expected in [('coverage','Incomplete albedo coverage'),('normal','Normal projection outside tolerance')]:
            job=d/('reject-'+reason);job.mkdir();fixture(job,bad=reason)
            message=isolated(job,'package','gt',False)
            if expected not in message:raise ValueError('wrong rejection: '+message)
            emit(kind='negative_control',case=reason,status='PASS')
        emit(kind='final',promotion='BLOCKED',status='PASS')
if __name__=='__main__': main()
