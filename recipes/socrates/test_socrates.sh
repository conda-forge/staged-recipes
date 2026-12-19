#!/usr/bin/env bash
set -euxo pipefail

# activate.d must have set the environment SOCRATES's scripts expect.
test -d "${RAD_BIN}"
test -d "${RAD_SCRIPT}"
test -f "${RAD_DATA}/spectra/ga9/sp_sw_ga9"
command -v l_run_cdf
command -v Cl_run_cdf

# Use a deliberately long RAD_DIR/RAD_DATA (over 200 characters; conda prefixes
# on HPC systems are often this long). Upstream read file names into 80-character
# variables; patch 0003 widens them.
seg=$(printf 'a%.0s' $(seq 1 120))
long="$(mktemp -d /tmp/socXXXXXX)/${seg}/${seg}"
mkdir -p "${long}"
ln -s "${RAD_DIR}" "${long}/rad"
export RAD_DIR="${long}/rad"
export RAD_BIN="${RAD_DIR}/bin"
export RAD_SCRIPT="${RAD_DIR}/sbin"
export RAD_DATA="${RAD_DIR}/data"
test "${#RAD_DATA}" -gt 200

cp -R examples work
cd work

if [[ "$(uname)" != "Darwin" ]]; then
  # Upstream's own regression suite: it compares against known-good output in
  # the examples tree and runs the whole tool chain (the runes interface, the
  # netCDF and CDL drivers, scattering/correlated-k/prep tools, flexchem).
  bash quick_tests
  exit 0
fi

# On macOS the output of two sections differs from the known-good files in the
# last digits (they are compared bit for bit), so those only have to run.
# Everything else is the same as quick_tests. The CDL scripts need GNU getopt,
# which the util-linux run dependency provides.
rc=0
getopt -T || rc=$?
test "${rc}" -eq 4  # GNU getopt
err=0
run() { (cd "$(dirname "$1")" && "./$(basename "$1")") || err=1; }
run_lenient() { (cd "$(dirname "$1")" && "./$(basename "$1")") || true; }

run runes/run_me
run runes_nc/run_me
run raw_input/run_me
run aer_cmp/run27
run netcdf/7460_28/run_me
run netcdf/CIRC_case6/run_me
run netcdf/CIRC_case6/run_me_sph
run sp_uv/run_me
run netcdf/mcica/run_me
run_lenient prep_data/run_me
run prsc/run_me
run rc3/run_rc3
run_lenient corr_k/run_me
run flexchem/run_me
run cdl/run_me
exit "${err}"
