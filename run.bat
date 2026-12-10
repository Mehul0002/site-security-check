@echo off
title Site Security Check

rem Run from the folder where this file is located
cd /d "%~dp0"

echo.
echo ==========================================
echo  Site Security Check
echo  Only check websites you own or have
echo  written permission to test.
echo ==========================================
echo.

set /p SITE=Enter your website address (example: https://example.com): 

if "%SITE%"=="" (
    echo No address entered. Exiting.
    pause
    exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0check-site.ps1" -Url "%SITE%" -SaveReport

echo.
pause
