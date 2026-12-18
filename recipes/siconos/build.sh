#!/bin/bash
# SPDX-FileCopyrightText: INRIA
#
# SPDX-License-Identifier: Apache-2.0
#
# Build script of the conda recipe (recipe.yaml).
set -ex

# conda-forge puts -DCMAKE_INSTALL_PREFIX=$PREFIX in CMAKE_ARGS, but Siconos refuses an
# explicit CMAKE_INSTALL_PREFIX: drop it and use the "isolated install" mode instead
# (libraries, headers *and* the python package in $PREFIX, pip install --prefix=$PREFIX).
read -r -a configure_args <<< "$(echo "${CMAKE_ARGS}" | sed -E 's/-DCMAKE_INSTALL_PREFIX=[^ ]+//g')"

cmake -S "${SRC_DIR}" -B build -G Ninja "${configure_args[@]}" \
  -DCMAKE_BUILD_TYPE=Release \
  -DSICONOS_CUSTOM_INSTALL="${PREFIX}" \
  -DISOLATED_INSTALL=ON \
  -DPython_EXECUTABLE="${PYTHON}" \
  -DWITH_TESTING=OFF \
  -DWITH_SYSTEM_INFO=OFF \
  -DWITH_PYB11_WRAPPER=ON \
  -DWITH_BULLET=ON \
  -DWITH_OpenCASCADE=OFF \
  -DWITH_mechanisms=OFF \
  -DWITH_FCLIB=OFF \
  -DWITH_NONFREE_EXTERNALS=OFF \
  -DWITH_MUMPS=OFF \
  -DWITH_UMFPACK=OFF \
  -DWARNINGS_LEVEL=0

cmake --build build --parallel "${CPU_COUNT}"
cmake --install build
