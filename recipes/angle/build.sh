#!/usr/bin/env bash
set -euo pipefail

port=ladybird/Meta/CMake/vcpkg/overlay-ports/angle
cp "$port"/cmake-buildsystem/*.cmake "$port"/cmake-buildsystem/CMakeLists.txt .
cp -r "$port"/cmake-buildsystem/cmake .
# EGL/GLES are shared libraries; private link dependencies need not be found by consumers.
printf '%s\n' 'include("${CMAKE_CURRENT_LIST_DIR}/unofficial-angle-targets.cmake")' > unofficial-angle-config.cmake
cp include-CMakeLists.txt include/CMakeLists.txt

# Use ANGLE's checked-in generated sources and WebKit's GN-to-CMake converter.
python gni-to-cmake.py src/compiler.gni Compiler.cmake
python gni-to-cmake.py src/libGLESv2.gni GLESv2.cmake
python gni-to-cmake.py src/libANGLE/renderer/d3d/BUILD.gn D3D.cmake --prepend src/libANGLE/renderer/d3d/
python gni-to-cmake.py src/libANGLE/renderer/gl/BUILD.gn GL.cmake --prepend src/libANGLE/renderer/gl/
python gni-to-cmake.py src/libANGLE/renderer/metal/BUILD.gn Metal.cmake --prepend src/libANGLE/renderer/metal/
if [[ "$ANGLE_PORT" == Linux ]]; then
    python gni-to-cmake.py src/libANGLE/renderer/vulkan/vulkan_backend.gni Vulkan.cmake --prepend src/libANGLE/renderer/vulkan/
    # This WebKit converter mishandles GN list += variable (rather than a literal list).
    sed 's/list(APPEND vulkan_backend_sourcesendif()/list(APPEND vulkan_backend_sources ${vulkan_backend_dma_buf_sources})\
endif()/' Vulkan.cmake > Vulkan.cmake.fixed
    mv Vulkan.cmake.fixed Vulkan.cmake
    printf '%s\n' '#define VMA_IMPLEMENTATION' '#include <vk_mem_alloc.h>' > angle-vma.cpp
    # Preserve the license notices from the header-only/source dependencies compiled into ANGLE.
    sed '/^#ifndef /,$d' "$PREFIX/include/vma/vk_mem_alloc.h" > LICENSE.vma
    sed -n '/^ \* Copyright (c) /,$p' "$PREFIX/include/volk.h" > LICENSE.volk
    grep -q 'Permission is hereby granted' LICENSE.vma
    grep -q 'Permission is hereby granted' LICENSE.volk
fi

mkdir -p third_party/zlib/google
base64 -d < compression_utils_portable.cc.base64 > third_party/zlib/google/compression_utils_portable.cc
base64 -d < compression_utils_portable.h.base64 > third_party/zlib/google/compression_utils_portable.h

# ANGLE normally generates these from the Git checkout. A source tarball has no .git.
commit_hash="${ANGLE_COMMIT:0:12}"
printf '#define ANGLE_COMMIT_HASH "%s"\n#define ANGLE_COMMIT_HASH_SIZE 12\n#define ANGLE_COMMIT_DATE "2025-08-19"\n#define ANGLE_REVISION %s\n' "$commit_hash" "$PKG_VERSION" > angle_commit.h
printf '#define ANGLE_PROGRAM_VERSION "%s"\n#define ANGLE_PROGRAM_VERSION_HASH_SIZE 12\n' "$commit_hash" > ANGLEShaderProgramVersion.h
cp angle_commit.h ANGLEShaderProgramVersion.h src/common/

cmake -S . -B build -G Ninja ${CMAKE_ARGS} \
    -DBUILD_SHARED_LIBS=ON \
    -DANGLE_IS_64_BIT_CPU=1 \
    -DPORT="$ANGLE_PORT" \
    -DUSE_METAL="$ANGLE_USE_METAL" \
    -DANGLE_USE_D3D11_COMPOSITOR_NATIVE_WINDOW="$ANGLE_D3D11_COMPOSITOR"
cmake --build build --parallel "${CPU_COUNT}"
cmake --install build
