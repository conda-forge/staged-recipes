@echo on
cd /d "%SRC_DIR%"
if errorlevel 1 exit 1

if "%target_platform%"=="win-64" set "CARGO_BUILD_TARGET=x86_64-pc-windows-msvc"
if "%target_platform%"=="win-arm64" set "CARGO_BUILD_TARGET=aarch64-pc-windows-msvc"
if not defined CARGO_BUILD_TARGET (
  echo unsupported target_platform %target_platform%
  exit 1
)

set "CARGO_PROFILE_RELEASE_STRIP=symbols"
set "CARGO_PROFILE_RELEASE_LTO=fat"

cargo auditable cinstall --locked --release --features capi --library-type cdylib --prefix "%LIBRARY_PREFIX%" --target %CARGO_BUILD_TARGET%
if errorlevel 1 exit 1

cargo-bundle-licenses --format yaml --output "%SRC_DIR%\THIRDPARTY.yml"
if errorlevel 1 exit 1

if exist "%LIBRARY_PREFIX%\.crates.toml" del /f /q "%LIBRARY_PREFIX%\.crates.toml"
if exist "%LIBRARY_PREFIX%\.crates2.json" del /f /q "%LIBRARY_PREFIX%\.crates2.json"

if not exist "%LIBRARY_INC%\rgsaddle.h" exit 1
if not exist "%LIBRARY_INC%\rgsaddle\session.hpp" exit 1
if not exist "%LIBRARY_INC%\rgsaddle\stencil.hpp" exit 1
if not exist "%LIBRARY_BIN%\rgsaddle.dll" exit 1
if not exist "%LIBRARY_LIB%\rgsaddle.dll.lib" exit 1
if not exist "%LIBRARY_LIB%\pkgconfig\rgsaddle.pc" exit 1
