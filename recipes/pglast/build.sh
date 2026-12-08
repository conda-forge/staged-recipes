#!/bin/bash
set -euxo pipefail

# setup.py compiles the pre-generated pglast/parser.c rather than running
# Cython, so regenerate parser.c after devendor-libpg_query.patch updates the
# include paths in parser.pyx.
cython pglast/parser.pyx

# Expose $PREFIX/include (for pg_query.h, pg_query/*.h, and
# protobuf-c/protobuf-c.h) and $PREFIX/include/pg_query/postgres (for the
# PostgreSQL server headers installed by libpg-query).
export CFLAGS="${CFLAGS:-} -I${PREFIX}/include -I${PREFIX}/include/pg_query/postgres"

$PYTHON -m pip install . --no-deps --no-build-isolation -vv
