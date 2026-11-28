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
# transport and lfric_atm are built with -ffpe-trap (upstream's fast-debug
# flags), which is active from program start. On CI runners mpich's UCX
# netmod divides by zero while probing network port speeds in MPI_Init and
# so dies with SIGFPE; use the libfabric (OFI) netmod over TCP instead.
export MPIR_CVAR_CH4_NETMOD=ofi
export FI_PROVIDER=tcp

run=$(mktemp -d)
cp -R "${PREFIX}/share/lfric/applications" "${run}/"

for app in gungho_model transport shallow_water; do
  cd "${run}/applications/${app}/example"
  mpiexec -n 1 "${app}" configuration.nml 2>&1 | tee run.log
  grep -q "${app} application completed" run.log
done

test -s "${run}/applications/gungho_model/example/lfric_diag.nc"
