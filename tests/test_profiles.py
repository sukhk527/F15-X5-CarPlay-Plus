import unittest
from test_installer import Base

class Profiles(Base, unittest.TestCase):
    def check_profile(self, name, car):
        args = ('install','--kind','id6','--mode','hud','--cluster','most','--f15-profile',name)
        folder = self.p['SETTINGS']
        self.assertIn('F15 profile '+name+' ', self.run_script(*args,'--dry-run'))
        self.assertFalse((folder/'hud_f15_profile').exists())
        self.run_script(*args)
        self.assertEqual((folder/'hud_f15_profile').read_text().strip(),name)
        self.assertEqual((folder/'hud_car').read_text().strip(),car)
        self.assertEqual((folder/'hud_box').exists(), name in ('6wa','6wa_nohud'))
        self.run_script(*args,'--dry-run')
        self.run_script(*args[:-1], 'base' if name=='6wa' else '6wa','--dry-run',rc=1)

    def test_reference(self): self.check_profile('6wa','6wa')
    def test_analog_nohud(self): self.check_profile('6wa_nohud','6wa')
    def test_windshield(self): self.check_profile('hud_only','hud_only')
    def test_digital(self): self.check_profile('6wb','6wb')
    def test_digital_hud(self): self.check_profile('6wb_hud','6wb_hud')
    def test_base(self): self.check_profile('base','auto')
    def test_base_hud(self): self.check_profile('base_hud','6wa')
