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
make install

for script in "${PREFIX}/bin/"*.csh; do
    sed -i.bak '1s|^#!/bin/csh|#!/usr/bin/env -S tcsh|' "${script}"
    rm "${script}.bak"
done

# Test-only fixture generators find the installed libraries through a sibling link.
case "${HOST}" in
    *darwin*) test_rpath="-Wl,-rpath,@loader_path/../lib" ;;
    *linux*) test_rpath="-Wl,-rpath,'\$\$ORIGIN/../lib'" ;;
    *) printf 'Unsupported test fixture host: %s\n' "${HOST}" >&2; exit 1 ;;
esac
make -C tests -j1 -f Makefile -f "${RECIPE_DIR}/test-support/assets.mk" \
    LDFLAGS="${test_rpath} ${LDFLAGS:-}" package-test-assets
