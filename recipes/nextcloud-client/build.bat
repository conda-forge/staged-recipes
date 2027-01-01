@echo on

:: -DBUILD_SHELL_INTEGRATION=OFF: on Windows it would add MSVC-only
:: Explorer COM extension DLLs; the VFS cfapi plugin and its shell
:: extension are built in and ship regardless.

cmake -B build -G Ninja %CMAKE_ARGS% -DBUILD_TESTING=OFF -DBUILD_SHELL_INTEGRATION=OFF -DBUILD_SHELL_INTEGRATION_ICONS=OFF
if %ERRORLEVEL% neq 0 exit /b 1

cmake --build build
if %ERRORLEVEL% neq 0 exit /b 1

cmake --install build
if %ERRORLEVEL% neq 0 exit /b 1
