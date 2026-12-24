#!/usr/bin/env bash
# Build libyodaLib, libseams, libseams_lang, and the seams command.
set -euxo pipefail

# conda-forge's compiler activation sets MESON_ARGS (prefix, libdir,
# buildtype, and the cross file when cross-compiling).
if [[ -z "${MESON_ARGS:-}" ]]; then
  MESON_ARGS="-Dbuildtype=release --prefix=${PREFIX} -Dlibdir=lib"
fi

# rgsafemath is linked statically into libyodaLib. The release archive
# carries its crates, so cargo runs offline and their licenses are
# collected from the same files.
export CARGO_NET_OFFLINE=true
(
  cd subprojects/rgsafemath
  cargo-bundle-licenses --format yaml --output "${SRC_DIR}/THIRDPARTY.yml"
)

# The archive also carries linkcell, and meson.build builds that copy when
# the installed library fails its link check. Without the copy such a
# failure stops the build.
rm -rf subprojects/linkcell

cp -R subprojects/packagefiles/backward-cpp/. subprojects/backward-cpp-1.6/

# Meson writes its own -O3 before CFLAGS and CXXFLAGS, so the -O2 of the
# compiler activation would win. The helper takes that flag out and keeps
# the FORTIFY level that came with it.
export SEAMS_STRIP_SCRIPT_DIR="${SRC_DIR}/scripts"
# shellcheck source=/dev/null
. "${SEAMS_STRIP_SCRIPT_DIR}/strip_compiler_opt_flags.sh"

# Eigen, Highway and linkcell are conda-forge packages. Backends with
# no conda-forge build, or whose newest upstream release is still the
# broken one, stay off. nodownload makes a missing subproject an error
# instead of a fetch.
# shellcheck disable=SC2086
meson setup build ${MESON_ARGS} \
  --wrap-mode=nodownload \
  -Ddefault_library=shared \
  -Dwith_tests=false \
  -Dwith_cli=true \
  -Dwith_blas=disabled \
  -Dwith_chemfiles=disabled \
  -Dwith_readcon=disabled \
  -Dwith_minimage=disabled \
  -Dwith_gpulite=disabled \
  -Dwith_openmp_offload=disabled \
  -Dwith_mpi=disabled \
  -Dwith_lammps=disabled \
  -Dwith_gromacs=disabled \
  -Dwith_openmm=disabled \
  -Dwith_plumed=disabled \
  -Dwith_ira=disabled \
  -Dwith_sphericart=disabled \
  -Dwith_csm=disabled \
  -Dwith_spglib=disabled \
  -Dwith_nauty=disabled

meson compile -C build -j "${CPU_COUNT:-2}"
# The programs compile src/backward.cpp against backward.hpp and do not
# link the library of the backward-cpp subproject, so it is not installed.
meson install -C build --no-rebuild --skip-subprojects=backward-cpp
