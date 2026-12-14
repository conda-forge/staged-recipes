#!/usr/bin/env bash

set -exo pipefail

ELECTRON_VERSION="43.7.7"
BUILD_NODE_VERSION="22.22.1"
REMOTE_NODE_VERSION="24.22.1"

VSCODIUM_DIR="${SRC_DIR}/vscodium"
VSCODE_DIR="${VSCODIUM_DIR}/vscode"
PATCH_DIR="${SRC_DIR}/conda-patches"

## Mirror the upstream get_repo.sh layout: vscode lives inside the VSCodium repo,
## which the overlay and helper scripts rely on (e.g. ../utils.sh).
mv "${SRC_DIR}/vscode" "${VSCODE_DIR}"

export APP_NAME="VSCodium"
export APP_NAME_LC="vscodium"
export BINARY_NAME="codium"
export GLOBAL_DIRNAME="vscodium"
export ORG_NAME="VSCodium"
export TUNNEL_APP_NAME="codium-tunnel"
export VSCODE_QUALITY="stable"
export OS_NAME="linux"
export VSCODE_ARCH="x64"
export CI_BUILD="no"
export RELEASE_VERSION="${PKG_VERSION}"
export VSCODE_VERSION="${PKG_VERSION%????}"
export VSCODE_COMMIT="$( jq -r --arg tag "${VSCODE_VERSION}" 'select(.tag == $tag) | .commit // empty' "${VSCODIUM_DIR}/upstream/stable.json" )"
[ -n "${VSCODE_COMMIT}" ] || { echo "No VS Code commit for tag ${VSCODE_VERSION} in upstream/stable.json" >&2; exit 1; }
export BUILD_SOURCEVERSION="${VSCODE_COMMIT}"
export MAX_OLD_SPACE_SIZE="8192"
export NODE_OPTIONS="--max-old-space-size=${MAX_OLD_SPACE_SIZE}"
export ELECTRON_SKIP_BINARY_DOWNLOAD=1
export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1
export XDG_CACHE_HOME="${SRC_DIR}/xdg-cache"

## VS Code's postinstall rewrites CC/CXX to bare gcc/g++ for the build directory,
## so expose the conda compilers under those names.
mkdir -p "${SRC_DIR}/bin"
CC_BIN="$( command -v "${CC}" )"
CXX_BIN="$( command -v "${CXX}" )"
ln -sf "${CC_BIN}" "${SRC_DIR}/bin/gcc"
ln -sf "${CXX_BIN}" "${SRC_DIR}/bin/g++"
ln -sf "${CC_BIN}" "${SRC_DIR}/bin/cc"
ln -sf "${CXX_BIN}" "${SRC_DIR}/bin/c++"
export PATH="${SRC_DIR}/bin:${PATH}"

grep -q "target=\"${ELECTRON_VERSION}\"" "${VSCODE_DIR}/.npmrc"
grep -q "target=\"${BUILD_NODE_VERSION}\"" "${VSCODE_DIR}/build/.npmrc"
grep -q "target=\"${REMOTE_NODE_VERSION}\"" "${VSCODE_DIR}/remote/.npmrc"

cp -rp "${VSCODIUM_DIR}/src/stable/." "${VSCODE_DIR}/"
cp -f "${VSCODIUM_DIR}/LICENSE" "${VSCODE_DIR}/LICENSE.txt"
mkdir -p "${PATCH_DIR}"
cp -r "${RECIPE_DIR}/patches/." "${PATCH_DIR}/"

## The source archive has no .git, but node/npm postinstall configures the repo.
git init -q "${VSCODE_DIR}"

cd "${VSCODE_DIR}"

## Feed the bundled extensions from declared sources instead of GitHub releases.
mkdir -p .conda-vsix
cp "${SRC_DIR}/vsix-js-debug/ms-vscode.js-debug.1.140.0.vsix" .conda-vsix/
cp "${SRC_DIR}/vsix-js-debug-companion/ms-vscode.js-debug-companion.1.1.3.vsix" .conda-vsix/
cp "${SRC_DIR}/vsix-js-profile-table/ms-vscode.vscode-js-profile-table.1.0.11.vsix" .conda-vsix/

jq -s '.[0] * .[1] * .[2]
  | (.builtInExtensions[] | select(.name == "ms-vscode.js-debug")) += {vsix: ".conda-vsix/ms-vscode.js-debug.1.140.0.vsix"}
  | (.builtInExtensions[] | select(.name == "ms-vscode.js-debug-companion")) += {vsix: ".conda-vsix/ms-vscode.js-debug-companion.1.1.3.vsix"}
  | (.builtInExtensions[] | select(.name == "ms-vscode.vscode-js-profile-table")) += {vsix: ".conda-vsix/ms-vscode.vscode-js-profile-table.1.0.11.vsix"}' \
  product.json "${RECIPE_DIR}/product-overrides.json" "${VSCODIUM_DIR}/product.json" > product.json.tmp
mv product.json.tmp product.json

. "${VSCODIUM_DIR}/utils.sh"

for file in "${VSCODIUM_DIR}"/patches/*.json; do
  apply_actions "${file}"
done

for file in "${VSCODIUM_DIR}"/patches/*.patch "${VSCODIUM_DIR}"/patches/linux/*.patch "${PATCH_DIR}"/*.patch; do
  apply_patch "${file}"
done

seed_node_headers() {
  local version="$1"
  local headers="$2"
  local target="${XDG_CACHE_HOME}/node-gyp/${version}"

  mkdir -p "${target}/include"
  cp -r "${headers}/include/node" "${target}/include/"
  echo 11 > "${target}/installVersion"
}

seed_node_headers "${ELECTRON_VERSION}" "${SRC_DIR}/headers-electron"
seed_node_headers "${BUILD_NODE_VERSION}" "${SRC_DIR}/headers-node-22"

## The remote server module headers come from the nodejs package
[ -d "${BUILD_PREFIX}/include/node" ] || { echo "Missing nodejs headers in ${BUILD_PREFIX}/include/node" >&2; exit 1; }
seed_node_headers "${REMOTE_NODE_VERSION}" "${BUILD_PREFIX}"

electron_cache="${XDG_CACHE_HOME}/electron/$( printf '%s' "https://github.com/electron/electron/releases/download/v${ELECTRON_VERSION}" | sha256sum | cut -d' ' -f1 )"
mkdir -p "${electron_cache}"
cp "${SRC_DIR}/electron-zip/electron-v${ELECTRON_VERSION}-linux-x64.zip" "${electron_cache}/"
cp "${VSCODE_DIR}/build/checksums/electron.txt" "${electron_cache}/SHASUMS256.txt"

node build/npm/preinstall.ts

npm ci

"${VSCODIUM_DIR}/undo_telemetry.sh"

replace 's|Microsoft Corporation|VSCodium|' package.json
replace "s|--max-old-space-size=8192|--max-old-space-size=${MAX_OLD_SPACE_SIZE}|" package.json
replace 's|Microsoft Corporation|VSCodium|' build/lib/electron.ts
replace 's|([0-9]) Microsoft|\1 VSCodium|' build/lib/electron.ts

jq --arg version "${RELEASE_VERSION}" '.version = $version' package.json > package.json.tmp
mv package.json.tmp package.json

replace "s|\\[\\/\\* BUILTIN_ANNOUNCEMENTS \\*\\/\\]|$( tr -d '\n' < "${VSCODIUM_DIR}/announcements-builtin.json" )|" src/vs/workbench/contrib/welcomeGettingStarted/browser/gettingStarted.ts

npm run gulp vscode-min-prepack

rm -f .build/extensions/ms-vscode.js-debug/src/win32-app-container-tokens.*.node

npm run copy-policy-dto --prefix build
node build/lib/policies/policyGenerator.ts build/lib/policies/policyData.jsonc linux

npm run gulp "vscode-linux-${VSCODE_ARCH}-min-packing"

cd "${VSCODE_DIR}/cli"

export CARGO_NET_GIT_FETCH_WITH_CLI="true"
export VSCODE_CLI_APP_NAME="${APP_NAME_LC}"
export VSCODE_CLI_BINARY_NAME="$( node -p "require('../product.json').serverApplicationName" )"
export VSCODE_CLI_UPDATE_ENDPOINT="https://raw.githubusercontent.com/VSCodium/versions/refs/heads/master"
export VSCODE_CLI_DOWNLOAD_ENDPOINT="https://github.com/VSCodium/vscodium/releases"
export OPENSSL_DIR="${PREFIX}"
export OPENSSL_NO_VENDOR=1

cargo build --release --locked --bin=code

cp target/release/code "${VSCODIUM_DIR}/VSCode-linux-${VSCODE_ARCH}/bin/${TUNNEL_APP_NAME}"

mkdir -p "${PREFIX}/share" "${PREFIX}/bin"
cp -a "${VSCODIUM_DIR}/VSCode-linux-${VSCODE_ARCH}" "${PREFIX}/share/${APP_NAME_LC}"
ln -sf "../share/${APP_NAME_LC}/bin/${BINARY_NAME}" "${PREFIX}/bin/${BINARY_NAME}"
ln -sf "../share/${APP_NAME_LC}/bin/${TUNNEL_APP_NAME}" "${PREFIX}/bin/${TUNNEL_APP_NAME}"
