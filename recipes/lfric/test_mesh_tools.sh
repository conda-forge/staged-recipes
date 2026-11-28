#!/usr/bin/env bash
# Generate the example cubed-sphere and planar meshes that ship with the
# package, then summarise one of them. A run that cannot write its mesh, or a
# file summarise_ugrid cannot read back, fails the test.
set -euxo pipefail

export OMP_NUM_THREADS=1
export HDF5_USE_FILE_LOCKING=FALSE
# Single-rank runs need only shared memory. Probing network interfaces in
# mpich's UCX netmod can divide by zero on CI runners, which becomes a
# SIGFPE once an LFRic app has enabled floating-point traps.
export UCX_TLS=self,sm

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
