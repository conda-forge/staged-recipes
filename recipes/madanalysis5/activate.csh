#!/usr/bin/env csh

if ($?MA5_BASE) then
	setenv _CONDA_BACKUP_MA5_BASE "${MA5_BASE}"
endif

# Why MA5_BASE is set: see activate.sh (installed as madanalysis5-activate.sh)
setenv MA5_BASE "${CONDA_PREFIX}/lib/madanalysis5"
