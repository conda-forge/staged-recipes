@echo off
setlocal
set "destination=%LIBRARY_PREFIX%\share\blender\4.5\scripts\addons_core\cycles\lib"
rem Only zstd_compress runs on the build machine. No host libraries are linked.
set "PREFIX=%BUILD_PREFIX%"
set "LIBRARY_PREFIX=%BUILD_PREFIX%\Library"
copy /Y "%RECIPE_DIR%\windows-dependencies.cmake" . || exit /b 1
rem Ninja parallelizes architectures. Do not let each ptxas use every core too.
cmake -S . -B build -G Ninja ^
    -C build_files/cmake/config/blender_lite.cmake ^
    -C build_files/cmake/config/blender_headless.cmake ^
    -DCMAKE_BUILD_TYPE=RelWithDebInfo -DWITH_WINDOWS_BUNDLE_CRT=OFF ^
    -DWITH_PYTHON_INSTALL=OFF ^
    -DWITH_VULKAN_BACKEND=OFF -DWITH_CYCLES=ON -DWITH_TBB=ON ^
    -DWITH_TBB_MALLOC_PROXY=OFF -DWITH_CYCLES_CUDA_BINARIES=ON ^
    -DWITH_CYCLES_CUDA_BUILD_SERIAL=ON -DCUDA_TOOLKIT_ROOT_DIR=%LIBRARY_PREFIX:\=/% || exit /b 1
cmake --build build --target cycles_kernel_cuda --parallel 4 || exit /b 1
mkdir "%destination%" || exit /b 1
copy build\intern\cycles\kernel\kernel_*.zst "%destination%\" || exit /b 1
