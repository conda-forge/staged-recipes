#!/usr/bin/env bash
# Run lfric_atm's canned example on one rank: the single-column BOMEX case
# (72 time steps on a 2x2 bi-periodic mesh) with UM boundary layer, convection,
# cloud and microphysics and JULES surface. Check that it completes and writes
# its diagnostics.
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
cd "${run}/applications/lfric_atm/example"

mpiexec -n 1 lfric_atm configuration.nml 2>&1 | tee run.log
grep -q "lfric_atm application completed" run.log
test -s lfric_diag.nc
test -s lfric_atm-checksums.txt
