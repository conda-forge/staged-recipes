#!/usr/bin/env bash
# Usage: build.sh <opam package>
set -euxo pipefail

# dune's shared cache breaks on non-unix (mkdir_p on a mixed-slash cache root); keep builds hermetic.
export DUNE_CACHE=disabled

pkg="$1"

if [[ "${target_platform:-}" == win-* ]]; then
  prefix="${PREFIX}/Library"
  sep=';'
else
  prefix="${PREFIX}"
  sep=':'
fi
# Host libs live in ${prefix}/lib/ocaml; non-unix activation only lists BUILD_PREFIX.
export OCAMLPATH="${prefix}/lib/ocaml${OCAMLPATH:+${sep}${OCAMLPATH}}"

dune build -p "${pkg}" --profile=release -j "${CPU_COUNT:-1}" @install
touch .install-start
dune install "${pkg}" --prefix="${prefix}" \
  --libdir="${prefix}/lib/ocaml" \
  --docdir="${prefix}/share/doc" \
  --mandir="${prefix}/share/man"

# ocamlopt leaves the build-tree output path as the install name of plugins and stubs.
# The marker skips host packages, whose files may be hardlinks into the package cache.
if [[ "${target_platform:-}" == osx-* ]]; then
  find "${prefix}/lib/ocaml" -type f \( -name '*.cmxs' -o -name '*.so' \) -newer .install-start |
    while IFS= read -r lib; do
      "${INSTALL_NAME_TOOL:-install_name_tool}" -id "@rpath/${lib#"${prefix}/lib/"}" "${lib}"
    done
fi
