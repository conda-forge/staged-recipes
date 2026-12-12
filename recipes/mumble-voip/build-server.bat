@echo off
:: Build script for mumble-server on Windows
:: See: https://github.com/mumble-voip/mumble/blob/master/docs/dev/build-instructions/build_windows.md
setlocal enabledelayedexpansion

cd /d "%SRC_DIR%\src\mumble"

:: Copy CMake config files provided alongside the recipe
copy "%SRC_DIR%\cmake-config\cmake_system_libs.cmake" .
copy "%SRC_DIR%\cmake-config\conda_toolchain.cmake" .

cmake %CMAKE_ARGS% -B build ^
    -G Ninja ^
    -DCMAKE_CXX_STANDARD=20 ^
    -DCMAKE_CXX_STANDARD_REQUIRED=ON ^
    -Dzeroconf=OFF ^
    -Dice=OFF ^
    -Dclient=OFF ^
    -Dserver=ON ^
    "-DCMAKE_PREFIX_PATH=%LIBRARY_PREFIX%" ^
    "-DCMAKE_INSTALL_LIBDIR=%LIBRARY_PREFIX%\lib" ^
    "-DCMAKE_INSTALL_BINDIR=%LIBRARY_PREFIX%\bin" ^
    "-DCMAKE_INSTALL_INCLUDEDIR=%LIBRARY_PREFIX%\include" ^
    "-DMUMBLE_INSTALL_EXECUTABLEDIR=%PREFIX%\bin" ^
    "-DMUMBLE_INSTALL_LIBDIR=%LIBRARY_PREFIX%\lib\mumble" ^
    "-DMUMBLE_INSTALL_PLUGINDIR=%LIBRARY_PREFIX%\lib\mumble\plugins" ^
    "-DCMAKE_CXX_FLAGS=/EHsc /DWIN32 /wd4996" ^
    "-DCMAKE_C_FLAGS=/std:c11 /EHsc /DWIN32 /wd4996" ^
    "-DCMAKE_CXX_FLAGS_RELEASE=/MD /O2 /DNDEBUG" ^
    "-DCMAKE_C_FLAGS_RELEASE=/MD /O2 /DNDEBUG" ^
    "-DCMAKE_EXE_LINKER_FLAGS=/DEFAULTLIB:ws2_32.lib /DEFAULTLIB:crypt32.lib" ^
    "-DQt5_DIR=%LIBRARY_PREFIX%\lib\cmake\Qt5" ^
    "-DProtobuf_ROOT=%LIBRARY_PREFIX%" ^
    "-DProtobuf_DIR=%LIBRARY_PREFIX%\lib\cmake\protobuf" ^
    --toolchain conda_toolchain.cmake ^
    -Dbundled-gsl=OFF
if not "%ERRORLEVEL%"=="0" exit /b 1

cmake --build build -j %CPU_COUNT%
if not "%ERRORLEVEL%"=="0" exit /b 1

cmake --install build
if not "%ERRORLEVEL%"=="0" exit /b 1
