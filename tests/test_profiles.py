import unittest
from test_installer import Base

class Profiles(Base, unittest.TestCase):
    def check_profile(self, name, car):
        args = ('install','--kind','id6','--mode','hud','--cluster','most','--f15-profile',name)
        folder = self.p['SETTINGS']
        self.assertIn('F15 profile '+name+' ', self.run_script(*args,'--dry-run'))
        self.assertFalse((folder/'hud_f15_profile').exists())
        self.run_script(*args,'--setup-mode','upgrade','--dry-run',rc=1)
        self.run_script(*args,'--setup-mode','first')
        self.run_script(*args,'--setup-mode','first','--dry-run',rc=1)
        self.run_script(*args,'--setup-mode','upgrade','--dry-run')
        self.run_script(*args,'--setup-mode','upgrade')
        self.assertEqual((folder/'hud_f15_profile').read_text().strip(),name)
        self.assertEqual((folder/'hud_car').read_text().strip(),car)
        self.assertEqual((folder/'hud_box').exists(), name in ('6wa','6wa_nohud'))
        self.run_script(*args,'--dry-run')
        self.run_script(*args[:-1], 'base' if name=='6wa' else '6wa','--dry-run',rc=1)

    def test_correct_nohud(self):
        args=('install','--kind','id6','--mode','hud','--cluster','most','--f15-profile')
        self.run_script(*args,'6wa')
        folder=self.p['SETTINGS']
        marker=folder/'hud_f15_profile'
        renderer=self.p['PLUGIN']/'librghook.so'
        before=renderer.read_bytes()
        change=(*args,'6wa_nohud','--setup-mode','upgrade')
        self.run_script(*args,'6wa_nohud','--dry-run',rc=1)
        (folder/'hud_box').write_text('0 0 1 1')
        self.run_script(*change,'--dry-run',rc=1)
        (folder/'hud_box').write_text('40 20 140 120')
        renderer.write_bytes(b'wrong')
        self.run_script(*change,'--dry-run',rc=1)
        renderer.write_bytes(before)
        self.assertIn('Profile correction planned',self.run_script(*change,'--dry-run'))
        self.assertEqual(marker.read_text().strip(),'6wa')
        self.run_script(*change)
        self.assertEqual(marker.read_text().strip(),'6wa_nohud')
        self.assertEqual((folder/'hud_car').read_text().strip(),'6wa')
        self.assertEqual((folder/'hud_box').read_text().strip(),'40 20 140 120')
        self.assertEqual(renderer.read_bytes(),before)
        self.run_script(*args,'6wa','--setup-mode','upgrade','--dry-run',rc=1)

    def test_safe_mode_blocks_reinstall(self):
        args = ('install','--kind','id6','--mode','hud','--cluster','most','--f15-profile','6wa')
        self.run_script(*args)
        flag = self.p['SETTINGS'] / 'safe_mode'
        flag.write_text('1')
        self.run_script(*args, '--dry-run', rc=1)
        self.run_script(*args, rc=1)
        self.assertTrue(flag.exists())

    def test_guided_status(self):
        self.run_script('install','--kind','id6','--mode','hud','--cluster','most','--f15-profile','6wa_nohud')
        status=self.run_script('status')
        self.assertNotIn('missing:', status)
        for field in ('hud_f15_profile=6wa_nohud','hud_car=6wa','hud_box=40 20 140 120','cluster=most'):
            self.assertIn(field,status)
        (self.p['PLUGIN']/'libCarPlayMenu.so').unlink()
        self.assertIn('missing: libCarPlayMenu.so', self.run_script('status'))

    def test_reference(self): self.check_profile('6wa','6wa')
    def test_analog_nohud(self): self.check_profile('6wa_nohud','6wa')
    def test_windshield(self): self.check_profile('hud_only','hud_only')
    def test_digital(self): self.check_profile('6wb','6wb')
    def test_digital_hud(self): self.check_profile('6wb_hud','6wb_hud')
    def test_base(self): self.check_profile('base','auto')
    def test_base_hud(self): self.check_profile('base_hud','6wa')
