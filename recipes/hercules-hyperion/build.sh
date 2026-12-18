#!/usr/bin/env bash
set -euo pipefail

# Build the four Hercules "External Packages" static libraries from source.
# The in-tree prebuilt libraries only cover Linux x86_64; building them here
# makes the recipe work on all Unix platforms and architectures.
case "${target_platform:-$(uname -m)}" in
  *aarch64*|*arm64*) extpkg_libdir=lib/aarch64 ;;
  *)                 extpkg_libdir=lib ;;
esac

for pkg in crypto decNumber SoftFloat telnet; do
  build_root="${BUILD_PREFIX}/extpkg-build"
  build_dir="${build_root}/${pkg}64.Release"
  rm -rf "${build_dir}"
  mkdir -p "${build_dir}"

  cmake -S "${SRC_DIR}/extpkgs/src/${pkg}" -B "${build_dir}" \
    -DCMAKE_INSTALL_PREFIX="${SRC_DIR}/extpkgs" \
    -DCMAKE_BUILD_TYPE=Release \
    -DLIB_INSTALL_DIR="${extpkg_libdir}" \
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON
  cmake --build "${build_dir}" --parallel "${CPU_COUNT}"
  cmake --install "${build_dir}"
done

./configure \
  --prefix="${PREFIX}" \
  --enable-extpkgs="${SRC_DIR}/extpkgs" \
  --disable-capabilities \
  --enable-setuid-hercifc=no

make -j "${CPU_COUNT}"
make install
rm -f "${PREFIX}"/lib/*.la
