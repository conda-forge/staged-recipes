#!/usr/bin/env bash

# preserve the existing setting
if [[ -n "${MA5_BASE+x}" ]]; then
    export _CONDA_BACKUP_MA5_BASE="${MA5_BASE}"
fi

# An analysis compiled and run outside a ma5 session (e.g. in expert mode)
# needs MA5_BASE: the Makefile that MA5 writes takes its paths from it, and the
# SampleAnalyzer C++ kernel reads it with std::getenv without checking the
# result. Setting it here means users don't have to source the setup.sh that MA5
# writes next to the analysis. ma5 itself sets it to the same value when it
# starts.
export MA5_BASE="${CONDA_PREFIX}/lib/madanalysis5"
