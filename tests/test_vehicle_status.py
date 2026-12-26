import unittest, subprocess, tempfile
from pathlib import Path
root = Path(__file__).resolve().parents[1]
def sample(change=None, clean=False):
    script=(root/'F15-PowerShell/guard.sh').read_text()
    assert "'" not in script
    with tempfile.TemporaryDirectory() as tmp:
        for name in ('/var/opt/hmi/data/rw/carplaymenu','/var/opt/hmi/data/rw/Plugins/CarPlayMenu','/bin/start_screen.sh','/dev/shmem/carplaymenu.log','/opt/hmi/ID5/data/ro/version.txt'):
            script=script.replace(name,tmp+'/'+name.split('/')[-1])
        files={'carplaymenu/'+k:v for k,v in dict(cluster='most',hud_car='6wa',hud_box='40 20 140 120',hud_f15_profile='6wa_nohud',boot_strikes='0',debug_log='1',hud_guidance='1').items()}
        files.update({'CarPlayMenu/'+k:'1' for k in ['hud_only','librghook.so','restart.sh']})
        files.update({'CarPlayMenu/boot.sh':'HSTABLE','carplaymenu/mm-ipod':'wrapper','start_screen.sh':'CarPlayMenu/boot.sh','carplaymenu.log':'boot guard: the HMI ran 120 s, this boot counts as good','version.txt':'NBTEvo_ID5_2403_Release-ID5_2403-525-2403A-Build-1'})
        if clean: files={}
        files.update(change or {})
        for k,v in files.items():
            if v is None: continue
            p=Path(tmp)/k
            p.parent.mkdir(exist_ok=True)
            p.write_text(v)
        return subprocess.check_output(['sh','-c','operation=report\n'+script],text=True)
class Report(unittest.TestCase):
    def test_report(self):
        self.assertIn('CHECKS PASSED',sample())
        self.assertIn('No installation detected',sample(clean=True))
        for file,value,label in [('carplaymenu/boot_pending','','PENDING'),('carplaymenu/safe_mode','1','SAFE MODE FLAGGED'),('carplaymenu/hud_box','bad','REVIEW SETTINGS'),('version.txt',None,'REVIEW SETTINGS'),('carplaymenu.log',None,'REVIEW SETTINGS'),('carplaymenu/boot_strikes','1','REVIEW SETTINGS'),('CarPlayMenu/restart.sh',None,'Incomplete')]:
            out=sample({file:value})
            self.assertIn(label,out)
            self.assertNotIn('CHECKS PASSED',out)
    def test_menus(self):
        win=(root/'Setup.ps1').read_text().split("@'\n")[1].split("\n'@")[0]
        mac=(root/'Start-Mac.command').read_text().split("'MENU'\n")[1].split('\nMENU')[0]
        self.assertEqual(win,mac)
