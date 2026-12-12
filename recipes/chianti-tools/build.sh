#!/bin/bash
set -euxo pipefail

# Use conda compiler activation and linker flags, not Homebrew or wheel repair.
: "${CXX:?conda C++ compiler activation is required}"
: "${FC:?conda Fortran compiler activation is required}"
: "${PYTHON:?conda host Python is required}"
export CHIANTI_TOOLS_NATIVE=required
export CHIANTI_TOOLS_NATIVE_JOBS="${CPU_COUNT:-2}"
export CHIANTI_TOOLS_NO_PROMPT=1

# The source build validates host-native Mach-O architecture; only native
# builds (including native/emulated target hosts with matching architecture)
# are supported. Do not silently cross-compile a native wheel.
host="$(uname -s)-$(uname -m)"
case "$host" in
    Linux-x86_64) expected=linux-64; fp="" ;;
    Linux-aarch64|Linux-arm64) expected=linux-aarch64; fp="-ffp-contract=off" ;;
    Darwin-x86_64) expected=osx-64; fp="-ffp-contract=off" ;;
    Darwin-arm64) expected=osx-arm64; fp="-ffp-contract=off" ;;
    *) echo "Unsupported native Conda host: $host" >&2; exit 2 ;;
esac
target="${target_platform:-${TARGET_PLATFORM:-$expected}}"
if [[ "$target" != "$expected" ]]; then
    echo "Native build required: host=$expected target=$target" >&2
    exit 2
fi
# Externally supplied flags replace Makefile defaults, so retain the accepted
# C++ language standard, PIC, Fortran free-form line length and FP controls.
export CXXFLAGS="${CXXFLAGS:-} -O3 -std=c++17 -fPIC -Wall -Wextra $fp"
export FFLAGS="${FFLAGS:-${FCFLAGS:-}} -O3 -fPIC -ffree-line-length-none $fp"
for flags in "$CXXFLAGS" "$FFLAGS"; do
    case " $flags " in
        *" -ffast-math "*|*" -Ofast "*|*" -funsafe-math-optimizations "*)
            echo "Unqualified floating-point flags: $flags" >&2; exit 2 ;;
    esac
done
"${PYTHON}" -m pip install . --no-deps --no-build-isolation --no-cache-dir -vv
