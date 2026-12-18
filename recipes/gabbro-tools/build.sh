#!/usr/bin/env bash
set -euxo pipefail

## gb_toolhash, built in the tree, writes each tool's build hash while
## the build runs. a cross build cannot run the copy it compiles for
## the target, and cmake then takes the name from PATH (a custom
## command with no emulator), so a copy for the build machine goes
## there first.
if [[ "${CONDA_BUILD_CROSS_COMPILATION:-}" == "1" && -z "${CROSSCOMPILING_EMULATOR:-}" ]]; then
    feature=-D_XOPEN_SOURCE=700
    [[ "$(uname)" == "Darwin" ]] && feature=-D_DARWIN_C_SOURCE
    mkdir -p "${SRC_DIR}/_build_tools"
    "${CC_FOR_BUILD}" -std=c99 -O2 -D_FILE_OFFSET_BITS=64 "${feature}" \
        -DGB_NAME='"gabbro"' -o "${SRC_DIR}/_build_tools/gb_toolhash" \
        src/toolhash/toolhash.c
    export PATH="${SRC_DIR}/_build_tools:${PATH}"
fi

## RelWithDebInfo is the optimisation upstream builds and tests with
## (-O2 -g); -Werror stays off, as a newer compiler's new warning
## should not fail a release build.
cmake -S . -B build -G Ninja ${CMAKE_ARGS} \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX="${PREFIX}" \
    -DGB_WERROR=OFF \
    -DGB_BUILD_TESTS=ON
cmake --build build --parallel "${CPU_COUNT}"

## the c unit tests and the cli test; the end-to-end smoke test runs
## against the installed package in the recipe's tests.
if [[ "${CONDA_BUILD_CROSS_COMPILATION:-}" != "1" || -n "${CROSSCOMPILING_EMULATOR:-}" ]]; then
    ctest --test-dir build --output-on-failure -R '^test_'
fi

cmake --install build

## the python side is the gabbro package; conda-forge ships no static
## library, and a conda environment has no use for the modulefile.
rm -rf "${PREFIX}/lib/gabbro" "${PREFIX}/share/modulefiles"
rm -f  "${PREFIX}/lib/libgb.a"
