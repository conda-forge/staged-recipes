#!/bin/bash
set -euxo pipefail

cmake -S . -B build -G Ninja \
    ${CMAKE_ARGS} \
    -DGPU_TARGETS="${CONDA_FORGE_DEFAULT_ROCM_GPU_TARGETS}" \
    -DAMDGPU_TARGETS="${CONDA_FORGE_DEFAULT_ROCM_GPU_TARGETS}" \
    -DBUILD_TEST=OFF \
    -DBUILD_BENCHMARK=OFF \
    -DBUILD_EXAMPLE=OFF \
    -DBUILD_FORTRAN_WRAPPER=OFF \
    -DBUILD_FILE_REORG_BACKWARD_COMPATIBILITY=OFF

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build
