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
    -Dspeechd=OFF
    -Doverlay=OFF
    -Doverlay-xcompile=OFF
    -Dzeroconf=OFF
    -Dcelt=OFF
    -Dice=OFF
    -Dclient=ON
    -Dserver=OFF
    "-DCMAKE_PREFIX_PATH=${PREFIX}"
    "-DBOOST_ROOT=${PREFIX}"
    "-DMUMBLE_INSTALL_LIBDIR=${PREFIX}/lib/mumble"
    "-DMUMBLE_INSTALL_PLUGINDIR=${PREFIX}/lib/mumble/plugins"
    "-DCMAKE_INCLUDE_PATH=${PREFIX}/include"
    -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON
    -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=ON
    "-DCMAKE_INSTALL_RPATH=${PREFIX}/lib"
    --toolchain conda_toolchain.cmake
    -Dbundled-json=OFF
    -Dbundled-spdlog=OFF
    -Dbundled-utf8cpp=OFF
    -Dbundled-opus=OFF
    -Dbundled-ogg=OFF
    -Dbundled-sndfile=OFF
    -Dbundled-flac=OFF
    -Dbundled-vorbis=OFF
    -Dbundled-gsl=OFF
    -Dbundled-minhook=OFF
    -Dbundled-SPSCQueue=OFF
    -Dbundled-speex=OFF
    -Drenamenoise=OFF
)

if [[ "$(uname)" == "Linux" ]]; then
    export CPPFLAGS="-I${PREFIX}/include ${CPPFLAGS:-}"
    export LDFLAGS="-L${PREFIX}/lib ${LDFLAGS:-}"
    mumble_cmake_args+=(
        "-DCMAKE_CXX_FLAGS=-Wno-error=cpp -Wno-cpp -Wno-deprecated-declarations"
        "-DCMAKE_C_FLAGS=-Wno-error=cpp -Wno-cpp -std=c11"
        "-DX11_INCLUDE_DIR=${PREFIX}/include"
        "-DX11_LIBRARIES=${PREFIX}/lib/libX11${SHLIB_EXT};${PREFIX}/lib/libXext${SHLIB_EXT};${PREFIX}/lib/libXi${SHLIB_EXT}"
        "-DOpus_ROOT=${PREFIX}"
        "-DOgg_ROOT=${PREFIX}"
        "-DSndFile_ROOT=${PREFIX}"
        "-DALSA_ROOT=${PREFIX}"
        "-DProtobuf_ROOT=${PREFIX}"
        # lowercase protobuf_DIR matches protobuf-config.cmake on case-sensitive filesystems
        "-Dprotobuf_DIR=${PREFIX}/lib/cmake/protobuf"
        "-DProtobuf_INCLUDE_DIR=${PREFIX}/include"
        "-DProtobuf_LIBRARY=${PREFIX}/lib/libprotobuf${SHLIB_EXT}"
        "-DProtobuf_PROTOC_EXECUTABLE=${PREFIX}/bin/protoc"
        -DUSE_ALSA=ON
    )
elif [[ "$(uname)" == "Darwin" ]]; then
    mumble_cmake_args+=(
        "-DCMAKE_CXX_FLAGS=-Wno-deprecated-declarations -D_LIBCPP_DISABLE_AVAILABILITY"
        "-DCMAKE_C_FLAGS=-Wno-deprecated-declarations -std=c11"
        "-DOpus_ROOT=${PREFIX}"
        "-DOgg_ROOT=${PREFIX}"
        "-DSndFile_ROOT=${PREFIX}"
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

if [[ "$(uname)" == "Darwin" ]]; then
    # Keep the native app bundle and expose its executable on the conda PATH.
    mkdir -p "${PREFIX}/bin"
    ln -s ../Mumble.app/Contents/MacOS/Mumble "${PREFIX}/bin/mumble"
fi
