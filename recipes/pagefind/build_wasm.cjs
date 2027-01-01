// Cross-platform equivalent of pagefind_web/local_build.sh (release mode), run from
// pagefind_web. Upstream builds with nightly-only flags (build-std,
// panic=immediate-abort) for size; this uses the stable toolchain and the
// already-installed wasm-bindgen instead.
const { spawnSync } = require("child_process");
const fs = require("fs");
const path = require("path");
const zlib = require("zlib");

const version = process.env.GIT_VERSION;
if (!version) {
  console.error("Script expected a GIT_VERSION environment variable");
  process.exit(1);
}

const vendorDir = path.resolve("..", "pagefind", "vendor");
const wasmDir = path.join(vendorDir, "wasm");
fs.rmSync(wasmDir, { recursive: true, force: true });
fs.mkdirSync(wasmDir, { recursive: true });

// conda's rust activation targets the host; the wasm crate must not inherit that
const env = {};
for (const [key, value] of Object.entries(process.env)) {
  if (!["CARGO_BUILD_TARGET", "CARGO_BUILD_RUSTFLAGS"].includes(key.toUpperCase())) {
    env[key] = value;
  }
}

const run = (command, args) => {
  const result = spawnSync(command, args, { stdio: "inherit", env });
  if (result.status !== 0) {
    console.error(`Command failed: ${command} ${args.join(" ")}`);
    process.exit(1);
  }
};

const build = (features) => {
  const args = [
    "build",
    "--mode",
    "no-install",
    "--release",
    "-t",
    "no-modules",
    "--manifest-path",
    "./Cargo.toml",
  ];
  if (features) args.push("--features", features);
  run("wasm-pack", args);
};

// The frontend reads a magic word prepended to the decompressed wasm
const installWasm = (name) => {
  const wasm = fs.readFileSync(path.join("pkg", "pagefind_web_bg.wasm"));
  const contents = Buffer.concat([Buffer.from("pagefind_dcd"), wasm]);
  fs.writeFileSync(
    path.join(wasmDir, `pagefind_web_bg.${name}.${version}.wasm.gz`),
    zlib.gzipSync(contents, { level: 9 }),
  );
};

console.log("==> Building generic WASM");
build();
run(process.execPath, ["build.js"]);
fs.renameSync(
  path.join("pkg", "pagefind_web.js"),
  path.join(vendorDir, `pagefind_web.${version}.js`),
);
installWasm("unknown");

// Language-specific builds, taken from the crate's stemmer features
const languages = fs
  .readFileSync("Cargo.toml", "utf-8")
  .split(/\r?\n/)
  .filter((line) => line.includes("pagefind_stem/"))
  .map((line) => line.slice(0, 2));

languages.forEach((lang, i) => {
  console.log(`==> Building language ${i + 1}/${languages.length}: ${lang}`);
  build(lang);
  installWasm(lang);
});
