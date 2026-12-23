@echo on

:: Upstream nmake/MSVC build path (INSTALL.md, "Windows Build"); nmake,
:: rc and link come from the Visual Studio environment.

setlocal enabledelayedexpansion

:: environment variables so the recursive nmake call into src/ inherits
:: them; OPENSSL_DIR points at the openssl prefix (include/ +
:: lib/libcrypto.lib)
set "BUILD_FOR=WIN64"
set "OPENSSL_DIR=%LIBRARY_PREFIX%"

nmake /f Makefile.mak
if %ERRORLEVEL% neq 0 exit /b 1

:: no install target upstream: mirror the autotools layout by hand
if not exist "%LIBRARY_BIN%" mkdir "%LIBRARY_BIN%"
if not exist "%LIBRARY_LIB%" mkdir "%LIBRARY_LIB%"
if not exist "%LIBRARY_INC%" mkdir "%LIBRARY_INC%"

copy /Y src\libp11.dll "%LIBRARY_BIN%"
if %ERRORLEVEL% neq 0 exit /b 1
copy /Y src\libp11.lib "%LIBRARY_LIB%"
if %ERRORLEVEL% neq 0 exit /b 1
copy /Y src\libp11.h "%LIBRARY_INC%"
if %ERRORLEVEL% neq 0 exit /b 1
copy /Y src\p11_err.h "%LIBRARY_INC%"
if %ERRORLEVEL% neq 0 exit /b 1
copy /Y src\p11_ver.h "%LIBRARY_INC%"
if %ERRORLEVEL% neq 0 exit /b 1

:: engine/provider modules: the openssl .pc points enginesdir/modulesdir
:: here (lib/ossl-modules)
if not exist "%LIBRARY_LIB%\ossl-modules" mkdir "%LIBRARY_LIB%\ossl-modules"
copy /Y src\pkcs11.dll "%LIBRARY_LIB%\ossl-modules"
if %ERRORLEVEL% neq 0 exit /b 1
copy /Y src\pkcs11prov.dll "%LIBRARY_LIB%\ossl-modules"
if %ERRORLEVEL% neq 0 exit /b 1

:: pkg-config metadata as in src/libp11.pc.in
if not exist "%LIBRARY_LIB%\pkgconfig" mkdir "%LIBRARY_LIB%\pkgconfig"
(
echo prefix=%PREFIX%\Library
echo exec_prefix=${prefix}
echo libdir=${exec_prefix}/lib
echo includedir=${prefix}/include
echo.
echo Name: libp11
echo Description: High-level wrapper around the PKCS#11 API
echo Version: 0.4.21
echo Libs: -L${libdir} -lp11
echo Libs.private: -lcrypto
echo Cflags: -I${includedir}
) > "%LIBRARY_LIB%\pkgconfig\libp11.pc"
if %ERRORLEVEL% neq 0 exit /b 1
