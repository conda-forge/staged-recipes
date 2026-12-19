#!/bin/bash
set -euxo pipefail
# The compiler is taken from $FC (the root CMakeLists.txt honours it)
cmake -S . -B _build_lib -G Ninja ${CMAKE_ARGS} \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
      -DPYTHON_API=OFF -DTESTING=OFF -DOPENMP=OFF
cmake --build _build_lib -j"${CPU_COUNT}"
cmake --install _build_lib
# modules in their own folder, to avoid clashes in $PREFIX/include
mkdir -p "${PREFIX}/include/crysfml08"
for f in "${PREFIX}"/include/*.mod "${PREFIX}"/include/*.smod; do
    [ -e "$f" ] && mv "$f" "${PREFIX}/include/crysfml08/"
done
true
