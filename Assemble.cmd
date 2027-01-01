@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if exist "Kumare.exe" (
  echo Kumare.exe already exists. Extract the ZIP to an empty folder first.
  exit /b 1
)
if exist "Kumare.partial" (
  echo A partial file already exists. Use an empty folder.
  exit /b 1
)
echo Assembling Kumare for Windows x64...
copy /b "installer\part-000"+"installer\part-001"+"installer\part-002"+"installer\part-003"+"installer\part-004"+"installer\part-005"+"installer\part-006"+"installer\part-007"+"installer\part-008"+"installer\part-009"+"installer\part-010"+"installer\part-011"+"installer\part-012"+"installer\part-013"+"installer\part-014"+"installer\part-015"+"installer\part-016"+"installer\part-017"+"installer\part-018"+"installer\part-019"+"installer\part-020"+"installer\part-021"+"installer\part-022"+"installer\part-023"+"installer\part-024"+"installer\part-025"+"installer\part-026"+"installer\part-027"+"installer\part-028"+"installer\part-029"+"installer\part-030"+"installer\part-031"+"installer\part-032"+"installer\part-033"+"installer\part-034"+"installer\part-035"+"installer\part-036"+"installer\part-037"+"installer\part-038"+"installer\part-039"+"installer\part-040"+"installer\part-041"+"installer\part-042"+"installer\part-043"+"installer\part-044"+"installer\part-045"+"installer\part-046"+"installer\part-047"+"installer\part-048"+"installer\part-049"+"installer\part-050"+"installer\part-051"+"installer\part-052"+"installer\part-053"+"installer\part-054"+"installer\part-055"+"installer\part-056"+"installer\part-057"+"installer\part-058"+"installer\part-059"+"installer\part-060"+"installer\part-061"+"installer\part-062"+"installer\part-063"+"installer\part-064"+"installer\part-065"+"installer\part-066"+"installer\part-067"+"installer\part-068"+"installer\part-069"+"installer\part-070"+"installer\part-071" "Kumare.partial" >nul || exit /b 1
powershell.exe -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $stream=[IO.File]::OpenRead([IO.Path]::GetFullPath('Kumare.partial')); try { $hash=[BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($stream)).Replace('-','') } finally { $stream.Dispose() }; if ($hash -ne 'db070f77f434b1149652f309cce0684e4c5d79f1677622b590a4807c1ad164ba') {exit 1}" || (
  echo Verification failed. Download the full ZIP again.
  exit /b 1
)
ren "Kumare.partial" "Kumare.exe" || exit /b 1
echo Kumare.exe verified and ready.
