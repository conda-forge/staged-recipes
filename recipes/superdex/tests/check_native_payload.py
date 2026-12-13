"""Payload check for one package's `_native/` directory (path relative to site-packages).

1. Fails if the package bundles copies of libraries conda-forge provides (the wheel build's
   runtime-dependency copy): only SuperDex's own libraries and the vendored marl may live here.
2. dlopen()s every native file inside this Python process, after importing the modules named
   on the command line (so libraries of sibling packages, e.g. libmochi_physics from
   superdex-physics, are already loaded, exactly as at import time).

Usage: python check_native_payload.py <dir under site-packages> [module-to-import ...]
"""
import ctypes
import importlib
import pathlib
import re
import sys
import sysconfig

native = pathlib.Path(sysconfig.get_paths()["purelib"]) / sys.argv[1]
assert native.is_dir(), f"missing {native}"
files = sorted(p.name for p in native.iterdir())
print(native, "->", files)

allowed = re.compile(
    r"^(lib(mochi_[a-z_]+|superdex_[a-z_]+|marl)(_double)?\.so(\.[0-9a-z.\-]+)?"
    r"|(mochi_[a-z_]+|superdex_[a-z_]+)(_double)?\.abi3\.so)$"
)
unexpected = [f for f in files if not allowed.match(f)]
assert not unexpected, f"bundled third-party files in {native}: {unexpected}"
assert any(f.endswith(".abi3.so") for f in files), "no abi3 extension module"

for module in sys.argv[2:]:
    importlib.import_module(module)
for f in files:
    ctypes.CDLL(str(native / f))  # raises OSError naming any unresolved dependency
print("payload OK:", len(files), "files, all load")
