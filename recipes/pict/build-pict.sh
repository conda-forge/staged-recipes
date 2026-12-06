#!/usr/bin/env bash
set -eux

cmake \
    ${CMAKE_ARGS:+${CMAKE_ARGS}} \
    ${PICT_CMAKE_ARGS:+${PICT_CMAKE_ARGS}} \
    -D CMAKE_INSTALL_PREFIX="${PREFIX}"

cmake --build build --target install

mkdir -p "${PREFIX}/lib"

cp build/clidll/libpict${SHLIB_EXT} "${PREFIX}/lib/"
