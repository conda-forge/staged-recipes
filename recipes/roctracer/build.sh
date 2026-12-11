#!/bin/bash
set -euxo pipefail

# The backtrace header probe enables a library search that can find a system
# libbacktrace, which is not supplied by the recipe.
cmake -S . -B build -G Ninja \
    ${CMAKE_ARGS} \
    -DROCM_PATH="${PREFIX}" \
    -DBUILD_TESTING:BOOL=OFF \
    -DBACKTRACE_H=OFF \
    -DBACKTRACE_LIB=

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build
