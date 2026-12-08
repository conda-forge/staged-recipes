#!/bin/bash
set -euxo pipefail

# Never download prebuilt Electron/Chromium binaries.
export ELECTRON_SKIP_BINARY_DOWNLOAD=1
# webpack 4 uses md4 hashes, which need the OpenSSL legacy provider.
export NODE_OPTIONS=--openssl-legacy-provider

# The node linker is set in pnpm-workspace.yaml because pnpm ignores
# --config.node-linker on the command line.
set_node_linker() {
  printf 'strictDepBuilds: false\nnodeLinker: %s\n' "$1" > pnpm-workspace.yaml
}

set_node_linker isolated
pnpm import

# Collect licenses of the runtime dependencies bundled by webpack.
# cpu-features is removed before the build (see below), so it is not shipped.
pnpm install --ignore-scripts --frozen-lockfile
pnpm-licenses generate-disclaimer --prod --filter='["cpu-features"]' \
  --output-file=third-party-licenses.txt
rm -rf node_modules

# The source imports some transitive dependencies directly, so build with an
# npm-style hoisted node_modules layout. No install scripts are run, so no
# native modules are compiled and no Electron binary is fetched.
set_node_linker hoisted
pnpm install --ignore-scripts --frozen-lockfile
# Optional native dependency of ssh2; ssh2 falls back to pure JS without it.
rm -rf node_modules/cpu-features
pnpm run build

APP_DIR="${PREFIX}/share/${PKG_NAME}"
mkdir -p "${APP_DIR}/node_modules"
cp -R dist/. "${APP_DIR}/"
for f in electron-main.js font-manager.js win-state.js package.json; do
  cp "pack/electron/${f}" "${APP_DIR}/${f}"
done
cp -R pack/electron/icons "${APP_DIR}/icons"

# font-list is required by the Electron main process at runtime.
cp -R node_modules/font-list "${APP_DIR}/node_modules/font-list"
# Drop the prebuilt macOS helper binary shipped in the npm tarball (and its
# source/demo). Without it, only the font picker list in Settings is empty
# on macOS.
rm -f "${APP_DIR}/node_modules/font-list/libs/darwin/fontlist" \
      "${APP_DIR}/node_modules/font-list/libs/darwin/fontlist.m" \
      "${APP_DIR}/node_modules/font-list/demo.js"
{
  printf '\n-----\n\nThe following software may be included in this product: font-list.\n\n'
  cat node_modules/font-list/LICENSE
} >> third-party-licenses.txt

# Launchers that run the app with conda-forge's electron. Electron is located
# relative to the launcher so that the environment need not be activated:
# bin/electron on unix, Library/lib/electron/electron.exe on Windows.
mkdir -p "${PREFIX}/bin"
cat > "${PREFIX}/bin/${PKG_NAME}" <<SH
#!/bin/sh
HERE="\$(cd "\$(dirname "\$0")" && pwd)"
exec "\${HERE}/electron" "\${HERE}/../share/${PKG_NAME}" "\$@"
SH
chmod +x "${PREFIX}/bin/${PKG_NAME}"
printf '@echo off\r\n"%%~dp0..\\Library\\lib\\electron\\electron.exe" "%%~dp0..\\share\\%s" %%*\r\n' "${PKG_NAME}" \
  > "${PREFIX}/bin/${PKG_NAME}.bat"
