#!/usr/bin/env fish

if set -q _CONDA_BACKUP_MA5_BASE
	set -gx MA5_BASE "$_CONDA_BACKUP_MA5_BASE"
	set -e _CONDA_BACKUP_MA5_BASE
else
	set -e MA5_BASE
end
