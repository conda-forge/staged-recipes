@echo on
setlocal EnableDelayedExpansion

REM Configure
cmake -S "%SRC_DIR%" -B build -G "Ninja" ^
      %CMAKE_ARGS% ^
      -DCMAKE_BUILD_TYPE=Release ^
      -DCMAKE_LIBRARY_PATH="%LIBRARY_LIB%" ^
      -DCMAKE_INSTALL_PREFIX="%LIBRARY_PREFIX%" ^
      -DCMAKE_INSTALL_BINDIR=bin ^
      -DCMAKE_INSTALL_LIBDIR=lib ^
      -DCMAKE_INSTALL_INCLUDEDIR=include ^
      -DCMAKE_FIND_FRAMEWORK=NEVER ^
      -DCMAKE_FIND_APPBUNDLE=NEVER ^
      -DCMAKE_WINDOWS_EXPORT_ALL_SYMBOLS=ON ^
      -DBUILD_TESTING=ON ^
      -DBUILD_DOCS=OFF
if errorlevel 1 exit 1

REM Build in parallel using all available cores
cmake --build build --config Release --parallel
if errorlevel 1 exit 1

REM Install
cmake --install build --config Release
if errorlevel 1 exit 1

REM Run tests
cmake --build build --target test
if errorlevel 1 exit 1
