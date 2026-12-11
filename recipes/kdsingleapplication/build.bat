@echo on

cmake -B build -G Ninja %CMAKE_ARGS% -DKDSingleApplication_QT6=ON -DKDSingleApplication_EXAMPLES=OFF -DKDSingleApplication_TESTS=OFF
if %ERRORLEVEL% neq 0 exit /b 1

cmake --build build
if %ERRORLEVEL% neq 0 exit /b 1

cmake --install build
if %ERRORLEVEL% neq 0 exit /b 1
