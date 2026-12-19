#!/usr/bin/env bash
set -euxo pipefail

cd antt

# It names a nightly for rustup, but uses no unstable feature.
rm rust-toolchain.toml

# Fat link-time optimization needs more memory than a CI machine has.
export CARGO_PROFILE_RELEASE_LTO=false CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16

cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
cargo build --release --locked --package antt --package antt-core

release=target/${CARGO_BUILD_TARGET:+$CARGO_BUILD_TARGET/}release
mkdir -p "$PREFIX/bin" "$PREFIX/share/antt"
install -m 755 "$release/antt" "$release/antt-core" "$PREFIX/bin/"

# Some of the library's files are links to other folders of the source.
cp -RL lib "$PREFIX/share/antt/lib"
