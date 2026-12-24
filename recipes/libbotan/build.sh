#!/usr/bin/env bash
set -euxo pipefail

if [[ "${target_platform}" == linux-* ]]; then
    BOTAN_OS=linux
    BOTAN_CC=gcc
else
    BOTAN_OS=macos
    BOTAN_CC=clang
fi

case "${target_platform}" in
    linux-64|osx-64) BOTAN_CPU=x86_64 ;;
    linux-aarch64)   BOTAN_CPU=aarch64 ;;
    linux-ppc64le)   BOTAN_CPU=ppc64le ;;
    osx-arm64)       BOTAN_CPU=arm64 ;;
    *) echo "unsupported platform ${target_platform}"; exit 1 ;;
esac

# conda-forge linux sysroot is glibc 2.17; getrandom, getentropy and explicit_bzero all need glibc >= 2.25; system_rng falls back to /dev/random
BOTAN_OS_FEATURES=()
if [[ "${BOTAN_OS}" == linux ]]; then
    BOTAN_OS_FEATURES=(--without-os-features=getrandom,getentropy,explicit_bzero)
fi

python configure.py \
    ${BOTAN_OS_FEATURES[@]+"${BOTAN_OS_FEATURES[@]}"} \
    --prefix="${PREFIX}" \
    --os="${BOTAN_OS}" \
    --cpu="${BOTAN_CPU}" \
    --cc="${BOTAN_CC}" \
    --cc-bin="${CXX}" \
    --ar-command="${AR}" \
    --extra-cxxflags="${CXXFLAGS:-}" \
    --ldflags="${LDFLAGS:-}" \
    --build-tool=ninja \
    --enable-shared-library \
    --enable-static-library \
    --without-documentation \
    --with-zlib \
    --with-bzip2 \
    --with-lzma

ninja -j"${CPU_COUNT}"
ninja install

# Upstream test suite (not installed). Run after install: the shared library has an
# absolute install_name / no rpath, so it is resolved from ${PREFIX}/lib.
# Skipped when cross compiling.
if [[ "${CONDA_BUILD_CROSS_COMPILATION:-0}" != "1" ]]; then
    export LD_LIBRARY_PATH="${PREFIX}/lib:${PWD}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    export DYLD_LIBRARY_PATH="${PREFIX}/lib:${PWD}${DYLD_LIBRARY_PATH:+:${DYLD_LIBRARY_PATH}}"
    ./botan-test --test-threads="${CPU_COUNT}"
fi
