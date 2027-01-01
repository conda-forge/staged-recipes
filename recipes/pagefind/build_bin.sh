#!/usr/bin/env bash
set -euxo pipefail

# Upstream stamps the release version into the crates and npm packages
export GIT_VERSION="${PKG_VERSION}"
node .backstage/version.cjs

(cd pagefind_web_js && npm ci && npm run build-coupled)

(cd pagefind_web && node "${RECIPE_DIR}/build_wasm.cjs")

(cd pagefind_ui/default && npm ci && npm run build)
(cd pagefind_ui/modular && npm ci && npm run build)
(cd pagefind_ui/component && npm ci && npm run build)
(cd pagefind_playground && npm ci && npm run build)

cd pagefind
cargo-bundle-licenses --format yaml --output ../THIRDPARTY.yml

mkdir -p "${PREFIX}/bin"

cargo build --release --locked
install -m 755 "$(find ../target -path '*/release/pagefind' -type f)" "${PREFIX}/bin/pagefind"

cargo build --release --locked --features extended
install -m 755 "$(find ../target -path '*/release/pagefind' -type f)" "${PREFIX}/bin/pagefind_extended"
