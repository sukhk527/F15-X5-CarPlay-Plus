@echo off
setlocal
pushd "%~dp0" || exit /b 1
title BMW F15 X5 CarPlay Plus
echo Checking guided setup files...
powershell.exe -NoProfile -NoLogo -ExecutionPolicy RemoteSigned -Command "$ErrorActionPreference='Stop'; $files=@('.\Setup.ps1','.\F15-PowerShell\F15.ps1'); $expected=@('5bd54a116b080575b4e229820b54d2deb53a6323dcdaab9e8221b314d20e470f','0df08f241f4e9d88065fc10320a6d38b2ed3f9fdbef976f709587374f403f6f3'); for($i=0;$i -lt 2;$i++){if((Get-FileHash -LiteralPath $files[$i] -Algorithm SHA256).Hash -ne $expected[$i]){throw 'Setup file mismatch. Extract a fresh copy.'}}; if(Get-Item -LiteralPath $files -Stream Zone.Identifier -ErrorAction SilentlyContinue){if((Read-Host 'Allow these two downloaded scripts Setup.ps1 and F15-PowerShell/F15.ps1 to run? Only if you trust this download, type YES') -ne 'YES'){exit 0}; Unblock-File -LiteralPath $files}; & .\Setup.ps1"
if errorlevel 1 echo Setup stopped. Review the message above and START-HERE.txt before retrying.
popd
pause
