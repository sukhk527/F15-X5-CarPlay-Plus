import os, tempfile, shutil, subprocess, unittest
from pathlib import Path
root = Path(__file__).resolve().parents[1]

class Protection(unittest.TestCase):
    def test_parity(self):
        for folder in ('plugin','F15-PowerShell/Current','F15-PowerShell/Previous'):
            for file in ('boot.sh','restart.sh'):
                self.assertEqual((root/folder/file).read_bytes(),(root/'F15-PowerShell/Standard'/file).read_bytes())

    @unittest.skipUnless(shutil.which('ksh'), 'requires ksh')
    def test_recovery(self):
        with tempfile.TemporaryDirectory() as tmp:
            d=Path(tmp)/'carplaymenu'
            p=Path(tmp)/'Plugins/CarPlayMenu'
            d.mkdir()
            p.mkdir(parents=True)
            code=(root/'F15-PowerShell/guard.sh').read_text().replace('/var/opt/hmi/data/rw',tmp)
            def run(op,ok=True):
                r=subprocess.run(['ksh','-c','operation='+op+'\n'+code],capture_output=True)
                self.assertEqual(r.returncode==0,ok,r)
            run('safe',False)
            shutil.copy(root/'plugin/boot.sh',p)
            (p/'hud_only').touch()
            (d/'cluster').write_text('kombi')
            run('safe',False)
            (d/'cluster').write_text('most')
            run('status')
            flag=d/'safe_mode'
            self.assertFalse(flag.exists())
            flag.symlink_to(d/'cluster')
            run('safe',False)
            flag.unlink()
            run('safe')
            run('safe')
            self.assertEqual(flag.read_text(),'1\n')
            self.assertEqual((d/'cluster').read_text(),'most')
            self.assertEqual(len(list(d.iterdir())),2)

    def test_launchers(self):
        with tempfile.TemporaryDirectory() as tmp:
            mock=Path(tmp)/'System32/OpenSSH/ssh.exe'
            mock.parent.mkdir(parents=True)
            mock.write_text('#!/bin/sh\necho "$@" >> "$HOME/calls"\n')
            mock.chmod(0o755)
            (Path(tmp)/'ssh').symlink_to(mock)
            env=dict(os.environ,HOME=tmp,SystemRoot=tmp,USERPROFILE=tmp,PATH=tmp+':'+os.environ['PATH'])
            calls=Path(tmp)/'calls'
            cmds=[['sh','Start-Mac.command']]
            if shutil.which('pwsh'): cmds.append(['pwsh','-NoProfile','-File','Setup.ps1'])
            for cmd in cmds:
                for value in ('YES','YeS','yes'):
                    calls.write_text('')
                    result=subprocess.run(cmd,cwd=root,env=env,input='1\n'+value+'\n\n',text=True,capture_output=True)
                    self.assertIn('Which instrument cluster',result.stdout)
                    self.assertEqual(calls.read_text(),'')
                for answer in ['6\n\n','6\nSAFE\n','1\n\nN\n','1\nNO\n','1\ny\nn\n','5\n1\nNO\n']:
                    calls.write_text('')
                    result=subprocess.run(cmd,cwd=root,env=env,input=answer,text=True,capture_output=True)
                    self.assertEqual(result.returncode,0,result.stderr)
                    self.assertEqual('operation=safe' in calls.read_text(),'SAFE' in answer)
                    self.assertEqual('operation=status' in calls.read_text(),answer.startswith('6'))
                    if answer.startswith(('1','5')):
                        self.assertIn('BimmerCode backs up coding only',result.stdout)
                        self.assertIn('Have you completed a separate FSC backup',result.stdout)
                        if answer.startswith(('1\n\n','1\ny\n')):
                            self.assertIn('Please enter YES or N.',result.stdout)
                        self.assertIn('Installation cancelled',result.stdout)
                        self.assertEqual(calls.read_text(),'')
