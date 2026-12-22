set -euxo pipefail

# env from recipe.yaml: PREFIX_SUBDIR (empty on unix), IS_UNIX, GHC_VERSION
PREFIX_SUBDIR="${PREFIX_SUBDIR:-}"
ROOT="${PREFIX}${PREFIX_SUBDIR}/lib/ghc-${GHC_VERSION}/haskell-db"
DB="${ROOT}/splitmix"

# own package db next to the files; no global ghc db, no post-link
mkdir -p "${ROOT}"
[[ -f "${DB}/package.cache" ]] || ghc-pkg init "${DB}"

# producer uses Setup only
if [[ ! -f Setup.hs && ! -f Setup.lhs ]]; then
  printf 'import Distribution.Simple\nmain = defaultMain\n' > Setup.hs
fi
SETUP=Setup.hs
[[ -f "${SETUP}" ]] || SETUP=Setup.lhs

if [[ "${IS_UNIX}" == "1" ]]; then
  LINKING=(--enable-shared --enable-library-vanilla)
else
  # non-unix: static only
  LINKING=(--disable-shared)
fi

runghc "${SETUP}" configure \
  --prefix="${PREFIX}${PREFIX_SUBDIR}" \
  --libdir="${ROOT}/lib" \
  --package-db="${DB}" \
  --with-compiler="$(command -v ghc)" \
  "${LINKING[@]}" \
  --disable-tests --disable-benchmarks --disable-profiling

runghc "${SETUP}" build -j"${CPU_COUNT:-1}"
runghc "${SETUP}" copy
runghc "${SETUP}" register --gen-pkg-config=splitmix.conf

# conf may be a file or a directory of files depending on Cabal version
CONF=splitmix.conf
[[ -d "${CONF}" ]] && CONF="${CONF}/$(ls "${CONF}" | head -n1)"

# make every absolute path ${pkgroot}-relative; pkgroot is the dir containing the db dir
esc() { printf '%s' "$1" | sed 's/[][\.*^$|/]/\\&/g'; }
variants=("${ROOT}")
if command -v cygpath >/dev/null 2>&1; then
  fwd="$(cygpath -m "${ROOT}")"
  back="$(cygpath -w "${ROOT}")"
  variants+=("${fwd}" "${back}" "${back//\\/\\\\}")
fi
for v in "${variants[@]}"; do
  sed -i "s|$(esc "${v}")|\${pkgroot}|g" "${CONF}"
done

# no build paths may leak into the conf
for p in "${SRC_DIR}" "${BUILD_PREFIX}"; do
  if grep -qF -e "${p}" "${CONF}"; then
    echo "build path ${p} left in ${CONF}" >&2
    cat "${CONF}" >&2
    exit 1
  fi
done

ghc-pkg register --package-db="${DB}" "${CONF}"
ghc-pkg recache --package-db="${DB}"
ghc-pkg --package-db="${DB}" list
