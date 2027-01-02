#!/usr/bin/env csh

if ($?_CONDA_BACKUP_MA5_BASE) then
	setenv MA5_BASE "${_CONDA_BACKUP_MA5_BASE}"
	unsetenv _CONDA_BACKUP_MA5_BASE
else
	unsetenv MA5_BASE
endif
