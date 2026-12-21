#requires -Version 5.1
$ErrorActionPreference='Stop'
$engine=Join-Path $PSScriptRoot 'F15-PowerShell/F15.ps1'
Write-Host @'
BMW F15 X5 CarPlay Plus   |   Guided setup v1.1.0-beta.6
6WA or experimental 6WB/base, iDrive 6 2403A only. Read START-HERE.txt first.
First installation on Windows is experimental.

  1   First install         Check stock files, back up and preview
  2   Read car settings
  3   Resume calibration    Only after successful installation
  4   Verify offline        No car needed
  5   6WB windshield only   No cluster copy
  0   Exit

First installation pauses after the dry run. Press Enter there to cancel
or type YES to install. You may be prompted for SSH several times.
'@
$actions=@('exit','first','check','resume','verify')
$key=Read-Host 'Select 0-5'
if($key -notmatch '^[1-5]$'){return}
if($key -eq '5'){
    $key=Read-Host 'Windshield only. 1 First install   3 Resume'
    if($key -notmatch '^[13]$'){return}
    & $engine -Action $actions[[int]$key] -WindshieldOnly
    return
}
& $engine -Action $actions[[int]$key]
