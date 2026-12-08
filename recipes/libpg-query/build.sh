#!/bin/bash
set -euxo pipefail

# devendor.patch drops the bundled xxhash and protobuf-c sources from SRC_FILES;
# deleting vendor/ also prevents `-I./vendor` from shadowing the headers in
# $PREFIX/include.
#
# Build the shared library explicitly so parallel jobs and LIBS apply to the
# link step; `make install` then builds libpg_query.a and installs both
# libraries, the public headers, and pg_query.proto under $PREFIX.
rm -rf vendor
make build_shared -j"${CPU_COUNT}" LIBS="-lxxhash -lprotobuf-c"
make install prefix="${PREFIX}"

# Don't ship the static archive (CFEP-18).
rm -f "${PREFIX}/lib/libpg_query.a"

# Upstream's `make install` only exposes the public API, but downstream
# consumers that wrap libpg_query's internals (e.g. pglast) compile against its
# internal header, the generated protobuf header, and the vendored PostgreSQL
# server headers. Install those too, following the layout Debian's
# libpg-query-dev package uses (headers under include/pg_query/).
incdir="${PREFIX}/include"
install -d "${incdir}/pg_query"
install -m 644 src/pg_query_internal.h "${incdir}/pg_query/pg_query_internal.h"
install -m 644 protobuf/pg_query.pb-c.h "${incdir}/pg_query/pg_query.pb-c.h"
cp -R src/postgres/include "${incdir}/pg_query/postgres"
