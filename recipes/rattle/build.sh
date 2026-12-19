#!/usr/bin/env bash
set -euxo pipefail

for part in rustc cargo std std-musl; do
  bash "toolchain/$part/install.sh" --prefix="$SRC_DIR/rust" --disable-ldconfig
done
export PATH=$SRC_DIR/rust/bin:$PATH CARGO_HOME=$SRC_DIR/cargo-home

(cd antt && cargo-bundle-licenses --format yaml --output THIRDPARTY.yml)

# Any flags for a C compiler or for Rust would change the result, which is the same on every machine.
unset CFLAGS CXXFLAGS CPPFLAGS LDFLAGS RUSTFLAGS CARGO_BUILD_TARGET

# Stages 4 and 5 have to be equal, so this fails if the compiler doesn't reproduce itself.
(cd rattle && ./bootstrap.sh)

install -D -m 755 rattle/build/rattle "$PREFIX/bin/rattle"
