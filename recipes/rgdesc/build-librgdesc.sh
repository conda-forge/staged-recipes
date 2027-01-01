#!/usr/bin/env bash
set -o errexit -o nounset -o pipefail -o xtrace

cd "${SRC_DIR:?}"
test -f Cargo.toml

rust_target="${HOST:?}"
rust_target="${rust_target//conda/unknown}"
if [[ "${rust_target}" == arm64-* ]]; then
  rust_target="aarch64-${rust_target#arm64-}"
fi
if [[ "${rust_target}" == *darwin* ]]; then
  rust_target="${rust_target%%darwin*}darwin"
fi
export CARGO_BUILD_TARGET="${rust_target}"

if [[ "${target_platform}" == linux-* ]]; then
  export CARGO_BUILD_RUSTFLAGS="${CARGO_BUILD_RUSTFLAGS:-} -C link-arg=${CONDA_BUILD_SYSROOT:?}/usr/lib64/libc_nonshared.a"
fi

export CARGO_PROFILE_RELEASE_STRIP=symbols

cargo auditable cinstall \
  --locked \
  --release \
  -p rgdesc-capi \
  --library-type cdylib \
  --prefix "${PREFIX:?}" \
  --libdir "${PREFIX}/lib" \
  --includedir "${PREFIX}/include" \
  --target "${CARGO_BUILD_TARGET}"

cargo-bundle-licenses --format yaml --output "${SRC_DIR}/THIRDPARTY.yml"

rm -f "${PREFIX}/.crates.toml" "${PREFIX}/.crates2.json"
rm -f "${PREFIX}/lib/librgdesc.a" "${PREFIX}/lib/librgdesc.rlib"

case "${target_platform}" in
  osx-*) lib_name="librgdesc.dylib" ;;
  linux-*) lib_name="librgdesc.so" ;;
  *)
    echo "unsupported target_platform ${target_platform}" >&2
    exit 1
    ;;
esac

test -f "${PREFIX}/include/rgdesc.h"
test -f "${PREFIX}/include/rgdesc.hpp"
test -f "${PREFIX}/include/rgdesc_version.h"
test -f "${PREFIX}/include/dlpack/dlpack.h"
test -f "${PREFIX}/lib/${lib_name}"
test -f "${PREFIX}/lib/pkgconfig/rgdesc.pc"
