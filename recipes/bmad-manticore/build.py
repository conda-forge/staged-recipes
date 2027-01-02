"""Build script of the packages that hold one BMad module. The recipe says what the package is, in the MODULE_* variables.

It runs unchanged on unix and Windows, and one build serves every platform: the command is written for both.
"""

import json
import os
import shutil
from pathlib import Path

prefix, recipe, name = Path(os.environ["PREFIX"]), Path(os.environ["RECIPE_DIR"]), os.environ["PKG_NAME"]
command = f"{name}-install"
share = prefix / "share" / name
share.mkdir(parents=True)

for item in os.environ.get("MODULE_SHIPS", "").split():
    target = share / item
    target.parent.mkdir(parents=True, exist_ok=True)
    if Path(item).is_dir():
        shutil.copytree(item, target, ignore=shutil.ignore_patterns("__pycache__"))
    else:
        shutil.copy(item, target)

module = {
    "command": command,
    "title": os.environ["MODULE_TITLE"],
    "version": os.environ["PKG_VERSION"],
    # Where its skills come from: GitHub at a commit, or else the `skills` folder of this package.
    "source": os.environ.get("MODULE_SOURCE", ""),
}
(share / "module.json").write_text(json.dumps(module, indent=2) + "\n", encoding="utf-8")
shutil.copy(recipe / "install.mjs", share / "install.mjs")

unix = prefix / "bin" / command
unix.parent.mkdir(exist_ok=True)
unix.write_bytes(f'#!/bin/sh\nexec node "$(dirname "$0")/../share/{name}/install.mjs" "$@"\n'.encode())
unix.chmod(0o755)
windows = prefix / "Scripts" / f"{command}.bat"
windows.parent.mkdir(exist_ok=True)
windows.write_bytes(f'@node "%~dp0..\\share\\{name}\\install.mjs" %*\r\n'.encode())
