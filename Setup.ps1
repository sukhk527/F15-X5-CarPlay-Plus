#requires -Version 5.1
$ErrorActionPreference='Stop'
$engine=Join-Path $PSScriptRoot 'F15-PowerShell/F15.ps1'
Write-Host @'
BMW F15 X5 CarPlay Plus   |   Guided setup v1.1.0-beta.4
6WA or experimental 6WB/base, iDrive 6 2403A only. Read START-HERE.txt first.
First installation on Windows is experimental.

  1   First install         Check stock files, back up and preview
  2   Upgrade               Check existing MOST setup and preview
  3   Resume calibration    Only after successful installation
  4   Verify offline        No car needed
  5   Read car settings
  6   Advanced tools        Logs, layout and prior build (6WA only)
  7   Advanced            6WB windshield only (no cluster copy)
  0   Exit

Options 1 and 2 pause after the dry run. Press Enter there to cancel
or type YES to install. You may be prompted for SSH several times.
'@
$actions=@('exit','first','install','resume','verify','check','menu')
$key=Read-Host 'Select 0-7'
if($key -notmatch '^[1-7]$'){return}
if($key -eq '7'){
    $key=Read-Host 'Windshield only. 1 First install   2 Upgrade   3 Resume'
    if($key -notmatch '^[1-3]$'){return}
    & $engine -Action $actions[[int]$key] -WindshieldOnly
    return
}
& $engine -Action $actions[[int]$key]
