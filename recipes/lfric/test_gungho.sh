#!/usr/bin/env bash
# Run the canned example of each application in the package on one rank and
# check that it completes and writes its diagnostics:
#   gungho_model   C16 cubed sphere, 10 time steps
#   transport      C32 cubed sphere, 5 time steps
#   shallow_water  the committed PUSM_res32 mesh
# gungho_model's iodef.xml includes ../../lfric_atm/metadata/*.xml, so the
# installed share/lfric/applications tree is copied as a whole.
set -euxo pipefail

export OMP_NUM_THREADS=1
export HDF5_USE_FILE_LOCKING=FALSE
# Single-rank runs need only shared memory. Probing network interfaces in
# mpich's UCX netmod can divide by zero on CI runners, which becomes a
# SIGFPE once an LFRic app has enabled floating-point traps.
export UCX_TLS=self,sm

run=$(mktemp -d)
cp -R "${PREFIX}/share/lfric/applications" "${run}/"

for app in gungho_model transport shallow_water; do
  cd "${run}/applications/${app}/example"
  mpiexec -n 1 "${app}" configuration.nml 2>&1 | tee run.log
  grep -q "${app} application completed" run.log
done

test -s "${run}/applications/gungho_model/example/lfric_diag.nc"
