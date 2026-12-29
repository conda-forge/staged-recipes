"""Installed native smoke test: no database, compiler, wheel or source checkout."""
import importlib.metadata
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

for key in list(os.environ):
    if key.startswith(("CHIANTI_TOOLS_", "DYLD_", "LD_")) or key in ("PYTHONPATH", "PYTHONHOME", "XUVTOP"):
        os.environ.pop(key, None)
os.environ.update(CHIANTI_TOOLS_NO_PROMPT="1", OPENBLAS_NUM_THREADS="1")

import numpy as np
import chianti_tools as ct
from chianti_tools import cie, pie, cpp_backend, f90_backend
from chianti_tools.solver import _solve_populations_numpy_from_rates

assert ct.__version__ == importlib.metadata.version("chianti-tools") == sys.argv[1]
assert importlib.metadata.metadata("chianti-tools")["License-Expression"] == "GPL-3.0-only"
p = Path(ct.__file__).resolve().parent
assert p.is_relative_to(Path(sys.prefix).resolve()), p
assert (p / "atomic/auger/table2").is_file()
status = ct.compiled_backend_status()
assert set(status) == {"cpp", "f90", "pie"}
for backend in status.values():
    assert backend["usable"] and Path(backend["path"]).resolve().is_relative_to(p), backend
matrix = np.array([[0., 2., 0.], [1., 0., 3.], [.5, 4., 0.]])
ref = _solve_populations_numpy_from_rates(matrix)
assert np.isfinite(ref).all() and np.isclose(ref.sum(), 1.)
for module in (cpp_backend, f90_backend):
    np.testing.assert_allclose(module.solve_populations_from_rates(matrix), ref, rtol=1e-11, atol=1e-13)
rates = pie.load_atomic_rate_data(p / "atomic")
assert rates is not None and cie.default_atomic_path().is_dir()
args = dict(teff=103000., te=11300., ne=1800., n_h=1800., rate_data=rates)
reference = pie.HHeOPIEBackend(**args, backend="python").fractions_for(-3.5, ["H", "He", "O"])
cpp = pie.HHeOPIEBackend(**args, backend="cpp")
actual = cpp.fractions_for(-3.5, ["H", "He", "O"])
assert cpp.cpp_eval_count > 0
for key in reference:
    np.testing.assert_allclose(list(actual[key].values()), list(reference[key].values()), rtol=1e-11, atol=1e-13)
with tempfile.TemporaryDirectory() as tmp:
    doctor = subprocess.run([sys.executable, "-m", "chianti_tools.cli", "doctor", "--json"],
                            cwd=tmp, capture_output=True, text=True, check=True)
    assert json.loads(doctor.stdout)["usable"]
print("PASS: installed C++ CEL, Fortran CEL and C++ PIE, no external data")
