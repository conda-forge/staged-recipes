#!/bin/bash
# PySAGA is a SWIG extension built per Python version. Configure SAGA's own
# CMake with only the API + Python module, build just that target, and
# install the PySAGA package; libsaga_api itself comes from the saga output.
set -euxo pipefail

cmake -S saga-gis -B build-py -G Ninja ${CMAKE_ARGS} \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -DCMAKE_INSTALL_LIBDIR=lib \
    -DMACPORTS=OFF \
    -DWITH_GUI=OFF \
    -DWITH_TOOLS=OFF \
    -DWITH_PYTHON=ON \
    -DWITH_PYTHON_PKG=ON \
    -DWITH_MRMR=OFF \
    -DPython_EXECUTABLE="${PYTHON}" \
    -DPYTHON_INSTALL_DIR="${SP_DIR}"

cmake --build build-py --parallel "${CPU_COUNT}" --target saga_api_python

src=saga-gis/src/accessories/python
gen=build-py/src/saga_core/saga_api/saga_api_python
dst="${SP_DIR}/PySAGA"
mkdir -p "${dst}"
cp "${gen}"/_saga_api*.so "${gen}/saga_api.py" "${dst}/"
cp "${src}"/{__init__,convert,helper,plot}.py "${src}/saga_api.pyi" "${dst}/"
(cd "${src}" && find data tools -name '*.py' -exec install -D -m 644 {} "${dst}/{}" \;)
