#!/bin/bash

set -ex

# The release tarball has no git metadata, from which proton_setup.py would
# otherwise derive the ".postYYYYMMDD" part (see patch 0009).
export TRITON_WHEEL_VERSION_SUFFIX=".post${PKG_VERSION##*.post}"

# proton_setup.py passes its own CMAKE_CXX_FLAGS, so the compiler activation's
# include flags are lost: point it at the CUDA headers (cupti.h, cuda.h) directly.
case "${target_platform}" in
  linux-64) cuda_target=x86_64-linux ;;
  linux-aarch64) cuda_target=sbsa-linux ;;
  *) echo "unsupported platform: ${target_platform}"; exit 1 ;;
esac
export TRITON_CUPTI_INCLUDE_PATH=$PREFIX/targets/${cuda_target}/include
export JSON_INCLUDE_DIR=$PREFIX/include
# ROCM_INCLUDE_DIR defaults to the headers vendored in third_party/amd

export MAX_JOBS=$CPU_COUNT

# Like the fork's wheel workflow: proton_setup.py reads the base version from
# setup_triton.py, and builds only libproton (no LLVM).
mv setup.py setup_triton.py
cp proton_setup.py setup.py

$PYTHON -m pip install . -vv
