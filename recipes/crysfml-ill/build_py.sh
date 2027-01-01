#!/bin/bash
set -euxo pipefail
# 1. Generate the C interface from Src/ (generator + vendored fparser)
# 2. Build libcfmlc against libcrysfml08 from $PREFIX
# 3. Copy the package into site-packages
API=Scripts/PythonAPI_ctypes
CFML_DIR="${BUILD_PREFIX}/_cfml"
mkdir -p "${CFML_DIR}"
ln -sf "${PREFIX}/lib" "${CFML_DIR}/lib"
ln -sf "${PREFIX}/include/crysfml08" "${CFML_DIR}/include"
cmake -S "${API}" -B _build_py -G Ninja ${CMAKE_ARGS} \
      -DCMAKE_BUILD_TYPE=Release \
      -DCRYSFML08_DIR="${CFML_DIR}" \
      -DGENERATE=ON -DTESTS=OFF \
      -DPython3_EXECUTABLE="${BUILD_PREFIX}/bin/python"
cmake --build _build_py -j"${CPU_COUNT}"
mkdir -p "${SP_DIR}"
cp -R "${API}/generated/python/crysfml" "${SP_DIR}/"
find "${SP_DIR}/crysfml" -name '__pycache__' -prune -exec rm -rf {} +
