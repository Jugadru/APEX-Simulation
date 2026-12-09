import base64, hashlib, json, os, pathlib, struct, subprocess, sys, tempfile, unittest, zlib
from image_client import call
WORKER=pathlib.Path(__file__).with_name('image_worker.py')
PYTHON=os.environ.get('APEX_IMAGE_PYTHON',sys.executable)
EXPECTED=os.environ.get('APEX_EXPECT_PILLOW')
def png(w,h,raw):
    def chunk(kind,data): return struct.pack('>I',len(data))+kind+data+struct.pack('>I',zlib.crc32(kind+data))
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(b'\0'+raw[i*w*4:(i+1)*w*4] for i in range(h))))+chunk(b'IEND',b'')
def enc(b): return base64.b64encode(b).decode()
def request(op='inspect',**kw): return json.dumps(dict(protocol='apex-image-v1',op=op,**kw)).encode()
A=bytes([1,2,3,4,5,6,7,8]); B=bytes([1,2,3,9,6,4,7,8]); P=enc(png(2,1,A)); Q=enc(png(2,1,B))
class Tests(unittest.TestCase):
    def good(self,b):
        r=call(PYTHON,WORKER,b); self.assertTrue(r['ok']); return r['result']
    def reject(self,b): self.assertEqual(call(PYTHON,WORKER,b),{'ok':False,'error':'INVALID_REQUEST'})
    def test_inspect(self):
        r=self.good(request(a=P)); self.assertEqual(r['rgba_sha256'],hashlib.sha256(A).hexdigest()); self.assertEqual(r['size'],[2,1])
        if EXPECTED: self.assertEqual(r['pillow'],EXPECTED)
    def test_equal(self):
        r=self.good(request('compare',a=P,b=P)); self.assertTrue(r['equal']); self.assertEqual(r['channel_abs_sum'],[0]*4)
    def test_diff_alpha_and_rgb(self):
        r=self.good(request('compare',a=P,b=Q)); self.assertFalse(r['equal']); self.assertEqual(r['channel_abs_sum'],[1,2,0,5])
    def test_2048_texture(self):
        raw=bytes([127,128,255,255])*(2048*1024); p=enc(png(2048,1024,raw)); r=self.good(request(a=p)); self.assertEqual(r['rgba_sha256'],hashlib.sha256(raw).hexdigest())
    def test_bad_base64(self): self.reject(request(a='***'))
    def test_truncated(self): self.reject(request(a=enc(png(2,1,A)[:40])))
    def test_invalid_crc(self):
        b=bytearray(png(2,1,A)); b[29]^=1; self.reject(request(a=enc(b)))
    def test_non_png(self): self.reject(request(a=enc(b'GIF89a'+b'0'*50)))
    def test_oversize(self): self.reject(request(a=enc(png(4097,1,b''))))
    def test_mismatch(self): self.reject(request('compare',a=P,b=enc(png(1,1,A[:4]))))
    def test_extra_field(self): self.reject(request(a=P,path='/etc/passwd'))
    def test_duplicate(self): self.reject(b'{"protocol":"apex-image-v1","op":"inspect","a":"x","a":"y"}')
    def test_unknown_operation(self): self.reject(request('exec',a=P))
    def test_wrong_protocol(self): self.reject(b'{"protocol":"v0","op":"inspect","a":"x"}')
    def test_malformed_json(self): self.reject(b'{')
    def test_constant(self): self.reject(b'{"protocol":"apex-image-v1","op":"inspect","a":NaN}')
    def test_timeout(self):
        with tempfile.TemporaryDirectory() as d:
            p=pathlib.Path(d)/'stall.py'; p.write_text('import time; time.sleep(10)')
            with self.assertRaises(subprocess.TimeoutExpired): call(PYTHON,p,b'{}',timeout=.1)
    def test_recovery(self): self.reject(b'[]'); self.good(request(a=P))
    def test_independent_processes(self): self.assertEqual(self.good(request(a=P)),self.good(request(a=P)))
if __name__=='__main__': unittest.main(verbosity=2)
