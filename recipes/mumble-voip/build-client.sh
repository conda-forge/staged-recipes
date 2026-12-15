#!/bin/bash
# Build script for mumble-client
# See: https://github.com/mumble-voip/mumble/blob/master/docs/dev/build-instructions/build_linux.md
set -exo pipefail

cd "${SRC_DIR}/src/mumble"

# Copy CMake config files provided alongside the recipe
cp "${SRC_DIR}/cmake-config/cmake_system_libs.cmake" .
cp "${SRC_DIR}/cmake-config/conda_toolchain.cmake" .

export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"

# The released speexdsp CMake config leaves its include and library paths
# empty. Remove it so Mumble uses the package's pkg-config metadata.
rm -rf "${PREFIX}/lib/cmake/speexdsp"

mumble_cmake_args=(
    -B build
    -G Ninja
    -DCMAKE_CXX_STANDARD=20
    -DCMAKE_CXX_STANDARD_REQUIRED=ON
    -Doverlay=OFF
    -Dzeroconf=OFF
    -Dserver=OFF
    --toolchain conda_toolchain.cmake
    -Dbundled-json=OFF
    -Dbundled-gsl=OFF
    -Dbundled-speex=OFF
    -Drenamenoise=OFF
)

if [[ "$(uname)" == "Linux" ]]; then
    mumble_cmake_args+=(-Dspeechd=OFF)
    export CXXFLAGS="${CXXFLAGS:-} -Wno-error=cpp -Wno-cpp -Wno-deprecated-declarations"
    export CFLAGS="${CFLAGS:-} -Wno-error=cpp -Wno-cpp -std=c11"
elif [[ "$(uname)" == "Darwin" ]]; then
    export CXXFLAGS="${CXXFLAGS:-} -Wno-deprecated-declarations -D_LIBCPP_DISABLE_AVAILABILITY"
    export CFLAGS="${CFLAGS:-} -Wno-deprecated-declarations -std=c11"
    mumble_cmake_args+=(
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

if [[ "$(uname)" == "Darwin" ]]; then
    # Keep the native app bundle and expose its executable on the conda PATH.
    mkdir -p "${PREFIX}/bin"
    ln -s ../Mumble.app/Contents/MacOS/Mumble "${PREFIX}/bin/mumble"
fi
