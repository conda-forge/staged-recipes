#!/bin/bash
set -euxo pipefail

# --no-bin-links: node_modules/.bin symlinks aren't portable in a noarch package.
npm ci --omit=dev --ignore-scripts --no-bin-links --no-fund --no-audit

INSTALL_DIR="${PREFIX}/lib/node_modules/${PKG_NAME}"
mkdir -p "${INSTALL_DIR}"

# Same content as package.json "files", plus the production dependencies.
cp -r skills cli .claude-plugin node_modules package.json README.md LICENSE "${INSTALL_DIR}/"
find "${INSTALL_DIR}/skills" \( -name .memlog.md -o -name .analysis \) -prune -exec rm -rf {} +

node "${RECIPE_DIR}/write_wrappers.js"

# Convert the npm lockfile so the licenses match the versions shipped above.
rm -rf node_modules
pnpm import
pnpm install --prod --ignore-scripts
pnpm-licenses generate-disclaimer --prod --output-file=third-party-licenses.txt
