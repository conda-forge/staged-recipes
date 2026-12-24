@echo on
setlocal EnableDelayedExpansion

rem MSVC build; non-unix layout puts everything under %LIBRARY_PREFIX%.
rem configure.py refuses --enable-shared-library together with --enable-static-library
rem on windows (both would produce botan-3.lib), so only the DLL + import lib is built.

rem Botan's module info.txt asks for bz2.lib and lzma.lib; conda-forge ships
rem libbz2.lib / liblzma.lib. Provide aliases in a scratch dir when they are missing.
set "ALIAS_LIBS=%SRC_DIR%\_alias_libs"
if not exist "%ALIAS_LIBS%" mkdir "%ALIAS_LIBS%"
if not exist "%LIBRARY_LIB%\bz2.lib" (
    if exist "%LIBRARY_LIB%\libbz2.lib" copy "%LIBRARY_LIB%\libbz2.lib" "%ALIAS_LIBS%\bz2.lib"
)
if not exist "%LIBRARY_LIB%\lzma.lib" (
    if exist "%LIBRARY_LIB%\liblzma.lib" copy "%LIBRARY_LIB%\liblzma.lib" "%ALIAS_LIBS%\lzma.lib"
)

python configure.py ^
    --prefix=%LIBRARY_PREFIX% ^
    --os=windows ^
    --cc=msvc ^
    --cpu=x86_64 ^
    --build-tool=ninja ^
    --enable-shared-library ^
    --disable-static-library ^
    --without-documentation ^
    --with-zlib ^
    --with-bzip2 ^
    --with-lzma ^
    --with-external-includedir=%LIBRARY_INC% ^
    --with-external-libdir=%LIBRARY_LIB% ^
    --with-external-libdir=%ALIAS_LIBS%
if errorlevel 1 exit /b 1

ninja -j%CPU_COUNT%
if errorlevel 1 exit /b 1

rem Upstream test suite; the binary is not installed. It needs the DLL next to it.
set "PATH=%CD%;%PATH%"
botan-test.exe --test-threads=%CPU_COUNT%
if errorlevel 1 exit /b 1

ninja install
if errorlevel 1 exit /b 1

rem The windows target installs the CLI as botan-cli.exe; expose it as botan.exe.
copy "%LIBRARY_BIN%\botan-cli.exe" "%LIBRARY_BIN%\botan.exe"
if errorlevel 1 exit /b 1
del "%LIBRARY_BIN%\botan-cli.exe"

rem Botan does not install a pkg-config file for windows (uses_pkg_config no); write one.
set "PC_PREFIX=%LIBRARY_PREFIX:\=/%"
if not exist "%LIBRARY_LIB%\pkgconfig" mkdir "%LIBRARY_LIB%\pkgconfig"
set "PC=%LIBRARY_LIB%\pkgconfig\botan-3.pc"
>"%PC%" echo prefix=%PC_PREFIX%
>>"%PC%" echo exec_prefix=${prefix}
>>"%PC%" echo libdir=${prefix}/lib
>>"%PC%" echo includedir=${prefix}/include
>>"%PC%" echo.
>>"%PC%" echo Name: Botan
>>"%PC%" echo Description: Crypto and TLS for Modern C++
>>"%PC%" echo Version: %PKG_VERSION%
>>"%PC%" echo.
>>"%PC%" echo Libs: -L${libdir} -lbotan-3
>>"%PC%" echo Cflags: -I${includedir}/botan-3
if errorlevel 1 exit /b 1
