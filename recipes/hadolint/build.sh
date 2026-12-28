set -euxo pipefail

# env from recipe.yaml: PREFIX_SUBDIR (empty on unix; rattler-build drops empty values), IS_UNIX
PREFIX_SUBDIR="${PREFIX_SUBDIR:-}"

# non-unix: cabal needs a writable home
if [[ -n "${PREFIX_SUBDIR}" ]]; then
  mkdir -p "${USERPROFILE}/AppData/Roaming" "${USERPROFILE}/AppData/Local"
fi

# offline cabal home, no package repository configured
export CABAL_DIR="${SRC_DIR}/.cabal-home"
mkdir -p "${CABAL_DIR}"
printf 'jobs: $ncpus\n' > "${CABAL_DIR}/config"

# apply Hackage metadata revisions over the vendored sdist .cabal files
shopt -s nullglob
for rev in revisions/*.cabal; do
  nv="$(basename "${rev}" .cabal)"
  pkg="${nv%-*}"
  cp "${rev}" "deps/${nv}/${pkg}.cabal"
done
shopt -u nullglob

# collect licenses of all vendored packages into ./third-party-licenses (work dir)
# (packaged via about.license_file): files named by license-file(s) in the
# .cabal, else any top-level LICENSE/LICENCE/COPYING/COPYRIGHT file, else fail
lic_root="third-party-licenses"
mkdir -p "${lic_root}"
shopt -s nullglob nocaseglob
lic_count=0
for dep in deps/*/; do
  dep="${dep%/}"
  name="$(basename "${dep}")"
  cabal_file=""
  for c in "${dep}"/*.cabal; do cabal_file="${c}"; break; done
  if [[ -z "${cabal_file}" ]]; then
    echo "ERROR: no .cabal file in ${dep}" >&2
    exit 1
  fi
  # field values: same line plus more-indented continuation lines, split on
  # commas and whitespace
  declared="$(awk '
    function ind(s) { match(s, /^[ \t]*/); return RLENGTH }
    {
      line = $0
      sub(/\r$/, "", line)
      if (infield) {
        if (line ~ /^[ \t]*$/ || line ~ /^[ \t]*--/) next
        if (ind(line) > fi) { out = out " " line; next }
        infield = 0
      }
      if (tolower(line) ~ /^[ \t]*license-files?[ \t]*:/) {
        fi = ind(line); infield = 1
        sub(/^[^:]*:/, "", line); out = out " " line
      }
    }
    END { gsub(/[,"\047]/, " ", out); print out }
  ' "${cabal_file}")"
  dest="${lic_root}/${name}"
  found=0
  for f in ${declared}; do
    if [[ "${f}" != *..* && -f "${dep}/${f}" ]]; then
      mkdir -p "${dest}/$(dirname "${f}")"
      cp "${dep}/${f}" "${dest}/${f}"
      found=1
    fi
  done
  if [[ "${found}" == "0" ]]; then
    for f in "${dep}"/LICENSE* "${dep}"/LICENCE* "${dep}"/COPYING* "${dep}"/COPYRIGHT*; do
      if [[ -f "${f}" ]]; then
        mkdir -p "${dest}"
        cp "${f}" "${dest}/"
        found=1
      fi
    done
  fi
  if [[ "${found}" == "0" ]]; then
    echo "ERROR: no license file found for vendored package ${name}" >&2
    exit 1
  fi
  lic_count=$((lic_count + 1))
done
shopt -u nullglob nocaseglob
echo "packaged licenses for ${lic_count} vendored packages"

# linux only: Template Haskell / GHCi loads package unix, whose conf has
# extra-libraries: rt util dl pthread. The interpreter would dlopen the glibc
# 2.17 sysroot librt/libdl on a newer host glibc and fail with
# "GLIBC_PRIVATE not found". A non-empty extra-ghci-libraries makes GHCi load
# only those and take rt/dl/pthread from the running process (same fix as
# ghc-bootstrap 9.6.7 b9). Runs after the revision copy above so it is not
# overwritten. If unix's extra-libraries come from a configure buildinfo, the
# .cabal field still applies, as cabal merges buildinfo with the .cabal.
if [[ "${IS_UNIX:-0}" == "1" && "$(uname -s)" == "Linux" ]]; then
  unix_cabal="$(echo deps/unix-*/unix.cabal)"
  if [[ ! -f "${unix_cabal}" ]]; then
    echo "ERROR: vendored unix.cabal not found (deps/unix-*/unix.cabal)" >&2
    exit 1
  fi
  if ! grep -q '^ *extra-ghci-libraries:' "${unix_cabal}"; then
    # insert right after the library stanza header, matching field indentation
    sed -i '/^library[[:space:]]*$/a\    extra-ghci-libraries: util' "${unix_cabal}"
  fi
  if ! grep -q '^ *extra-ghci-libraries: *util' "${unix_cabal}" \
     || ! grep -q '^library[[:space:]]*$' "${unix_cabal}"; then
    echo "ERROR: failed to add extra-ghci-libraries to ${unix_cabal}" >&2
    exit 1
  fi
fi

# the sdist ships its own freeze file; ours (in cabal.project) replaces it
rm -f cabal.project.freeze
cp "${RECIPE_DIR}/cabal.project.in" cabal.project

# non-unix: ghc windres wrapper mangles manifest paths
if [[ -n "${PREFIX_SUBDIR}" ]]; then
  printf '\npackage *\n  ghc-options: -fno-embed-manifest\n' >> cabal.project
fi

mkdir -p "${PREFIX}${PREFIX_SUBDIR}/bin"
cabal --offline install exe:hadolint \
  -w "$(command -v ghc)" \
  --install-method=copy \
  --installdir="${PREFIX}${PREFIX_SUBDIR}/bin" \
  --overwrite-policy=always \
  -j"${CPU_COUNT:-1}"
