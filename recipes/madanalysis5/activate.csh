#!/usr/bin/env csh

if ($?MA5_BASE) then
	setenv _CONDA_BACKUP_MA5_BASE "${MA5_BASE}"
endif

# The SampleAnalyzer C++ kernel reads MA5_BASE with std::getenv and does not
# check the result, so analysis executables run outside a ma5 session (e.g.
# expert mode) need it. ma5 itself sets it to the same value when it starts.
setenv MA5_BASE "${CONDA_PREFIX}/lib/madanalysis5"
