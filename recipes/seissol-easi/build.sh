#!/usr/bin/env bash
set -euo pipefail

asagi_prefix="$SRC_DIR/asagi-install"
cmake -S asagi -B asagi-build -G Ninja ${CMAKE_ARGS:-} \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$asagi_prefix" \
    -DCMAKE_PREFIX_PATH="$PREFIX" -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DFORTRAN_SUPPORT=OFF -DNONUMA=ON -DSHARED_LIB=OFF -DSTATIC_LIB=ON \
    -DNetCDF_INCLUDE_DIR="$PREFIX/include" -DNetCDF_LIBRARY="$PREFIX/lib/libnetcdf.so"
cmake --build asagi-build --parallel "$((CPU_COUNT < 4 ? CPU_COUNT : 4))"
cmake --install asagi-build

cmake -S easi -B easi-build -G Ninja ${CMAKE_ARGS:-} \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$asagi_prefix;$PREFIX" -Dasagi_DIR="$asagi_prefix/lib/cmake/asagi" \
    -DASAGI=ON -DLUA=ON -DPYTHON_BINDINGS=ON \
    -DPython_EXECUTABLE="$PYTHON" \
    -Dpybind11_DIR="$("$PYTHON" -m pybind11 --cmakedir)" \
    -DNetCDF_INCLUDE_DIR="$PREFIX/include" -DNetCDF_LIBRARY="$PREFIX/lib/libnetcdf.so"
cmake --build easi-build --target easi_python --parallel "$((CPU_COUNT < 4 ? CPU_COUNT : 4))"
install -Dm755 easi-build/python_bindings/easi.*.so -t "$SP_DIR"
