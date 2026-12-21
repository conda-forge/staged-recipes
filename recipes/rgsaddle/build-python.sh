#!/usr/bin/env bash
# shellcheck disable=SC2154
set -o errexit -o nounset -o pipefail -o xtrace

cd "${SRC_DIR:?}"
test -f Cargo.toml
test -f "${SRC_DIR}/corrosion/CMakeLists.txt"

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

corrosion_src="${SRC_DIR}/corrosion"
export CMAKE_ARGS="${CMAKE_ARGS:-} -DFETCHCONTENT_SOURCE_DIR_CORROSION=\"${corrosion_src}\" -DFETCHCONTENT_FULLY_DISCONNECTED=ON -DRust_CARGO_TARGET=${CARGO_BUILD_TARGET}"
export CMAKE_GENERATOR="${CMAKE_GENERATOR:-Ninja}"

"${PYTHON:?}" -m pip install . --no-deps --no-build-isolation -vv

cargo-bundle-licenses --format yaml --output "${SRC_DIR}/THIRDPARTY.yml"
