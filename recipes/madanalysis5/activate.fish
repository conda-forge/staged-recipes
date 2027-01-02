#!/usr/bin/env fish

if set -q MA5_BASE
	set -gx _CONDA_BACKUP_MA5_BASE "$MA5_BASE"
end

# Why MA5_BASE is set: see activate.sh (installed as madanalysis5-activate.sh)
set -gx MA5_BASE "$CONDA_PREFIX/lib/madanalysis5"
