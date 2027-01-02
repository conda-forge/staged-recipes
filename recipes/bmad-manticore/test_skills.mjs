// Recipe test: install the skills for Claude Code and for the shared .agents folder in an
// empty project, then start them the way a coding agent does. The same file serves each
// recipe that installs skills, on unix and Windows. Run with
//   node test_skills.mjs <install command and its own flags>
// It reads the network. The module's skills are at a fixed release or commit; BMad's core
// tools, which bmad-method adds to each install, are the newest unless the command pins them.
// EXPECTED_SKILLS says what the command must bring: "mc-:15" is at least 15 skills whose name
// starts with mc-. With SKILLS_PROJECT set and no command, it tests the skills that project
// holds. With SKILL_SCRIPT set, it also asks that script of a skill for its help.
import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { existsSync, mkdtempSync, readdirSync, readFileSync, realpathSync, statSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

// {prefix} in a flag stands for the environment's folder, which each shell spells its own way.
const command = process.argv.slice(2).map((word) => word.replace('{prefix}', process.env.CONDA_PREFIX))
const project = realpathSync(process.env.SKILLS_PROJECT ?? mkdtempSync(join(tmpdir(), 'skills-')))
const quote = (word) => (/^[\w@%+=:,./#-]+$/.test(word) ? word : `"${word}"`)
// The conda commands are shell scripts on unix and .bat files on Windows; a shell finds either.
function run(...words) {
  const child = spawnSync(words.map(quote).join(' '), { shell: true, encoding: 'utf8', cwd: project })
  return { ok: child.status === 0, stdout: child.stdout, text: `$ ${words.join(' ')}\nexit ${child.status}\n${child.stdout}${child.stderr}` }
}
function must(...words) {
  const result = run(...words)
  assert.ok(result.ok, result.text)
  return result.stdout
}

if (command.length > 0) {
  must('git', 'init', '--quiet')
  const install = [...command, '-t', 'claude-code,universal', '--no-telemetry']
  let result
  for (let attempt = 1; attempt <= 3; attempt += 1) {
    result = run(...install)
    if (result.ok) break
    console.log(`attempt ${attempt} failed`)
  }
  assert.ok(result.ok, result.text)
}

// Each skill is whole in both folders. .claude/skills holds links or copies, as the system allows.
const names = Object.keys(JSON.parse(readFileSync(join(project, 'skills-lock.json'), 'utf8')).skills)
assert.ok(names.includes('bmad'), names.join(' '))
const expected = (process.env.EXPECTED_SKILLS ?? '').split(' ').filter(Boolean).map((word) => word.split(':'))
assert.ok(expected.length > 0, 'EXPECTED_SKILLS names no skill')
for (const [start, least] of expected) {
  const found = names.filter((name) => name.startsWith(start)).length
  assert.ok(Number(least) > 0 && found >= Number(least), `${found} skills start with ${start}, not ${least}: ${names.join(' ')}`)
}
const folders = ['.agents', '.claude'].map((folder) => join(project, folder, 'skills'))
const read = (folder, name) => readFileSync(join(folder, name, 'SKILL.md'), 'utf8')
// Each file of a folder with its content, through links. uv and Python leave a cache behind.
function content(folder, at = '') {
  return readdirSync(join(folder, at)).filter((name) => name !== '__pycache__').flatMap((name) => {
    const path = at ? `${at}/${name}` : name
    return statSync(join(folder, path)).isDirectory() ? content(folder, path) : [[path, readFileSync(join(folder, path), 'base64')]]
  })
}
for (const name of names) {
  assert.match(read(folders[0], name), new RegExp(`^name: ['"]?${name}['"]?\\r?$`, 'm'), name)
  const [universal, claude] = folders.map((folder) => new Map(content(join(folder, name))))
  assert.deepEqual([...claude.keys()].sort(), [...universal.keys()].sort(), name)
  for (const [path, bytes] of universal) assert.ok(claude.get(path) === bytes, `${name}/${path} differs in the two folders`)
}
console.log(`${names.length} skills installed for Claude Code and .agents`)

// `bmad setup`, with the default answer to each question.
const [universal, claude] = folders
const setup = ['uv', 'run', '--no-project', join(claude, 'bmad', 'scripts', 'setup.py'), '--project-root', project]
setup.push('--skill', join(claude, 'bmad'), '--root', claude)
const listed = JSON.parse(must(...setup, '--list-config-questions'))
const answers = {}
for (const { module, key, default: value } of listed.questions ?? listed) (answers[module] ??= {})[key] = String(value ?? '')
const tables = Object.entries(answers).map(
  ([module, keys]) => `[modules."${module}"]\n${Object.entries(keys).map(([key, value]) => `${key} = ${JSON.stringify(value)}\n`).join('')}`,
)
writeFileSync(join(project, 'answers.toml'), tables.join('\n'))
must(...setup, '--module-answers', 'answers.toml')
assert.ok(existsSync(join(project, '_bmad', 'config.toml')))

// The first step of a skill is a script of _bmad/scripts that its SKILL.md names. Run it from both folders.
// Skill Forge names the customization script by a variable, {resolveCustomizationHelper}.
const scripts = join(project, '_bmad', 'scripts')
function start(folder, name) {
  const text = read(folder, name)
  const skill = ['--project-root', project, '--skill', join(folder, name)]
  if (text.includes('scripts/render_skill.py')) {
    const shown = must('uv', 'run', join(scripts, 'render_skill.py'), ...skill)
    assert.ok(shown.trim() && !/^HALT/m.test(shown), `${name}: ${shown}`)
  } else if (/resolve_?customization/i.test(text) && existsSync(join(folder, name, 'customize.toml'))) {
    JSON.parse(must('uv', 'run', join(scripts, 'resolve_customization.py'), ...skill))
  } else if (text.includes('scripts/resolve_config.py')) {
    JSON.parse(must('uv', 'run', join(scripts, 'resolve_config.py'), '--project-root', project, '--key', 'core'))
  } else return false
  return true
}
const started = names.filter((name) => [universal, claude].map((folder) => start(folder, name)).every(Boolean))
const silent = names.filter((name) => !started.includes(name))
console.log(`${started.length} skills start, from both folders. No start script: ${silent.join(' ') || 'none'}`)
// SKILL_SCRIPT stands for the start of a module whose one skill names none.
for (const [first] of process.env.SKILL_SCRIPT ? [] : expected) assert.ok(started.some((name) => name.startsWith(first)), `no ${first} skill starts`)

// Skill Forge checks its own setup with a script that setup copied.
const preflight = join(project, '_bmad', 'skf', 'scripts', 'skf-preflight.py')
if (names.includes('skf-forger')) assert.equal(JSON.parse(must('uv', 'run', preflight, '--project-root', project, '--config-only')).status, 'ok')

if (process.env.SKILL_SCRIPT) {
  for (const folder of [universal, claude]) assert.match(must('uv', 'run', join(folder, ...process.env.SKILL_SCRIPT.split('/')), '--help'), /usage:/i)
  console.log(`${process.env.SKILL_SCRIPT} runs, from both folders`)
}

must('bmad-method', 'status', '-d', project)
console.log('bmad setup and bmad-method status pass')
