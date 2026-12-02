@echo off
cd /d "%~dp0"
chcp 65001 >nul
echo ========================================================
echo   CYBERDECK 20 - Compilation Windows (.exe autonome)
echo ========================================================
echo Dossier de travail : %CD%
echo.

if not exist "requirements.txt" (
    echo [ERREUR] Fichiers introuvables dans %CD%.
    echo Assurez-vous d'avoir EXTRAIT toute l'archive cyberdeck20.zip
    echo avant de double-cliquer sur build_exe.bat !
    pause
    exit /b 1
)

rem PySide6 necessite Python 3.10, 3.11, 3.12 ou 3.13 sous Windows (pas encore 3.14)
set "PY_CMD="

where py >nul 2>&1
if not errorlevel 1 (
    py -3.13 -c "import sys" >nul 2>&1 && set "PY_CMD=py -3.13"
    if not defined PY_CMD (
        py -3.12 -c "import sys" >nul 2>&1 && set "PY_CMD=py -3.12"
    )
    if not defined PY_CMD (
        py -3.11 -c "import sys" >nul 2>&1 && set "PY_CMD=py -3.11"
    )
    if not defined PY_CMD (
        py -3.10 -c "import sys" >nul 2>&1 && set "PY_CMD=py -3.10"
    )
)

if not defined PY_CMD (
    python --version >nul 2>&1
    if errorlevel 1 (
        echo [ERREUR] Python n'est pas installe sur ce PC.
        pause
        exit /b 1
    )
    for /f "tokens=2 delims= " %%v in ('python --version 2^>^&1') do set "PY_VER=%%v"
    set "PY_CMD=python"
)

echo Utilisation de l'interpreteur : %PY_CMD%
%PY_CMD% -c "import sys; exit(0 if sys.version_info < (3, 14) else 1)"
if errorlevel 1 (
    echo.
    echo [ATTENTION] Votre PC utilise actuellement Python 3.14.
    echo PySide6 ^(Qt6^) ne fournit des binaires Windows que jusqu'a Python 3.13 / 3.12.
    echo.
    echo Solutions rapides :
    echo   1. Lancez plutot publish_github.bat : GitHub compilera CyberDeck20.exe
    echo      avec Python 3.12 automatiquement dans le cloud Windows !
    echo   2. Ou installez Python 3.12 ^(winget install Python.Python.3.12^) puis relancez ce script.
    echo.
    pause
    exit /b 1
)

echo.
echo [1/2] Installation des dependances Python dans un environnement local (.venv)...
if not exist ".venv\Scripts\python.exe" (
    %PY_CMD% -m venv .venv
)
call ".venv\Scripts\python.exe" -m pip install --upgrade pip
call ".venv\Scripts\python.exe" -m pip install -r requirements.txt
if errorlevel 1 (
    echo [ERREUR] Echec de l'installation des dependances.
    pause
    exit /b 1
)

echo.
echo [2/2] Generation de l'executable CyberDeck20.exe via PyInstaller...
call ".venv\Scripts\pyinstaller.exe" --noconfirm --clean --onefile --windowed ^
  --name "CyberDeck20" ^
  --add-data "ui;ui" ^
  main.py

if errorlevel 1 (
    echo [ERREUR] Echec lors de la compilation PyInstaller.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo   Compilation terminee avec succes !
echo   Executable disponible ici : %CD%\dist\CyberDeck20.exe
echo ========================================================
pause
