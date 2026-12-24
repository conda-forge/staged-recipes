#!/bin/bash
set -euxo pipefail

cmake -S saga-gis -B build -G Ninja ${CMAKE_ARGS} \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DMACPORTS=OFF \
    -DWITH_GUI=ON \
    -DWITH_TOOLS=ON \
    -DWITH_PYTHON=OFF \
    -DWITH_SYSTEM_SVM=ON \
    -DWITH_MRMR=OFF \
    -DWITH_DEV_TOOLS=OFF \
    -DWITH_EXCERCISES=OFF \
    -DWITH_TOOL_DB_MYSQL=OFF \
    -DWITH_TOOLS_RIEGL=OFF \
    -DWITH_CLOUD_STORAGE=OFF

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build
