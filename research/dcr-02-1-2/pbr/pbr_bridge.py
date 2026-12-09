"""Research-only PBR adapter. Trusted pinned Asset Factory algorithms, fixed job paths."""
import ctypes, errno, json, os, resource, runpy, socket, sys
from pathlib import Path
ASSETS=('gt','monoposto-2012','monoposto-moderno','endurance')
def restrict():
    lib=ctypes.CDLL('libseccomp.so.2',use_errno=True)
    lib.seccomp_init.argtypes=[ctypes.c_uint32];lib.seccomp_init.restype=ctypes.c_void_p
    lib.seccomp_syscall_resolve_name.argtypes=[ctypes.c_char_p];lib.seccomp_syscall_resolve_name.restype=ctypes.c_int
    lib.seccomp_rule_add.argtypes=[ctypes.c_void_p,ctypes.c_uint32,ctypes.c_int,ctypes.c_uint];lib.seccomp_rule_add.restype=ctypes.c_int
    lib.seccomp_load.argtypes=[ctypes.c_void_p];lib.seccomp_load.restype=ctypes.c_int
    lib.seccomp_release.argtypes=[ctypes.c_void_p]
    ctx=lib.seccomp_init(0x7fff0000)
    if not ctx: raise RuntimeError('seccomp init')
    try:
        for name in ('socket','connect','execve','execveat','ptrace','mount','umount2','unshare','setns','clone','clone3','fork','vfork','bpf','keyctl'):
            nr=lib.seccomp_syscall_resolve_name(name.encode())
            if nr<0 or lib.seccomp_rule_add(ctx,0x00050000|errno.EPERM,nr,0)!=0: raise RuntimeError(name)
        if lib.seccomp_load(ctx)!=0: raise RuntimeError('seccomp load')
    finally: lib.seccomp_release(ctx)
def pairs(items):
    out={}
    for k,v in items:
        if k in out: raise ValueError('duplicate key')
        out[k]=v
    return out
def main():
    resource.setrlimit(resource.RLIMIT_AS,(1536*1024**2,1536*1024**2))
    resource.setrlimit(resource.RLIMIT_CPU,(150,151))
    resource.setrlimit(resource.RLIMIT_CORE,(0,0))
    resource.setrlimit(resource.RLIMIT_FSIZE,(64*1024**2,64*1024**2))
    if os.getuid()==0 or os.geteuid()==0: raise ValueError('worker must not be privileged')
    restrict()
    raw=sys.stdin.buffer.read(4097)
    if len(raw)>4096: raise ValueError('request limit')
    req=json.loads(raw,object_pairs_hook=pairs)
    if type(req) is not dict or req.get('protocol')!='apex-pbr-v1': raise ValueError('protocol')
    op=req.get('op')
    if op=='probe' and set(req)=={'protocol','op'}:
        denied={}
        for label,fn in [('socket',lambda:socket.socket()),('exec',lambda:os.execve('/usr/bin/true',['true'],{})),('fork',os.fork),('outside_read',lambda:open(os.environ['APEX_OUTSIDE_SENTINEL']).read()),('outside_write',lambda:open(os.environ['APEX_OUTSIDE_SENTINEL'],'w')),('source_write',lambda:open('/source/forbidden-write-probe','x')),('home_read',lambda:open('/etc/passwd').read())]:
            try: fn();denied[label]=False
            except OSError: denied[label]=True
        Path('/job/probe').write_text('allowed')
        if not all(denied.values()): raise ValueError('sandbox probe failed')
        print(json.dumps({'ok':True,'denied':denied}));return
    if set(req)!={'protocol','op','asset'} or req.get('asset') not in ASSETS: raise ValueError('schema')
    asset=req['asset']
    if op=='package':
        script='/source/package_pbr.py'
        args=['/job/source','/job/bakes',asset,'fixture']
    elif op=='textures':
        script='/source/textures.py'
        args=['/job/textures','--asset',asset]
    else: raise ValueError('operation')
    sys.path.insert(0,'/source')
    sys.argv=[script,*args]
    runpy.run_path(script,run_name='__main__')
    print(json.dumps({'ok':True,'operation':op,'asset':asset}))
if __name__=='__main__': main()
