@echo on

set

set "CXXFLAGS=%CXXFLAGS% /EHsc"

cmake ^
    -B build ^
    -D BUILD_SHARED_LIBS=ON ^
    -D CMAKE_BUILD_TYPE=Release ^
    -D CMAKE_BUILD_WITH_INSTALL_RPATH=ON ^
    -D CMAKE_CXX_COMPILER="%CXX%" ^
    -D CMAKE_CXX_FLAGS="%CXXFLAGS%" ^
    -D CMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%" ^
    -D CMAKE_PREFIX_PATH="%LIBRARY_PREFIX%" ^
    -G Ninja ^
    -S . ^
    || exit 2

cmake --build build --target install ^^
    || exit 3

md "%LIBRARY_LIB%" ^
    || exit 4

copy "build\clidll\pict.dll" "%LIBRARY_LIB%" ^
    || exit 5
