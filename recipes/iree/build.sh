#!/usr/bin/env bash
set -euo pipefail

for component in compiler runtime; do
    printf '{"package-version":"%s"}\n' "$IREE_PACKAGE_VERSION" > "$component/version_local.json"
done
export IREE_RUNTIME_BUILD_TRACY=OFF
export IREE_RUNTIME_BUILD_TRACY_TOOLS=OFF

cmake ${CMAKE_ARGS:-} -S . -B build -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DPython3_EXECUTABLE="$PYTHON" \
    -Dnanobind_DIR="$("$PYTHON" -m nanobind --cmake_dir)" \
    -DCMAKE_INSTALL_INCLUDEDIR=include \
    -DFETCHCONTENT_FULLY_DISCONNECTED=ON \
    -DFETCHCONTENT_SOURCE_DIR_DAWN="$SRC_DIR/third_party/dawn" \
    -DFETCHCONTENT_SOURCE_DIR_ABSEIL="$SRC_DIR/third_party/abseil" \
    "-DFETCHCONTENT_SOURCE_DIR_SPIRV-HEADERS=$SRC_DIR/third_party/spirv-headers" \
    "-DFETCHCONTENT_SOURCE_DIR_SPIRV-TOOLS=$SRC_DIR/third_party/spirv-tools" \
    -DIREE_USE_SYSTEM_DEPS=ON \
    -DIREE_ERROR_ON_MISSING_SUBMODULES=OFF \
    -DIREE_BUILD_BUNDLED_LLVM=ON \
    -DIREE_BUILD_COMPILER=ON \
    -DIREE_BUILD_PYTHON_BINDINGS=ON \
    -DIREE_BUILD_TESTS=OFF \
    -DIREE_BUILD_SAMPLES=OFF \
    -DIREE_BUILD_BENCHMARKS=ON \
    -DIREE_BUILD_BINDINGS_TFLITE=OFF \
    -DIREE_ENABLE_LIBBACKTRACE=OFF \
    -DIREE_HAL_DRIVER_DEFAULTS=ON \
    -DIREE_TARGET_BACKEND_CUDA=OFF \
    -DIREE_TARGET_BACKEND_ROCM=OFF \
    -DIREE_TARGET_BACKEND_WEBGPU_SPIRV=ON
cmake --build build --parallel "$CPU_COUNT"

"$PYTHON" -m pip install ./build/compiler ./build/runtime --no-deps --no-build-isolation -vv

# Rattler also caches the work directory. Discard compiler intermediates after install.
rm -rf build
