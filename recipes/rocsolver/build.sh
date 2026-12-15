#!/bin/bash
set -euxo pipefail

# USE_HIPCXX=OFF until https://github.com/conda-forge/hip-feedstock/pull/33 lands
cmake -S . -B build -G Ninja \
    ${CMAKE_ARGS} \
    -DUSE_HIPCXX=OFF \
    -DGPU_TARGETS="${CONDA_FORGE_DEFAULT_ROCM_GPU_TARGETS}" \
    -DAMDGPU_TARGETS="${CONDA_FORGE_DEFAULT_ROCM_GPU_TARGETS}" \
    -DROCSOLVER_EMBED_FMT=OFF \
    -DBUILD_WITH_SPARSE=OFF \
    -DBUILD_TESTING=OFF \
    -DBUILD_CLIENTS_TESTS=OFF \
    -DBUILD_CLIENTS_BENCHMARKS=OFF \
    -DBUILD_CLIENTS_SAMPLES=OFF

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build
