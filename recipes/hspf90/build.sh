#!/bin/bash

set -ex # Abort on error.

echo "Building using ${BUILD_PREFIX}"
echo "From ${PWD}"

mkdir build
cd build

cmake -G "${CMAKE_GENERATOR}" \
      "${CMAKE_ARGS}" \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_PREFIX_PATH="${BUILD_PREFIX}" \
      -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
      -DCMAKE_FIND_FRAMEWORK=NEVER \
      -DCMAKE_FIND_APPBUNDLE=NEVER \
      "${SRC_DIR}"

make -j"${CPU_COUNT}"

make install
