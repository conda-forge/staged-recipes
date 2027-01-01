#!/usr/bin/env bash
set -euxo pipefail

if [[ "${target_platform}" == win-* ]]; then
    # non-unix: MSVC build; layout is under ${LIBRARY_PREFIX}.
    # configure.py refuses --enable-shared-library together with --enable-static-library
    # here (both would produce botan-3.lib), so only the DLL + import lib is built.

    # Botan's module info.txt asks for bz2.lib and lzma.lib; conda-forge ships
    # libbz2.lib / liblzma.lib. Provide aliases in a scratch dir when they are missing.
    ALIAS_LIBS="${SRC_DIR}/_alias_libs"
    mkdir -p "${ALIAS_LIBS}"
    if [[ ! -f "${LIBRARY_LIB}/bz2.lib" && -f "${LIBRARY_LIB}/libbz2.lib" ]]; then
        cp "${LIBRARY_LIB}/libbz2.lib" "${ALIAS_LIBS}/bz2.lib"
    fi
    if [[ ! -f "${LIBRARY_LIB}/lzma.lib" && -f "${LIBRARY_LIB}/liblzma.lib" ]]; then
        cp "${LIBRARY_LIB}/liblzma.lib" "${ALIAS_LIBS}/lzma.lib"
    fi

    python configure.py \
        --prefix="${LIBRARY_PREFIX}" \
        --os=windows \
        --cc=msvc \
        --cpu=x86_64 \
        --build-tool=ninja \
        --enable-shared-library \
        --disable-static-library \
        --without-documentation \
        --with-zlib \
        --with-bzip2 \
        --with-lzma \
        --with-external-includedir="${LIBRARY_INC}" \
        --with-external-libdir="${LIBRARY_LIB}" \
        --with-external-libdir="${ALIAS_LIBS}"

    ninja -j"${CPU_COUNT}"

    # Upstream test suite; the binary is not installed. It needs the DLL next to it.
    if [[ "${CONDA_BUILD_CROSS_COMPILATION:-0}" != "1" ]]; then
        PATH="${PWD}:${PATH}" ./botan-test.exe --test-threads="${CPU_COUNT}"
    fi

    ninja install

    # The non-unix target installs the CLI as botan-cli.exe; expose it as botan.exe.
    mv "${LIBRARY_BIN}/botan-cli.exe" "${LIBRARY_BIN}/botan.exe"

    # Botan does not install a pkg-config file on non-unix (uses_pkg_config no); write one.
    PC_PREFIX="${LIBRARY_PREFIX//\\//}"
    mkdir -p "${LIBRARY_LIB}/pkgconfig"
    cat > "${LIBRARY_LIB}/pkgconfig/botan-3.pc" <<EOF
prefix=${PC_PREFIX}
exec_prefix=\${prefix}
libdir=\${prefix}/lib
includedir=\${prefix}/include

Name: Botan
Description: Crypto and TLS for Modern C++
Version: ${BOTAN_VERSION}

Libs: -L\${libdir} -lbotan-3
Cflags: -I\${includedir}/botan-3
EOF
    exit 0
fi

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
