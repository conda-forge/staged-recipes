const fs = require('node:fs');

// Collect the notices without relying on Unix find, cat or sh on Windows.
const files = fs.globSync('node_modules/**/*', { withFileTypes: true })
  .filter(entry => entry.isFile() && /^(license|notice|copying)/i.test(entry.name))
  .map(entry => `${entry.parentPath}/${entry.name}`).sort();
if (!files.length) throw new Error('No frontend licenses found');
fs.writeFileSync('frontend-licenses.txt', files.map(file =>
  `\n${file}\n${fs.readFileSync(file, 'utf8')}`).join('\n'));

const [notices] = fs.globSync('registry/src/*/transcribe-cpp-sys-0.6.0/THIRD-PARTY-LICENSES.md',
  { cwd: process.env.CARGO_HOME });
fs.copyFileSync(`${process.env.CARGO_HOME}/${notices}`, 'transcribe-licenses.md');
