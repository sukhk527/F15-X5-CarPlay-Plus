# Back up NBT Evo activations before changing the head unit

> **Using BimmerCode?** BimmerCode can back up and restore ECU coding. It cannot export or restore FSC activations. If you only have a BimmerCode backup, cancel setup and export your FSCs separately with E-Sys or ask a BMW specialist.


Restoring individual FSCs requires compatible files and a tool such as E-Sys. This installer cannot restore activations. Option 7 saves raw stores. E-Sys cannot import those files directly. Raw restoration is unproven.

## Read both raw stores with option 7

Park with stable power, close coding tools, disconnect CarPlay and connect ENET. Open **Start-Mac.command** or **Start-Windows.cmd** and choose **7**. Verify the SSH fingerprint against your own car and enter the head unit password when prompted. No installed plugin is required. This action only reads files on the car. It never installs, restarts, restores or changes coding.

The guided installation path also takes a fresh snapshot before staging software. If it fails, stop and preserve your existing backups. No other installation path should be assumed to do this automatically.

| Source | Original path | Local file |
| --- | --- | --- |
| hu-omap | `/var/opt/sys/persistence/early/pers_NBTCarHUSwt` | `pers_NBTCarHUSwt` |
| KISS | `/var/opt/sys/persistence/kiss/SWT` | `SWT` |

Each run creates a unique folder under **~/F15-FSC-Backups** on Mac or **%USERPROFILE%\\F15-FSC-Backups** on Windows. The reader uses a binary SSH stream, checks lengths and matching repeated reads, rejects empty or blank stores and writes **SHA256SUMS**. Only folders with **COMPLETE.txt** passed all checks. Each source has a 64 MiB limit. The two stores are read in sequence, so keep coding tools closed. A successful copy can still contain pre-existing damage or missing activations.

Keep a second copy on encrypted private storage. Files are unencrypted on disk. Never post raw stores, activation files, certificates, VINs or partial captures. These files stay outside the normal log and installer folders.

## Export individual codes and certificates separately

The two raw stores are the complete files identified by [upstream issue #122](https://github.com/st1ng/nbtevo-carplay-advanced/issues/122). Copying them back has **not** been demonstrated to restore activations. Setup does not enumerate accepted applications, validate activation status or generate individual .fsc files. For a recovery record, follow the upstream E-Sys steps before installation or ask a qualified specialist.

1. In E-Sys, open **Expert Mode → FSC-Extended**, set diagnostic address **0x63**, select **Identify** and confirm **HU_NBT2**. Stop if the identification differs.
2. Run **GetStatus**. Save the application list, including upgrade indices and status, privately.
3. For every accepted application, enter the application number and its upgrade index. Use **GetFSC → Read → Save**. Keep uniquely named files and check each against the list.
4. Save the certificates using **GetFSCCert** and **GetSigCert**. Preserve original .fsc files separately. Do not use StoreFSC or StoreFSCCert during backup.
5. Save FA, SVT and head-unit coding separately. A coding backup alone does not establish that FSCs were saved.

If the head unit is already missing activations, preserve any older backups. Do not overwrite system files or repeatedly reboot. Consult a BMW specialist. There is no automatic restore option.
