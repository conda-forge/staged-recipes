set -euxo pipefail
# rattler-build drops empty env values; default them so set -u holds
GHC_EXE_OPTS="${GHC_EXE_OPTS:-}"

# env from recipe.yaml: PKG_FULL_NAME, GHC_TRIPLE (target triple), IS_NATIVE (1/0), IS_UNIX (1/0)

# 1. env_vars.d must have been applied by the test env activation
for pair in "GHC=${GHC_TRIPLE}-ghc" "GHC_PKG=${GHC_TRIPLE}-ghc-pkg" "HSC2HS=${GHC_TRIPLE}-hsc2hs" "CONDA_GHC_COMPILER=1"; do
  var="${pair%%=*}"
  want="${pair#*=}"
  got="${!var:-}"
  if [[ "${got}" != "${want}" ]]; then
    echo "ERROR: ${var}='${got}', expected '${want}': etc/conda/env_vars.d/${PKG_FULL_NAME}.json was not applied" >&2
    exit 1
  fi
done

# 2. the json carries the same keys (no python in the test env: grep)
json="${CONDA_PREFIX:-${PREFIX}}/etc/conda/env_vars.d/${PKG_FULL_NAME}.json"
test -f "${json}"
grep -q "\"GHC\": \"${GHC_TRIPLE}-ghc\"" "${json}"
grep -q "\"GHC_PKG\": \"${GHC_TRIPLE}-ghc-pkg\"" "${json}"
grep -q "\"HSC2HS\": \"${GHC_TRIPLE}-hsc2hs\"" "${json}"
grep -q '"CONDA_GHC_COMPILER": "1"' "${json}"

# cross: target binaries cannot run here, json checks only
if [[ "${IS_NATIVE}" != 1 ]]; then
  exit 0
fi

# 3. native: the named tools work. non-unix triple-prefixed names are .bat shims,
# which MSYS bash cannot exec directly.
if [[ "${IS_UNIX}" == 1 ]]; then
  run() { "$@"; }
else
  run() { MSYS2_ARG_CONV_EXCL='*' cmd.exe /c "$@"; }
fi

run "${GHC}" --version
run "${GHC_PKG}" --version
cp testing/hello.hs hello.hs
run "${GHC}" ${GHC_EXE_OPTS} hello.hs -o hello
./hello | grep -q "hello from ghc activation"
