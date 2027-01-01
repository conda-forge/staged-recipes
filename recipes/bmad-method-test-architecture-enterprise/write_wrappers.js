// Write one launcher per package.json "bin" entry. npm's own launchers are
// symlinks on unix, which a noarch package can't ship.
const fs = require('fs');
const path = require('path');

const { PREFIX, PKG_NAME } = process.env;
const { bin } = JSON.parse(fs.readFileSync('package.json', 'utf8'));
const win = process.platform === 'win32';
const outDir = path.join(PREFIX, win ? 'Scripts' : 'bin');
fs.mkdirSync(outDir, { recursive: true });

for (const [name, target] of Object.entries(bin)) {
  if (!fs.existsSync(target)) throw new Error(`${name}: ${target} not found`);
  const script = `lib/node_modules/${PKG_NAME}/${target}`;
  if (win) {
    const body = `@node "%~dp0..\\${script.replaceAll('/', '\\')}" %*\r\n`;
    fs.writeFileSync(path.join(outDir, `${name}.bat`), body);
  } else {
    const body = [
      '#!/bin/bash',
      'here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"',
      `exec node "\${here}/../${script}" "$@"`,
      '',
    ].join('\n');
    fs.writeFileSync(path.join(outDir, name), body, { mode: 0o755 });
  }
}
