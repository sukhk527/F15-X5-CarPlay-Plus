# BMW F15 X5 CarPlay Plus

Show Apple CarPlay turn-by-turn directions in the BMW F15 X5 instrument cluster and, where equipped, the factory head-up display (HUD). This fork of [st1ng/nbtevo-carplay-advanced](https://github.com/st1ng/nbtevo-carplay-advanced) includes the upstream integration and guided installers for Windows and macOS. You only need this package.

**[GitHub Releases](https://github.com/sukhk527/F15-X5-CarPlay-Plus/releases) · [Choose your cluster](#choose-your-cluster) · [Install](#install) · [Capture logs](#capture-logs)**

**Confirmed on the road** — F15 X5 with NBT Evo iDrive 6, 6WA and factory HUD. Base, 6WB and 6WA without a HUD remain experimental. The F16 X6 with equivalent equipment may work, but compatibility is unconfirmed.

## What changed in v1.1.0-beta.7

| If you already have… | What to do |
| --- | --- |
| Working 6WA guidance from v1.0.0 (V6F1) | Keep it installed. All 13 files in the 6WA installation package match V6F1. |
| Base or 6WB on beta.6 | Use macOS to upgrade if you want the newer standard renderer and startup protection. Keep your original equipment selections. |
| Any supported profile and you only want better logs | Extract beta.7 on your computer and use the new capture tools. No vehicle changes are needed. |
| An unknown or incomplete installation | Use **2** to inspect the head unit. Keep the backups and resolve any conflicting settings before continuing. |

> **Startup protection differs by cluster.** Base and 6WB include a startup guard adapted from [upstream 2.0.0-rc.1](https://github.com/st1ng/nbtevo-carplay-advanced/releases/tag/v2.0.0-rc.1). After three consecutive failed starts, the next boot skips the plugin links. Short power cycles can also count. Both 6WA profiles retain the original V6F1 startup scripts, which lack this newer protection.

## Choose your cluster

Check the vehicle equipment list before starting. The installer asks two questions and uses the answers to select the files and settings. It cannot identify the physical cluster for you.

1. **Which instrument cluster is installed?** Choose **1** Base, **2** 6WA or **3** 6WB.
2. **Is a factory windshield HUD installed?** Choose **1** Yes or **2** No. If you normally switch the HUD off, still answer Yes if it is fitted.

| Cluster | Factory HUD | Answers | Saved profile | Expected behavior |
| --- | --- | --- | --- | --- |
| Base | No | 1 → 2 | `base` | Looks for a compatible MOST navigation display. Guidance may be unavailable. |
| Base | Yes | 1 → 1 | `base_hud` | Uses upstream analog HUD routing. Check the windshield and cluster separately. |
| 6WA | No | 2 → 2 | `6wa_nohud` | Uses the custom F15 layout and automatic display routing. Untested without HUD. |
| **6WA** | **Yes** | **2 → 1** | `6wa` | **Road-tested configuration** with custom F15 graphics and automatic routing. |
| 6WB | No | 3 → 2 | `6wb` | Uses the digital cluster layout without a windshield copy. |
| 6WB | Yes | 3 → 1 | `6wb_hud` | Sends guidance to the digital cluster and copies it to the HUD. |

**6WB windshield only** — Start from main menu **5**, then choose 6WB and Yes. This selects `hud_only` and leaves out the cluster copy. Use the same menu for recovery. The installer also uses the term *HUD-only installation* for guidance without an HMI patch. That installation mode applies to all six combinations, even cars without a windshield display.

### Base and 6WB

These profiles use the [upstream v1.5.5 MOST renderer](https://github.com/st1ng/nbtevo-carplay-advanced/tree/v1.5.5). Base has no dedicated graphics layout. Check whether factory BMW Navigation already shows directions before testing. A successful software installation cannot add missing display hardware. On Base with HUD, the internal setting `hud_car=6wa` selects upstream analog routing. It does not install the custom 6WA graphics.

On 6WB, the renderer hides road icons on the affected layout and shortens long street names to fit the available width. [Upstream testers confirmed this on an F36](https://github.com/st1ng/nbtevo-carplay-advanced/issues/98). F15 confirmation is pending. [Irregular distance updates reported on another F15 build](https://github.com/st1ng/nbtevo-carplay-advanced/issues/89#issuecomment-7736326034) remain unverified here.

### 6WA guidance preview

Both 6WA profiles use V6F1 with the F15 picture box `40 20 140 120`. During cruise, distance appears beside the upcoming maneuver above the direction marker. When lane guidance takes over, distance moves to the lower left. A countdown bar beside the junction shows the remaining approach. These previews illustrate 6WA only.

| Daytime · White | Nighttime · Amber |
| --- | --- |
| **Cruise**<br>![Daytime cruise. The distance and next turn appear above the current direction marker.](docs/cluster/cruise-day.png) | **Cruise**<br>![Nighttime cruise. The distance and next turn appear above the current direction marker.](docs/cluster/cruise.png) |
| **Lane guidance**<br>![Daytime lane guidance. The right lane is highlighted and the distance moves to the lower left.](docs/cluster/lanes-day.png) | **Lane guidance**<br>![Nighttime lane guidance. The right lane is highlighted and the distance moves to the lower left.](docs/cluster/lanes.png) |
| **Approaching a fork**<br>![Daytime approaching a fork. The junction fills the center and the bar on the left counts down.](docs/cluster/fork-day.png) | **Approaching a fork**<br>![Nighttime approaching a fork. The junction fills the center and the bar on the left counts down.](docs/cluster/fork.png) |

These are simulations. Download [preview.html](preview.html) and open the saved file locally to explore day and night colors, turns, lanes and roundabouts.

- **F15 layout.** The marker clears the odometer line. The next-turn cue sits apart from the lane arrows so it is easier to count lanes.
- **Intersection detail.** When the phone supplies branch angles, the display can show alternative roads alongside the highlighted route. The detailed approach can begin up to 800 m out during guidance phase 3. Other phases use 300 m.
- **Experimental marker rotation.** Recent GPS course changes can tilt the cruise marker by 15° or 30°. It can lag a bend. It returns upright at low speed or when valid samples stop. It does not measure steering angle.

## Install

### Before connecting

- Confirm **NBT Evo iDrive 6**, working CarPlay and authorized root SSH access over ENET at `169.254.199.99`. You need an ENET cable, OpenSSH Client, the head unit password and a trusted fingerprint for your own vehicle. This package does not activate CarPlay, enable SSH or change vehicle coding.
- The reference firmware is `NBTEvo_ID5_2403_Release-ID5_2403-525-2403A-Build-1`. Windows first installation checks the reference 2403A firmware and original files. Mac checks a broader set of builds. Stop if the firmware or installation plan is unexpected.
- Park with stable power, keep the head unit awake, disconnect CarPlay and close coding tools. Keep ENET connected until installation finishes. Changes affect head-unit startup. Preserve all backups.

### Get the package

Once **v1.1.0-beta.7** appears on GitHub Releases, open **Assets** and download **CarPlayPlus-Setup-v1.1.0-beta.7.zip**. The ZIP contains both installers, the prebuilt plugin and the previews. Extract the entire folder to a new writable location. Read [START-HERE.txt](START-HERE.txt) before opening a launcher.

| Task | Windows 10 or 11 | macOS |
| --- | --- | --- |
| Launch | Extract All, then double-click **Start-Windows.cmd** | Extract in Finder, then double-click **Start-Mac.command** |
| 1 | First install on a clean unit | First install or upgrade |
| 2 | Read car settings | Check installation status |
| 3 | Resume calibration | Resume calibration |
| 4 | Verify offline | Verify offline |
| 5 | 6WB windshield only | 6WB windshield only |
| 0 | Exit | Exit |
| Keep these backups | `%USERPROFILE%\F15-HUD-Backups` | `BACKUP` inside the extracted folder |

Windows uses 64-bit Windows PowerShell 5.1 and OpenSSH Client. No WSL or Git is required. Approve downloaded scripts only if you trust the package. On Mac, use the normal macOS approval controls. Leave system security protections enabled.

![Windows and Mac installer menus](docs/setup/Menus-beta7.png)

Open [Menus-beta7.html](docs/setup/Menus-beta7.html) from the extracted folder to try the setup offline. The walkthrough simulates both launchers without contacting a car.

### Run setup

1. Choose **4** to verify package files offline. Reopen the launcher and connect ENET.
2. Select **1** for normal installation, then answer the two equipment questions. For the confirmed 6WA with HUD, the complete sequence is **1 → 2 → 1**.
3. Verify the SSH fingerprint against your own head unit before entering its password. Stop on a mismatch. Multiple prompts are normal.
4. Review the dry run. It may upload temporary files. Confirm iDrive 6, HUD-only mode, MOST, the expected profile, adequate space and successful checks. Press Enter to cancel or type `YES` to proceed.
5. Wait for installation and calibration to finish. Keep the backup directory and installer output. Both launchers have been tested in simulation. First installation on a clean Windows-connected head unit still needs vehicle testing.

If installation succeeded but calibration was interrupted, choose **3** with the same equipment answers. For windshield-only mode, use **5 → 3**. Confirm with `RESUME` on Windows or `SET` on Mac. Recovery checks the saved profile and fills missing values. Stop on conflicting values or a missing profile marker. Do not overwrite settings or copy 6WA coordinates to other clusters.

### Check guidance in iDrive

Reconnect CarPlay while parked. Start an Apple Maps route and check the maneuver, street and distance on each display. Cancel the route and confirm guidance clears. Follow road signs and the main navigation display if guidance differs. Have a passenger observe moving tests.

For the optional settings menu, restart iDrive while parked and open **Media/Radio → CarPlay Advanced Settings** from the BMW home screen. The menu requires BMW Apps (A4A) coding. Check **CarPlay directions in HUD**, leave **Car and HUD type** consistent with your selected profile and use **HUD effects → HUD debug log** for temporary diagnostics.

## How it works

The installer sets up a startup hook and a wrapper around `mm-ipod`. The selected MOST library reads CarPlay guidance from the iPhone and sends drawing and text commands to the car’s navigation display. The phone supplies maneuvers and lane recommendations. It cannot identify your actual lane. This integration displays guidance symbols and text. It does not project a live map or patch the iDrive 6 HMI executable.

## Capture logs

Enable debug logging if available. For a BMW comparison, keep CarPlay connected without a phone route. Run BMW Navigation, park and save the BMW log **before disconnecting**. End BMW guidance, reconnect CarPlay and repeat with Apple Maps. Use one capture per leg from the extracted project folder.

| Leg | Mac Terminal | Windows PowerShell |
| --- | --- | --- |
| BMW Navigation | `sh capture.sh bmw` | `.\F15.ps1 bmw` |
| CarPlay | `sh capture.sh carplay` | `.\F15.ps1 carplay` |

The helpers print the saved path. They capture selected settings, startup state and the previous and current raw logs when available. Counts cover only the current segment. Standard base and 6WB logs now report HUD traffic, route and lane messages, drawing requests, text writes and refusals. Tagged 6WA logs also include swaps, junction events and GPS counters. A drawing request alone cannot confirm what appeared on screen.

Disable debug logging after testing. Logs may include precise locations and destinations. Keep raw logs, passwords, VINs and backups private.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Installer stops on existing files | Keep the backup. Windows first install requires a clean unit. Use macOS for a compatible upgrade. |
| No directions on a base cluster | Compare native BMW Navigation and review terminal registration in the log. Some displays lack a compatible navigation surface. |
| 6WB text cuts off or updates lag | Note the road name length, distance, time and affected display. Standard logs lack precise timing. A passenger video can help. |
| No settings menu | Check BMW Apps coding and restart iDrive. Guidance takes effect on the next CarPlay connection. |
| `safe_mode=1` on base or 6WB | Stop testing. Preserve backups and inspect `boot_guard.log` before reinstalling. |
| Existing settings conflict with the selected profile | Check the equipment list and previous installation. Manual `hud_inst` overrides block setup. Do not delete files to bypass a check. |

See [upstream changes and display diagnostics](docs/setup/Upstream-beta7.md) for the evidence behind each profile.

## Update or uninstall

For an update on macOS, extract the new release into a separate folder, retain the previous backups and repeat verification, dry run and installation. Recheck saved settings after reconnecting.

Windows guided setup supports first installs and calibration recovery only. For removal use macOS or Linux with the project folder and your backups.

To remove the plugin, choose **one** of the following while parked with stable power and CarPlay disconnected.

```sh
# Remove the installation and its settings
sh carplay-advanced.sh uninstall

# Alternatively, remove it but keep the settings for a later reinstall
sh carplay-advanced.sh uninstall --keep-config
```

Follow the restart prompt and check `sh carplay-advanced.sh status`. If an operation fails, preserve the installer output and backup directories. Avoid manually overwriting head-unit system files.

## Build and test

The prebuilt plugin is included. Developers rebuilding it need Zsh, Clang, LLD and the tools listed in [build.sh](build.sh). The build uses stand-in libraries and requires no BMW firmware files. Run from the project root on macOS or Linux.

```sh
./build.sh
python3 -m unittest discover -s tests
python3 tests/check_v6b.py
python3 tests/check_v6d.py
```

See [release notes](RELEASE-NOTES.md) for GPS behavior and limitations. Offline tests cannot establish vehicle compatibility.

## Feedback and testers

If you own an F15 X5 with a **6WB or base cluster**, please open a [new issue in this fork](https://github.com/sukhk527/F15-X5-CarPlay-Plus/issues/new) with **[Tester]** in the title. F16 X6 owners with 6WA are also welcome.

Include your model year, cluster type, iDrive version, whether you have a factory HUD and what BMW Navigation currently shows on each display. You can volunteer without installing anything. Use the experimental profile matching your hardware.

Please keep VINs, unedited driving logs, GPS coordinates, destinations and vehicle backups out of public issues.

## Credits and license

Thanks to [st1ng](https://github.com/st1ng) for creating [nbtevo-carplay-advanced](https://github.com/st1ng/nbtevo-carplay-advanced), the NBT Evo CarPlay integration this fork builds on.

### Upstream contributors

- [ghackt](https://github.com/ghackt) fixed iAP2 connectivity, improved 6WB detection, windshield HUD support and text handling, and added firmware support, menu controls and the `check` action.
- [FreZZZeR](https://github.com/FreZZZeR) contributed `hud_box`, `hud_hide`, the F30 Build 66 scan and documentation.
- [Barlows](https://github.com/Barlows) added full-screen CarPlay support for 1607.
- [michalkulesza](https://github.com/michalkulesza) contributed support for build 1811.
- **tangshijiao** contributed Chinese menu and UTF-16 text support and helped identify 6WB clusters during setup.
- **drk9106** helped with F06 text fields and the iDrive 6 touchpad.
- **nedelcovicileo-gif** provided feedback on the F10 6WB cluster.

### Vehicle testing

Thanks to the owners who tested the upstream integration and shared logs, handle maps and files.

- **cfrogjump** (F25), **mrmilankd** (F31), **judirado-byte** and **jdog-35** (F32)
- **Barlows** (F20), **itstheodor** (F36) and **Sir-Gordon** (F06)
- **orionroad**, **F31-6MT**, **Zhilongluo**, **jskmsn-sketch** and **ONSS12**

### Projects and references

- **nanaisu** documented the HMI plugin interface, MOST/DSI client, HUD layout and Ethernet KOMBI routing in [NBT-AAD](https://github.com/Sq00ky/Supra-iDrive6-Android-Auto). The integration also uses its captured route graph.
- **Yalozo** developed [NBT-AAD USB Tools](https://github.com/Yalozo/nbt-aad-usb-tools), the basis for the installer’s pre-installation checks.
- [Mapbox Navigation SDK for iOS](https://github.com/mapbox/mapbox-navigation-ios) v0.40.0 supplied the ISC-licensed maneuver and lane drawings converted to HUD polygons.
- [ftojke/BMW-iDrive6-CarPlay-HUD](https://github.com/ftojke/BMW-iDrive6-CarPlay-HUD), [JayJay3071/nbt-android-auto](https://github.com/JayJay3071/nbt-android-auto), [luka-dev/mib2q-carplay-rgi](https://github.com/luka-dev/mib2q-carplay-rgi) and [f-io/LIVI](https://github.com/f-io/LIVI) shared findings and data formats that helped the upstream project.

### License

This fork retains the [PolyForm Noncommercial License 1.0.0](LICENSE) and the third-party terms in [NOTICE](NOTICE).
