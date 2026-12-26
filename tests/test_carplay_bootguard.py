"""The bootloop guard in the CarPlayMenu plugin's boot.sh: failed boots in a row (boot_pending left over) -> safe mode at 3, the plugin
disabled at 3 more only in full mode; a good boot (the plugin deleted boot_pending) resets the count. Runs the real boot.sh with ksh
on folders in a temp dir (CPM_DIR / CPM_PLUGIN_DIR / CPM_LOG); no switch files, so it makes no links."""
import time
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

BOOT = Path(__file__).resolve().parents[1] / 'F15-PowerShell/Standard/boot.sh'
KSH = shutil.which('ksh')


@unittest.skipUnless(KSH, 'no ksh')
class BootGuard(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.d = self.tmp / 'carplaymenu'
        self.pl = self.tmp / 'Plugins/CarPlayMenu'
        self.d.mkdir()
        self.pl.mkdir(parents=True)
        (self.pl / 'CarPlayMenu.manifest').write_text('m')
        self.log = self.tmp / 'log'

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def boot(self, good=False, hmi_running=False, mmipod_running=False, pidin_fails=False):
        """One boot: boot.sh, then (good) the plugin deleting boot_pending after its minute. hmi_running: a fake pidin that lists
        HmiMain3D (boot.sh run by the installer on a running unit)."""
        env = dict(os.environ, CPM_DIR=str(self.d), CPM_PLUGIN_DIR=str(self.pl), CPM_LOG=str(self.log),
                   CPM_HUD_STABLE_S='2', CPM_HUD_STEP_S='1', CPM_HUD_GIVEUP_S='5')     # the turn-by-turn watcher, in seconds
        bin_ = self.tmp / 'bin'
        bin_.mkdir(exist_ok=True)
        # HmiMain3D: listed when hmi_running, else from the file hmi_up once a test writes it (the HMI coming up after boot.sh);
        # hmi_up "crash" gives a new process id at every call (an HMI that keeps restarting)
        up = self.tmp / 'hmi_up'
        hmi = ('echo "12345 HmiMain3D"' if hmi_running else
               'if [ -f %s ]; then read p < %s; if [ "$p" = crash ]; then n=0; [ -f %s.n ] && read n < %s.n; n=$((n+1)); '
               'echo $n > %s.n; p=$((1000+n)); fi; echo " pid tid name"; echo "$p 1 /hmi/bin/HmiMain3D 10r CONDVAR"; fi'
               % ((up,) * 5))
        body = 'exit 1\n' if pidin_fails else 'case "$2" in\nHmiMain3D) %s ;;\nmm-ipod) %s ;;\nesac\n' % (
            hmi, 'echo "54321 mm-ipod"' if mmipod_running else ':')
        (bin_ / 'pidin').write_text('#!/bin/sh\n' + body)
        (bin_ / 'pidin').chmod(0o755)
        env['PATH'] = f'{bin_}:{env["PATH"]}'
        subprocess.run([KSH, str(BOOT)], env=env, check=True)
        if good:
            (self.d / 'boot_pending').unlink(missing_ok=True)

    def strikes(self):
        return int((self.d / 'boot_strikes').read_text())

    def safe(self):
        return (self.d / 'safe_mode').exists()

    def enabled(self):
        return (self.pl / 'CarPlayMenu.manifest').exists()

    def test_good_boots_never_trip(self):
        for _ in range(5):
            self.boot(good=True)
        self.assertEqual(self.strikes(), 0)
        self.assertFalse(self.safe())
        self.assertTrue(self.enabled())

    def test_one_failed_boot_changes_nothing(self):
        self.boot()                 # failed (boot_pending left)
        self.boot(good=True)
        self.assertEqual(self.strikes(), 1)
        self.boot(good=True)
        self.assertEqual(self.strikes(), 0)
        self.assertFalse(self.safe())
        self.assertTrue(self.enabled())

    def test_three_failed_boots_safe_mode(self):
        for _ in range(3):
            self.boot()
        self.assertFalse(self.safe())
        self.boot(good=True)        # sees the 3rd failure
        self.assertTrue(self.safe())
        self.assertTrue(self.enabled())
        self.assertIn('SAFE MODE', self.log.read_text())
        self.boot(good=True)        # safe mode is sticky across good boots
        self.assertTrue(self.safe())

    def test_failing_in_safe_mode_disables_plugin(self):
        (self.d / 'safe_mode').write_text('1')
        for _ in range(3):
            self.boot()
        self.assertTrue(self.enabled())
        self.boot()
        self.assertFalse(self.enabled())
        self.assertTrue((self.pl / 'CarPlayMenu.manifest.disabled').exists())
        self.assertFalse((self.d / 'boot_pending').exists())   # disabled plugin: nobody would delete it

    def test_restart_to_apply_is_not_a_failure(self):
        # the plugin's onRestart deletes boot_pending and safe_mode before rebooting
        (self.d / 'safe_mode').write_text('1')
        self.boot()
        (self.d / 'boot_pending').unlink()
        (self.d / 'safe_mode').unlink()
        self.boot(good=True)
        self.assertEqual(self.strikes(), 0)
        self.assertFalse(self.safe())

    def test_run_while_hmi_is_up_is_not_a_boot(self):
        self.boot(good=True)        # a good boot: count 0, boot_pending gone after the plugin's minute
        self.boot(hmi_running=True)  # the installer's relink
        self.assertFalse((self.d / 'boot_pending').exists())
        self.assertEqual(self.strikes(), 0)
        self.assertIn('not a boot', self.log.read_text())
        self.boot(good=True)
        self.assertEqual(self.strikes(), 0)

    def wait_for(self, text, limit=15):
        end = time.time() + limit
        while time.time() < end:
            if self.log.exists() and text in self.log.read_text():
                return
            time.sleep(0.2)
        self.fail('not in the log: ' + text)

    def test_hud_only_menu_cannot_clear_watcher(self):
        (self.pl / 'hud_only').touch()
        self.boot(good=True)
        self.assertTrue((self.d / 'hud_boot_pending').exists())
        self.boot()
        self.assertEqual(self.strikes(), 1)

    def test_hud_only_good_boot_by_its_own_watcher(self):
        # the turn-by-turn install: the menu may never start, so boot.sh's watcher deletes hud_boot_pending once the HMI ran long enough
        (self.pl / 'hud_only').write_text('1')
        self.boot()
        self.assertTrue((self.d / 'hud_boot_pending').exists())
        self.assertIn('a good boot once the HMI runs 2 s', self.log.read_text())
        (self.tmp / 'hmi_up').write_text('777\n')
        self.wait_for('the HMI ran 2 s, this boot counts as good')
        self.assertFalse((self.d / 'hud_boot_pending').exists())
        (self.tmp / 'hmi_up').unlink()      # the next boot: the HMI not up yet
        self.boot()
        self.assertEqual(self.strikes(), 0)
        self.assertFalse(self.safe())

    def test_hud_only_three_failed_boots_safe_mode(self):
        # the HMI never runs (a watchdog reset before it, every time): hud_boot_pending stays, three in a row -> safe mode, no links
        (self.pl / 'hud_only').write_text('1')
        for i in range(3):
            self.boot()
            self.wait_for('stays marked' if i == 0 else 'failed boots in a row: %d' % i)
        self.assertFalse(self.safe())
        self.boot()
        self.assertTrue(self.safe())
        self.assertIn('SAFE MODE', (self.d / 'boot_guard.log').read_text())
        self.assertIn('safe mode: no links', self.log.read_text())
        self.assertTrue(self.enabled())

    def test_hud_only_hmi_that_keeps_restarting_is_a_failed_boot(self):
        # a new process id at every look: never the same one for 2 s, so the boot stays marked
        (self.pl / 'hud_only').write_text('1')
        self.boot()
        (self.tmp / 'hmi_up').write_text('crash\n')
        self.wait_for('did not run 2 s in 5 s: this boot stays marked')
        self.assertTrue((self.d / 'hud_boot_pending').exists())
        (self.tmp / 'hmi_up').unlink()
        self.boot()
        self.assertEqual(self.strikes(), 1)

    def test_hud_only_restart_asked_is_not_a_failure(self):
        (self.pl / 'hud_only').write_text('1')
        self.boot()
        (self.d / 'restart_asked').write_text('1')
        self.boot()
        self.assertEqual(self.strikes(), 0)

    def test_garbage_count(self):
        (self.d / 'boot_strikes').write_text('x\n')
        self.boot()
        self.boot(good=True)
        self.assertEqual(self.strikes(), 1)


if __name__ == '__main__':
    unittest.main()
