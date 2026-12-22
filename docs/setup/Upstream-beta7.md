# F15 display diagnostics and upstream changes

The standard MOST library for base and 6WB is the exact [v1.5.5 upstream binary](https://github.com/st1ng/nbtevo-carplay-advanced/tree/f700dea235f363228d11362765a719434bff2965). Its 6WB street handling fits long names and hides the road icons on the affected layout. [#81](https://github.com/st1ng/nbtevo-carplay-advanced/issues/81) and [#98](https://github.com/st1ng/nbtevo-carplay-advanced/issues/98) report improvements on F36. F15 validation is pending. The 6WA renderer is unchanged.

- Base. Check native BMW guidance first. Compare the registered HUDTerminal instances, picture sizes, layout, handles and first-picture responses. No confirmed F15 base-specific mapping was found. A HUD or cluster may have no usable navigation surface.
- 6WB. Compare the selected profile with the actual terminal and copy routing. Check the full-width street field, text writes and format refusals. A [report on F15 running 2.0 beta.13](https://github.com/st1ng/nbtevo-carplay-advanced/issues/89#issuecomment-7736326034) describes uneven distance updates. Raw standard logs show message order but lack per-message timing. Passenger-recorded comparisons are needed to measure lag. This fork does not project live maps.
- 6WA. [#60](https://github.com/st1ng/nbtevo-carplay-advanced/issues/60) and [#92](https://github.com/st1ng/nbtevo-carplay-advanced/issues/92) concern 6WA. Do not transfer their text handles or picture coordinates to other clusters.
- [#78](https://github.com/st1ng/nbtevo-carplay-advanced/issues/78) reports a different SSH address and transport issues. This kit assumes 169.254.199.99. If the address or fingerprint differs, stop and confirm the unit.

Both capture tools read selected settings and guard state before copying the previous and current raw log. Settings describe capture time. Counts only cover the current log. Missing values can indicate unreadable settings. Save separate BMW and CarPlay captures while parked, before disconnecting. Never publish raw logs.

Only base and 6WB receive the new startup protection. Both 6WA options retain the v1.0.0 startup scripts, which lack the HUD boot-loop guard. See [upstream warning](https://github.com/st1ng/nbtevo-carplay-advanced/releases/tag/v2.0.0-rc.1).

The guidance-only startup watcher and tests are adapted from [upstream 2.0.0-rc.1](https://github.com/st1ng/nbtevo-carplay-advanced/tree/3351152ff998bb1462a4e81aaaca3c0340f02262). After three consecutive uncleared boot markers the next boot enters safe mode and skips wrapper links. Short power cycles can also count. If safe_mode=1, stop testing, retain backups and inspect boot_guard.log before reinstalling. This is a scoped backport, not the full upstream 2.0 release.
