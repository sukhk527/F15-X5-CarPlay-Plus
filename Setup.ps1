#requires -Version 5.1
$ErrorActionPreference='Stop'
$engine=Join-Path $PSScriptRoot 'F15-PowerShell/F15.ps1'
Write-Host @'
BMW F15 X5 CarPlay Plus   |   Guided setup v1.1.0
Read START-HERE.txt first. Windows requires iDrive 6 2403A.
Road-tested on 6WA without windshield HUD. First installs, factory HUD,
base and 6WB configurations remain experimental.

  1   First Installation            Check stock files and preview
  2   Vehicle Status                Check settings and startup
  3   Upgrade                       Preview or update an installation
  4   Verify Package                Check files offline
  5   Windshield HUD Only           6WB with factory HUD only
  6   Recovery                      Request safe mode on next startup
  7   FSC Backup                    Save both raw stores privately
  8   Complete Interrupted Setup    Finish calibration after install
  0   Exit                          Close setup

Review the dry run before installing. YES proceeds, Enter cancels.
Typical SSH logins per installation: Windows 2, macOS 1.
'@
$actions=@('exit','first','check','exit','verify','exit','safe','fsc','resume')
$key=Read-Host 'Select 0-8'
if($key -notmatch '^[1-8]$'){return}
$only=$key -eq '5'
if($only){
    $key=Read-Host '6WB windshield only. 1 First install   3 Upgrade   8 Complete Interrupted Setup'
    if($key -notmatch '^[138]$'){return}
}
if($key -eq '3'){
    Write-Host 'Use the actual equipment choices for an existing MOST installation.'
    Write-Host '1 stages a temporary copy for a dry run only. No activation or restart.'
    Write-Host '2 repeats checks and asks for confirmation before installing.'
    $step=Read-Host '1 Dry run only   2 Upgrade   0 Cancel'
    if($step -eq '1'){& $engine -Action dryrun -GuardUpgrade -WindshieldOnly:$only}
    if($step -eq '2'){& $engine -Action install -GuardUpgrade -WindshieldOnly:$only}
    return
}
& $engine -Action $actions[[int]$key] -WindshieldOnly:$only
