@echo on

set CARGO_PROFILE_RELEASE_STRIP=symbols

cargo-bundle-licenses ^
    --format yaml ^
    --output "%SRC_DIR%\THIRDPARTY.yml" ^
    || exit 1

cargo install --no-track --locked --no-default-features ^
    --root "%PREFIX%" ^
    --path crates/app ^
    || exit 1
