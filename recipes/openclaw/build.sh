#!/usr/bin/env bash
set -exo pipefail

export npm_config_manage_package_manager_versions=false
export npm_config_package_manager_strict_version=false
export npm_config_minimum_release_age=0

# Create a license report for production dependencies.
pnpm install --prod --frozen-lockfile --config.node-linker=isolated
pnpm-licenses generate-disclaimer --prod --output-file=third-party-licenses.txt
rm -rf node_modules

# Build and pack the package
pnpm install --frozen-lockfile
pnpm build
node scripts/package-openclaw-for-docker.mjs --skip-build --output-dir "${SRC_DIR}/.artifacts/conda-package"

# Build native Node addons from source where supported.
(
    cd "${SRC_DIR}/esbuild-src"
    node scripts/esbuild.js --update-version-go
    go mod edit -replace golang.org/x/sys=./go-sys
    GOPROXY=off CGO_ENABLED=0 go build -trimpath -o "${SRC_DIR}/esbuild-local" ./cmd/esbuild
)
export npm_config_build_from_source=true
export npm_config_node_gyp="${BUILD_PREFIX}/bin/node-gyp"
# conda-forge's Node 26 currently reports an alpha-suffixed process version.
# Use the package's release version and bundled headers instead.
export npm_config_target="$("${PREFIX}/bin/node" -p 'process.versions.node.split("-")[0]')"
export npm_config_nodedir="${PREFIX}"
export NODE_PATH="${BUILD_PREFIX}/lib/node_modules:${NODE_PATH:-}"
export ESBUILD_BINARY_PATH="${SRC_DIR}/esbuild-local"
export PYTHON="${BUILD_PREFIX}/bin/python"

npm install -ddd \
    --global \
    --prefix "${PREFIX}" \
    --build-from-source \
    "${SRC_DIR}/.artifacts/conda-package/${PKG_NAME}-${PKG_VERSION}.tgz"

# === Remove non-target platform binaries ===
NODE_MODULES="${PREFIX}/lib/node_modules/openclaw/node_modules"
node "${RECIPE_DIR}/fix-esbuild.cjs" "${NODE_MODULES}/esbuild" "${SRC_DIR}/esbuild-local"
rm -rf "${NODE_MODULES}/@esbuild"

if [ "$(uname -s)" = Darwin ]; then
    export RUSTFLAGS="${RUSTFLAGS:-} -C link-arg=-Wl,-headerpad_max_install_names"
fi
rust_target="${CARGO_BUILD_TARGET:-$(rustc -vV | awk '/^host: / {print $2}')}"
for native_package in fs-safe proc-safe; do
    (
        cd "${SRC_DIR}/${native_package}-src"
        cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
        cargo build --release --locked --target "${rust_target}" --lib -p "${native_package}-native"
    )
    native_name="${native_package//-/_}_native"
    case "$(uname -s)" in
        Linux) native_library="lib${native_name}.so" ;;
        Darwin) native_library="lib${native_name}.dylib" ;;
    esac
    native_count=0
    for native_target in "${NODE_MODULES}/@openclaw/${native_package}-"*/"${native_package}-native.node"; do
        [ -f "${native_target}" ] || continue
        cp "${SRC_DIR}/${native_package}-src/target/${rust_target}/release/${native_library}" "${native_target}"
        native_count=$((native_count + 1))
    done
    [ "${native_count}" -eq 1 ]
done

(
    cd "${SRC_DIR}/ubjs-src"
    cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
    cargo build --release --locked --target "${rust_target}" --lib -p uniffi-runtime-napi
)
case "$(uname -s)" in
    Linux) ubjs_library=libuniffi_runtime_napi.so ;;
    Darwin) ubjs_library=libuniffi_runtime_napi.dylib ;;
esac
native_count=0
for native_target in "${NODE_MODULES}"/@ubjs/node-*/uniffi-runtime-napi.*.node; do
    [ -f "${native_target}" ] || continue
    cp "${SRC_DIR}/ubjs-src/target/${rust_target}/release/${ubjs_library}" "${native_target}"
    native_count=$((native_count + 1))
done
[ "${native_count}" -eq 1 ]

# The upstream resvg-js release does not ship a lockfile.
cp "${RECIPE_DIR}/resvg-Cargo.lock" "${SRC_DIR}/resvg-src/Cargo.lock"
(
    cd "${SRC_DIR}/resvg-src"
    cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
    cargo build --release --locked --target "${rust_target}" --lib
)
case "$(uname -s)" in
    Linux) resvg_library=libresvg_js.so ;;
    Darwin) resvg_library=libresvg_js.dylib ;;
esac
native_count=0
for native_target in "${NODE_MODULES}"/@resvg/resvg-js-*/resvgjs.*.node; do
    [ -f "${native_target}" ] || continue
    cp "${SRC_DIR}/resvg-src/target/${rust_target}/release/${resvg_library}" "${native_target}"
    native_count=$((native_count + 1))
done
[ "${native_count}" -eq 1 ]

# Cua patches its own copy of the UBRN runtime for Electron compatibility.
cp "${RECIPE_DIR}/cua-Cargo.lock" "${SRC_DIR}/cua-src/cua-Cargo.lock"
native_count=0
for native_target in "${NODE_MODULES}"/@trycua/cua-driver-*/cua_driver_node_runtime.node; do
    [ -f "${native_target}" ] || continue
    node "${SRC_DIR}/cua-src/scripts/build-node-runtime.mjs" \
        --target "${rust_target}" --output "${native_target}"
    native_count=$((native_count + 1))
done
[ "${native_count}" -eq 1 ]

case "$(uname -s)" in
    Linux)  OS="linux" ;;
    Darwin) OS="darwin" ;;
    *) echo "Unsupported OS: $(uname -s)" >&2; exit 1 ;;
esac

case "$(uname -m)" in
    x86_64)        ARCH="x64" ;;
    aarch64|arm64) ARCH="arm64" ;;
    *) echo "Unsupported arch: $(uname -m)" >&2; exit 1 ;;
esac

KEEP_DASH="${OS}-${ARCH}"          # prebuilds: linux-x64, darwin-arm64
KEEP_UNDERSCORE="${OS}_${ARCH}"    # koffi: linux_x64, darwin_arm64

# The @lydell package repackages node-pty at the same version.
(cd "${SRC_DIR}/node-pty-src" && node-gyp rebuild)
PTY_PREBUILDS="${NODE_MODULES}/@lydell/node-pty-${KEEP_DASH}/prebuilds/${KEEP_DASH}"
test -f "${PTY_PREBUILDS}/pty.node"
cp "${SRC_DIR}/node-pty-src/build/Release/pty.node" "${PTY_PREBUILDS}/pty.node"
if [ "${OS}" = darwin ]; then
    cp "${SRC_DIR}/node-pty-src/build/Release/spawn-helper" "${PTY_PREBUILDS}/spawn-helper"
fi

echo "Pruning foreign binaries, keeping: ${KEEP_DASH} / ${KEEP_UNDERSCORE}"

prune_platform_dirs() {
    local root="$1"
    local keep="$2"

    [ -d "${root}" ] || return 0

    find "${root}" -mindepth 1 -maxdepth 1 -type d \
        ! -name "${keep}" -exec rm -rf {} +
}

# koffi is no longer installed by current OpenClaw releases, but keep this
# guard in case a future transitive dependency reintroduces it.
prune_platform_dirs "${NODE_MODULES}/koffi/build/koffi" "${KEEP_UNDERSCORE}"

# Keep only the current platform's prebuilds for packages that rely on them.
find "${NODE_MODULES}" -type d -name prebuilds | while read -r prebuilds_dir; do
    prune_platform_dirs "${prebuilds_dir}" "${KEEP_DASH}"
done

# Replace pi-tui's target-platform prebuild with a locally compiled helper.
PI_TUI_NATIVE="${NODE_MODULES}/@earendil-works/pi-tui/native"
if [ "${OS}" = linux ]; then
    # Upstream's script omits the conda host prefix from the include/library paths.
    mkdir -p "${PI_TUI_NATIVE}/linux/prebuilds/${KEEP_DASH}"
    "${CC}" -std=c11 -D_GNU_SOURCE -D_POSIX_C_SOURCE=200809L -Wall -Wextra -Werror \
        -Os -flto -fPIC -pthread -fvisibility=hidden -fno-stack-protector \
        -shared -nostdlib -I"${PREFIX}/include" -L"${PREFIX}/lib" \
        -Wl,--unresolved-symbols=ignore-all -Wl,--no-as-needed -Wl,-O2 \
        -Wl,--gc-sections -Wl,-z,nodelete -Wl,-s \
        "${PI_TUI_NATIVE}/linux/src/linux-platform-x11.c" -lxcb \
        -o "${PI_TUI_NATIVE}/linux/prebuilds/${KEEP_DASH}/linux-platform-x11.node"
else
    mkdir -p "${PI_TUI_NATIVE}/darwin/prebuilds/${KEEP_DASH}"
    "${CC}" -fobjc-arc -std=c11 -O2 -fvisibility=hidden -bundle \
        -undefined dynamic_lookup -Wl,-headerpad_max_install_names \
        -framework AppKit -framework CoreGraphics -framework Foundation \
        "${PI_TUI_NATIVE}/darwin/src/darwin-platform.m" \
        -o "${PI_TUI_NATIVE}/darwin/prebuilds/${KEEP_DASH}/darwin-platform.node"
fi

# conda-forge should use the locally built tree-sitter-bash binding, not npm prebuilds.
rm -rf "${NODE_MODULES}/tree-sitter-bash/prebuilds"

# Remove tree-sitter-bash build intermediates, keeping the runtime native binding.
if [ -d "${NODE_MODULES}/tree-sitter-bash/build/Release" ]; then
    find "${NODE_MODULES}/tree-sitter-bash/build/Release" -mindepth 1 \
        ! -name "tree_sitter_bash_binding.node" \
        -exec rm -rf {} +
fi

# sqlite-vec platform subpackages do not use a prebuilds directory.
find "${NODE_MODULES}" -mindepth 1 -maxdepth 1 -type d \
    -name "sqlite-vec-*" ! -name "sqlite-vec-${KEEP_DASH}" \
    -exec rm -rf {} +

node "${RECIPE_DIR}/audit-node-binaries.cjs" "${NODE_MODULES}"
