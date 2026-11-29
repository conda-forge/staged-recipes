#!/bin/sh
# Equivalent of upstream's set_rad_env, which build_code writes with the build
# directory baked in. The data directory comes from the socrates-data package.
export RAD_DIR="${CONDA_PREFIX}/libexec/socrates"
export RAD_BIN="${RAD_DIR}/bin"
export RAD_DATA="${RAD_DIR}/data"
export RAD_SCRIPT="${RAD_DIR}/sbin"
export LOCK_FILE="radiation_code.lock"
export PATH="${RAD_BIN}:${RAD_SCRIPT}:${PATH}"
export MANPATH="${RAD_DIR}/man:${MANPATH:-}"
export PYTHONPATH="${RAD_DIR}/python${PYTHONPATH:+:${PYTHONPATH}}"
