#requires -Version 5.1
$ErrorActionPreference='Stop'
$engine=Join-Path $PSScriptRoot 'F15-PowerShell/F15.ps1'
Write-Host @'
BMW F15 X5 CarPlay Plus   |   Guided setup v1.1.0-beta.1 |   v1.0.0 plugin
6WA + factory HUD, iDrive 6 2403A only. Read START-HERE.txt first.
First installation on Windows is experimental.

  1   First install         Check stock files, back up and preview
  2   Upgrade               Check existing 6WA MOST setup and preview
  3   Resume calibration    Only after successful installation
  4   Verify offline        No car needed
  5   Read car settings
  6   Advanced tools        Logs, layout and prior build
  0   Exit

Options 1 and 2 pause after the dry run. Press Enter there to cancel
or type YES to install. You may be prompted for SSH several times.
'@
$actions=@('exit','first','install','resume','verify','check','menu')
$key=Read-Host 'Select 0-6'
if($key -notmatch '^[1-6]$'){return}
& $engine -Action $actions[[int]$key]
