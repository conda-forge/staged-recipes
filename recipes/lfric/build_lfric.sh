#!/usr/bin/env bash
# Build one LFRic application with upstream's own make build system and stage
# its executables in ${SRC_DIR}/stage/<app>/bin. Called by each output's
# build script:
#
#   bash build_lfric.sh <app> [psyclone_transformation]
#
# <app> is `mesh_tools` (in lfric_core) or an application directory under
# lfric_apps/applications. Upstream's wrapper (build/local_build.py) clones
# lfric_core from the network, so make is called directly instead, the way
# rose-stem's compile task does. The physics sources (casim, jules, socrates,
# ukca) are read from ${PHYSICS_ROOT}, upstream's hook for pre-staged sources,
# so nothing is fetched during the build.
set -euxo pipefail

app=$1
transformation=${2:-minimum}

core=${SRC_DIR}/lfric_core
apps=${SRC_DIR}/lfric_apps
export PHYSICS_ROOT=${SRC_DIR}/physics

# LFRic picks its compiler flag file from the leaf name of $FC (fortran/<fc>.mk).
# mpif90.mk asks the wrapper which compiler it wraps and then includes
# gfortran.mk; conda's <triplet>-gfortran has no flag file of its own.
export FC=mpif90
export LDMPI=mpif90

# LFRic compiles no C++ itself. It only links the C++ runtime that the static
# libxios.a needs, and it works out which runtime from the leaf name of $CXX
# (cxx/<cxx>.mk). That is libstdc++ (g++.mk) on linux. On macOS conda-forge's
# C++ compiler is clang with libc++, for which upstream ships no flag file, so
# the recipe adds a one-line clang++.mk.
case "${target_platform}" in
  osx-*)
    cp "${RECIPE_DIR}/clang++.mk" "${core}/infrastructure/build/cxx/clang++.mk"
    export CXX=clang++
    ;;
  *)
    export CXX=g++
    ;;
esac

# The C preprocessor in traditional mode is LFRic's Fortran preprocessor: the
# dependency analyser runs it on every .F90, and the .X90 algorithm files and
# the transmuted physics are preprocessed with it. GNU cpp takes Fortran as
# is; clang's (macOS) needs the small wrapper in fpp-clang.sh.
case "${target_platform}" in
  osx-*)
    export LFRIC_CLANG_CPP=${CPP}
    install -m 755 "${RECIPE_DIR}/fpp-clang.sh" "${SRC_DIR}/fpp-clang"
    export FPP="${SRC_DIR}/fpp-clang"
    ;;
  *)
    export FPP="${CPP:-cpp} -traditional-cpp"
    ;;
esac

# conda's FFLAGS (sysroot, PIC, hardening, -march) come first on every compile
# line; LFRic appends its profile's own flags (-Og for fast-debug) after them.
# The include path is what finds the .mod files of mpich, yaxt, netcdf-fortran
# and XIOS.
export FFLAGS="${FFLAGS:-} -I${PREFIX}/include"
# x86_64-microarch-level only adds -march to CFLAGS/CXXFLAGS, and LFRic is
# Fortran, so the level's flag goes into FFLAGS here, after conda's default
# -march=nocona so that it wins.
if [[ -n "${MICROARCH_FFLAGS:-}" ]]; then
  export FFLAGS="${FFLAGS} ${MICROARCH_FFLAGS}"
fi
export LDFLAGS="${LDFLAGS:-} -L${PREFIX}/lib"

# lfric_atm (and linear_model) link -lshum from ${SHUMLIB_ROOT}/lib.
export SHUMLIB_ROOT=${PREFIX}

# The build writes .pyc files into the source tree otherwise.
export PYTHONDONTWRITEBYTECODE=1

# lfric_core 2026.07.2's persistent PSyclone server (what upstream's own
# rose-stem suites use): PSyclone is imported once per make rather than once
# per file, which takes about 40% off the CPU time of an application build.
# It falls back to plain psyclone if the server cannot start. One worker per
# make job; the default (nproc) is unavailable on macOS.
export PSYCLONE_MODE=server
export PSYCLONE_WORKERS=${CPU_COUNT}

# PROFILE=fast-debug is upstream's default and what most of its rose-stem
# testing uses (-Og -g). Precision is left at upstream's defaults: 64-bit r_def,
# r_tran and r_bl, 32-bit r_solver. TIME_TOOL is emptied because compile.mk
# hard-codes /usr/bin/time on linux, which build containers need not have.
make_args=(
  build
  "-j${CPU_COUNT}"
  PROFILE=fast-debug
  CORE_ROOT_DIR="${core}"
  APPS_ROOT_DIR="${apps}"
  WORKING_DIR="${SRC_DIR}/work/${app}"
  BIN_DIR="${SRC_DIR}/stage/${app}/bin"
  TIME_TOOL=
)

if [[ "${app}" == mesh_tools ]]; then
  make -C "${core}/mesh_tools" "${make_args[@]}"
else
  make -C "${apps}/applications/${app}" "${make_args[@]}" \
    PSYCLONE_TRANSFORMATION="${transformation}"
fi
