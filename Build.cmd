@echo off
setlocal
cd /d "%~dp0" || exit /b 1
where cargo.exe >nul 2>nul || set "PATH=%USERPROFILE%\.cargo\bin;%PATH%"
where cargo.exe >nul 2>nul || goto rust
where cl.exe >nul 2>nul && goto qt
set "FINDER=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%FINDER%" goto vs
for /f "usebackq tokens=*" %%i in (`"%FINDER%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath`) do set "VSROOT=%%i"
if not defined VSROOT goto vs
call "%VSROOT%\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64 || goto failed
:qt
if defined QTDIR set "PATH=%QTDIR%\bin;%PATH%"
where qmake.exe >nul 2>nul && goto build
for /d %%q in ("C:\Qt\6.*") do if exist "%%~fq\msvc2022_64\bin\qmake.exe" set "QTDIR=%%~fq\msvc2022_64"
if not defined QTDIR goto noqt
set "PATH=%QTDIR%\bin;%PATH%"
:build
powershell.exe -NoProfile -File "%~dp0Build.ps1"
if errorlevel 1 goto failed
echo Gotowe: dist\Kumare\Kumare.exe
if not defined CI pause
exit /b 0
:rust
echo Brak Rust x64 MSVC. Zobacz START.txt.
goto failed
:vs
echo Brak Visual Studio Build Tools z obsluga C++. Zobacz START.txt.
goto failed
:noqt
echo Brak Qt 6 x64 MSVC. Ustaw QTDIR lub sprawdz START.txt.
:failed
if not defined CI pause
exit /b 1
