set -euxo pipefail

if [[ "${target_platform}" == win-* ]]; then
  mkdir -p "${USERPROFILE}/AppData/Roaming" "${USERPROFILE}/AppData/Local"
  PREFIX_ROOT="${PREFIX}/Library"
  OSX_OPTS=""
  LINK_OPTS="--disable-shared --enable-library-vanilla"
  SETUP_OPTS="-fno-embed-manifest"
else
  PREFIX_ROOT="${PREFIX}"
  SETUP_OPTS=""
  OSX_OPTS=""
  # osx dylibs reference themselves via @rpath and rattler-build drops build_env rpaths, so add @loader_path (drop once ghc carries it in lib/settings)
  if [[ "${target_platform}" == osx-* ]]; then
    OSX_OPTS="--ghc-options=-optl-Wl,-rpath,@loader_path"
  fi
  LINK_OPTS="--enable-shared --enable-library-vanilla"
  # drop unused boot-lib NEEDED entries
  if [[ "${target_platform}" == linux-* ]]; then
    LINK_OPTS="${LINK_OPTS} --ghc-option=-optl-Wl,--as-needed"
  fi
fi

cp hackage-revision/vector.cabal vector.cabal

# drop sublibrary benchmarks-O2: not used by the main library (needs base, random, tasty)
awk '{ sub(/\r$/, "") } /^[^ \t]/ && !/^--/ {skip = (tolower($1) == "library" && $2 == "benchmarks-O2")} !skip' vector.cabal > vector.cabal.tmp || { echo "awk failed dropping sublibrary benchmarks-O2" >&2; exit 1; }
mv vector.cabal.tmp vector.cabal

printf 'import Distribution.Simple\nmain = defaultMain\n' > Setup.hs
# compiled Setup: osx ghc ships no runghc; non-unix runghc crashes in the RTS interpreter
# shellcheck disable=SC2086
ghc --make -O0 ${SETUP_OPTS} -outputdir setup-build Setup.hs -o Setup
# no --with-gcc: ghc settings pass clang-style --target= flags that gcc rejects; use ghc's own C compiler

# haskell-primitive and haskell-vector-stream (host deps) registered their confs here;
# no package.cache is shipped, so recache (removed again below, it must not end up in this package)
DB="${PREFIX_ROOT}/lib/haskell/package.conf.d"
ghc-pkg recache --package-db="${DB}"

# shellcheck disable=SC2086
# strip shared libs (cabal default leaves them unstripped)
# manual cabal flags pinned explicitly so builds stay portable
# in-PR deps must come from the host db as installed packages, never private builds
./Setup configure \
  --prefix="${PREFIX_ROOT}" \
  --libdir="${PREFIX_ROOT}/lib/haskell" \
  --libsubdir='$abi/$libname' \
  --dynlibdir="${PREFIX_ROOT}/lib/haskell/\$abi" \
  --package-db=clear --package-db=global --package-db="${DB}" \
  -f BoundsChecks -f-UnsafeChecks -f-InternalChecks -f-Wall \
  --enable-library-stripping \
  ${LINK_OPTS} \
  ${OSX_OPTS}

./Setup build -v1
./Setup copy
./Setup register --gen-pkg-config=vector.conf

# relocatable conf: Cabal --enable-relocatable rejects ghc boot pkgs outside PREFIX, so rewrite paths to ${pkgroot}
if [[ -d vector.conf ]]; then
  CONFS=(vector.conf/*.conf)
else
  CONFS=(vector.conf)
fi
# non-unix: backslash forms of the prefixes, for the leftover-path check
# non-unix: catch-all for remaining Library paths (e.g. default data-dir)
EXTRA_SED=()
if [[ "${target_platform}" == win-* ]]; then
  if command -v cygpath > /dev/null 2>&1; then
    PREFIX_BS=$(cygpath -w "${PREFIX}")
    BUILD_PREFIX_BS=$(cygpath -w "${BUILD_PREFIX}")
    PREFIX_M=$(cygpath -m "${PREFIX}")
    BUILD_PREFIX_M=$(cygpath -m "${BUILD_PREFIX}")
  else
    PREFIX_BS=$(printf '%s' "${PREFIX}" | sed 's|/|\\|g')
    BUILD_PREFIX_BS=$(printf '%s' "${BUILD_PREFIX}" | sed 's|/|\\|g')
    PREFIX_M="${PREFIX}"
    BUILD_PREFIX_M="${BUILD_PREFIX}"
  fi
  # non-unix: mixed-form (D:/...) prefix root, matches the separator-normalised conf lines
  PREFIX_ROOT_M="${PREFIX_M}/Library"
  EXTRA_SED=(
    -e "s|${PREFIX_ROOT_M}/lib/haskell|\${pkgroot}|g"
    -e "s|${PREFIX_ROOT_M}/share|\${pkgroot}/../../share|g"
    -e "s|${PREFIX_ROOT_M}/lib|\${pkgroot}/..|g"
    -e "s|${PREFIX_ROOT_M}/include|\${pkgroot}/../../include|g"
    -e "s|${PREFIX_ROOT_M}/|\${pkgroot}/../../|g"
  )
  export PREFIX PREFIX_BS BUILD_PREFIX BUILD_PREFIX_BS PREFIX_M BUILD_PREFIX_M
fi
for f in "${CONFS[@]}"; do
  # non-unix debug aid: show raw path fields
  if [[ "${target_platform}" == win-* ]]; then
    grep -n -e Library "${f}" >&2 || true
  fi
  # drop haddock-* fields together with their indented continuation lines
  awk '/^[^ \t]/{skip = ($0 ~ /^haddock-/)} !skip' "${f}" > "${f}.tmp" || { echo "awk failed stripping haddock fields" >&2; exit 1; }
  mv "${f}.tmp" "${f}"
  if [[ "${target_platform}" == win-* ]]; then
    # non-unix: normalise backslashes to "/" only on lines holding the prefix in any form
    awk '
      BEGIN {
        n = split(ENVIRON["PREFIX_BS"] "\n" ENVIRON["BUILD_PREFIX_BS"] "\n" ENVIRON["PREFIX_M"] "\n" ENVIRON["BUILD_PREFIX_M"] "\n" ENVIRON["PREFIX"] "\n" ENVIRON["BUILD_PREFIX"], needles, "\n")
      }
      {
        hit = 0
        for (i = 1; i <= n; i++) if (needles[i] != "" && index($0, needles[i])) hit = 1
        if (hit) gsub(/\\/, "/")
        print
      }
    ' "${f}" > "${f}.tmp" || { echo "awk failed normalising separators" >&2; exit 1; }
    mv "${f}.tmp" "${f}"
  fi
  sed -i \
    -e "s|${PREFIX_ROOT}/lib/haskell|\${pkgroot}|g" \
    -e "s|${PREFIX_ROOT}/share|\${pkgroot}/../../share|g" \
    -e "s|${PREFIX_ROOT}/lib|\${pkgroot}/..|g" \
    -e "s|${PREFIX_ROOT}/include|\${pkgroot}/../../include|g" \
    ${EXTRA_SED[@]+"${EXTRA_SED[@]}"} \
    "${f}"
  if grep -nE "${PREFIX}|${BUILD_PREFIX}" "${f}"; then echo "absolute path left in conf"; exit 1; fi
  # non-unix: also catch the backslash and mixed forms of the prefixes
  if [[ "${target_platform}" == win-* ]]; then
    if grep -nF -e "${PREFIX_BS}" -e "${BUILD_PREFIX_BS}" -e "${PREFIX_M}" -e "${BUILD_PREFIX_M}" "${f}"; then echo "backslash absolute path left in conf"; exit 1; fi
  fi
done

mkdir -p "${DB}"
if [[ -d vector.conf ]]; then
  cp vector.conf/*.conf "${DB}/"
else
  cp vector.conf "${DB}/vector-${HS_VERSION}.conf"
fi

# no package.cache shipped: avoids clobbering between lib packages
rm -f "${PREFIX_ROOT}/lib/haskell/package.cache" "${PREFIX_ROOT}/lib/haskell/package.cache.lock"
rm -f "${DB}/package.cache" "${DB}/package.cache.lock"
rm -rf "${PREFIX_ROOT}/share/doc"

# host ghc's post-link regenerates its package.cache; never ship it
rm -f "${PREFIX_ROOT}"/lib/ghc-*/lib/package.conf.d/package.cache "${PREFIX_ROOT}"/lib/ghc-*/lib/package.conf.d/package.cache.lock
