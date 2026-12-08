#!/bin/bash
set -e -x

if [[ "$(uname)" == "Darwin" ]]; then
  LIBNAME="libtableauhyperapi.dylib"
else
  LIBNAME="libtableauhyperapi.so"
fi

${PYTHON} -m pip install ./*.whl -vv

DIST_INFO="${SP_DIR}/tableauhyperapi-${PKG_VERSION}.dist-info"
cp "${DIST_INFO}/LICENSE" "${DIST_INFO}/NOTICES.txt" "${DIST_INFO}/HYPER_API_OSS_disclosure.txt" .

# Point HYPER_API_PATH at libtableauhyperapi's install instead of duplicating
# the wheel's bundled client lib + Hyper engine (~260MB).
mkdir -p "${PREFIX}/etc/conda/activate.d" "${PREFIX}/etc/conda/deactivate.d"
cat > "${PREFIX}/etc/conda/activate.d/tableauhyperapi-activate.sh" <<'EOF'
if [ -z "${HYPER_API_PATH}" ]; then
  export HYPER_API_PATH="${CONDA_PREFIX}/lib"
  export _TABLEAUHYPERAPI_SET_HYPER_API_PATH=1
fi
EOF
cat > "${PREFIX}/etc/conda/deactivate.d/tableauhyperapi-deactivate.sh" <<'EOF'
if [ -n "${_TABLEAUHYPERAPI_SET_HYPER_API_PATH}" ]; then
  unset HYPER_API_PATH
  unset _TABLEAUHYPERAPI_SET_HYPER_API_PATH
fi
EOF

PKG_BIN="${SP_DIR}/tableauhyperapi/bin"
rm -f "${PKG_BIN}/${LIBNAME}"
rm -rf "${PKG_BIN}/hyper"
