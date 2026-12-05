#!/bin/bash
set -euxo pipefail

# shellcheck disable=SC2086
cmake -S . -B build -G Ninja ${CMAKE_ARGS} -DBUILD_SHARED_LIBS=ON
cmake --build build
cmake --install build
