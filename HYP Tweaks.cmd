@echo off
setlocal
title HYP Tweaks
set "APP=%~dp0app\HYPTweaks.ps1"

if not exist "%APP%" (
    echo.
    echo   HYP Tweaks: app\HYPTweaks.ps1 is missing.
    echo   Make sure the whole folder was extracted together.
    echo.
    pause
    exit /b 1
)

if not exist "%~dp0app\fonts\Outfit-400.ttf" (
    echo.
    echo   HYP Tweaks: the app\fonts folder is missing or incomplete.
    echo   The bundled Outfit font files must ship with the app, otherwise the
    echo   window falls back to Segoe UI. Copy the whole folder, including
    echo   app\fonts, and try again.
    echo.
    pause
    exit /b 1
)

net session >nul 2>&1
if %errorlevel%==0 goto run

echo Requesting administrator rights...
rem The folder name contains a space, so the elevated copy needs the script path in
rem quotes. A PowerShell -ArgumentList array joins with spaces and drops them, so the
rem quotes are added here as [char]34 instead.
powershell -NoProfile -WindowStyle Hidden -Command "$q = [char]34; $p = '%~dp0app\HYPTweaks.ps1'; $a = '-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File ' + $q + $p + $q; try { Start-Process powershell -Verb RunAs -ArgumentList $a -ErrorAction Stop } catch { exit 1 }"
if errorlevel 1 (
    echo Administrator rights were declined, so HYP Tweaks did not start.
    echo.
    pause
    exit /b 1
)
exit /b 0

:run
powershell -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%APP%"
endlocal