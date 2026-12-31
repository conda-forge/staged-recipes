set -euxo pipefail
# rattler-build drops empty env values; default them so set -u holds on unix
PREFIX_SUBDIR="${PREFIX_SUBDIR:-}"
IS_UNIX="${IS_UNIX:-}"
GHC_EXE_OPTS="${GHC_EXE_OPTS:-}"

# env from recipe.yaml: PREFIX_SUBDIR ("/Library" on non-unix, else empty), IS_UNIX (1/0), GHC_EXE_OPTS
PREFIX_ROOT="${PREFIX}${PREFIX_SUBDIR}"
DB="${PREFIX_ROOT}/lib/haskell/package.conf.d"

cp testing/Main.hs Main.hs

grep -q '\${pkgroot}' "${DB}"/base16-bytestring-*.conf

# no package.cache is shipped; recache in place (test prefix is throwaway) so ${pkgroot} resolves to the installed dir
ghc-pkg recache --package-db="${DB}"
ghc-pkg --package-db="${DB}" check
ghc-pkg --package-db="${DB}" describe base16-bytestring

# check_output: exact expected lines
check_output() {
  grep -qx 'base16-bytestring: import ok' "$1"
  [[ "$(wc -l < "$1")" -eq 1 ]]
}

# shellcheck disable=SC2086
ghc ${GHC_EXE_OPTS} -package-db "${DB}" -package base16-bytestring Main.hs -o rt
./rt | tee rt.out
check_output rt.out

if [[ "${IS_UNIX}" == 1 ]]; then
  ghc -dynamic -package-db "${DB}" -package base16-bytestring Main.hs -o rtdyn -outputdir dyn
  ./rtdyn | tee rtdyn.out
  check_output rtdyn.out
fi
