#!/usr/bin/env bash
set -euxo pipefail

# 1. With no namelists, jules.exe must start (so it links and loads netCDF) and
#    report the missing namelist cleanly.
mkdir empty
cd empty
if jules.exe > out.txt 2>&1; then
  echo "jules.exe unexpectedly succeeded without namelists"
  exit 1
fi
cat out.txt
# Open MPI can kill the job before the error message is flushed, leaving only
# its MPI_ABORT banner.
grep -Eq "jules_prnt_control.nml|MPI_ABORT" out.txt
cd ..

# 2. Smoke run: one point (Loobos, from upstream's loobos_crm1_traitF namelists
#    rendered with `rose app-run`), six 30-minute timesteps, driven by the
#    8-record forcing file next to the namelists.
cp -r smoke run
cd run
mkdir -p output
export OMP_NUM_THREADS=2
rose-run jules.exe > run.txt 2>&1 || { cat run.txt; exit 1; }
cat run.txt
grep -q "Running JULES in" run.txt
ls output
ls output | grep -q "smoke"
