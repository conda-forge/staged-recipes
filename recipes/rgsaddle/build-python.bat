@echo on
cd /d "%SRC_DIR%"
if errorlevel 1 exit 1

if not exist "%SRC_DIR%\corrosion\CMakeLists.txt" (
  echo corrosion source is missing from %SRC_DIR%\corrosion
  exit 1
)

if "%target_platform%"=="win-64" set "CARGO_BUILD_TARGET=x86_64-pc-windows-msvc"
if "%target_platform%"=="win-arm64" set "CARGO_BUILD_TARGET=aarch64-pc-windows-msvc"
if not defined CARGO_BUILD_TARGET (
  echo unsupported target_platform %target_platform%
  exit 1
)

set "CARGO_PROFILE_RELEASE_STRIP=symbols"
set "CARGO_PROFILE_RELEASE_LTO=fat"

set "CORROSION_DIR=%SRC_DIR%\corrosion"
set "CORROSION_DIR=%CORROSION_DIR:\=/%"
set "CMAKE_ARGS=%CMAKE_ARGS% -DFETCHCONTENT_SOURCE_DIR_CORROSION=%CORROSION_DIR% -DFETCHCONTENT_FULLY_DISCONNECTED=ON -DRust_CARGO_TARGET=%CARGO_BUILD_TARGET%"
if not defined CMAKE_GENERATOR set "CMAKE_GENERATOR=Ninja"

"%PYTHON%" -m pip install . --no-deps --no-build-isolation -vv
if errorlevel 1 exit 1

cargo-bundle-licenses --format yaml --output "%SRC_DIR%\THIRDPARTY.yml"
if errorlevel 1 exit 1
