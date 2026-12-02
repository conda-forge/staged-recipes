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

# On macOS CI, fcm hung forever in its "preprocess" step when its output went to
# the build tool's pipe (the same hang hit fcm's own test). So write the output
# to a file, with stdin detached, run it in the background, and fail after a
# deadline instead of running into the CI timeout.
#
# The hang is in fcm's parallel job pool: with -j 4 on macOS the forked workers
# and the parent deadlock during the analyse step, so macOS builds serially.
jobs="${CPU_COUNT:-2}"
fpp="${CPP:-cpp}"
if [[ "$(uname -s)" == "Darwin" ]]; then
  jobs=1
  # macOS's CPP is clang's, which rejects the `-x f95` that fcm passes to its
  # Fortran preprocessor. Preprocess through gfortran instead, which takes the
  # same options.
  cat > "${SRC_DIR}/fpp-gfortran" <<EOF
#!/bin/sh
exec "${FC}" -E -cpp "\$@"
EOF
  chmod +x "${SRC_DIR}/fpp-gfortran"
  fpp="${SRC_DIR}/fpp-gfortran"
fi
fcm make -j "${jobs}" -f etc/fcm-make/make.cfg --new \
  "preprocess.prop{fpp}=${fpp}" > fcm-make.log 2>&1 < /dev/null &
pid=$!
for _ in $(seq 1 600); do
  kill -0 "${pid}" 2> /dev/null || break
  sleep 3
done
if kill -0 "${pid}" 2> /dev/null; then
  echo "fcm make still running after 30 minutes"
  tail -n 40 fcm-make.log
  ps -ef | grep -E "fcm|perl|cpp|gfortran|make" | grep -v grep || true
  pkill -P "${pid}" || true
  kill "${pid}" || true
  exit 1
fi
status=0
wait "${pid}" || status=$?
tail -n 30 fcm-make.log
if [[ ${status} -ne 0 ]]; then
  cat fcm-make.log
  exit "${status}"
fi

mkdir -p "${PREFIX}/bin"
install -m 755 build/bin/jules.exe "${PREFIX}/bin/jules.exe"
install -m 755 build/bin/rose-run "${PREFIX}/bin/rose-run"
