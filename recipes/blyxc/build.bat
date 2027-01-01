@echo on
if not exist Cargo.toml tar -xzf "blyxc-%PKG_VERSION%.crate" --strip-components=1 || exit 1
set CARGO_PROFILE_RELEASE_STRIP=symbols
cargo install --locked --no-track --root "%PREFIX%" --path . --bins || exit 1
cargo-bundle-licenses --format yaml --output THIRDPARTY.yml || exit 1
