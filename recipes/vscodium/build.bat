@echo off
"%BUILD_PREFIX%\Library\usr\bin\bash.exe" "%RECIPE_DIR%\build.sh"
exit /b %ERRORLEVEL%
