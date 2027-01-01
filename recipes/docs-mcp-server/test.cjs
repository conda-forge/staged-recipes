// Uses every native addon that this package compiles or links, then runs the
// command line end to end: index a local file and find it with full-text search.
const assert = require("node:assert");
const path = require("node:path");
const { execFileSync } = require("node:child_process");
const { createRequire } = require("node:module");
const { pathToFileURL } = require("node:url");
const pkg = path.join(
  process.env.PREFIX,
  process.platform === "win32" ? "" : "lib",
  "node_modules/@arabold/docs-mcp-server",
);
const req = createRequire(path.join(pkg, "package.json"));

const Database = req("better-sqlite3");
const db = new Database(":memory:");
req("sqlite-vec").load(db);
console.log("sqlite-vec", db.prepare("select vec_version() v").get().v);

const Parser = req("tree-sitter");
const samples = {
  go: [req("tree-sitter-go"), "package a"],
  java: [req("tree-sitter-java"), "class A {}"],
  javascript: [req("tree-sitter-javascript"), "let a = 1;"],
  python: [req("tree-sitter-python"), "a = 1"],
  typescript: [req("tree-sitter-typescript").typescript, "let a: number = 1;"],
  tsx: [req("tree-sitter-typescript").tsx, "const a = <b/>;"],
};
for (const [name, [language, code]] of Object.entries(samples)) {
  const parser = new Parser();
  parser.setLanguage(language);
  assert(!parser.parse(code).rootNode.hasError, name);
}

const { extract, ExtractInputKind, OutputFormat } = req("@xberg-io/xberg");
extract(
  {
    kind: ExtractInputKind.Bytes,
    bytes: Buffer.from("{\\rtf1\\ansi Hello zanzibar\\par}"),
    mimeType: "application/rtf",
  },
  { outputFormat: OutputFormat.Markdown },
).then((result) => {
  assert.match(result.results[0].content, /zanzibar/);
  console.log("all native addons work");

  const cli = (...args) =>
    execFileSync(
      process.execPath,
      [path.join(pkg, "dist/index.js"), ...args, "--store-path", path.resolve("store")],
      {
        encoding: "utf8",
        stdio: ["ignore", "pipe", "inherit"],
        env: {
          ...process.env,
          DOCS_MCP_TELEMETRY: "false",
          PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD: "1",
          // The server only reads local files below the configured roots.
          DOCS_MCP_SCRAPER_SECURITY_FILE_ACCESS_ALLOWED_ROOTS: JSON.stringify([process.cwd()]),
        },
      },
    );
  cli("scrape", "demo", pathToFileURL(path.resolve("sample.md")).href);
  assert.match(cli("search", "demo", "zanzibar"), /zanzibar/);
  console.log("indexing and search work");
});
