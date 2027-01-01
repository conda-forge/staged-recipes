# SPDX-FileCopyrightText: 2026 Jan Kleinert <jan.kleinert@dlr.de>
#
# SPDX-License-Identifier: MPL-2.0

"""Checks of the grunk conda package that need Python: one copy of grunk's libraries
(the environment's, not a bundled one) and plugins looked up in this environment."""

import os
import pathlib
import sys

import grunk

package_dir = pathlib.Path(grunk.__file__).parent
bundled = [p.name for p in package_dir.iterdir() if p.name.startswith(("libgrunk", "grunk_")) and p.suffix in (".so", ".dylib", ".dll")]
assert not bundled, f"grunk's libraries are bundled into the Python package: {bundled}"

base = pathlib.Path(sys.prefix) / ("Library" if os.name == "nt" else "")
expected = base / "share" / "grunk" / "plugins"
for name, directory in (("plugin_dir", grunk.plugin.plugin_dir()), ("default_plugin_dir", grunk.plugin.default_plugin_dir())):
    assert os.path.normcase(os.path.normpath(str(directory))) == os.path.normcase(os.path.normpath(str(expected))), (name, directory, expected)

state = grunk.state()
env = state.create_parametric_env()
env.eval("x = grunk.feature(20.) + grunk.feature(1.)")
assert env.get_feature("x").value().as_float() == 21.0
# An environment must not outlive its state: left to interpreter shutdown, the two are
# destroyed in arbitrary order, which currently crashes (a grunk bug, not a packaging one).
del env
del state
print("grunk conda package OK:", grunk.__version__, grunk.plugin.abi())
