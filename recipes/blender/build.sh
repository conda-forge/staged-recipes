#!/bin/bash
set -euo pipefail

# The kernel outputs need Blender's CMake configuration, but only build the
# corresponding Cycles target. The application loads the driver at runtime.
options=()
case "${1:-}" in
  cuda)
    options+=(
      -DWITH_CYCLES_CUDA_BINARIES=ON
      -DWITH_CYCLES_CUDA_BUILD_SERIAL=ON
      -DCUDA_TOOLKIT_ROOT_DIR="${PREFIX}/targets/x86_64-linux"
      -DCUDA_HOST_COMPILER="$(command -v "${CXX}")"
    )
    ;;
  hip)
    options+=(-DWITH_CYCLES_HIP_BINARIES=ON -DHIP_ROOT_DIR="${BUILD_PREFIX}")
    ;;
  '')
    options+=(
      -DPYTHON_SITE_PACKAGES="${SP_DIR}"
      -DWITH_HEADLESS=OFF
      -DWITH_GHOST_X11=ON
      -DWITH_GHOST_WAYLAND=ON
      -DWITH_GHOST_WAYLAND_DYNLOAD=ON
      -DWITH_GHOST_WAYLAND_LIBDECOR=ON
      -DWITH_OPENGL_BACKEND=ON
      -DWITH_VULKAN_BACKEND=ON
      -DWITH_OPENCOLORIO=ON
      -DWITH_IMAGE_OPENEXR=ON
      -DWITH_CODEC_FFMPEG=ON
      -DWITH_CYCLES_EMBREE=ON
      -DWITH_OPENIMAGEDENOISE=ON
      -DWITH_OPENSUBDIV=ON
      -DWITH_BOOST=ON
      -DWITH_OPENVDB=ON
      -DWITH_OPENVDB_BLOSC=ON
      -DWITH_NANOVDB=ON
      -DWITH_CYCLES_PATH_GUIDING=ON
      -DWITH_CYCLES_OSL=ON
      -DWITH_PUGIXML=ON
      -DOSL_ROOT_DIR="${PREFIX}"
    )
    ;;
  *) exit 1 ;;
esac

if [[ $# -gt 0 ]]; then
  # Kernel-only builds do not need a window system.
  options+=(
    -C build_files/cmake/config/blender_headless.cmake
    -DWITH_GHOST_X11=OFF
    -DWITH_GHOST_WAYLAND=OFF
    -DWITH_VULKAN_BACKEND=OFF
  )
fi

cmake -S . -B build -G Ninja ${CMAKE_ARGS} \
  -C build_files/cmake/config/blender_lite.cmake \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_CXX_FLAGS_RELWITHDEBINFO="-O2 -g0 -DNDEBUG" \
  -DCMAKE_CXX_COMPILER_LAUNCHER="bash;${RECIPE_DIR}/heavy-compile.sh" \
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
  -DWITH_CYCLES_DEVICE_CUDA=ON \
  -DWITH_CYCLES_DEVICE_HIP=ON \
  -DWITH_CYCLES_DEVICE_OPTIX=OFF \
  -DWITH_CYCLES_CUDA_BINARIES=OFF \
  -DWITH_CYCLES_HIP_BINARIES=OFF \
  -DWITH_PYTHON_MODULE=OFF \
  "${options[@]}"

# Blender's data directory is named after its series (405 -> 4.5). Staging outputs have no
# PKG_VERSION, so read it from the source.
version_number=$(sed -n 's/^#define BLENDER_VERSION \([0-9]*\)$/\1/p' source/blender/blenkernel/BKE_blender_version.h)
series="$((version_number / 100)).$((version_number % 100))"
if [[ $# -gt 0 ]]; then
  if [[ $1 == cuda ]]; then
    # FindCUDA resets nvcc when the toolkit root changes. Use the build
    # environment's compiler once the host headers have been located.
    cmake -S . -B build -DCUDA_NVCC_EXECUTABLE="$(command -v nvcc)"
  fi
  cmake --build build --parallel "${CPU_COUNT}" --target "cycles_kernel_$1"
  destination="${PREFIX}/share/blender/${series}/scripts/addons_core/cycles/lib"
  mkdir -p "${destination}"
  cp build/intern/cycles/kernel/kernel_*.zst "${destination}/"
  exit 0
fi

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build --strip

# Reconfigure in place so Ninja reuses objects common to Blender and bpy.
cmake -S . -B build -DWITH_PYTHON_MODULE=ON
cmake --build build --parallel "${CPU_COUNT}"
cmake --install build --strip

# Both entry points use blender-data and the same Cycles kernel directory.
rm -r "${SP_DIR}/bpy/${series}"
ln -s "../../../../share/blender/${series}" "${SP_DIR}/bpy/${series}"
