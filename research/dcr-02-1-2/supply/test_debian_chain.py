import datetime as dt,email.utils,lzma,subprocess,tempfile,unittest
from pathlib import Path
from debian_chain import *
class TestChain(unittest.TestCase):
    @classmethod
    def setUpClass(c):
        c.tmp=tempfile.TemporaryDirectory();c.root=Path(c.tmp.name);c.home=c.root/'gpg';c.home.mkdir(mode=0o700)
        c.gpg=['gpg','--homedir',str(c.home),'--batch','--pinentry-mode','loopback','--passphrase','']
        subprocess.run(c.gpg+['--quick-gen-key','APEX synthetic archive <fixture@example.invalid>','ed25519','sign','1d'],check=True,capture_output=True)
        out=subprocess.check_output(c.gpg+['--with-colons','--list-keys'],text=True);c.fpr=next(l.split(':')[9] for l in out.splitlines() if l.startswith('fpr:'))
        c.keyring=c.root/'fixture.gpg';c.keyring.write_bytes(subprocess.check_output(c.gpg+['--export',c.fpr]));c.now=dt.datetime.now(dt.timezone.utc)
    @classmethod
    def tearDownClass(c):c.tmp.cleanup()
    def sign(self,body):
        p=self.root/'plain';p.write_text(body);r=self.root/'InRelease';r.unlink(missing_ok=True)
        subprocess.run(self.gpg+['--yes','--output',str(r),'--clearsign',str(p)],check=True,capture_output=True);return r
    def body(self,**kw):
        d={'Origin':'Debian','Codename':'bookworm','Date':email.utils.format_datetime(self.now),'Valid-Until':email.utils.format_datetime(self.now+dt.timedelta(days=1))};d.update(kw);return ''.join(f'{k}: {v}\n' for k,v in d.items())
    def verify(self,p,allowed=None):return verify_release(p,self.keyring,allowed or [self.fpr],self.root,self.now)
    def test_valid(self):self.assertEqual(self.verify(self.sign(self.body()))[1],[self.fpr])
    def test_tampered(self):
        p=self.sign(self.body());p.write_bytes(p.read_bytes().replace(b'Codename: bookworm',b'Codename: fakebook'))
        with self.assertRaises(ValueError):self.verify(p)
    def test_wrong_signer(self):
        with self.assertRaises(ValueError):self.verify(self.sign(self.body()),['0'*40])
    def test_expired(self):
        with self.assertRaises(ValueError):self.verify(self.sign(self.body(**{'Valid-Until':email.utils.format_datetime(self.now-dt.timedelta(days=1))})))
    def test_stale(self):
        with self.assertRaises(ValueError):self.verify(self.sign(self.body(Date=email.utils.format_datetime(self.now-dt.timedelta(days=181)))))
    def test_wrong_codename(self):
        with self.assertRaises(ValueError):self.verify(self.sign(self.body(Codename='sid')))
    def test_duplicate_field(self):
        with self.assertRaises(ValueError):self.verify(self.sign(self.body()+'Origin: Other\n'))
    def test_checksum(self):self.assertEqual(checked(b'abc',sha(b'abc'),3),b'abc')
    def test_bad_hash(self):
        with self.assertRaises(ValueError):checked(b'abc','0'*64,3)
    def test_bad_size(self):
        with self.assertRaises(ValueError):checked(b'abc',sha(b'abc'),4)
    def test_missing_entry(self):
        with self.assertRaises(ValueError):hash_entry('a 3 x','y')
    def test_duplicate_entry(self):
        with self.assertRaises(ValueError):hash_entry('a 3 x\na 3 x','x')
    def test_source(self):
        text='Package: svgwrite\nVersion: 1.4.3-1\nDirectory: pool/main/s/svgwrite\nChecksums-Sha256:\n '+sha(b'abc')+' 3 svgwrite_1.4.3.orig.tar.gz\n'
        self.assertEqual(source_record(unpack_sources(lzma.compress(text.encode())),'svgwrite','1.4.3-1')[1][0],sha(b'abc'))
    def test_unsafe_path(self):
        with self.assertRaises(ValueError):source_record('Package: svgwrite\nVersion: 1.4.3-1\nDirectory: ../../etc\nChecksums-Sha256:\n a 1 svgwrite_1.4.3.orig.tar.gz','svgwrite','1.4.3-1')
if __name__=='__main__':unittest.main(verbosity=2)
