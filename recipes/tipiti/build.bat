@echo on
set CARGO_PROFILE_RELEASE_STRIP=symbols
set CARGO_PROFILE_RELEASE_LTO=fat
set ZSTD_LIB_DIR=%LIBRARY_LIB%

cargo-bundle-licenses --format yaml --output "%SRC_DIR%\THIRDPARTY.yml" || exit 1
cargo install --no-track --locked --root "%PREFIX%" --path crates/tipiti-cli || exit 1
