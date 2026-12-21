#!/bin/bash

set -exuo pipefail

export CMAKE_GENERATOR=Ninja
export CMAKE_ARGS="${CMAKE_ARGS:-} -DXLA_INCLUDE_DIR=${SRC_DIR}/third_party/xla_headers/include"

${PYTHON} -m pip install . -vv --no-deps --no-build-isolation
