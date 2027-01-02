@echo off
setlocal enabledelayedexpansion

if not exist "%LIBRARY_BIN%" mkdir "%LIBRARY_BIN%"
copy /Y hledger.exe "%LIBRARY_BIN%\" || exit /b 1
copy /Y hledger-ui.exe "%LIBRARY_BIN%\" || exit /b 1
copy /Y hledger-web.exe "%LIBRARY_BIN%\" || exit /b 1
