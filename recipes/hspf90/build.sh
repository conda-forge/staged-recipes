#!/bin/bash

set -ex # Abort on error.

echo "Building using ${BUILD_PREFIX}"
echo "From ${PWD}"

mkdir build

# Do NOT double-quote ${CMAKE_ARGS} here.  It is a space-separated list of
# arguments, and quoting it will cause CMake to see it as a single argument.
cmake -S "${SRC_DIR}" \
      -B build \
      -G "${CMAKE_GENERATOR}" \
      ${CMAKE_ARGS} \
      -DCMAKE_FIND_FRAMEWORK=NEVER \
      -DCMAKE_FIND_APPBUNDLE=NEVER \
      -DBUILD_SHARED_LIBS=ON \
      -DBUILD_TESTING=ON \
      -DBUILD_DOCS=OFF

# Build in parallel using all available cores
cmake --build build --config Release --parallel

# Install
cmake --install build --config Release

# Run tests
cmake --build build --target test
