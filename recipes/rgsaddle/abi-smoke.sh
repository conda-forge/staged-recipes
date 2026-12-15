#!/usr/bin/env bash
# shellcheck disable=SC2154
set -o errexit -o nounset -o pipefail -o xtrace

: "${PREFIX:?}"
: "${PKG_VERSION:?}"

export PKG_CONFIG_ALLOW_SYSTEM_CFLAGS=1
export PKG_CONFIG_ALLOW_SYSTEM_LIBS=1
export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"
export LD_LIBRARY_PATH="${PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
export DYLD_LIBRARY_PATH="${PREFIX}/lib${DYLD_LIBRARY_PATH:+:${DYLD_LIBRARY_PATH}}"

pkg-config --define-prefix --exists "rgsaddle = ${PKG_VERSION}"
modversion="$(pkg-config --define-prefix --modversion rgsaddle)"
if [[ "${modversion}" != "${PKG_VERSION}" ]]; then
  echo "pkg-config version ${modversion} != ${PKG_VERSION}" >&2
  exit 1
fi
libs="$(pkg-config --define-prefix --libs rgsaddle)"
case "${libs}" in
  *-lrgsaddle*) ;;
  *)
    echo "pkg-config libs missing -lrgsaddle: ${libs}" >&2
    exit 1
    ;;
esac

cmake -S "${PWD}" -B "${PWD}/build" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_BUILD_RPATH="${PREFIX}/lib" \
  -DEXPECTED_VERSION="${PKG_VERSION}"
cmake --build "${PWD}/build"
"${PWD}/build/abi_smoke"
