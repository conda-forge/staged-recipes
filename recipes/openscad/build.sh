#!/usr/bin/env bash
set -euxo pipefail

# make sure the bundled copies cannot be picked up
rm -rf submodules/{manifold,Clipper2,OpenCSG,mimalloc} src/ext/hidapi
echo '#include <nlohmann/json.hpp>' > src/ext/json/json.hpp

cmake_args=(
  -DAPPLE_UNIX=ON
  -DENABLE_CAIRO=ON
  -DENABLE_HIDAPI=ON
  -DENABLE_TESTS=OFF
  -DUSE_BUILTIN_OPENCSG=OFF
  -DUSE_BUILTIN_MANIFOLD=OFF
  -DUSE_BUILTIN_CLIPPER2=OFF
  -DUSE_CCACHE=OFF
  -DUSE_MIMALLOC=ON
  -DUSE_QT6=ON
)
if [[ "${target_platform}" == linux-* ]]; then
  cmake_args+=(-DENABLE_SPNAV=ON -DENABLE_EGL=ON -DENABLE_GLX=ON)
else
  # the default of 12.0 in CMakeLists.txt would override conda-forge's target
  cmake_args+=(-DCMAKE_OSX_DEPLOYMENT_TARGET="${MACOSX_DEPLOYMENT_TARGET}")
  export CXXFLAGS="${CXXFLAGS} -D_LIBCPP_DISABLE_AVAILABILITY"
fi

cmake -S . -B build -G Ninja ${CMAKE_ARGS} "${cmake_args[@]}"
cmake --build build --parallel "${CPU_COUNT}"
cmake --install build
