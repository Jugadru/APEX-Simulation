"""Experimental one-request PNG worker. Not a sandbox or production replacement."""
import base64
import hashlib
import io
import json
import resource
import struct
import sys
import warnings

MAX_PNG = 32 * 1024 * 1024
MAX_PIXELS = 4096 * 4096
MAX_REQUEST = 2 * ((MAX_PNG + 2) // 3 * 4) + 4096

def strict_object(pairs):
    out = {}
    for k, v in pairs:
        if k in out:
            raise ValueError('duplicate key')
        out[k] = v
    return out

def decode(value):
    from PIL import Image
    if not isinstance(value, str) or len(value) > (MAX_PNG + 2) // 3 * 4:
        raise ValueError('invalid payload length')
    data = base64.b64decode(value, validate=True)
    if not 33 <= len(data) <= MAX_PNG or data[:16] != b'\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR':
        raise ValueError('PNG required')
    w, h = struct.unpack('>II', data[16:24])
    if not 0 < w <= 4096 or not 0 < h <= 4096 or w*h > MAX_PIXELS:
        raise ValueError('dimension limit')
    with warnings.catch_warnings():
        warnings.simplefilter('error', Image.DecompressionBombWarning)
        with Image.open(io.BytesIO(data), formats=['PNG']) as im:
            if im.size != (w, h) or getattr(im, 'n_frames', 1) != 1:
                raise ValueError('single frame only')
            im.verify()
        with Image.open(io.BytesIO(data), formats=['PNG']) as im:
            im.load()
            return im.convert('RGBA')

def handle(req):
    from PIL import ImageChops, __version__
    if type(req) is not dict or req.get('protocol') != 'apex-image-v1':
        raise ValueError('protocol')
    op = req.get('op')
    if op == 'inspect' and set(req) == {'protocol','op','a'}:
        a = decode(req['a'])
        return {'size':list(a.size),'rgba_sha256':hashlib.sha256(a.tobytes()).hexdigest(),'pillow':__version__}
    if op == 'compare' and set(req) == {'protocol','op','a','b'}:
        a,b=decode(req['a']),decode(req['b'])
        if a.size!=b.size: raise ValueError('dimension mismatch')
        hist=ImageChops.difference(a,b).histogram()
        return {'size':list(a.size),'equal':a.tobytes()==b.tobytes(),
                'channel_abs_sum':[sum(i*hist[j*256+i] for i in range(256)) for j in range(4)],
                'a_sha256':hashlib.sha256(a.tobytes()).hexdigest(),'b_sha256':hashlib.sha256(b.tobytes()).hexdigest(),
                'pillow':__version__}
    raise ValueError('operation or schema')

def main():
    resource.setrlimit(resource.RLIMIT_AS,(1536*1024**2,1536*1024**2))
    resource.setrlimit(resource.RLIMIT_CPU,(20,21))
    resource.setrlimit(resource.RLIMIT_CORE,(0,0))
    try:
        raw=sys.stdin.buffer.read(MAX_REQUEST+1)
        if len(raw)>MAX_REQUEST: raise ValueError('request too large')
        req=json.loads(raw,object_pairs_hook=strict_object,parse_constant=lambda x: (_ for _ in ()).throw(ValueError('constant')))
        print(json.dumps({'ok':True,'result':handle(req)},separators=(',',':')))
        return 0
    except Exception:
        print('{"ok":false,"error":"INVALID_REQUEST"}')
        return 2
if __name__=='__main__': raise SystemExit(main())
