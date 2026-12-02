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

SITE_PACKAGES=$(${PYTHON} -c "import sysconfig; print(sysconfig.get_path('purelib'))")
DIST_INFO="${SITE_PACKAGES}/tableauhyperapi-${PKG_VERSION}.dist-info"
cp "${DIST_INFO}/LICENSE" "${DIST_INFO}/NOTICES.txt" "${DIST_INFO}/HYPER_API_OSS_disclosure.txt" .

# The wheel bundles its own copy of the client library and Hyper engine;
# replace them with symlinks into libtableauhyperapi instead of duplicating
# ~260MB of binaries that are already installed in this same prefix.
PKG_BIN="${SITE_PACKAGES}/tableauhyperapi/bin"
rm -f "${PKG_BIN}/${LIBNAME}"
rm -rf "${PKG_BIN}/hyper"
ln -s "$(${PYTHON} -c "import os; print(os.path.relpath('${PREFIX}/lib/${LIBNAME}', '${PKG_BIN}'))")" "${PKG_BIN}/${LIBNAME}"
ln -s "$(${PYTHON} -c "import os; print(os.path.relpath('${PREFIX}/lib/hyper', '${PKG_BIN}'))")" "${PKG_BIN}/hyper"
