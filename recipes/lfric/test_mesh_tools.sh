#!/usr/bin/env bash
# Generate the example cubed-sphere and planar meshes that ship with the
# package, then summarise one of them. A run that cannot write its mesh, or a
# file summarise_ugrid cannot read back, fails the test.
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
cp "${PREFIX}/share/lfric/mesh_tools/example/"*.nml "${run}/"
cd "${run}"

# C16 and C8 meshes, partitioned 6 ways (one file per partition).
mpiexec -n 1 cubedsphere_mesh_generator cubedsphere_mesh_gen.nml
test -s cubedsphere_mesh_0-6.nc
test -s cubedsphere_mesh_5-6.nc

# A 48x24 planar mesh with an LBC mesh, unpartitioned.
mpiexec -n 1 planar_mesh_generator planar_mesh_gen.nml
test -s planar_mesh.nc

summarise_ugrid planar_mesh.nc | tee summary.txt
grep -q mesh_A summary.txt
