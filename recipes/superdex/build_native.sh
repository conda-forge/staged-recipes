#!/usr/bin/env bash
# Build every native SuperDex distribution once, in upstream's own layout: one CMake tree per
# precision (build-fp32/, build-fp64/, set by each pyproject's scikit-build-core build-dir),
# shared by physics, robotics and recorder. Each pip install configures that tree with its
# own targets and installs only its component, so later distributions reuse earlier objects.
set -euxo pipefail

export CMAKE_BUILD_PARALLEL_LEVEL="${CPU_COUNT:-2}"

# Offline and unvendored:
#  - FETCHCONTENT_FULLY_DISCONNECTED: CMake never downloads; everything comes from the
#    source tree or the host prefix (the Rerun SDK through FetchContent's find_package path).
#  - MOCHI_INSTALL_RUNTIME_DEPENDENCIES=OFF: do not copy libstdc++, libhdf5, ... next to the
#    extensions (patch 0003); conda provides them.
#  - nanobind, HDF5, zlib, tinyxml2, Eigen, LZ4 from conda-forge (patches 0001, 0002).
CMAKE_ARGS="${CMAKE_ARGS:-} -DFETCHCONTENT_FULLY_DISCONNECTED=ON"
CMAKE_ARGS="${CMAKE_ARGS} -DMOCHI_INSTALL_RUNTIME_DEPENDENCIES=OFF"
CMAKE_ARGS="${CMAKE_ARGS} -DMOCHI_NANOBIND_FIND_PACKAGE=ON -Dnanobind_DIR=$(${PYTHON} -m nanobind --cmake_dir)"
CMAKE_ARGS="${CMAKE_ARGS} -DMOCHI_HDF5_FIND_PACKAGE=ON -DMOCHI_ZLIB_FIND_PACKAGE=ON"
CMAKE_ARGS="${CMAKE_ARGS} -DMOCHI_TINYXML2_FIND_PACKAGE=ON"
CMAKE_ARGS="${CMAKE_ARGS} -DMOCHI_EIGEN_SOURCE_DIR=${PREFIX}/include/eigen3"
CMAKE_ARGS="${CMAKE_ARGS} -DSUPERDEX_RECORDER_USE_SYSTEM_LZ4=ON"
export CMAKE_ARGS

for dist in \
    superdex_physics/wheels/superdex-physics \
    superdex_physics/wheels/superdex-physics-fp64 \
    superdex_robotics/wheels/superdex-robotics \
    superdex_robotics/wheels/superdex-robotics-fp64 \
    superdex_recorder/wheels/superdex-recorder \
    superdex_recorder/wheels/superdex-recorder-fp64; do
  "${PYTHON}" -m pip install "./${dist}" -vv --no-deps --no-build-isolation \
      --no-compile --disable-pip-version-check
done
