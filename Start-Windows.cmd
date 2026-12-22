@echo off
setlocal
pushd "%~dp0" || exit /b 1
title BMW F15 X5 CarPlay Plus
echo Checking guided setup files...
powershell.exe -NoProfile -NoLogo -ExecutionPolicy RemoteSigned -Command "$ErrorActionPreference='Stop'; $files=@('.\Setup.ps1','.\F15-PowerShell\F15.ps1'); $expected=@('55de7d9fa92d62c4a60a2bfb3a8655b6a01988ca1eece600348b4aac008b04e0','4d6daba1278e465acfab81d287f6d2caedeaa398803368ce39340621a77a9bb4'); for($i=0;$i -lt 2;$i++){if((Get-FileHash -LiteralPath $files[$i] -Algorithm SHA256).Hash -ne $expected[$i]){throw 'Setup file mismatch. Extract a fresh copy.'}}; if(Get-Item -LiteralPath $files -Stream Zone.Identifier -ErrorAction SilentlyContinue){if((Read-Host 'Allow these two downloaded scripts Setup.ps1 and F15-PowerShell/F15.ps1 to run? Only if you trust this download, type YES') -ne 'YES'){exit 0}; Unblock-File -LiteralPath $files}; & .\Setup.ps1"
if errorlevel 1 echo Setup stopped. Review the message above and START-HERE.txt before retrying.
popd
pause
