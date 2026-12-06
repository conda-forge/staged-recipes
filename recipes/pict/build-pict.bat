@echo on

set "CXXFLAGS=%CXXFLAGS% /EHsc"

cmake ^
    %CMAKE_ARGS% ^
    %PICT_CMAKE_ARGS% ^
    -D CMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%" ^
    || exit 2

cmake --build build --target install ^
    || exit 3

md "%LIBRARY_LIB%" ^
    || exit 4

copy "build\clidll\pict.dll" "%LIBRARY_LIB%" ^
    || exit 5
