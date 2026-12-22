"""Synthetic SSH output. No network or vehicle required."""
import os, shutil, subprocess, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TAG = 'V6F1 start=42 ms=10 part=1 seq=2 lost=0 '
HUD = 'CarPlayMenu: HUD out  fkt 21d op 6 len 30'
STD = HUD+'\nRG 0x5202 0=42\nlanes 0: 1/0/90\nCarPlayMenu: HUD seen 0101>2021 fkt 227 op d'
CASES = [('CarPlayMenu: HUD out  fkt 210 op 6\nCarPlayMenu: HUD out  fkt 211 op 6\nCarPlayMenu: HUD in   0101>2001 fkt 211 op f len 2','Text writes 1 | format writes 1 | text/format refusals 1'),
         (STD,'standard records 4 | tagged lines 0 | HUD 2 | route 1 | lane messages 1'),
         (TAG+HUD+'\n'+TAG+'D3 NMEA test','tagged lines 2 | HUD 1'),
         (STD+'\n'+TAG+HUD,'standard records 4 | tagged lines 1 | HUD 3'),
         ('','No recognized current records')]

@unittest.skipUnless(os.name=='posix','POSIX mock SSH')
class Formats(unittest.TestCase):
    def run_capture(self, ps=None):
        with tempfile.TemporaryDirectory() as d:
            home=Path(d)
            mock=home/('System32/OpenSSH/ssh.exe' if ps else 'ssh')
            mock.parent.mkdir(parents=True,exist_ok=True)
            mock.write_text('#!/bin/sh\ncat "$HOME/fixture"\n')
            mock.chmod(0o755)
            env=dict(os.environ, HOME=d, USERPROFILE=d, SystemRoot=d, PATH=d+':'+os.environ['PATH'])
            cmd=['pwsh','-NoProfile','-File',ps] if ps else ['sh','capture.sh']
            for body,expected in CASES:
                fixture='--- SETTINGS ---\nhud_f15_profile=6wb_hud\n--- PREVIOUS ---\n'+TAG+HUD+'\n--- CURRENT ---\n'+body+'\n'
                (home/'fixture').write_text(fixture)
                res=subprocess.run(cmd+['carplay'],cwd=ROOT,env=env,text=True,capture_output=True,timeout=15)
                self.assertIn("hud_f15_profile=6wb_hud",res.stdout)
                self.assertIn(expected,res.stdout,res.stderr)
                self.assertEqual(res.returncode,0 if body or ps else 1)
                self.assertIn(fixture,[f.read_text() for f in home.rglob('carplay-*.log')])
                if body==STD:
                    self.assertNotIn('Tagged only',res.stdout)
                    self.assertIn('bar updates 1 | outgoing shapes 1',res.stdout)
                if 'NMEA' in body:self.assertIn('NMEA 1',res.stdout)
    def test_mac(self):self.run_capture()
    @unittest.skipUnless(shutil.which('pwsh'),'PowerShell unavailable')
    def test_windows(self):
        for ps in ['F15.ps1','F15-PowerShell/F15.ps1']: self.run_capture(ps)
