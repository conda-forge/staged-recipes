@echo on

cmake -B build -G Ninja %CMAKE_ARGS% -DKDE_INSTALL_LIBDIR=lib -DBUILD_TESTING=OFF
if %ERRORLEVEL% neq 0 exit /b 1

cmake --build build
if %ERRORLEVEL% neq 0 exit /b 1

cmake --install build
if %ERRORLEVEL% neq 0 exit /b 1
