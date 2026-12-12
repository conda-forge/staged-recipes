#!/usr/bin/env bash
# DOOR-PREP-1 draft; leave upstream CMake targets and ABI unchanged.
set -euo pipefail
: "${PREFIX:?rattler-build must provide the install prefix}"
: "${CPU_COUNT:=1}"
# CMAKE_ARGS is expanded as arguments in the conda-forge build environment.
# shellcheck disable=SC2086
cmake ${CMAKE_ARGS:-} -S . -B build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$PREFIX" \
  -DCMAKE_INSTALL_LIBDIR=lib \
  -DBUILD_SHARED_LIBS=ON \
  -DACEAPEX_BUILD_CLI=ON \
  -DACEAPEX_BWT=ON \
  -DFETCHCONTENT_FULLY_DISCONNECTED=ON
cmake --build build --parallel "$CPU_COUNT"
cmake --install build
