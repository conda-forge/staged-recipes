#!/usr/bin/env bash
set -o xtrace -o nounset -o pipefail -o errexit

export CARGO_PROFILE_RELEASE_STRIP=symbols
export CARGO_PROFILE_RELEASE_LTO=thin

if [[ "${target_platform:-}" == linux-* ]] && [[ -n "${CONDA_BUILD_SYSROOT:-}" ]] && [[ -f "${CONDA_BUILD_SYSROOT}/usr/lib64/libc_nonshared.a" ]]; then
  export CARGO_BUILD_RUSTFLAGS="${CARGO_BUILD_RUSTFLAGS:-} -C link-arg=${CONDA_BUILD_SYSROOT}/usr/lib64/libc_nonshared.a"
fi

cargo-bundle-licenses --format yaml --output "${SRC_DIR}/THIRDPARTY.yml"
cargo install --no-track --locked --root "${PREFIX}" --path crates/cli
