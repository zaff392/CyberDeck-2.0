@echo off
cd /d "%~dp0"
chcp 65001 >nul
set "REPO_URL=https://github.com/zaff392/CyberDeck-2.0.git"

echo ========================================================
echo   CYBERDECK 20 - Envoi vers zaff392/CyberDeck-2.0
echo ========================================================
echo Dossier de travail : %CD%
echo.

if not exist "main.py" (
    echo [ERREUR] Fichiers introuvables dans %CD%.
    echo Assurez-vous d'avoir EXTRAIT toute l'archive cyberdeck20.zip
    echo ^(Clic droit sur cyberdeck20.zip ^> Extraire tout...^) avant de lancer ce script !
    pause
    exit /b 1
)

git --version >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] Git n'est pas installe sur ce PC ^(https://git-scm.com/^).
    pause
    exit /b 1
)

git rev-parse --is-inside-work-tree >nul 2>&1
if errorlevel 1 (
    git init -b main
)

git remote remove origin >nul 2>&1
git remote add origin "%REPO_URL%"

echo [1/3] Recuperation de LICENSE et .gitattributes depuis GitHub...
git fetch origin main
git merge origin/main --allow-unrelated-histories --no-edit -X ours

echo [2/3] Validation des fichiers CyberDeck 20...
git add -A
git commit -m "feat: CyberDeck 20 multi-pages Stream Deck (PySide6/QML) + build Windows" >nul 2>&1
git branch -M main

echo [3/3] Envoi vers https://github.com/zaff392/CyberDeck-2.0 ...
git push -u origin main

if errorlevel 1 (
    echo [ERREUR] Echec de l'envoi vers GitHub.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo   SUCCES ! Tout le code source est sur GitHub !
echo   Ouvrez : https://github.com/zaff392/CyberDeck-2.0/actions
echo   CyberDeck20.exe sera publie dans l'onglet Releases !
echo ========================================================
pause
