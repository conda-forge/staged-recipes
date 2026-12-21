@echo on
if not defined PREFIX exit 1
if not defined PKG_VERSION exit 1
if not defined LIBRARY_LIB exit 1
if not defined LIBRARY_BIN exit 1

set "PKG_CONFIG_ALLOW_SYSTEM_CFLAGS=1"
set "PKG_CONFIG_ALLOW_SYSTEM_LIBS=1"
set "PKG_CONFIG_PATH=%LIBRARY_LIB%\pkgconfig;%PKG_CONFIG_PATH%"
set "PATH=%LIBRARY_BIN%;%PATH%"

pkg-config --define-prefix --exists "rgsaddle = %PKG_VERSION%"
if errorlevel 1 exit 1

for /f "delims=" %%V in ('pkg-config --define-prefix --modversion rgsaddle') do set "MODVERSION=%%V"
if not "%MODVERSION%"=="%PKG_VERSION%" (
  echo pkg-config version %MODVERSION% != %PKG_VERSION%
  exit 1
)

cmake -S "%CD%" -B "%CD%\build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DEXPECTED_VERSION=%PKG_VERSION%
if errorlevel 1 exit 1
cmake --build "%CD%\build"
if errorlevel 1 exit 1
"%CD%\build\abi_smoke.exe"
if errorlevel 1 exit 1
