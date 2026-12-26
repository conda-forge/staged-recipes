@echo off
rem Keep Windows profile junctions out of the work tree copied into the staging cache.
set "USERPROFILE=%BUILD_PREFIX%"
copy /Y "%RECIPE_DIR%\windows-dependencies.cmake" . || exit /b 1
cmake -S . -B build -G Ninja ^
    -C build_files/cmake/config/blender_lite.cmake ^
    -DWITH_HEADLESS=OFF -DWITH_OPENGL_BACKEND=ON ^
    -DCMAKE_BUILD_TYPE=RelWithDebInfo ^
    -DCMAKE_INSTALL_PREFIX="%SP_DIR%" ^
    -DWITH_PYTHON_MODULE=ON -DWITH_PYTHON_INSTALL=OFF ^
    -DWITH_WINDOWS_BUNDLE_CRT=OFF -DWITH_TBB_MALLOC_PROXY=OFF ^
    -DWITH_CPU_CHECK=OFF -DWITH_CYCLES=ON -DWITH_OPENCOLORIO=ON ^
    -DWITH_CYCLES_DEVICE_HIP=OFF ^
    -DWITH_CYCLES_EMBREE=ON -DWITH_OPENIMAGEDENOISE=ON ^
    -DWITH_IMAGE_OPENEXR=ON -DWITH_CODEC_FFMPEG=ON ^
    -DWITH_OPENSUBDIV=ON ^
    -DWITH_BOOST=ON -DWITH_OPENVDB=ON -DWITH_OPENVDB_BLOSC=ON ^
    -DWITH_NANOVDB=ON ^
    -DWITH_CYCLES_PATH_GUIDING=ON ^
    -DWITH_CYCLES_OSL=ON -DWITH_PUGIXML=ON ^
    -DWITH_VULKAN_BACKEND=ON -DWITH_TBB=ON || exit /b 1
cmake --build build --parallel %CPU_COUNT% || exit /b 1
cmake --install build || exit /b 1

mkdir "%LIBRARY_PREFIX%\share\blender" || exit /b 1
move "%SP_DIR%\bpy\4.5" "%LIBRARY_PREFIX%\share\blender\" || exit /b 1

rem Reuse the module's objects and resources. Only the executable is needed here.
cmake -S . -B build -DWITH_PYTHON_MODULE=OFF || exit /b 1
cmake --build build --target blender --parallel %CPU_COUNT% || exit /b 1
copy build\bin\blender.exe "%LIBRARY_BIN%\" || exit /b 1
