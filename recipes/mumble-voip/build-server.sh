#!/bin/bash
# Build script for mumble-server
# See: https://github.com/mumble-voip/mumble/blob/master/docs/dev/build-instructions/build_linux.md
set -exo pipefail

cd "${SRC_DIR}/src/mumble"

# Copy CMake config files provided alongside the recipe
cp "${SRC_DIR}/cmake-config/cmake_system_libs.cmake" .
cp "${SRC_DIR}/cmake-config/conda_toolchain.cmake" .

export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"

mumble_cmake_args=(
    -B build
    -G Ninja
    -DCMAKE_CXX_STANDARD=20
    -DCMAKE_CXX_STANDARD_REQUIRED=ON
    -Dzeroconf=OFF
    -Dclient=OFF
    -Dice=OFF
    --toolchain conda_toolchain.cmake
    -Dbundled-gsl=OFF
)

if [[ "$(uname)" == "Linux" ]]; then
    export CXXFLAGS="${CXXFLAGS:-} -Wno-error=cpp -Wno-cpp -Wno-deprecated-declarations -Wno-error=unused-parameter -Wno-error=conversion -I${PREFIX}/include/tracy"
    export CFLAGS="${CFLAGS:-} -Wno-error=cpp -Wno-cpp -std=c11 -Wno-error=unused-parameter -Wno-error=conversion -I${PREFIX}/include/tracy"
elif [[ "$(uname)" == "Darwin" ]]; then
    export CXXFLAGS="${CXXFLAGS:-} -Wno-deprecated-declarations -D_LIBCPP_DISABLE_AVAILABILITY"
    export CFLAGS="${CFLAGS:-} -Wno-deprecated-declarations -std=c11"
    mumble_cmake_args+=(
        "-DMUMBLE_INSTALL_EXECUTABLEDIR=${PREFIX}/bin"
        -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON
        -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=ON
        "-DCMAKE_INSTALL_RPATH=${PREFIX}/lib"
    )
fi

# Conda compiler activation supplies CMAKE_ARGS as a space-separated string.
# shellcheck disable=SC2086
cmake ${CMAKE_ARGS:-} "${mumble_cmake_args[@]}"
cmake --build build -j "${CPU_COUNT:-4}"
cmake --install build
