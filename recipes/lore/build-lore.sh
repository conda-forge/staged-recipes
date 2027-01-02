#!/usr/bin/env bash
set -euo pipefail

# Release tags retain the workspace's nightly version (EpicGames/lore#200).
# Set it before compilation so the executables and generated lore.h agree.
sed -i.bak -E "s/^version = \"[0-9.]+-nightly\"$/version = \"$LORE_VERSION\"/" Cargo.toml Cargo.lock

if [[ "$CARGO_BUILD_TARGET" == *-windows-msvc ]]; then
    install_dir=$(cygpath -u "$LIBRARY_PREFIX")
    # Make the build fail if it ever tries to link the bundled SWFS objects.
    rm lore-revision/native/swfs/win64/{swfs,swfs_d}.lib
    # Epic's notices script calls python3; conda on Windows ships python.exe.
    python3() { python "$@"; }
    export -f python3
else
    install_dir=$PREFIX
    # On Unix the conda toolchain overrides .cargo/config.toml. Preserve Lore's
    # required cfg flags and omit temporary paths from Rust diagnostics.
    export RUSTFLAGS="$CARGO_BUILD_RUSTFLAGS --cfg tokio_unstable --cfg uuid_unstable \
        -C force-unwind-tables=yes -C force-frame-pointers=yes \
        --remap-path-prefix=$CARGO_HOME=/usr/local/src/cargo --remap-path-prefix=$SRC_DIR=/usr/local/src/lore"
fi
export CARGO_PROFILE_RELEASE_STRIP=symbols
export CARGO_PROFILE_RELEASE_DEBUG=0
cargo auditable build --release --locked -j "$CPU_COUNT" \
    -p lore-client -p lore-server -p lore-capi

release="target/$CARGO_BUILD_TARGET/release"
mkdir -p "$install_dir"/{bin,lib,include}
install -m 644 "$release/lore.h" "$install_dir/include/"
if [[ "$CARGO_BUILD_TARGET" == *-windows-msvc ]]; then
    install -m 755 "$release"/{lore.exe,loreserver.exe,lore.dll} "$install_dir/bin/"
    # Cargo's lore.lib is static. Give the DLL import library the conventional name.
    install -m 644 "$release/lore.dll.lib" "$install_dir/lib/lore.lib"
else
    install -m 755 "$release/lore" "$release/loreserver" "$install_dir/bin/"
    install -m 755 "$release/liblore$SHLIB_EXT" "$install_dir/lib/"

    mkdir -p "$install_dir/share"/{bash-completion/completions,zsh/site-functions,fish/vendor_completions.d}
    # Generate completions independently of the builder's Lore settings and service.
    export LORE_GLOBAL_PATH="$SRC_DIR/lore-home" LORE_USE_SERVICE=0
    "$install_dir/bin/lore" completions bash > "$install_dir/share/bash-completion/completions/lore"
    "$install_dir/bin/lore" completions zsh > "$install_dir/share/zsh/site-functions/_lore"
    "$install_dir/bin/lore" completions fish > "$install_dir/share/fish/vendor_completions.d/lore.fish"
fi

# The upstream release process fills in this placeholder after generating notices.
notices() {
    local output="$1.THIRD-PARTY-NOTICES.txt"
    bash notices/generate-notices.sh "$1" "$CARGO_BUILD_TARGET" "$2/Cargo.toml" "$output"
    sed -i.bak "s/__LORE_RELEASE_VERSION__/$LORE_VERSION/g" "$output"
}
notices lore lore-client
notices loreserver lore-server
notices liblore lore-capi

# Keep intermediate Rust objects out of the per-output staging cache.
cargo clean
