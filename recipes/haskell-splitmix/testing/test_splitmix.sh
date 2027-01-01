set -euxo pipefail
# rattler-build drops empty env values; default them so set -u holds on unix
PREFIX_SUBDIR="${PREFIX_SUBDIR:-}"
IS_UNIX="${IS_UNIX:-}"
IS_LINUX="${IS_LINUX:-}"
GHC_EXE_OPTS="${GHC_EXE_OPTS:-}"

# env from recipe.yaml: PREFIX_SUBDIR ("/Library" on non-unix, else empty), IS_UNIX (1/0), IS_LINUX (1/0), GHC_EXE_OPTS
PREFIX_ROOT="${PREFIX}${PREFIX_SUBDIR}"
DB="${PREFIX_ROOT}/lib/haskell/package.conf.d"

cp testing/Main.hs Main.hs

grep -q '\${pkgroot}' "${DB}"/splitmix-*.conf

# no package.cache is shipped; recache in place (test prefix is throwaway) so ${pkgroot} resolves to the installed dir
ghc-pkg recache --package-db="${DB}"
ghc-pkg --package-db="${DB}" check
ghc-pkg --package-db="${DB}" describe splitmix

# check_output: 3 deterministic words plus one OS-seeded word
check_output() {
  [[ "$(grep -c '^[0-9][0-9]*$' "$1")" -eq 3 ]]
  grep -q '^init: [0-9][0-9]*$' "$1"
  # the fixed-seed words must be reproducible between runs
  [[ "$(grep '^[0-9]' "$1")" == "$(./"$2" | grep '^[0-9]')" ]]
}

# shellcheck disable=SC2086
ghc ${GHC_EXE_OPTS} -package-db "${DB}" -package splitmix Main.hs -o rt
./rt | tee rt.out
check_output rt.out rt

if [[ "${IS_UNIX}" == 1 ]]; then
  ghc -dynamic -package-db "${DB}" -package splitmix Main.hs -o rtdyn -outputdir dyn
  ./rtdyn | tee rtdyn.out
  check_output rtdyn.out rtdyn
fi

# linux: the patch must leave no undefined getentropy (glibc 2.17 sysroot has none)
if [[ "${IS_LINUX}" == 1 ]]; then
  found=0
  while IFS= read -r a; do
    found=1
    if nm "${a}" 2>/dev/null | grep -E '^ *U getentropy'; then
      echo "undefined getentropy in ${a}" >&2
      exit 1
    fi
  done < <(find "${PREFIX_ROOT}/lib/haskell" -name 'libHSsplitmix-*.a' ! -name '*_p.a')
  [[ "${found}" == "1" ]]
fi
