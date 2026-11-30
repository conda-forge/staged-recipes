@echo on
setlocal enabledelayedexpansion

@REM ============================================================
@REM Use the conda-provided pnpm and disable the release age gate.
@REM ============================================================
set npm_config_manage_package_manager_versions=false
set npm_config_package_manager_strict_version=false
set npm_config_minimum_release_age=0

@REM ============================================================
@REM License report for production dependencies.
@REM ============================================================
call pnpm install --prod --frozen-lockfile --config.node-linker=isolated
if %ERRORLEVEL% neq 0 exit /b 1

call pnpm-licenses generate-disclaimer --prod --output-file=third-party-licenses.txt
if %ERRORLEVEL% neq 0 exit /b 1

rmdir /s /q node_modules
if %ERRORLEVEL% neq 0 exit /b 1

@REM ============================================================
@REM Build and pack
@REM ============================================================
call pnpm install --frozen-lockfile
if %ERRORLEVEL% neq 0 exit /b 1

call pnpm build
if %ERRORLEVEL% neq 0 exit /b 1

node scripts/package-openclaw-for-docker.mjs --skip-build --output-dir "%SRC_DIR%\.artifacts\conda-package"
if %ERRORLEVEL% neq 0 exit /b 1

@REM ============================================================
@REM Build native Node addons from source where supported
@REM ============================================================
pushd "%SRC_DIR%\esbuild-src"
node scripts/esbuild.js --update-version-go
if %ERRORLEVEL% neq 0 exit /b 1
go mod edit -replace golang.org/x/sys=./go-sys
if %ERRORLEVEL% neq 0 exit /b 1
set GOPROXY=off
set CGO_ENABLED=0
go build -trimpath -o "%SRC_DIR%\esbuild-local.exe" ./cmd/esbuild
if %ERRORLEVEL% neq 0 exit /b 1
popd
set GOPROXY=
set CGO_ENABLED=
set npm_config_build_from_source=true
set npm_config_node_gyp=%BUILD_PREFIX%\bin\node-gyp
@REM conda-forge's Node 26 currently reports an alpha-suffixed process version.
@REM Use the package's release version so node-gyp downloads the correct headers.
for /f "delims=" %%v in ('%PREFIX%\node.exe -p "process.versions.node.split(String.fromCharCode(45))[0]"') do set npm_config_target=%%v
set NODE_PATH=%BUILD_PREFIX%\node_modules;%NODE_PATH%
set ESBUILD_BINARY_PATH=%SRC_DIR%\esbuild-local.exe
set PYTHON=%BUILD_PREFIX%\python.exe

call npm install -ddd ^
    --global ^
    --prefix "%PREFIX%" ^
    --build-from-source ^
    "%SRC_DIR%\.artifacts\conda-package\%PKG_NAME%-%PKG_VERSION%.tgz"
if %ERRORLEVEL% neq 0 exit /b 1

@REM ============================================================
@REM Remove non-target platform binaries
@REM ============================================================
set NODE_MODULES=%PREFIX%\node_modules\openclaw\node_modules
node "%RECIPE_DIR%\fix-esbuild.cjs" "%NODE_MODULES%\esbuild" "%SRC_DIR%\esbuild-local.exe"
if %ERRORLEVEL% neq 0 exit /b 1
if exist "%NODE_MODULES%\@esbuild" rmdir /s /q "%NODE_MODULES%\@esbuild"
if %ERRORLEVEL% neq 0 exit /b 1

@REM Compile the matching Rust sources and replace the platform package binaries.
if not defined CARGO_BUILD_TARGET for /f "tokens=2" %%t in ('rustc -vV ^| findstr /b "host:"') do set CARGO_BUILD_TARGET=%%t
for %%p in (fs-safe proc-safe) do (
    pushd "%SRC_DIR%\%%p-src"
    call cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
    if !ERRORLEVEL! neq 0 exit /b 1
    call cargo build --release --locked --target !CARGO_BUILD_TARGET! --lib -p %%p-native
    if !ERRORLEVEL! neq 0 exit /b 1
    popd
    set NATIVE_NAME=%%p
    set NATIVE_NAME=!NATIVE_NAME:-=_!
    set NATIVE_COUNT=0
    for /d %%d in ("%NODE_MODULES%\@openclaw\%%p-*") do (
        if exist "%%d\%%p-native.node" (
            copy /y "%SRC_DIR%\%%p-src\target\!CARGO_BUILD_TARGET!\release\!NATIVE_NAME!_native.dll" "%%d\%%p-native.node"
            if !ERRORLEVEL! neq 0 exit /b 1
            set /a NATIVE_COUNT+=1
        )
    )
    if !NATIVE_COUNT! neq 1 exit /b 1
)

pushd "%SRC_DIR%\ubjs-src"
call cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
if %ERRORLEVEL% neq 0 exit /b 1
call cargo build --release --locked --target %CARGO_BUILD_TARGET% --lib -p uniffi-runtime-napi
if %ERRORLEVEL% neq 0 exit /b 1
popd
set NATIVE_COUNT=0
for /r "%NODE_MODULES%\@ubjs" %%f in (uniffi-runtime-napi.*.node) do (
    if exist "%%f" (
        copy /y "%SRC_DIR%\ubjs-src\target\%CARGO_BUILD_TARGET%\release\uniffi_runtime_napi.dll" "%%f"
        if !ERRORLEVEL! neq 0 exit /b 1
        set /a NATIVE_COUNT+=1
    )
)
if %NATIVE_COUNT% neq 1 exit /b 1

@REM The upstream resvg-js release does not ship a lockfile.
copy /y "%RECIPE_DIR%\resvg-Cargo.lock" "%SRC_DIR%\resvg-src\Cargo.lock"
if %ERRORLEVEL% neq 0 exit /b 1
pushd "%SRC_DIR%\resvg-src"
call cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
if %ERRORLEVEL% neq 0 exit /b 1
call cargo build --release --locked --target %CARGO_BUILD_TARGET% --lib
if %ERRORLEVEL% neq 0 exit /b 1
popd
set NATIVE_COUNT=0
for /r "%NODE_MODULES%\@resvg" %%f in (resvgjs.*.node) do (
    if exist "%%f" (
        copy /y "%SRC_DIR%\resvg-src\target\%CARGO_BUILD_TARGET%\release\resvg_js.dll" "%%f"
        if !ERRORLEVEL! neq 0 exit /b 1
        set /a NATIVE_COUNT+=1
    )
)
if %NATIVE_COUNT% neq 1 exit /b 1

@REM Cua patches its own copy of the UBRN runtime for Electron compatibility.
copy /y "%RECIPE_DIR%\cua-Cargo.lock" "%SRC_DIR%\cua-src\cua-Cargo.lock"
if %ERRORLEVEL% neq 0 exit /b 1
set NATIVE_COUNT=0
for /r "%NODE_MODULES%\@trycua" %%f in (cua_driver_node_runtime.node) do (
    if exist "%%f" (
        node "%SRC_DIR%\cua-src\scripts\build-node-runtime.mjs" --target %CARGO_BUILD_TARGET% --output "%%f"
        if !ERRORLEVEL! neq 0 exit /b 1
        set /a NATIVE_COUNT+=1
    )
)
if %NATIVE_COUNT% neq 1 exit /b 1

set OS=win32
if /i "%PROCESSOR_ARCHITECTURE%"=="AMD64" set ARCH=x64
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" set ARCH=arm64
if /i "%PROCESSOR_ARCHITECTURE%"=="x86" (
    if /i "%PROCESSOR_ARCHITEW6432%"=="AMD64" set ARCH=x64
)

if not defined ARCH (
    echo Unsupported architecture: %PROCESSOR_ARCHITECTURE%
    exit /b 1
)

@REM koffi uses OS_ARCH naming and most prebuilds use OS-ARCH.
set KEEP_UNDERSCORE=%OS%_%ARCH%
set KEEP_DASH=%OS%-%ARCH%

@REM Build node-pty from the matching upstream source.
pushd "%SRC_DIR%\node-pty-src"
call node-gyp rebuild
if %ERRORLEVEL% neq 0 exit /b 1
popd
set PTY_PREBUILDS=%NODE_MODULES%\@lydell\node-pty-%KEEP_DASH%\prebuilds\%KEEP_DASH%
if not exist "%PTY_PREBUILDS%\conpty.node" exit /b 1
copy /y "%SRC_DIR%\node-pty-src\build\Release\conpty.node" "%PTY_PREBUILDS%\conpty.node"
if %ERRORLEVEL% neq 0 exit /b 1
copy /y "%SRC_DIR%\node-pty-src\build\Release\conpty_console_list.node" "%PTY_PREBUILDS%\conpty_console_list.node"
if %ERRORLEVEL% neq 0 exit /b 1

echo Pruning foreign binaries, keeping: %KEEP_UNDERSCORE% / %KEEP_DASH%

@REM koffi is no longer installed by current OpenClaw releases, but keep this
@REM guard in case a future transitive dependency reintroduces it.
if exist "%NODE_MODULES%\koffi\build\koffi\" (
    for /d %%d in ("%NODE_MODULES%\koffi\build\koffi\*") do (
        if /i not "%%~nxd"=="%KEEP_UNDERSCORE%" (
            echo Removing koffi: %%d
            rmdir /s /q "%%d"
        )
    )
)
if %ERRORLEVEL% neq 0 exit /b 1

@REM --- prebuilds used by packages such as @lydell/node-pty ---
for /f "delims=" %%p in ('dir "%NODE_MODULES%" /b /s /ad /o:n 2^>nul ^| findstr /i "\\prebuilds$"') do (
    for /d %%d in ("%%p\*") do (
        if /i not "%%~nxd"=="%KEEP_DASH%" (
            echo Removing prebuild: %%d
            rmdir /s /q "%%d"
        )
    )
)
if %ERRORLEVEL% neq 0 exit /b 1

@REM Replace the target pi-tui prebuild with a locally compiled helper.
set PI_TUI_NATIVE=%NODE_MODULES%\@earendil-works\pi-tui\native\win32
cl /nologo /TC /std:c11 /O2 /LD /Fo"%SRC_DIR%\pi-tui.obj" /Fe"%PI_TUI_NATIVE%\prebuilds\%KEEP_DASH%\win32-platform.node" "%PI_TUI_NATIVE%\src\win32-platform.c" /link /NOENTRY /NODEFAULTLIB kernel32.lib user32.lib
if %ERRORLEVEL% neq 0 exit /b 1

@REM conda-forge should use the locally built tree-sitter-bash binding, not npm prebuilds.
if exist "%NODE_MODULES%\tree-sitter-bash\prebuilds\" (
    rmdir /s /q "%NODE_MODULES%\tree-sitter-bash\prebuilds"
)
if %ERRORLEVEL% neq 0 exit /b 1

@REM Remove tree-sitter-bash build intermediates, keeping the runtime native binding.
if exist "%NODE_MODULES%\tree-sitter-bash\build\Release\" (
    for /d %%d in ("%NODE_MODULES%\tree-sitter-bash\build\Release\*") do (
        rmdir /s /q "%%d"
    )

    for %%f in ("%NODE_MODULES%\tree-sitter-bash\build\Release\*") do (
        if /i not "%%~nxf"=="tree_sitter_bash_binding.node" (
            del /f /q "%%f"
        )
    )
)
if %ERRORLEVEL% neq 0 exit /b 1

@REM --- sqlite-vec platform subpackages ---
set KEEP_DASH_SV=windows-%ARCH%
for /d %%d in ("%NODE_MODULES%\sqlite-vec-*") do (
    if /i not "%%~nxd"=="sqlite-vec-%KEEP_DASH_SV%" (
        echo Removing sqlite-vec subpackage: %%d
        rmdir /s /q "%%d"
    )
)
if %ERRORLEVEL% neq 0 exit /b 1

node "%RECIPE_DIR%\audit-node-binaries.cjs" "%NODE_MODULES%"
if %ERRORLEVEL% neq 0 exit /b 1
