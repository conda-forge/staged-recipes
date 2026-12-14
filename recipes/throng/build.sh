#!/usr/bin/env bash

set -o xtrace -o nounset -o pipefail -o errexit

export CARGO_PROFILE_RELEASE_STRIP=symbols
if [[ "${target_platform}" == linux-* ]]; then
    export CARGO_BUILD_RUSTFLAGS="${CARGO_BUILD_RUSTFLAGS:-} -C link-arg=${CONDA_BUILD_SYSROOT}/usr/lib64/libc_nonshared.a"
fi

cargo-bundle-licenses \
    --format yaml \
    --output THIRDPARTY.yml

# CLI, terminal session and MCP server; the Tauri desktop app (default `desktop`
# feature) needs webkit2gtk and ships separately as installers.
cargo install --no-track --locked --no-default-features --root "$PREFIX" --path crates/app
