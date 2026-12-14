#!/usr/bin/env bash
set -euo pipefail

cmake ${CMAKE_ARGS:-} -S "$RECIPE_DIR" -B python-build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release -DEASI_SOURCE_DIR="$SRC_DIR/easi" \
    -DPython_EXECUTABLE="$PYTHON" -DPYTHON_SITE_PACKAGES="$SP_DIR" \
    -Dpybind11_DIR="$("$PYTHON" -m pybind11 --cmakedir)"
cmake --build python-build --parallel "$CPU_COUNT"
cmake --install python-build
