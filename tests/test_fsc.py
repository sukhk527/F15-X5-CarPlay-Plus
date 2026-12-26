import os, unittest, tempfile, shutil, subprocess, hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]

class Backup(unittest.TestCase):
    def exercise(self,cmd):
        with tempfile.TemporaryDirectory() as tmp:
            d=Path(tmp)
            mock=d/'System32/OpenSSH/ssh.exe'
            mock.parent.mkdir(parents=True)
            mock.write_text("""#!/bin/sh
case "$*" in *" -O check "*|*" -O exit "*|*"-fN "*) exit 0 ;; esac
for arg do remote=$arg; done
if [ "$remote" = "-s" ]; then
    read -r start
    IFS= read -r remote
fi
echo called >> "$HOME/requests"
[ "$remote" = "$(cat "$ROOT/F15-PowerShell/fsc-read.txt")" ] || exit 91
cat "$HOME/raw"
exit "$FAIL"
""")
            mock.chmod(0o755)
            (d/'ssh').symlink_to(mock)
            env=dict(os.environ,ROOT=str(ROOT),HOME=tmp,USERPROFILE=tmp,SystemRoot=tmp,PATH=tmp+':'+os.environ['PATH'])
            a=bytes(range(256))*513+b'\xff\x00\r\n'
            b=b'\x00test\x1a\xff\x00\n'
            def frame(x,y):
                return b'F15FSC1 OMAP %d\n'%len(x)+x+x+b'END1\nF15FSC1 KISS PAIR\n'+y+b'NEXT2\n'+y+b'END2\n'
            wire=frame(a,b)
            for payload,rc,ok in [(wire,0,True),(wire,0,True),(wire.replace(b'NEXT2',b'BADXX'),0,False),(wire,1,False),(wire[:-6],0,False),(wire+b'X',0,False),(b'Banner\n'+wire,0,False),(wire.replace(b,b'Z'*len(b),1),0,False),(frame(b'',b),0,False),(frame(a,b'\xff\0'),0,False)]:
                (d/'raw').write_bytes(payload)
                base=d/'F15-FSC-Backups'
                before=set(base.glob('*'))
                r=subprocess.run(cmd,cwd=ROOT,env=dict(env,FAIL=str(rc)),input='7\n',capture_output=True,text=True,timeout=20)
                self.assertEqual(r.returncode==0,ok,r)
                dest,=set(base.glob('*'))-before
                self.assertEqual((dest/'COMPLETE.txt').exists(),ok)
                if ok:
                    for name,data in [('pers_NBTCarHUSwt',a),('SWT',b)]:
                        self.assertEqual((dest/name).read_bytes(),data)
                        self.assertIn(hashlib.sha256(data).hexdigest()+'  '+name,(dest/'SHA256SUMS').read_text())
                    self.assertFalse(list(dest.glob('*.partial')))
            requests=d/'requests'
            requests.write_text('')
            (d/'raw').write_bytes(wire[:-5])
            sequence='1\nyes\n2\n1\n'
            result=subprocess.run(cmd,cwd=ROOT,env=dict(env,FAIL='0'),input=sequence,capture_output=True,text=True,timeout=20)
            self.assertNotEqual(result.returncode,0)
            self.assertEqual(requests.read_text(),'called\n')
            self.assertIn('Reading both FSC stores',result.stdout)
    def test_mac(self):self.exercise(['sh','Start-Mac.command'])
    @unittest.skipUnless(shutil.which('pwsh'),'requires pwsh')
    def test_windows(self):self.exercise(['pwsh','-NoProfile','-File','Setup.ps1'])
    def test_reader(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)
            s=(ROOT/'F15-PowerShell/fsc-read.txt').read_text().replace('on -f hu-omap ','').replace('/bin/ksh','/bin/sh').replace('/var/opt/sys/persistence/early/',tmp+'/').replace('/var/opt/sys/persistence/kiss/',tmp+'/')
            (p/'pers_NBTCarHUSwt').write_bytes(b'AB')
            self.assertNotEqual(subprocess.run(['sh','-c',s],capture_output=True).returncode,0)
            self.assertNotIn('wc ',s.split('exit 43;')[1])
            (p/'SWT').write_bytes(b'C')
            self.assertEqual(subprocess.check_output(['sh','-c',s]),b'F15FSC1 OMAP 2\nABABEND1\nF15FSC1 KISS PAIR\nCNEXT2\nCEND2\n')
