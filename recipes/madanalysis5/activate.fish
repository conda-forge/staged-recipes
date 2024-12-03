#!/usr/bin/env fish

if set -q MA5_BASE
	set -gx _CONDA_BACKUP_MA5_BASE "$MA5_BASE"
end

# The SampleAnalyzer C++ kernel reads MA5_BASE with std::getenv and does not
# check the result, so analysis executables run outside a ma5 session (e.g.
# expert mode) need it. ma5 itself sets it to the same value when it starts.
set -gx MA5_BASE "$CONDA_PREFIX/lib/madanalysis5"
