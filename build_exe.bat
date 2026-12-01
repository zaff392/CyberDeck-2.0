@echo off
chcp 65001 >nul
echo ========================================================
echo   CYBERDECK 20 - Compilation Windows (.exe autonome)
echo ========================================================
echo.

python --version >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] Python n'est pas installe ou absent du PATH Windows.
    pause
    exit /b 1
)

echo [1/2] Installation des dependances Python...
pip install -r requirements.txt
if errorlevel 1 (
    echo [ERREUR] Echec de l'installation des dependances.
    pause
    exit /b 1
)

echo.
echo [2/2] Generation de l'executable CyberDeck20.exe via PyInstaller...
pyinstaller --noconfirm --clean --onefile --windowed ^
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
echo   Executable disponible ici : dist\CyberDeck20.exe
echo ========================================================
pause
