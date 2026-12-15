#!/usr/bin/env bash
# shellcheck disable=SC2154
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
if [[ "${rust_target}" == riscv64-* ]]; then
  rust_target="riscv64gc-${rust_target#riscv64-}"
fi
export CARGO_BUILD_TARGET="${rust_target}"

if [[ "${target_platform}" == linux-* ]]; then
  export CARGO_BUILD_RUSTFLAGS="${CARGO_BUILD_RUSTFLAGS:-} -C link-arg=${CONDA_BUILD_SYSROOT:?}/usr/lib64/libc_nonshared.a"
fi
if [[ "${target_platform}" == linux-ppc64le ]]; then
  export CARGO_BUILD_RUSTFLAGS="${CARGO_BUILD_RUSTFLAGS:-} -C link-arg=-fuse-ld=bfd"
fi

export CARGO_PROFILE_RELEASE_STRIP=symbols
export CARGO_PROFILE_RELEASE_LTO=fat

cargo auditable cinstall \
  --locked \
  --release \
  --features capi \
  --library-type cdylib \
  --prefix "${PREFIX:?}" \
  --libdir "${PREFIX}/lib" \
  --includedir "${PREFIX}/include" \
  --target "${CARGO_BUILD_TARGET}"

cargo-bundle-licenses --format yaml --output "${SRC_DIR}/THIRDPARTY.yml"

rm -f "${PREFIX}/.crates.toml" "${PREFIX}/.crates2.json"
rm -f "${PREFIX}/lib/librgsaddle.a" "${PREFIX}/lib/librgsaddle.rlib"

case "${target_platform}" in
  osx-*) lib_name="librgsaddle.dylib" ;;
  linux-*) lib_name="librgsaddle.so" ;;
  *)
    echo "unsupported target_platform ${target_platform}" >&2
    exit 1
    ;;
esac

test -f "${PREFIX}/include/rgsaddle.h"
test -f "${PREFIX}/include/rgsaddle/session.hpp"
test -f "${PREFIX}/include/rgsaddle/stencil.hpp"
test -f "${PREFIX}/lib/${lib_name}"
test -f "${PREFIX}/lib/pkgconfig/rgsaddle.pc"
grep -q '^Libs:' "${PREFIX}/lib/pkgconfig/rgsaddle.pc"
