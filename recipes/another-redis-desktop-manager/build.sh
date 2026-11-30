#!/usr/bin/env bash
set -euxo pipefail

# Never download prebuilt Electron/Chromium binaries.
export ELECTRON_SKIP_BINARY_DOWNLOAD=1
# webpack 4 uses md4 hashes, which need the OpenSSL legacy provider.
export NODE_OPTIONS=--openssl-legacy-provider

# The node linker is set in pnpm-workspace.yaml because pnpm ignores
# --config.node-linker on the command line.
printf 'strictDepBuilds: false\nnodeLinker: isolated\n' > pnpm-workspace.yaml
pnpm import

# Collect licenses of the runtime dependencies bundled by webpack.
pnpm install --ignore-scripts --frozen-lockfile
pnpm-licenses generate-disclaimer --prod --output-file=third-party-licenses.txt
rm -rf node_modules

# The source imports some transitive dependencies directly, so build with an
# npm-style hoisted node_modules layout. No install scripts are run, so no
# native modules are compiled and no Electron binary is fetched.
printf 'strictDepBuilds: false\nnodeLinker: hoisted\n' > pnpm-workspace.yaml
pnpm install --ignore-scripts --frozen-lockfile
# Optional native dependency of ssh2; ssh2 falls back to pure JS without it.
rm -rf node_modules/cpu-features
pnpm run build

APPDIR="${PREFIX}/share/${PKG_NAME}"
mkdir -p "${APPDIR}/node_modules"
cp -r dist/. "${APPDIR}/"
cp pack/electron/electron-main.js pack/electron/font-manager.js \
   pack/electron/win-state.js pack/electron/package.json "${APPDIR}/"
cp -r pack/electron/icons "${APPDIR}/"
# font-list is required by the Electron main process at runtime.
cp -r node_modules/font-list "${APPDIR}/node_modules/"
# Drop the prebuilt macOS helper binary shipped in the npm tarball (and its
# source/demo). Without it, only the font picker list in Settings is empty
# on macOS.
rm -f "${APPDIR}/node_modules/font-list/libs/darwin/fontlist" \
      "${APPDIR}/node_modules/font-list/libs/darwin/fontlist.m" \
      "${APPDIR}/node_modules/font-list/demo.js"
{
  echo
  echo "-----"
  echo
  echo "The following software may be included in this product: font-list."
  echo
  cat node_modules/font-list/LICENSE
} >> third-party-licenses.txt

mkdir -p "${PREFIX}/bin" "${PREFIX}/Scripts"
cat > "${PREFIX}/bin/${PKG_NAME}" <<'EOF'
#!/bin/sh
HERE="$(cd "$(dirname "$0")" && pwd)"
exec electron "${HERE}/../share/another-redis-desktop-manager" "$@"
EOF
chmod +x "${PREFIX}/bin/${PKG_NAME}"

cat > "${PREFIX}/Scripts/${PKG_NAME}.bat" <<'EOF'
@echo off
call electron "%~dp0..\share\another-redis-desktop-manager" %*
EOF
