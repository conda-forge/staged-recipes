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
  linux-64) node_os=linux; node_arch=x64; xberg_suffix=linux-x64-gnu ;;
  linux-aarch64) node_os=linux; node_arch=arm64; xberg_suffix=linux-arm64-gnu ;;
  osx-64) node_os=darwin; node_arch=x64; xberg_suffix=darwin-x64 ;;
  osx-arm64) node_os=darwin; node_arch=arm64; xberg_suffix=darwin-arm64 ;;
  *) echo "unsupported platform ${target_platform}"; exit 1 ;;
esac

# Remove prebuilt binaries that nothing loads at run time: the native TypeScript
# compiler (a peer dependency of tRPC, for its types only) and the WebAssembly
# builds of the tree-sitter grammars.
rm -rf "${modules}/typescript" "${modules}/@typescript"
rm -f "${modules}/.bin/tsc" "${modules}/.bin/tsserver"
rm -f "${modules}"/tree-sitter-*/*.wasm
# Test fixtures with a non-ASCII file name, which break conda-forge's tools on Windows.
rm -r "${modules}/@fastify/send/test"

# --- Node addons built with node-gyp ---
# Node 24 headers need C++20, but tree-sitter asks for C++17.
sed -i.bak -e 's/c++17/c++20/' -e 's/"10\.9"/"11.0"/' "${modules}/tree-sitter/binding.gyp"
# libc++ dropped std::char_traits for types that are not characters.
sed -i.bak 's/basic_string<TSSymbol>/basic_string<char16_t>/' "${modules}/tree-sitter/src/node.cc"
rm "${modules}"/tree-sitter/{binding.gyp,src/node.cc}.bak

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
vec_name="sqlite-vec-${node_os}-${node_arch}"
mkdir "${modules}/${vec_name}"
ln -s "../../../../../sqlite-vec/vec0${SHLIB_EXT}" "${modules}/${vec_name}/vec0${SHLIB_EXT}"
test -e "${modules}/${vec_name}/vec0${SHLIB_EXT}"
echo "{\"name\":\"${vec_name}\",\"version\":\"0.0.0\"}" > "${modules}/${vec_name}/package.json"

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
if [[ "${node_os}" == darwin ]]; then
  # Node-API symbols are resolved when node loads the addon.
  export RUSTFLAGS="${CARGO_BUILD_RUSTFLAGS:-} -C link-arg=-Wl,-undefined,dynamic_lookup"
fi
cargo auditable build --release --locked --package xberg-node
install -m 755 "target/${CARGO_BUILD_TARGET:-.}/release/libxberg_node${SHLIB_EXT}" \
  "${modules}/@xberg-io/xberg/xberg-node.${xberg_suffix}.node"
pushd crates/xberg-node
cargo-bundle-licenses --format yaml --output "${SRC_DIR}/xberg/THIRDPARTY.yml"
popd
tar -xzOf crates/xberg-libwpd/vendor/libwpd-0.10.3.tar.gz libwpd-0.10.3/COPYING.MPL > COPYING.MPL
popd

# --- Licenses of the bundled JavaScript packages ---
export pnpm_config_pm_on_fail=ignore
pnpm install --prod --ignore-scripts --no-frozen-lockfile
pnpm licenses list --prod --json | pnpm-licenses generate-disclaimer --prod --json-input \
  --output-file="${SRC_DIR}/third-party-licenses.txt"
