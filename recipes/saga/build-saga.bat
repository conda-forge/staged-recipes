@echo on
setlocal EnableDelayedExpansion

:: DEPS_FROM_ENVARS (on by default with MSVC) makes SAGA look for its
:: dependencies in environment variables; conda's prefix has them all.
cmake -S saga-gis -B build -G Ninja %CMAKE_ARGS% ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DCMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%" ^
    -DCMAKE_INSTALL_LIBDIR=lib ^
    -DDEPS_FROM_ENVARS=OFF ^
    -DPARALLEL_BUILD=OFF ^
    -DwxWidgets_ROOT_DIR="%LIBRARY_PREFIX%" ^
    -DWITH_GUI=ON ^
    -DWITH_TOOLS=ON ^
    -DWITH_PYTHON=OFF ^
    -DWITH_SYSTEM_SVM=ON ^
    -DWITH_MRMR=OFF ^
    -DWITH_DEV_TOOLS=OFF ^
    -DWITH_EXCERCISES=OFF ^
    -DWITH_TOOL_DB_MYSQL=OFF ^
    -DWITH_TOOLS_RIEGL=OFF ^
    -DWITH_CLOUD_STORAGE=OFF
if %ERRORLEVEL% neq 0 exit 1

cmake --build build --parallel %CPU_COUNT%
if %ERRORLEVEL% neq 0 exit 1

cmake --install build
if %ERRORLEVEL% neq 0 exit 1

:: SAGA on Windows keeps everything in one folder: saga_api.dll next to the
:: programs, the tool libraries in .\tools (toolchains included), its data in
:: .\resources. It also leaves PATH out of its DLL search
:: (SetDefaultDllDirectories), so that folder has to be the one with conda's
:: DLLs: Library\bin. The install rules put the DLLs in lib instead.
move /y "%LIBRARY_LIB%\saga_api.dll" "%LIBRARY_BIN%\"
if %ERRORLEVEL% neq 0 exit 1
move /y "%LIBRARY_LIB%\saga_gdi.dll" "%LIBRARY_BIN%\"
if %ERRORLEVEL% neq 0 exit 1
mkdir "%LIBRARY_BIN%\tools"
move /y "%LIBRARY_LIB%\saga\*.dll" "%LIBRARY_BIN%\tools\"
if %ERRORLEVEL% neq 0 exit 1
:: what stays in lib\saga are the tools' import libraries: nothing links a tool
rmdir /s /q "%LIBRARY_LIB%\saga"

:: with MSVC the build installs neither the toolchains nor the resources
xcopy /s /i /q /y saga-gis\src\accessories\toolchains\*.xml "%LIBRARY_BIN%\tools\toolchains\"
if %ERRORLEVEL% neq 0 exit 1
xcopy /s /i /q /y saga-gis\src\accessories\resources "%LIBRARY_BIN%\resources\"
if %ERRORLEVEL% neq 0 exit 1

:: SAGA reads these from the program's folder on Windows: the projection
:: database (saga_cmd uses it too), the tip of the day, the translations. The
:: install rules put the first three in share\saga; with Visual Studio a post-build
:: step copies them next to the programs, which Ninja builds skip (patch 0004).
move /y "%LIBRARY_PREFIX%\share\saga\saga.srs" "%LIBRARY_BIN%\"
if %ERRORLEVEL% neq 0 exit 1
move /y "%LIBRARY_PREFIX%\share\saga\saga_preferences.srs" "%LIBRARY_BIN%\"
if %ERRORLEVEL% neq 0 exit 1
move /y "%LIBRARY_PREFIX%\share\saga\saga_tip.txt" "%LIBRARY_BIN%\saga_gui.tip"
if %ERRORLEVEL% neq 0 exit 1
copy /y saga-gis\src\saga_core\saga_gui\res\saga.*.txt "%LIBRARY_BIN%\"
if %ERRORLEVEL% neq 0 exit 1
rmdir "%LIBRARY_PREFIX%\share\saga"
