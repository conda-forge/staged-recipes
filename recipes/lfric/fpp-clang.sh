#!/usr/bin/env bash
# Fortran preprocessor for macOS, where conda-forge's C preprocessor is
# clang's. LFRic calls $FPP the way it calls GNU cpp:
#
#   $FPP [options] in.F90            (to stdout; dependency analyser)
#   $FPP [options] -o out.f90 in.F90
#   $FPP [options] in.X90 out.x90    (GNU cpp's positional output file)
#
# clang-cpp picks the language from the extension and rejects .F90, and it
# has no positional output file. So force C mode and turn a second positional
# argument into -o. Traditional mode, as on linux, keeps Fortran's // and
# apostrophes intact.
set -euo pipefail

opts=()
files=()
expect_value=0
for arg in "$@"; do
  if [[ ${expect_value} == 1 ]]; then
    opts+=("${arg}")
    expect_value=0
  elif [[ "${arg}" == -o || "${arg}" == -I || "${arg}" == -D ]]; then
    opts+=("${arg}")
    expect_value=1
  elif [[ "${arg}" == -* ]]; then
    opts+=("${arg}")
  else
    files+=("${arg}")
  fi
done

if [[ ${#files[@]} -eq 2 ]]; then
  opts+=(-o "${files[1]}")
  files=("${files[0]}")
fi

exec "${LFRIC_CLANG_CPP}" -traditional-cpp -x c "${opts[@]}" "${files[@]}"
