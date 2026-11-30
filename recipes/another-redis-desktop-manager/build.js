// Cross-platform build script, run with rattler-build's nodejs interpreter.
const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const env = {
  ...process.env,
  // Never download prebuilt Electron/Chromium binaries.
  ELECTRON_SKIP_BINARY_DOWNLOAD: '1',
  // webpack 4 uses md4 hashes, which need the OpenSSL legacy provider.
  NODE_OPTIONS: '--openssl-legacy-provider',
};

function run(cmd) {
  console.log(`+ ${cmd}`);
  execSync(cmd, { stdio: 'inherit', env });
}

function rm(p) {
  fs.rmSync(p, { recursive: true, force: true });
}

// The node linker is set in pnpm-workspace.yaml because pnpm ignores
// --config.node-linker on the command line.
function setNodeLinker(linker) {
  fs.writeFileSync('pnpm-workspace.yaml',
    `strictDepBuilds: false\nnodeLinker: ${linker}\n`);
}

setNodeLinker('isolated');
run('pnpm import');

// Collect licenses of the runtime dependencies bundled by webpack.
run('pnpm install --ignore-scripts --frozen-lockfile');
run('pnpm-licenses generate-disclaimer --prod --output-file=third-party-licenses.txt');
rm('node_modules');

// The source imports some transitive dependencies directly, so build with an
// npm-style hoisted node_modules layout. No install scripts are run, so no
// native modules are compiled and no Electron binary is fetched.
setNodeLinker('hoisted');
run('pnpm install --ignore-scripts --frozen-lockfile');
// Optional native dependency of ssh2; ssh2 falls back to pure JS without it.
rm(path.join('node_modules', 'cpu-features'));
run('pnpm run build');

const pkgName = process.env.PKG_NAME;
const prefix = process.env.PREFIX;
const appDir = path.join(prefix, 'share', pkgName);
fs.mkdirSync(path.join(appDir, 'node_modules'), { recursive: true });
fs.cpSync('dist', appDir, { recursive: true });
for (const f of ['electron-main.js', 'font-manager.js', 'win-state.js', 'package.json']) {
  fs.copyFileSync(path.join('pack', 'electron', f), path.join(appDir, f));
}
fs.cpSync(path.join('pack', 'electron', 'icons'), path.join(appDir, 'icons'), { recursive: true });

// font-list is required by the Electron main process at runtime.
const fontList = path.join(appDir, 'node_modules', 'font-list');
fs.cpSync(path.join('node_modules', 'font-list'), fontList, { recursive: true });
// Drop the prebuilt macOS helper binary shipped in the npm tarball (and its
// source/demo). Without it, only the font picker list in Settings is empty
// on macOS.
for (const f of [['libs', 'darwin', 'fontlist'], ['libs', 'darwin', 'fontlist.m'], ['demo.js']]) {
  rm(path.join(fontList, ...f));
}
fs.appendFileSync('third-party-licenses.txt',
  '\n-----\n\nThe following software may be included in this product: font-list.\n\n'
  + fs.readFileSync(path.join('node_modules', 'font-list', 'LICENSE'), 'utf8'));

// Launchers that run the app with conda-forge's electron.
const binDir = path.join(prefix, 'bin');
const scriptsDir = path.join(prefix, 'Scripts');
fs.mkdirSync(binDir, { recursive: true });
fs.mkdirSync(scriptsDir, { recursive: true });
const sh = path.join(binDir, pkgName);
fs.writeFileSync(sh, [
  '#!/bin/sh',
  'HERE="$(cd "$(dirname "$0")" && pwd)"',
  `exec electron "\${HERE}/../share/${pkgName}" "$@"`,
  '',
].join('\n'));
fs.chmodSync(sh, 0o755);
fs.writeFileSync(path.join(scriptsDir, `${pkgName}.bat`), [
  '@echo off',
  `call electron "%~dp0..\\share\\${pkgName}" %*`,
  '',
].join('\r\n'));
