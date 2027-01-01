@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if exist "Kumare.exe" (
  echo Kumare.exe already exists. Move it before assembling a new copy.
  exit /b 1
)
if exist "Kumare.partial" exit /b 1
for %%I in (001 002 003 004 005 006 007 008) do (
  if not exist "installer\setup.%%I" (
    echo Missing installer\setup.%%I
    exit /b 1
  )
)
copy /b "installer\setup.001"+"installer\setup.002"+"installer\setup.003"+"installer\setup.004"+"installer\setup.005"+"installer\setup.006"+"installer\setup.007"+"installer\setup.008" "Kumare.partial" || exit /b 1
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $f=[IO.File]::OpenRead([IO.Path]::GetFullPath('Kumare.partial')); try { $h=[BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($f)).Replace('-','') } finally { $f.Dispose() }; if ($h -ne '8FE6269DC630E84F674E2198DD1E12858EC1B477F90CEC149F18025C69FB4B9D') {exit 1}" || (
  echo Verification failed. Check all eight parts before retrying.
  exit /b 1
)
ren "Kumare.partial" "Kumare.exe" || exit /b 1
echo Kumare.exe verified and ready.
