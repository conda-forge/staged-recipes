#!/bin/bash
set -euxo pipefail

# The standalone project in roofit/batchcompute builds only libRooBatchCompute_CUDA
# against the installed ROOT; see roofit/batchcompute/README.md.
cmake -S root-source/roofit/batchcompute -B build -G Ninja \
    ${CMAKE_ARGS} \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_CUDA_ARCHITECTURES=all-major \
    -DCMAKE_CUDA_RUNTIME_LIBRARY=Shared \
    -DRooBatchCompute_CUDA_INSTALL_LIBDIR=lib
cmake --build build -j"${CPU_COUNT}"
cmake --install build
