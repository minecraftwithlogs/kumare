@echo off
cd /d "%~dp0"
if exist "Kumare-Setup-2.17.15.exe" exit /b 1
copy /b "installer\setup.001"+"installer\setup.002" "Kumare-Setup-2.17.15.exe" || exit /b 1
powershell.exe -NoProfile -Command "if ((Get-FileHash -LiteralPath 'Kumare-Setup-2.17.15.exe').Hash -ne '0975E20AA0083FA99233762CCA10D5979971B60B3B1C8B2992870BB0F7077BE9') {exit 1}" || (echo Checksum mismatch & exit /b 1)
echo SHA-256 OK
