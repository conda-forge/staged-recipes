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
    -Dice=OFF
    -Dclient=OFF
    -Dserver=ON
    "-DCMAKE_PREFIX_PATH=${PREFIX}"
    "-DMUMBLE_INSTALL_EXECUTABLEDIR=${PREFIX}/bin"
    "-DMUMBLE_INSTALL_LIBDIR=${PREFIX}/lib/mumble"
    "-DMUMBLE_INSTALL_PLUGINDIR=${PREFIX}/lib/mumble/plugins"
    "-DCMAKE_INCLUDE_PATH=${PREFIX}/include"
    -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON
    -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=ON
    "-DCMAKE_INSTALL_RPATH=${PREFIX}/lib"
    --toolchain conda_toolchain.cmake
    -Dbundled-gsl=OFF
)

if [[ "$(uname)" == "Linux" ]]; then
    export CPPFLAGS="-I${PREFIX}/include -I${PREFIX}/include/tracy ${CPPFLAGS:-}"
    export LDFLAGS="-L${PREFIX}/lib ${LDFLAGS:-}"
    mumble_cmake_args+=(
        "-DCMAKE_CXX_FLAGS=-Wno-error=cpp -Wno-cpp -Wno-deprecated-declarations -Wno-error=unused-parameter -Wno-error=conversion -I${PREFIX}/include/tracy"
        "-DCMAKE_C_FLAGS=-Wno-error=cpp -Wno-cpp -std=c11 -Wno-error=unused-parameter -Wno-error=conversion -I${PREFIX}/include/tracy"
        "-DProtobuf_ROOT=${PREFIX}"
        "-Dprotobuf_DIR=${PREFIX}/lib/cmake/protobuf"
        "-DProtobuf_INCLUDE_DIR=${PREFIX}/include"
        "-DProtobuf_LIBRARY=${PREFIX}/lib/libprotobuf${SHLIB_EXT}"
        "-DProtobuf_PROTOC_EXECUTABLE=${PREFIX}/bin/protoc"
    )
elif [[ "$(uname)" == "Darwin" ]]; then
    mumble_cmake_args+=(
        "-DCMAKE_CXX_FLAGS=-Wno-deprecated-declarations -D_LIBCPP_DISABLE_AVAILABILITY"
        "-DCMAKE_C_FLAGS=-Wno-deprecated-declarations -std=c11"
        "-DProtobuf_ROOT=${PREFIX}"
        "-Dprotobuf_DIR=${PREFIX}/lib/cmake/protobuf"
        "-DProtobuf_INCLUDE_DIR=${PREFIX}/include"
        "-DProtobuf_LIBRARY=${PREFIX}/lib/libprotobuf${SHLIB_EXT}"
        "-DProtobuf_PROTOC_EXECUTABLE=${PREFIX}/bin/protoc"
    )
fi

# Conda compiler activation supplies CMAKE_ARGS as a space-separated string.
# shellcheck disable=SC2086
cmake ${CMAKE_ARGS:-} "${mumble_cmake_args[@]}"
cmake --build build -j "${CPU_COUNT:-4}"
cmake --install build
