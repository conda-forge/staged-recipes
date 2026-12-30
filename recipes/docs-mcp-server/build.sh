#!/usr/bin/env bash
set -exuo pipefail

export npm_config_update_notifier=false
export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1

# Install the JavaScript only. Every native addon is compiled below.
tgz="$(npm pack --ignore-scripts --silent)"
npm install --global --prefix "${PREFIX}" --ignore-scripts "${SRC_DIR}/${tgz}"

pkg="${PREFIX}/lib/node_modules/@arabold/docs-mcp-server"
modules="${pkg}/node_modules"

case "${target_platform}" in
  linux-64) node_arch=x64 ;;
  linux-aarch64) node_arch=arm64 ;;
  *) echo "unsupported platform ${target_platform}"; exit 1 ;;
esac

# Remove prebuilt binaries that nothing loads at run time: the native TypeScript
# compiler (a peer dependency of tRPC, for its types only) and the WebAssembly
# builds of the tree-sitter grammars.
rm -rf "${modules}/typescript" "${modules}/@typescript"
rm -f "${modules}/.bin/tsc" "${modules}/.bin/tsserver"
rm -f "${modules}"/tree-sitter-*/*.wasm

# --- Node addons built with node-gyp ---
# Node 24 headers need C++20, but tree-sitter asks for C++17.
sed -i 's/-std=c++17/-std=c++20/' "${modules}/tree-sitter/binding.gyp"

for addon in tree-sitter tree-sitter-{go,java,javascript,python,typescript} better-sqlite3; do
  rm -rf "${modules}/${addon}/prebuilds"
  pushd "${modules}/${addon}"
  node-gyp rebuild --release --nodedir="${PREFIX}" --arch="${node_arch}" --force_build=1
  # Keep only the addon itself, not the objects and static libraries.
  mkdir .keep
  mv build/Release/*.node .keep/
  rm -f .keep/test_extension.node
  rm -rf build
  mkdir -p build
  mv .keep build/Release
  popd
done

# --- sqlite-vec: use conda-forge's library ---
rm -rf "${modules}"/sqlite-vec-*
vec="${modules}/sqlite-vec-linux-${node_arch}"
mkdir "${vec}"
ln -s "../../../../../sqlite-vec/vec0.so" "${vec}/vec0.so"
test -e "${vec}/vec0.so"
echo "{\"name\":\"sqlite-vec-linux-${node_arch}\",\"version\":\"$(node -p "require('${modules}/sqlite-vec/package.json').version")\"}" > "${vec}/package.json"

# --- xberg: Rust addon ---
test "$(node -p "require('${modules}/@xberg-io/xberg/package.json').version")" = "${XBERG_VERSION}"
rm -rf "${modules}"/@xberg-io/xberg-*
pushd xberg
# Use conda-forge's ONNX Runtime; never download one.
export ORT_STRATEGY=system
export ORT_LIB_LOCATION="${PREFIX}/lib"
export ORT_SKIP_DOWNLOAD=1
export ORT_PREFER_DYNAMIC_LINK=1
export CARGO_PROFILE_RELEASE_STRIP=symbols
# Use the parser sources from the recipe; never download them.
grep -A1 '^name = "tree-sitter-language-pack"$' Cargo.lock | grep -qF "\"${TSLP_VERSION}\""
export TSLP_SOURCE_BUNDLE_URL="file://${SRC_DIR}/parser-sources.tar.zst"
cargo auditable build --release --locked --package xberg-node
install -m 755 "target/${CARGO_BUILD_TARGET:-.}/release/libxberg_node.so" \
  "${modules}/@xberg-io/xberg/xberg-node.linux-${node_arch}-gnu.node"
pushd crates/xberg-node
cargo-bundle-licenses --format yaml --output "${SRC_DIR}/xberg/THIRDPARTY.yml"
popd
tar -xzOf crates/xberg-libwpd/vendor/libwpd-*.tar.gz --wildcards '*/COPYING.MPL' > COPYING.MPL
popd

# --- Licenses of the bundled JavaScript packages ---
export pnpm_config_pm_on_fail=ignore
pnpm install --prod --ignore-scripts --no-frozen-lockfile
pnpm licenses list --prod --json | pnpm-licenses generate-disclaimer --prod --json-input \
  --output-file="${SRC_DIR}/third-party-licenses.txt"
