@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%RECIPE_DIR%\build.ps1"
exit /b %ERRORLEVEL%
