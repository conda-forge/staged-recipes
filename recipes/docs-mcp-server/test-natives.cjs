// Loads and uses every native addon that this package compiles or links.
const assert = require("node:assert");
const path = require("node:path");
const { createRequire } = require("node:module");
const req = createRequire(
  path.join(process.env.PREFIX, "lib/node_modules/@arabold/docs-mcp-server/package.json"),
);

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
});
