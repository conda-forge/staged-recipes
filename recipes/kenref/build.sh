#!/bin/bash
# conda-forge build script for KEnRef core (v2.0.5+). Core library only: no GROMACS interface,
# no PLUMED extension (PLUMED builds plumed-ext-kenref in its own recipes).
set -euxo pipefail

# KENREF_PACKAGING (new in 2.0.5): shared library only, conda-forge's eigen, no env.sh/modulefile,
# OpenMP as -l<name> in the .pc files, the manifest and PLUMED interface source under share/kenref.
# ACCEL=REFERENCE adds no -march: conda-forge's baseline CXXFLAGS decide the ISA, so
# EIGEN_MAX_ALIGN_BYTES (part of kenref_core's ABI) matches any consumer built with the same flags,
# e.g. PLUMED's extension. core/EigenAbiCheck.h enforces it.
cmake ${CMAKE_ARGS} -S . -B build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -DKENREF_PACKAGING=ON \
    -DACCEL=REFERENCE \
    -DKENREF_DOUBLE=ON \
    -DBUILD_KENREF_CORE=ON -DBUILD_KENREF_GMX=OFF -DBUILD_KENREF_PLUMED=OFF -DKENREF_WITH_PLUMED=OFF \
    -DKENREF_EXPORT_PLUMEDINTERFACE=ON \
    -DKENREF_FETCH_MISSING=OFF \
    -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
    -DBUILD_TESTS=OFF
cmake --build build --parallel "${CPU_COUNT:-2}"
cmake --install build

# conda records the license from recipe.yaml (about.license_file); drop the installed copy.
rm -rf "${PREFIX}/share/licenses/kenref"
rmdir --ignore-fail-on-non-empty "${PREFIX}/share/licenses" 2>/dev/null || true
