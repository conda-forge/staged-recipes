#!/bin/bash

set -exuo pipefail

if ! xcrun -sdk macosx metal --version >/dev/null 2>&1 || ! xcrun -sdk macosx metallib --version >/dev/null 2>&1; then
  echo "xcrun cannot find metal or metallib. Install the Metal Toolchain with:"
  echo "    xcodebuild -downloadComponent MetalToolchain"
  exit 1
fi

export CMAKE_GENERATOR=Ninja

${PYTHON} -m vllm_metal.metal.build
${PYTHON} -m pip install . -vv --no-deps --no-build-isolation
