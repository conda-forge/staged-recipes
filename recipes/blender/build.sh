#!/bin/bash
set -euo pipefail

options=(
  -DPYTHON_SITE_PACKAGES="${SP_DIR}"
  -DWITH_HEADLESS=OFF
  -DWITH_GHOST_X11=ON
  -DWITH_GHOST_WAYLAND=ON
  -DWITH_GHOST_WAYLAND_DYNLOAD=ON
  -DWITH_GHOST_WAYLAND_LIBDECOR=ON
  -DWITH_OPENGL_BACKEND=ON
  -DWITH_VULKAN_BACKEND=ON
  -DWITH_OPENCOLORIO=ON
)

cmake -S . -B build -G Ninja ${CMAKE_ARGS} \
  -C build_files/cmake/config/blender_lite.cmake \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
  -DWITH_LIBS_PRECOMPILED=OFF \
  -DWITH_STRICT_BUILD_OPTIONS=ON \
  -DWITH_BUILDINFO=OFF \
  -DWITH_CPU_CHECK=OFF \
  -DWITH_UI_TESTS_HEADLESS=OFF \
  -DWITH_MEM_JEMALLOC=OFF \
  -DWITH_NINJA_POOL_JOBS=OFF \
  -DWITH_INSTALL_PORTABLE=OFF \
  -DWITH_INSTALL_COPYRIGHT=OFF \
  -DWITH_SYSTEM_FREETYPE=ON \
  -DWITH_PYTHON_INSTALL=OFF \
  -DWITH_PYTHON_INSTALL_NUMPY=OFF \
  -DWITH_PYTHON_INSTALL_ZSTANDARD=OFF \
  -DWITH_PYTHON_NUMPY=OFF \
  -DPYTHON_ROOT_DIR="${PREFIX}" \
  -DPYTHON_VERSION=3.11 \
  -DWITH_TBB=ON \
  -DWITH_CYCLES=ON \
  -DWITH_CYCLES_DEVICE_CUDA=OFF \
  -DWITH_CYCLES_DEVICE_HIP=OFF \
  -DWITH_CYCLES_DEVICE_OPTIX=OFF \
  -DWITH_CYCLES_CUDA_BINARIES=OFF \
  -DWITH_CYCLES_HIP_BINARIES=OFF \
  -DWITH_PYTHON_MODULE=OFF \
  "${options[@]}"

# Blender's data directory is named after its series (405 -> 4.5). Staging outputs have no
# PKG_VERSION, so read it from the source.
version_number=$(sed -n 's/^#define BLENDER_VERSION \([0-9]*\)$/\1/p' source/blender/blenkernel/BKE_blender_version.h)
series="$((version_number / 100)).$((version_number % 100))"

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build --strip

# Reconfigure in place so Ninja reuses objects common to Blender and bpy.
cmake -S . -B build -DWITH_PYTHON_MODULE=ON
cmake --build build --parallel "${CPU_COUNT}"
cmake --install build --strip

# Both entry points use blender-data.
rm -r "${SP_DIR}/bpy/${series}"
ln -s "../../../../share/blender/${series}" "${SP_DIR}/bpy/${series}"
