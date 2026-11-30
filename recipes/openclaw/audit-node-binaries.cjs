const fs = require('node:fs');
const path = require('node:path');

const root = process.argv[2];
const platform = process.platform;
const arch = process.arch;
const platformArch = `${platform}-${arch}`;
const expected = [
  /^@openclaw\/fs-safe-[^/]+\/fs-safe-native\.node$/,
  /^@openclaw\/proc-safe-[^/]+\/proc-safe-native\.node$/,
  /^@resvg\/resvg-js-[^/]+\/resvgjs\.[^/]+\.node$/,
  /^@trycua\/cua-driver-[^/]+\/cua_driver_node_runtime\.node$/,
  /^@ubjs\/node-[^/]+\/uniffi-runtime-napi\.[^/]+\.node$/,
];
const piName = platform === 'linux' ? 'linux-platform-x11.node' : `${platform}-platform.node`;
const allowedExact = new Set([
  `@earendil-works/pi-tui/native/${platform}/prebuilds/${platformArch}/${piName}`,
  ...((platform === 'win32' ? ['conpty.node', 'conpty_console_list.node'] : ['pty.node'])
    .map(name => `@lydell/node-pty-${platformArch}/prebuilds/${platformArch}/${name}`)),
]);

const files = [];
function visit(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) visit(full);
    else if (entry.isFile() && entry.name.endsWith('.node')) files.push(path.relative(root, full).split(path.sep).join('/'));
  }
}
// Scan the whole installed package, not just its dependency directory.
visit(path.dirname(root));
for (const regex of expected) {
  const matches = files.filter(file => regex.test(file));
  if (matches.length !== 1) throw new Error(`Expected one native binary matching ${regex}, found ${matches.length}`);
  allowedExact.add(matches[0]);
}
for (const file of allowedExact) {
  if (!files.includes(file)) throw new Error(`Expected source-built native binary missing: ${file}`);
}
const unexpected = files.filter(file => !allowedExact.has(file));
if (unexpected.length) throw new Error(`Unaudited native binaries:\n${unexpected.join('\n')}`);
console.log(`Audited ${files.length} source-built Node native binaries`);
