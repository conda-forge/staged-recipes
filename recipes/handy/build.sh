set -euxo pipefail

bun install --frozen-lockfile
find node_modules -type f \( -iname 'license*' -o -iname 'notice*' -o -iname 'copying*' \) \
    -exec sh -c 'for f do printf "\n%s\n" "$f"; cat "$f"; done' sh {} + > frontend-licenses.txt

# Use the upstream fallback for SDKs without Apple Intelligence support.
export HANDY_FORCE_AI_STUB=1
# ggml-metal uses std::unique_ptr without including <memory> on newer libc++.
export CXXFLAGS="${CXXFLAGS} -include memory"
export CARGO_PROFILE_RELEASE_STRIP=symbols
# Native builds use the conda Rust toolchain, not rustup targets.
unset CARGO_BUILD_TARGET
# Let transcribe-cpp install its static libraries and link manifest in Cargo OUT_DIR.
unset CMAKE_ARGS
bun run tauri build --bundles app \
    --config '{"bundle":{"createUpdaterArtifacts":false}}' -- --locked

(cd src-tauri && cargo-bundle-licenses --format yaml --output ../THIRDPARTY.yml)
cp "$CARGO_HOME"/registry/src/*/transcribe-cpp-sys-0.6.0/THIRD-PARTY-LICENSES.md transcribe-licenses.md
mkdir -p "$PREFIX/Applications" "$PREFIX/bin" "$PREFIX/Menu"
cp -R "src-tauri/target/release/bundle/macos/Handy.app" "$PREFIX/Applications/"
ln -s ../Applications/Handy.app/Contents/MacOS/handy "$PREFIX/bin/handy"
cp src-tauri/icons/icon.icns "$PREFIX/Menu/handy.icns"
cp "$RECIPE_DIR/Menu/handy.json" "$PREFIX/Menu/"
