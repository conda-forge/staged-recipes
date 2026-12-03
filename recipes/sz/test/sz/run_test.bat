@echo on

:: sz must not pull in HDF5.
if exist "%LIBRARY_BIN%\hdf5.dll" exit 1

cmake -S test\sz -B build-test -G Ninja %CMAKE_ARGS% -DCMAKE_PREFIX_PATH="%LIBRARY_PREFIX%"
if errorlevel 1 exit 1
cmake --build build-test
if errorlevel 1 exit 1
build-test\test_sz3.exe
if errorlevel 1 exit 1
