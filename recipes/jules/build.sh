#!/usr/bin/env bash
set -euxo pipefail

# JULES is built by FCM (`fcm make`) from etc/fcm-make/make.cfg, which is
# configured entirely by JULES_* environment variables.
#
# gfortran_10_plus is required, not optional: only it adds
# -fallow-argument-mismatch for src/io/dump/read_dump_mod.F90, whose MPI_Bcast
# calls fail with gfortran >= 10 otherwise.
export JULES_PLATFORM=custom
# FCM defaults to a bare `gfortran` and `cpp` from PATH, which can be the host
# system's: a different gfortran cannot read the netCDF .mod files. `compiler`
# is overridable from the environment like the JULES_* variables.
export compiler="${FC}"
export JULES_COMPILER=gfortran_10_plus
export JULES_BUILD=fast
export JULES_OMP=omp
export JULES_NETCDF=netcdf
export JULES_NETCDF_PATH="${PREFIX}"

if [[ "${mpi}" == "nompi" ]]; then
  export JULES_MPI=nompi
else
  export JULES_MPI=mpi
  # JULES_MPI=mpi makes FCM compile and link with mpif90. Make sure the wrapper
  # drives the conda gfortran (the cross-compiler name when cross-compiling).
  export MPICH_FC="${FC}"
  export OMPI_FC="${FC}"
fi

# Upstream's dynamic-netCDF link flag is GNU ld only (`-Wl,--rpath=...`, which
# ld64 on macOS rejects). The variable is overridable; point it at the
# equivalent flag both linkers accept.
export ncdf_ldflags_dynamic="-Wl,-rpath,${PREFIX}/lib"

# FCM never reads FFLAGS or LDFLAGS: everything it passes to the compiler comes
# from the config, and JULES_FFLAGS_EXTRA / JULES_LDFLAGS_EXTRA are the only
# way in. They are appended after upstream's own flags, so conda-forge's -O2
# would override upstream's -O3 -- restore -O3 last.
#
# The microarch level 4 helper package cannot be used (see recipe.yaml), so its
# flag is passed here; levels 2 and 3 come from the helper's activation, which
# appends -march=x86-64-v<N> to FFLAGS.
march=""
if [[ "${microarch_level:-1}" == "4" ]]; then
  march="-march=x86-64-v4"
fi
export JULES_FFLAGS_EXTRA="${FFLAGS} -O3 ${march}"
export JULES_LDFLAGS_EXTRA="${LDFLAGS}"

fcm make -j "${CPU_COUNT:-2}" -f etc/fcm-make/make.cfg --new "preprocess.prop{fpp}=${CPP:-cpp}" < /dev/null

mkdir -p "${PREFIX}/bin"
install -m 755 build/bin/jules.exe "${PREFIX}/bin/jules.exe"
install -m 755 build/bin/rose-run "${PREFIX}/bin/rose-run"
