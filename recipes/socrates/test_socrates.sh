#!/usr/bin/env bash
set -euxo pipefail

# activate.d must have set the environment SOCRATES's scripts expect.
test -d "${RAD_BIN}"
test -d "${RAD_SCRIPT}"
test -f "${RAD_DATA}/spectra/ga9/sp_sw_ga9"
command -v l_run_cdf
command -v Cl_run_cdf

# Upstream's own regression suite: it compares against known-good output in the
# examples tree and runs the whole tool chain (the runes interface, the netCDF
# and CDL drivers, scattering/correlated-k/prep tools, flexchem).
# Upstream's tools read file names into 80-character variables, and the
# examples pass them $RAD_DATA/..., so a long environment prefix breaks them
# ("This file does not exist", then an endless prompt loop). Use a short path.
short=$(mktemp -d /tmp/socXXXXXX)
ln -s "${RAD_DATA}" "${short}/d"
export RAD_DATA="${short}/d"

cp -R examples work
cd work
# (A wrapper that cannot read its input loops forever, hence the timeout.)
timeout 1500 bash quick_tests
