const { execFileSync } = require("child_process");
const fs = require("fs");
const os = require("os");
const path = require("path");

const exe = (name) => (process.platform === "win32" ? `${name}.exe` : name);

const site = path.join(fs.mkdtempSync(path.join(os.tmpdir(), "pagefind-")), "site");
fs.mkdirSync(site);
fs.writeFileSync(
  path.join(site, "index.html"),
  "<html><body><main><h1>Hello</h1><p>Searchable elephants</p></main></body></html>",
);

const expected = [
  "pagefind.js",
  "pagefind-entry.json",
  "pagefind-worker.js",
  "pagefind-highlight.js",
  "pagefind-ui.js",
  "pagefind-ui.css",
  "pagefind-modular-ui.js",
  "pagefind-component-ui.js",
  "wasm.unknown.pagefind",
];

for (const name of ["pagefind", "pagefind_extended"]) {
  execFileSync(exe(name), ["--version"], { stdio: "inherit" });
  execFileSync(exe(name), ["--site", site], { stdio: "inherit" });
  for (const file of expected) {
    if (!fs.existsSync(path.join(site, "pagefind", file))) {
      throw new Error(`${name} did not produce ${file}`);
    }
  }
  fs.rmSync(path.join(site, "pagefind"), { recursive: true });
}
