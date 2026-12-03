#!/usr/bin/env bash
set -ex

cmake ${CMAKE_ARGS} -GNinja -S . -B build \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=$PREFIX \
  -DCMAKE_INSTALL_LIBDIR=lib \
  -DBUILD_SHARED_LIBS=ON \
  -DRTMIDI_API_JACK=ON \
  -DRTMIDI_BUILD_TESTING=OFF

cmake --build build
cmake --install build
