@echo on
setlocal enabledelayedexpansion

:: resolve absolute tool paths first, then derive major from clang (robust vs empty PKG_VERSION)
where clang
where llvm-ar
clang --version
llvm-ar --version

for /f "delims=" %%i in ('where clang') do set "CLANG_BIN=%%i" & goto :got_clang
:got_clang
for /f "delims=" %%i in ('where clang++') do set "CLANGXX_BIN=%%i" & goto :got_clangxx
:got_clangxx
for /f "delims=" %%i in ('where llvm-ar') do set "LLVM_AR_BIN=%%i" & goto :got_ar
:got_ar
for /f "delims=" %%i in ('where llvm-ranlib') do set "LLVM_RANLIB_BIN=%%i" & goto :got_ranlib
:got_ranlib
for /f "tokens=1 delims=." %%i in ('clang -dumpversion') do set "MAJOR_VER=%%i"
:: CMake needs forward slashes even on Windows (else \b, \l escapes)
set "LIB_FWD=%LIBRARY_PREFIX:\=/%"
set "RESOURCE_DIR_FWD=%LIB_FWD%/lib/clang/%MAJOR_VER%"
set "RESOURCE_DIR=%LIBRARY_PREFIX%\lib\clang\%MAJOR_VER%"
set "CLANG_FWD=%CLANG_BIN:\=/%"
set "CLANGXX_FWD=%CLANGXX_BIN:\=/%"
set "LLVM_AR_FWD=%LLVM_AR_BIN:\=/%"
set "LLVM_RANLIB_FWD=%LLVM_RANLIB_BIN:\=/%"
echo CLANG=%CLANG_FWD%
echo AR=%LLVM_AR_FWD%

if exist compiler-rt (
  set "SRC_RT=compiler-rt"
) else (
  echo "compiler-rt dir not found"
  dir
  exit 1
)

cmake -S %SRC_RT% -B build-wasip1 -G Ninja ^
  -DCMAKE_BUILD_TYPE=Release ^
  -DCMAKE_INSTALL_PREFIX="%LIB_FWD%" ^
  -DCMAKE_PREFIX_PATH="%LIB_FWD%" ^
  -DCMAKE_AR="%LLVM_AR_FWD%" ^
  -DCMAKE_RANLIB="%LLVM_RANLIB_FWD%" ^
  -DCMAKE_ASM_COMPILER="%CLANG_FWD%" ^
  -DCMAKE_C_COMPILER="%CLANG_FWD%" ^
  -DCMAKE_CXX_COMPILER="%CLANGXX_FWD%" ^
  -DCMAKE_C_COMPILER_WORKS=ON ^
  -DCMAKE_CXX_COMPILER_WORKS=ON ^
  -DCMAKE_C_LINKER_DEPFILE_SUPPORTED=OFF ^
  -DCMAKE_CXX_LINKER_DEPFILE_SUPPORTED=OFF ^
  -DCMAKE_SYSTEM_NAME=WASI ^
  -DCMAKE_SYSTEM_PROCESSOR=wasm32 ^
  -DCMAKE_SYSTEM_VERSION=1 ^
  -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY ^
  -DCMAKE_C_FLAGS=-fno-exceptions ^
  -DCMAKE_CXX_FLAGS=-fno-exceptions ^
  -DCOMPILER_RT_BAREMETAL_BUILD=ON ^
  -DCOMPILER_RT_STANDALONE_BUILD=ON ^
  -DLLVM_DIR="%LIB_FWD%/lib/cmake/llvm" ^
  -DLLVM_CONFIG_PATH="%LIB_FWD%/bin/llvm-config.exe" ^
  -DCMAKE_MODULE_PATH="%LIB_FWD%/lib/cmake" ^
  -DCOMPILER_RT_BUILD_CTX_PROFILE=OFF ^
  -DCOMPILER_RT_BUILD_GWP_ASAN=OFF ^
  -DCOMPILER_RT_BUILD_LIBFUZZER=OFF ^
  -DCOMPILER_RT_BUILD_MEMPROF=OFF ^
  -DCOMPILER_RT_BUILD_ORC=OFF ^
  -DCOMPILER_RT_BUILD_PROFILE=OFF ^
  -DCOMPILER_RT_BUILD_SANITIZERS=OFF ^
  -DCOMPILER_RT_BUILD_XRAY=OFF ^
  -DCOMPILER_RT_DEFAULT_TARGET_ONLY=ON ^
  -DCOMPILER_RT_HAS_FPIC_FLAG=OFF ^
  -DCOMPILER_RT_INCLUDE_TESTS=OFF ^
  -DCOMPILER_RT_INSTALL_PATH="%RESOURCE_DIR_FWD%" ^
  -DLLVM_ENABLE_PER_TARGET_RUNTIME_DIR=ON ^
  -DCMAKE_C_COMPILER_TARGET=wasm32-wasip1 ^
  -DCMAKE_CXX_COMPILER_TARGET=wasm32-wasip1 ^
  -DCMAKE_ASM_COMPILER_TARGET=wasm32-wasip1
if %ERRORLEVEL% neq 0 exit 1
cmake --build build-wasip1
if %ERRORLEVEL% neq 0 exit 1
cmake --install build-wasip1
if %ERRORLEVEL% neq 0 exit 1

dir "%RESOURCE_DIR%\lib"
