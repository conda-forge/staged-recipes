@echo off
setlocal enabledelayedexpansion

:: --no-bin-links: same as the unix build.
call npm ci --omit=dev --ignore-scripts --no-bin-links --no-fund --no-audit
if errorlevel 1 exit /b 1

set "INSTALL_DIR=%PREFIX%\lib\node_modules\%PKG_NAME%"
if not exist "%INSTALL_DIR%" mkdir "%INSTALL_DIR%"

:: Same content as package.json "files", plus the production dependencies.
:: robocopy handles long paths, exit codes below 8 are success.
for %%D in (skills cli .claude-plugin node_modules) do (
    robocopy "%%D" "%INSTALL_DIR%\%%D" /E /XF .memlog.md /XD .analysis /NFL /NDL /NJH /NJS /NP
    if !errorlevel! geq 8 exit /b 1
)
for %%F in (package.json README.md LICENSE) do (
    copy /Y "%%F" "%INSTALL_DIR%\%%F"
    if errorlevel 1 exit /b 1
)

node "%RECIPE_DIR%\write_wrappers.js"
if errorlevel 1 exit /b 1

:: Convert the npm lockfile so the licenses match the versions shipped above.
rmdir /S /Q node_modules
call pnpm import
if errorlevel 1 exit /b 1
call pnpm install --prod --ignore-scripts
if errorlevel 1 exit /b 1
call pnpm-licenses generate-disclaimer --prod --output-file=third-party-licenses.txt
if errorlevel 1 exit /b 1
