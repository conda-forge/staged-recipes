#!/usr/bin/env bash
set -euxo pipefail

# run_guarded SECONDS OUTFILE CMD...: run CMD with stdin detached and output in
# OUTFILE, kill it after SECONDS (macOS has no `timeout`), and return its status.
# A hung MPI launch then fails in minutes instead of consuming the CI timeout.
run_guarded() {
  local limit=$1 out=$2
  shift 2
  "$@" > "${out}" 2>&1 < /dev/null &
  local pid=$!
  local i
  for ((i = 0; i < limit; i++)); do
    kill -0 "${pid}" 2> /dev/null || break
    sleep 1
  done
  if kill -0 "${pid}" 2> /dev/null; then
    echo "TIMEOUT after ${limit} s: $*"
    cat "${out}"
    ps -ef | grep -E "jules|mpi|hydra|orted|prte|rose" | grep -v grep || true
    pkill -P "${pid}" || true
    kill "${pid}" || true
    return 124
  fi
  local status=0
  wait "${pid}" || status=$?
  return "${status}"
}

# 1. With no namelists, jules.exe must start (so it links and loads netCDF) and
#    report the missing namelist cleanly.
mkdir empty
cd empty
status=0
run_guarded 120 out.txt jules.exe || status=$?
cat out.txt
if [[ ${status} -eq 0 || ${status} -eq 124 ]]; then
  echo "jules.exe should have failed without namelists (status ${status})"
  exit 1
fi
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
run_guarded 300 run.txt rose-run jules.exe || { cat run.txt; exit 1; }
cat run.txt
grep -q "Running JULES in" run.txt
ls output
ls output | grep -q "smoke"
