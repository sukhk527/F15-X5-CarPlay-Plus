> Historical F15 development notes. See [v1.0.0-beta.1](RELEASE-NOTES.md) for the current layout and GPS tilt behavior.

# BMW X5 F15 / 6WA CarPlay HUD profile

This is an experimental, car-specific build based on upstream CarPlay Advanced Settings v1.5.3. It targets the 2017 BMW X5 F15 with an NBT Evo iDrive 6 head unit and a 6WA cluster.

## What the evidence establishes

The maintainer-confirmed handle map for this cluster is:

```text
1 0x0c 0x10 0x0d 4 5 0
```

That means frame 1, street text 0x0c, distance text 0x10, unit text 0x0d, picture buffers 4/5, and no bargraph. The uploaded `rghook.log` confirms the plugin used that map and drew on HUDTerminal 82/00. The build now uses it as the F15/6WA fallback when no learned map is present; an existing `hud_handles` or explicit `hud_text_handles` setting still takes precedence.

The BMW Navigation reference photo shows an outlined forward arrow at the bottom of the picture and a smaller maneuver glyph above it. The F15 profile composes those elements in one picture buffer. The live CarPlay maneuver is centered from its actual bounds so asymmetric turns do not drift sideways. Lane guidance is scaled separately into the gap above the fixed position arrow. The iPhone route-guidance data supplies the next maneuver but no separate current-position icon or vehicle heading, so the lower arrow remains a forward cue rather than a GPS-derived heading. This composition is experimental and should be checked in the car.

The 6WA box keeps its 100-by-100 size and is shifted 15 coordinate units left, from `(70,20)-(170,120)` to `(55,20)-(155,120)`, based on the earlier photo comparison. This is a visual estimate, not a measured cluster calibration. The confirmed F15 distance and street text handles remain unchanged.

The uploaded log is a 22-line startup excerpt. It has no timestamp and no route maneuvers or `HUD seen` messages, so it does not contain the 2–3 pm drive trace. It reports picture buffer 4 as 0 x 0, so the cluster cannot supply box dimensions; this test build uses its estimated F15 box unless an explicit `hud_box` or `hud_box_6wa` setting overrides it.

## BMW Navigation direction capture (2026-12-12)

The later route capture's decoded iAP2 guidance identifies **Apple Maps** as its source. It includes maneuver, road-name, current-road, and distance updates. The HUD sender's first picture was accepted by the cluster (18 of 21 calls answered, 10 picture calls taken, none refused). These records support using the live CarPlay maneuver, distance, and road-name fields for the upper marker and text.

The capture also contains MOST `HUD seen` polygon, visibility, and text-handle messages, but it does not identify which changing native polygon is the vehicle-position arrow or provide a decoded vehicle heading. RouteGuidance exit angles describe the next junction, not the vehicle's current travel heading. The lower arrow therefore remains a forward cue; the live upper maneuver glyph, distance, and street text carry route changes. A new heading source or controlled, annotated native-navigation capture is needed before the lower arrow can safely rotate like BMW Navigation's.

The renderer centers the upper maneuver from that glyph's actual bounds instead of scaling around a fixed origin, which keeps asymmetric left/right turn shapes centered. It separately compresses live lane guidance into the gap above the lower arrow, so lanes no longer shift or shrink the turn glyph. The capture validates CarPlay route progression and cluster acceptance, but it is not a decoded record of BMW's arrow heading behavior.

## Install

Use the existing HUD-only install procedure over ENET:

```sh
sh carplay-advanced.sh install --hud
```

Reconnect CarPlay after installing. The installer backs up the existing files and preserves HUD settings. The package only changes the MOST HUD sender and its F15 fallback handles; it does not patch HMI code.

## Rollback

Reinstall upstream v1.5.3 in HUD-only mode, or use the installer's `uninstall` command. Keep the installer's backup until the F15 profile has been checked in the car.
