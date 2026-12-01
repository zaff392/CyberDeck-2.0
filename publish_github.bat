@echo off
chcp 65001 >nul
echo ========================================================
echo   CYBERDECK 20 - Publication GitHub + Build Automatique
echo ========================================================
echo.

git --version >nul 2>&1
if errorlevel 1 (
    echo [ERREUR] Git n'est pas installe sur ce PC (https://git-scm.com/).
    pause
    exit /b 1
)

set /p REPO_URL="Collez l'URL de votre depot GitHub public (ex: https://github.com/VotreNom/cyberdeck-20.git) : "
if "%REPO_URL%"=="" (
    echo [ERREUR] Aucune URL renseignee.
    pause
    exit /b 1
)

git rev-parse --is-inside-work-tree >nul 2>&1
if errorlevel 1 (
    git init -b main
)

git add -A
git commit -m "feat: CyberDeck 20 multi-pages Stream Deck (PySide6/QML) + build Windows" >nul 2>&1
git branch -M main
git remote remove origin >nul 2>&1
git remote add origin "%REPO_URL%"

echo.
echo Envoi du code source vers GitHub...
git push -u origin main

if errorlevel 1 (
    echo [ERREUR] Echec de l'envoi vers GitHub. Verifiez l'URL et vos droits d'acces.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo   Code publie avec succes sur GitHub !
echo   GitHub Actions compile maintenant CyberDeck20.exe
echo   et le publiera automatiquement dans l'onglet Releases.
echo ========================================================
pause
