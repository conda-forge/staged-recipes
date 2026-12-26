set -euxo pipefail
# rattler-build drops empty env values; default them so set -u holds on unix
PREFIX_SUBDIR="${PREFIX_SUBDIR:-}"
IS_UNIX="${IS_UNIX:-}"
GHC_EXE_OPTS="${GHC_EXE_OPTS:-}"

# env from recipe.yaml: PREFIX_SUBDIR ("/Library" on non-unix, else empty), IS_UNIX (1/0), GHC_EXE_OPTS
PREFIX_ROOT="${PREFIX}${PREFIX_SUBDIR}"
DB="${PREFIX_ROOT}/lib/haskell/package.conf.d"

cp testing/Main.hs Main.hs

grep -q '\${pkgroot}' "${DB}"/th-compat-*.conf

# no package.cache is shipped; recache in place (test prefix is throwaway) so ${pkgroot} resolves to the installed dir
ghc-pkg recache --package-db="${DB}"
ghc-pkg --package-db="${DB}" check
ghc-pkg --package-db="${DB}" describe th-compat

# check_output: exact expected lines, computed by the splices at compile time
check_output() {
  grep -qx 'answer=42' "$1"
  grep -qx 'greeting=th-compat-ok' "$1"
  grep -qx 'bound=15' "$1"
  [[ "$(wc -l < "$1")" -eq 3 ]]
}

# the splices make ghc load th-compat into its interpreter at compile time
# shellcheck disable=SC2086
ghc ${GHC_EXE_OPTS} -package-db "${DB}" -package th-compat -package template-haskell Main.hs -o rt
./rt | tee rt.out
check_output rt.out

if [[ "${IS_UNIX}" == 1 ]]; then
  # -dynamic: ghc dlopens libHSth-compat-*.so for the splices, loud failure on loader errors (e.g. GLIBC_PRIVATE)
  ghc -dynamic -package-db "${DB}" -package th-compat -package template-haskell Main.hs -o rtdyn -outputdir dyn
  ./rtdyn | tee rtdyn.out
  check_output rtdyn.out
fi
