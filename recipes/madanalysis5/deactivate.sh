#!/usr/bin/env bash

# reinstate the backup from outside the environment
if [[ -n "${_CONDA_BACKUP_MA5_BASE+x}" ]]; then
    export MA5_BASE="${_CONDA_BACKUP_MA5_BASE}"
    unset _CONDA_BACKUP_MA5_BASE
# no backup, just unset
else
    unset MA5_BASE
fi
