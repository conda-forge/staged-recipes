set -euxo pipefail

# env from recipe.yaml: PREFIX_SUBDIR (empty on unix), IS_UNIX, IS_LINUX, GHC_VERSION, PKG_VERSION
PREFIX_SUBDIR="${PREFIX_SUBDIR:-}"
ROOT="${PREFIX}${PREFIX_SUBDIR}/lib/ghc-${GHC_VERSION}/haskell-db"
DB="${ROOT}/splitmix"

ghc-pkg --package-db="${DB}" list | grep -q "splitmix-${PKG_VERSION}"

# check_output: 3 deterministic words plus one OS-seeded word
check_output() {
  [[ "$(grep -c '^[0-9][0-9]*$' "$1")" -eq 3 ]]
  grep -q '^init: [0-9][0-9]*$' "$1"
  # the fixed-seed words must be reproducible between runs
  [[ "$(grep '^[0-9]' "$1")" == "$(./"$2" | grep '^[0-9]')" ]]
}

# static link
mkdir -p build-static
ghc -package-db "${DB}" -package splitmix -outputdir build-static \
  testing/Main.hs -o main-static
./main-static | tee static.out
check_output static.out main-static

# unix: dynamic link loads libHSsplitmix*.so/.dylib at runtime
if [[ "${IS_UNIX}" == "1" ]]; then
  mkdir -p build-dynamic
  ghc -dynamic -package-db "${DB}" -package splitmix -outputdir build-dynamic \
    testing/Main.hs -o main-dynamic
  ./main-dynamic | tee dynamic.out
  check_output dynamic.out main-dynamic
fi

# linux: the patch must leave no undefined getentropy (glibc 2.17 sysroot has none)
if [[ "${IS_LINUX}" == "1" ]]; then
  found=0
  while IFS= read -r a; do
    found=1
    if nm "${a}" 2>/dev/null | grep -E '^ *U getentropy'; then
      echo "undefined getentropy in ${a}" >&2
      exit 1
    fi
  done < <(find "${ROOT}/lib" -name 'libHSsplitmix-*.a' ! -name '*_p.a')
  [[ "${found}" == "1" ]]
fi
