#!/usr/bin/env bash
set -euo pipefail

export EMPIROAR_BUILD_VERSION="$PKG_VERSION"
export ZSTD_SYS_USE_PKG_CONFIG=1
# Source archives have no .git; avoid stamping the staged-recipes checkout.
export GIT_CEILING_DIRECTORIES="${SRC_DIR%/*}"

# The tagged source has a placeholder Python version and local CPU tuning.
sed -i.bak "s/^version = \"0\.0\.0\"$/version = \"$PKG_VERSION\"/" \
    crates/pyo3-empiroar/pyproject.toml
sed -i.bak '/"target-cpu=native"/d' .cargo/config.toml

maturin_args="--locked --compatibility off"
case "${target_platform:?}" in
    linux-64)
        # lax 0.18 only links the MKL crate with the explicit dynamic feature.
        export MKLROOT="$PREFIX"
        sed -i.bak 's/"intel-mkl-static"/"intel-mkl-dynamic-lp64-seq"/g' crates/empiroar-*/Cargo.toml
        # MKL's layers do not declare ELF dependencies on each other.
        maturin_args+=" -- -C link-arg=-Wl,--push-state,--no-as-needed,-lmkl_intel_lp64,-lmkl_sequential,-lmkl_core,--pop-state"
        sed -i.bak 's/mkl_static/mkl_dynamic/g; s/Intel MKL (static)/Intel MKL (dynamic)/g' \
            crates/empiroar-runtime/build.rs crates/empiroar-runtime/src/run_metadata.rs
        sed -i.bak 's/Intel MKL (static sequential layer)/Intel MKL (sequential layer)/g' \
            crates/empiroar/src/blas.rs
        ;;
    linux-aarch64)
        # The workspace's BLAS shim uses OPENBLAS_LIB_DIR for dynamic linking.
        export OPENBLAS_LIB_DIR="$PREFIX/lib"
        sed -i.bak 's/"openblas-static"/"openblas-system"/g' crates/empiroar-*/Cargo.toml
        ;;
esac

"$PYTHON" -m pip install "$SRC_DIR/crates/pyo3-empiroar" --no-build-isolation --no-deps -v \
    --config-settings="build-args=$maturin_args"

if [[ "$target_platform" == osx-arm64 ]]; then
    # LLVM 23 rewrites the Mach-O string table with the alignment macOS 27 requires.
    llvm-objcopy --strip-debug "$SP_DIR/empiroar/core/_empiroar.abi3.so"
fi
