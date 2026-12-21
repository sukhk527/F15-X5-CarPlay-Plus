@echo off
setlocal
pushd "%~dp0" || exit /b 1
title BMW F15 X5 CarPlay Plus
echo Checking guided setup files...
powershell.exe -NoProfile -NoLogo -ExecutionPolicy RemoteSigned -Command "$ErrorActionPreference='Stop'; $files=@('.\Setup.ps1','.\F15-PowerShell\F15.ps1'); $expected=@('dc9b63f29b8fe3a9375969e784ffa23fa561bcbea57ee2e6896a45e2c56156a1','2982223a6d876ede4cade6bc2c7e4408264070cc068da59b7df5f81dc79d1be0'); for($i=0;$i -lt 2;$i++){if((Get-FileHash -LiteralPath $files[$i] -Algorithm SHA256).Hash -ne $expected[$i]){throw 'Setup file mismatch. Extract a fresh copy.'}}; if(Get-Item -LiteralPath $files -Stream Zone.Identifier -ErrorAction SilentlyContinue){if((Read-Host 'Allow these two downloaded scripts Setup.ps1 and F15-PowerShell/F15.ps1 to run? Only if you trust this download, type YES') -ne 'YES'){exit 0}; Unblock-File -LiteralPath $files}; & .\Setup.ps1"
if errorlevel 1 echo Setup stopped. Review the message above and START-HERE.txt before retrying.
popd
pause
