// Install the skills of one BMad module into a project, with the installer of the bmad-method
// package: bmad-method install -m <its skills> -y [flags]. module.json says which module.
import { spawnSync } from 'node:child_process'
import { existsSync, readFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))
const { command: name, title, version, source } = JSON.parse(readFileSync(join(here, 'module.json'), 'utf8'))
const skills = source || join(here, 'skills')
const cli = join(here, '..', '..', 'lib', 'node_modules', 'bmad-method', 'bin', 'bmad-method.js')

function fail(message) {
  console.error(`${name}: ${message}`)
  process.exit(1)
}

const args = process.argv.slice(2)
if (args.includes('--help') || args.includes('-h')) {
  console.log(`${name} [--dry-run] [bmad-method install flags]

Installs the ${title} skills, version ${version}, into a project. Runs:
  bmad-method install -m ${skills} -y [flags]
${source ? '\nThis package does not hold the skills: it fetches them from GitHub, at that commit.\n' : ''}
Flags
      --dry-run    Print that command and exit without running it
  -h, --help       Show this help
Every other flag goes to bmad-method install as given, e.g. -t <agent ids>,
-d <path>, --no-telemetry.

Updating the package and running this again updates the skills.`)
  process.exit(0)
}
if (!existsSync(cli)) fail('the bmad-method package is not in this environment')
// -y, -h and -v take no value, so -m can follow one of them, as in -ym.
if (args.some((arg) => /^(-[yhv]*m|--modules(=|$))/.test(arg))) {
  fail(`it installs ${title} alone; for other modules, run bmad-method install`)
}

const command = ['install', '-m', skills, '-y', ...args.filter((arg) => arg !== '--dry-run')]
if (args.includes('--dry-run')) {
  console.log(['bmad-method', ...command].join(' '))
  process.exit(0)
}

const child = spawnSync(process.execPath, [cli, ...command], { stdio: 'inherit' })
if (child.error) fail(`cannot run ${cli}: ${child.error.message}`)
if (child.status === 0) console.log('Next, ask your coding agent to run `bmad setup`.')
process.exit(child.status ?? 1)
