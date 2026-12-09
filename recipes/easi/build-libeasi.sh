#!/usr/bin/env bash
set -euo pipefail

cmake -S asagi -B asagi-build -G Ninja ${CMAKE_ARGS:-} \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" \
    -DFORTRAN_SUPPORT=OFF -DNONUMA=ON -DSHARED_LIB=ON -DSTATIC_LIB=OFF \
    -DNetCDF_INCLUDE_DIR="$PREFIX/include" -DNetCDF_LIBRARY="$PREFIX/lib/libnetcdf.so"
cmake --build asagi-build --parallel "$((CPU_COUNT < 4 ? CPU_COUNT : 4))"
cmake --install asagi-build

cmake -S easi -B easi-build -G Ninja ${CMAKE_ARGS:-} \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" \
    -DASAGI=ON -DLUA=ON -DBUILD_SHARED_LIBS=ON -DPYTHON_BINDINGS=OFF \
    -Dasagi_DIR="$PREFIX/lib/cmake/asagi" \
    -DNetCDF_INCLUDE_DIR="$PREFIX/include" -DNetCDF_LIBRARY="$PREFIX/lib/libnetcdf.so"
cmake --build easi-build --parallel "$((CPU_COUNT < 4 ? CPU_COUNT : 4))"
cmake --install easi-build
