#!/usr/bin/env bash
set -euo pipefail
if [[ ! -f Cargo.toml ]]; then
    tar -xzf "blyxc-${PKG_VERSION}.crate" --strip-components=1
fi
export CARGO_PROFILE_RELEASE_STRIP=symbols
cargo install --locked --no-track --root "$PREFIX" --path . --bins
cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
