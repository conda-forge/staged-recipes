#!/usr/bin/env bash
set -euxo pipefail

autoreconf --install --force

# configure uses Bash substring expansion, and embeds PERL in a shebang.
PERL="/usr/bin/env perl" bash ./configure \
    --prefix="${PREFIX}" \
    --build="${BUILD}" \
    --host="${HOST}" \
    --with-netcdf="${PREFIX}" \
    --with-netcdf-fortran="${PREFIX}" \
    --without-mpi \
    --without-fms \
    --disable-gpu

# Upstream's Fortran module dependencies are incomplete for parallel builds.
make -j1
if [[ "${BUILD}" == "${HOST}" ]]; then
    make -j1 check
fi
make install

for script in "${PREFIX}/bin/"*.csh; do
    sed -i.bak '1s|^#!/bin/csh|#!/usr/bin/env -S tcsh|' "${script}"
    rm "${script}.bak"
done
