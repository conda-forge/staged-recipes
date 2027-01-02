// Recipe test for a <module>-install command, on unix and Windows. It reads no network. Run with
//   node test_install.mjs <command> <where its skills come from, or the end of that path>
import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { mkdtempSync, readdirSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

const [command, source] = process.argv.slice(2)
// The command is a script on unix and a .bat on Windows; a shell finds either.
function run(...words) {
  const child = spawnSync([command, ...words].join(' '), { shell: true, encoding: 'utf8' })
  return { status: child.status, stdout: child.stdout.trim().replaceAll('\\', '/'), text: `${child.stdout}${child.stderr}` }
}

const plan = run('--dry-run', '-t', 'claude-code,universal')
assert.equal(plan.status, 0, plan.text)
const [, skills] = /^bmad-method install -m (.+) -y -t claude-code,universal$/.exec(plan.stdout) ?? []
assert.ok(skills?.endsWith(source), plan.text)
assert.ok(run('--help').stdout.includes(source))

for (const flag of ['-m method', '-ym method', '--modules=method']) {
  const refused = run('--dry-run', flag)
  assert.equal(refused.status, 1, refused.text)
  assert.match(refused.text, /alone/)
}

// An unknown flag makes bmad-method stop at argument parsing: its exit status comes back.
const project = mkdtempSync(join(tmpdir(), 'module-'))
const stopped = run('-d', `"${project}"`, '--no-such-flag')
assert.notEqual(stopped.status, 0)
assert.match(stopped.text, /--no-such-flag/)
assert.deepEqual(readdirSync(project), [])
console.log(`${command} installs ${source}, and that alone`)
