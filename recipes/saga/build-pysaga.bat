@echo on
setlocal EnableDelayedExpansion

:: PySAGA is a SWIG extension built per Python version. Configure SAGA's own
:: CMake with only the API + Python module, build just that target, and
:: copy the PySAGA package; saga_api.dll itself comes from the saga output.
:: At import PySAGA finds it in Library\bin (patch 0003).
cmake -S saga-gis -B build-py -G Ninja %CMAKE_ARGS% ^
    -DCMAKE_BUILD_TYPE=Release ^
    -DCMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%" ^
    -DCMAKE_INSTALL_LIBDIR=lib ^
    -DDEPS_FROM_ENVARS=OFF ^
    -DPARALLEL_BUILD=OFF ^
    -DwxWidgets_ROOT_DIR="%LIBRARY_PREFIX%" ^
    -DWITH_GUI=OFF ^
    -DWITH_TOOLS=OFF ^
    -DWITH_PYTHON=ON ^
    -DWITH_PYTHON_PKG=ON ^
    -DWITH_MRMR=OFF ^
    -DPython_EXECUTABLE="%PYTHON%" ^
    -DPYTHON_INSTALL_DIR="%SP_DIR%"
if %ERRORLEVEL% neq 0 exit 1

cmake --build build-py --parallel %CPU_COUNT% --target saga_api_python
if %ERRORLEVEL% neq 0 exit 1

set "SRC=saga-gis\src\accessories\python"
set "GEN=build-py\src\saga_core\saga_api\saga_api_python"
set "DST=%SP_DIR%\PySAGA"
mkdir "%DST%"
copy /y "%GEN%\_saga_api*.pyd" "%DST%\"
if %ERRORLEVEL% neq 0 exit 1
copy /y "%GEN%\saga_api.py" "%DST%\"
if %ERRORLEVEL% neq 0 exit 1
for %%f in (__init__.py convert.py helper.py plot.py saga_api.pyi) do (
    copy /y "%SRC%\%%f" "%DST%\"
    if !ERRORLEVEL! neq 0 exit 1
)
xcopy /s /i /q /y "%SRC%\data\*.py" "%DST%\data\"
if %ERRORLEVEL% neq 0 exit 1
xcopy /s /i /q /y "%SRC%\tools\*.py" "%DST%\tools\"
if %ERRORLEVEL% neq 0 exit 1
