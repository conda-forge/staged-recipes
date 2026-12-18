@echo off
setlocal

cd /d "%SRC_DIR%"

if exist "%SRC_DIR%\library_licenses" rmdir /s /q "%SRC_DIR%\library_licenses"
mkdir "%SRC_DIR%\library_licenses"

if not exist "%LIBRARY_BIN%" mkdir "%LIBRARY_BIN%"

call go build -trimpath -ldflags "%GO_LDFLAGS%" -o "%LIBRARY_BIN%\betterleaks.exe" .
if errorlevel 1 exit /b 1

call go-licenses save . --save_path "%SRC_DIR%\library_licenses" --force --ignore github.com/betterleaks/betterleaks/v2
if errorlevel 1 exit /b 1
