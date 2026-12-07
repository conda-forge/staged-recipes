#!/bin/bash
set -e -x

if [[ "$(uname)" == "Darwin" ]]; then
  LIBNAME="libtableauhyperapi.dylib"
else
  LIBNAME="libtableauhyperapi.so"
fi

curl -sL -O "${TABLEAU_URL}"

ACTUAL_SHA256=$(sha256sum ./*.whl | awk '{print $1}')
if [[ "${ACTUAL_SHA256}" != "${TABLEAU_SHA256}" ]]; then
  echo "sha256 mismatch for ${TABLEAU_URL}: expected ${TABLEAU_SHA256}, got ${ACTUAL_SHA256}" >&2
  exit 1
fi

${PYTHON} -m pip install ./*.whl -vv

DIST_INFO="${SP_DIR}/tableauhyperapi-${PKG_VERSION}.dist-info"
cp "${DIST_INFO}/LICENSE" "${DIST_INFO}/NOTICES.txt" "${DIST_INFO}/HYPER_API_OSS_disclosure.txt" .

# Point HYPER_API_PATH at libtableauhyperapi's install instead of duplicating
# the wheel's bundled client lib + Hyper engine (~260MB).
mkdir -p "${PREFIX}/etc/conda/activate.d" "${PREFIX}/etc/conda/deactivate.d"
cat > "${PREFIX}/etc/conda/activate.d/tableauhyperapi-activate.sh" <<'EOF'
export HYPER_API_PATH="${CONDA_PREFIX}/lib"
EOF
cat > "${PREFIX}/etc/conda/deactivate.d/tableauhyperapi-deactivate.sh" <<'EOF'
unset HYPER_API_PATH
EOF

PKG_BIN="${SP_DIR}/tableauhyperapi/bin"
rm -f "${PKG_BIN}/${LIBNAME}"
rm -rf "${PKG_BIN}/hyper"
