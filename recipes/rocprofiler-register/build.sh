#!/bin/bash
set -xeuo pipefail

# CMAKE_ARGS contains separate command-line options.
# shellcheck disable=SC2086
cmake -S . -B build -G Ninja \
    ${CMAKE_ARGS} \
    -DROCPROFILER_REGISTER_BUILD_GLOG=OFF \
    -DROCPROFILER_REGISTER_BUILD_FMT=OFF \
    -DROCPROFILER_REGISTER_BUILD_TESTS=OFF \
    -DROCPROFILER_REGISTER_BUILD_SAMPLES=OFF

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build --component core

# Drop HPC environment-module scripts that do not apply in conda environments.
rm -rf "${PREFIX}/share/modulefiles" "${PREFIX}/share/rocprofiler-register"
