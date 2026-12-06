#!/usr/bin/env bash
set -eux

env

cmake \
    -B build \
    -D BUILD_SHARED_LIBS=ON \
    -D CMAKE_BUILD_TYPE=Release \
    -D CMAKE_BUILD_WITH_INSTALL_RPATH=ON \
    -D CMAKE_CXX_COMPILER="$CXX" \
    -D CMAKE_CXX_FLAGS="$CXXFLAGS" \
    -D CMAKE_INSTALL_PREFIX="${PREFIX}" \
    -D CMAKE_PREFIX_PATH="${PREFIX}" \
    -G Ninja \
    -S .

cmake --build build --target install

find build

mkdir -p "${PREFIX}/lib"

cp build/clidll/libpict${SHLIB_EXT} "${PREFIX}/lib/"
