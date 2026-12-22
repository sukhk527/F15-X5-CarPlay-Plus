# Guided setup v1.1.0-beta.7

Beta.7 recognizes standard base and 6WB logs alongside tagged 6WA logs.
Capture works without reinstalling. The startup guard applies only to base and 6WB. The confirmed F15 6WA + HUD payload remains V6F1 without this guard. No reinstall is needed for 6WA. See docs/setup/Upstream-beta7.md.

Answer two questions using your vehicle equipment list.

1. Select your cluster (1 Base, 2 6WA, 3 6WB).
2. Select factory windshield HUD (1 Yes, 2 No). Choose Yes even if switched off.

6WA uses custom graphics and automatic terminal routing. Only 6WA with
factory HUD has been road tested. 6WB with HUD defaults to both displays.
Without HUD, 6WB uses cluster guidance. Base uses automatic detection
without HUD and analog HUD routing with HUD.

For 6WB windshield guidance alone, select the 6WB windshield-only option from
the main menu (option 5 on either platform), then confirm 6WB and HUD. Use the same
mode on resume or upgrade. Conflicting saved profiles or manual hud_inst
overrides stop installation. HUD-only installation means guidance without
an HMI patch and does not require a windshield display.

Base and 6WB profiles are experimental. They use the unchanged upstream MOST renderer
from commit f700dea235f363228d11362765a719434bff2965 (v1.5.5). Custom 6WA graphics,
motion controls and enhanced logging do not apply. Base has no dedicated
renderer. A compatible MOST HUDTerminal is required and some cars may show
nothing. Check native BMW guidance first. A successful install only confirms
software placement. Stop if the selected profile differs from the dry run.
Use the same selection for upgrades and resume. Never force a profile change.

# BMW F15 X5 CarPlay Plus · v1.1.0-beta.1

This prerelease adds guided setup for Windows and macOS. The navigation plugin is unchanged from v1.0.0 (V6F1). If it already works in your car, no reinstall is needed.

Download **CarPlayPlus-Setup-v1.1.0-beta.1.zip** under Assets, extract the entire folder and read START-HERE.txt. Double-click **Start-Windows.cmd** or **Start-Mac.command**. Choose **4** for an offline file check.

- Windows guided setup supports clean installation and calibration recovery. It checks the reference firmware and original files before installation.
- Both launchers offer a dry run, confirmation, backups and a way to resume missing calibration after a successful installation.
- The target is an F15 X5 with 6WA, factory HUD, NBT Evo iDrive 6 2403A, working CarPlay and authorized SSH access over ENET.

**Testing limits** — The launcher workflows have been simulated. First-time Windows installation on a clean head unit is experimental. F16 X6 compatibility remains unconfirmed. The 6WB and base clusters are untested. Factory removal requires the macOS or Linux procedure.

# BMW F15 X5 CarPlay Plus • v1.0.0

First public release for NBT Evo and the 6WA cluster. Includes adaptive maneuver and lane graphics, junctions, an enlarged countdown bar and experimental GPS marker tilt. The internal build ID is V6F1. If you already installed beta 2, you do not need to reinstall.

**Compatibility** — Road-tested on an F15 X5 with 6WA and iDrive 6. The F16 X6 is included on the basis of shared 6WA hardware and awaits independent confirmation. Verify the head unit, cluster and HUD configuration. 6WB and base clusters remain untested on both models.

[Installation and recovery](https://github.com/sukhk527/F15-X5-CarPlay-Plus/blob/v1.0.0/README.md) · [Volunteer to test](https://github.com/sukhk527/F15-X5-CarPlay-Plus/issues/new/choose)

- For macOS or Linux, download the source archive with the prebuilt plugin.
- For Windows, the PowerShell archive upgrades a matching existing 6WA MOST installation only. Review the firmware checks before installation.
- Open the HTML preview locally to explore the layout without connecting to a car.

The road log confirmed all twelve countdown levels, three- and four-lane guidance and marker tilt in both directions. The session ended during guidance. Arrival clearing and windshield HUD appearance were not independently verified. Lane data depends on the phone. The GPS marker can lag during bends.

## What moves
The outlined marker shows recent GPS course change relative to the preceding course.
It does not indicate absolute heading, steering angle or the next road. On a right
bend the previous course shifts to the left. The turn instruction stays independent.
In the automatic upper panel, beyond the approach window from the next maneuver with no lanes,
valid RMC samples can move the marker by 15 or 30 degrees either way. It stays
upright on straight roads, at low speed (below 6 knots), on invalid data or after
about 1.7 seconds without a fresh sample. Sharp jumps above 35 degrees are rejected.
The lane and close-up views keep their previous behavior. No continuous 360-degree animation.

## Installation and test
Use only in Park, stable power, ENET connected, CarPlay disconnected. Preserve backups.
On macOS or Linux in this folder run each step separately. Stop on errors.
    
    shasum -a 256 -c SHA256SUMS
    sh carplay-advanced.sh install --hud --cluster most --dry-run
    sh carplay-advanced.sh install --hud --cluster most

Reconnect CarPlay. The new hud_e7_tilt setting defaults on when absent and
ignores the old hud_e_tilt value. If lower or legacy modes are saved, return
to adaptive mode. The commands below assume hud_v6a is unset or off.

    sh layout.sh tilt

For upright automatic mode use sh layout.sh auto. Reconnect after changes.
F15.ps1 in this tree is the Windows logging and layout helper only. Use
.\F15.ps1 tilt or .\F15.ps1 auto for the equivalent layout change.

Validate while parked. Follow the phone and road signs if the display disagrees.
Try gentle bends in both directions on a long leg without lane guidance. Have
a passenger observe. Verify that the arrow recenters and lane guidance takes over.
In Park before disconnecting use sh capture.sh carplay or .\F15.ps1 tiltlog.
With debug logging enabled, look for GPS marker rotation and panel tilt lines.
Logs can contain precise coordinates, times and destinations. Never upload them
or vehicle backups to the repository. Keep the private Windows installer separate.
Reinstall the last known-good version to revert. Auto alone disables rotation.

## Offline checks
Run gcc tests/tilt.c -o /tmp/tilt-test && /tmp/tilt-test </dev/null
and python3 tests/check_v6d.py. See build.sh for the ARM build.
Before release report tested firmware, units, day/night contrast, recentering,
lane transitions and failures. Do not claim compatibility with other cars.

## v1.0.0 approach
Phase 3 starts the detailed approach at up to 800 m. Other phases retain 300 m.
The left bar drains toward its top in twelve steps. Convex mode uses a dim track.
The preview simulates phase 3 at 800 m. These thresholds are estimates.
Lane selection still depends on phone data. GPS tilt and U-turn geometry are unchanged.

## v1.0.0 • cluster spacing
In cruise the marker ends higher to clear the odometer. During lane preview the
turn cue sits beside the position arrow. The lane row and road share a center.
Approach timing and phone lane choices are unchanged. Check both sides of
the 800 m phase 3 transition while a passenger observes.
