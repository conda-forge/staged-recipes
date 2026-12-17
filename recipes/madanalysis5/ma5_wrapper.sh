#!/bin/sh
# Installed as $PREFIX/bin/ma5.
#
# MadAnalysis 5's own bin/ma5 starts with '#!/usr/bin/env python3', which runs
# the first python3 on PATH. That is a different Python, without the packages
# MadAnalysis 5 needs, if the environment isn't activated or another directory
# comes first on PATH. MadAnalysis 5 also calls make and other programs by
# their bare names, so the environment has to come first on PATH for them as
# well. bin/ma5 sets MA5_BASE itself. The build script writes the absolute
# prefix below, which conda relocates at install time.
#
# Don't end PATH with ':' if it is empty, which would add the current directory
PATH="@PREFIX@/bin${PATH:+:${PATH}}" exec "@PREFIX@/bin/python" "@PREFIX@/lib/madanalysis5/bin/ma5" "$@"
