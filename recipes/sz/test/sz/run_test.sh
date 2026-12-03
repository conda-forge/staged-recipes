#!/bin/bash
set -euxo pipefail

# sz must not pull in HDF5.
if compgen -G "${PREFIX}/lib/libhdf5*" > /dev/null; then
    echo "HDF5 is installed in the test environment of sz" >&2
    exit 1
fi

# shellcheck disable=SC2086  # CMAKE_ARGS holds several arguments
cmake -S test/sz -B build-test -G Ninja ${CMAKE_ARGS:-} -DCMAKE_PREFIX_PATH="${PREFIX}"
cmake --build build-test
./build-test/test_sz3
