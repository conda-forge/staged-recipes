#!/bin/bash
set -ex

CLANG=$(which clang)
CLANGXX=$(which clang++ || which clangxx || echo ${BUILD_PREFIX}/bin/clang++)
LLVM_AR=$(which llvm-ar || ls ${BUILD_PREFIX}/bin/llvm-ar* | head -n1)
LLVM_RANLIB=$(which llvm-ranlib || ls ${BUILD_PREFIX}/bin/llvm-ranlib* | head -n1)

# derive major from the actual clang to avoid empty PKG_VERSION pitfalls
CLANG_MAJOR=$("${CLANG}" -dumpversion | cut -d. -f1)
RESOURCE_DIR=${PREFIX}/lib/clang/${CLANG_MAJOR}

"${CLANG}" --version
"${LLVM_AR}" --version

# find source root (contains compiler-rt/)
if [[ -d compiler-rt ]]; then
  SRC_RT=compiler-rt
else
  SRC_RT=$(find . -maxdepth 3 -type d -name compiler-rt | head -n1)
fi
echo "compiler-rt source: ${SRC_RT}"
test -d "${SRC_RT}"

COMMON_ARGS=(
  -G Ninja
  -DCMAKE_BUILD_TYPE=Release
  -DCMAKE_INSTALL_PREFIX=${PREFIX}
  -DCMAKE_PREFIX_PATH=${PREFIX}
  -DCMAKE_AR=${LLVM_AR}
  -DCMAKE_RANLIB=${LLVM_RANLIB}
  -DCMAKE_ASM_COMPILER=${CLANG}
  -DCMAKE_C_COMPILER=${CLANG}
  -DCMAKE_CXX_COMPILER=${CLANGXX}
  -DCMAKE_C_COMPILER_WORKS=ON
  -DCMAKE_CXX_COMPILER_WORKS=ON
  -DCMAKE_C_LINKER_DEPFILE_SUPPORTED=OFF
  -DCMAKE_CXX_LINKER_DEPFILE_SUPPORTED=OFF
  -DCMAKE_SYSTEM_NAME=WASI
  -DCMAKE_SYSTEM_PROCESSOR=wasm32
  -DCMAKE_SYSTEM_VERSION=1
  -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY
  -DCMAKE_C_FLAGS=-fno-exceptions
  -DCMAKE_CXX_FLAGS=-fno-exceptions
  -DCOMPILER_RT_BAREMETAL_BUILD=ON
  -DCOMPILER_RT_STANDALONE_BUILD=ON
  -DLLVM_DIR=${PREFIX}/lib/cmake/llvm
  -DLLVM_CONFIG_PATH=${PREFIX}/bin/llvm-config
  -DCMAKE_MODULE_PATH=${PREFIX}/lib/cmake
  -DCOMPILER_RT_BUILD_CTX_PROFILE=OFF
  -DCOMPILER_RT_BUILD_GWP_ASAN=OFF
  -DCOMPILER_RT_BUILD_LIBFUZZER=OFF
  -DCOMPILER_RT_BUILD_MEMPROF=OFF
  -DCOMPILER_RT_BUILD_ORC=OFF
  -DCOMPILER_RT_BUILD_PROFILE=OFF
  -DCOMPILER_RT_BUILD_SANITIZERS=OFF
  -DCOMPILER_RT_BUILD_XRAY=OFF
  -DCOMPILER_RT_DEFAULT_TARGET_ONLY=ON
  -DCOMPILER_RT_HAS_FPIC_FLAG=OFF
  -DCOMPILER_RT_INCLUDE_TESTS=OFF
  -DCOMPILER_RT_INSTALL_PATH=${RESOURCE_DIR}
  -DLLVM_ENABLE_PER_TARGET_RUNTIME_DIR=ON
)

# wasip1 (base only for now; threads variant can be re-added like Arch if needed)
cmake -S ${SRC_RT} -B build-wasip1 "${COMMON_ARGS[@]}" \
  -DCMAKE_C_COMPILER_TARGET=wasm32-wasip1 \
  -DCMAKE_CXX_COMPILER_TARGET=wasm32-wasip1 \
  -DCMAKE_ASM_COMPILER_TARGET=wasm32-wasip1
cmake --build build-wasip1 --parallel ${CPU_COUNT}
cmake --install build-wasip1

# compat symlinks like Arch (wasi, wasip2, without unknown-)
cd ${RESOURCE_DIR}/lib
for d in wasm32-unknown-wasip1 wasm32-wasip1; do
  if [[ -d ${d} ]]; then
    ln -sfn ${d} wasm32-unknown-wasi || true
    ln -sfn ${d} wasm32-wasi || true
    ln -sfn ${d} wasm32-unknown-wasip2 || true
    ln -sfn ${d} wasm32-wasip2 || true
    break
  fi
done
ls -R ${RESOURCE_DIR}/lib | head -n 100
