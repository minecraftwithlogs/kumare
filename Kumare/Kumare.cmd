@echo off
setlocal
cd /d "%~dp0" || exit /b 1
set "PYTHONUTF8=1"
set "PYTHONPATH="
set "PYTHONHOME="
set "VENV=%LOCALAPPDATA%\Kumare\desktop-217"
set "PY=%VENV%\Scripts\python.exe"
if not exist "desktop.py" goto missing
if exist "%VENV%\ready-v1" if exist "%PY%" goto launch
echo Kumare 2.17.0 - przygotowanie pierwszego uruchomienia...
set "BASE=%LOCALAPPDATA%\Programs\Python\Python313\python.exe"
if exist "%BASE%" goto setup
py -3.13-64 -c "import sys" >nul 2>nul
if not errorlevel 1 goto usepy
where winget.exe >nul 2>nul
if errorlevel 1 goto nopython
echo Instalowanie Python 3.13 x64 przez Windows Package Manager...
winget install --id Python.Python.3.13 --exact --source winget --scope user --architecture x64
if errorlevel 1 goto nopython
if exist "%BASE%" goto setup
:usepy
py -3.13-64 -m venv "%VENV%"
if errorlevel 1 goto nopython
goto packages
:setup
"%BASE%" -m venv "%VENV%"
if errorlevel 1 goto failed
:packages
"%PY%" -m pip install --disable-pip-version-check --only-binary=:all: "PySide6-Essentials>=6.9,<6.13" "pywin32>=308"
if errorlevel 1 goto failed
"%PY%" -B -c "import win32file,win32crypt,win32con,pywintypes,bridge,PySide6.QtQuick,PySide6.QtQml"
if errorlevel 1 goto failed
echo ok>"%VENV%\ready-v1"
:launch
"%PY%" -B restore_font.py
if errorlevel 1 goto failed
"%PY%" -B desktop.py
if errorlevel 1 goto failed
exit /b 0
:missing
echo Rozpakuj caly ZIP przed uruchomieniem Kumare.
goto failed
:nopython
echo Zainstaluj Python 3.13 x64 z python.org z opcja Python Launcher.
:failed
echo Nie udalo sie uruchomic Kumare. Sprawdz komunikaty powyzej.
pause
exit /b 1
