const fs = require('node:fs');
const path = require('node:path');

const [packageDir, binary] = process.argv.slice(2);
const binDir = path.join(packageDir, 'bin');
const windows = process.platform === 'win32';
const binaryName = windows ? 'esbuild.exe' : 'esbuild';
fs.copyFileSync(binary, path.join(binDir, binaryName));
if (windows) {
  fs.writeFileSync(path.join(binDir, 'esbuild'), "#!/usr/bin/env node\nrequire('node:child_process').execFileSync(require('node:path').join(__dirname, 'esbuild.exe'), process.argv.slice(2), {stdio: 'inherit'});\n");
} else {
  fs.chmodSync(path.join(binDir, binaryName), 0o755);
}

const mainPath = path.join(packageDir, 'lib', 'main.js');
const main = fs.readFileSync(mainPath, 'utf8');
const firstLine = /^var ESBUILD_BINARY_PATH = .*;\r?\n/;
if (!firstLine.test(main)) throw new Error('esbuild binary override not found');
fs.writeFileSync(mainPath, main.replace(firstLine, `var ESBUILD_BINARY_PATH = require('node:path').join(__dirname, '../bin/${binaryName}');\n`));
