"""Check installed resources, entry points, and offline command startup."""

from importlib.metadata import distribution
from importlib.resources import files
import json
import os
from pathlib import Path
import subprocess
import sysconfig
from tempfile import TemporaryDirectory

import rasterio

package = distribution("shakemap-modules")
assert package.version == os.environ["PKG_VERSION"]
data = files("shakemap_modules").joinpath("data")
for name in ("model.conf", "modules.conf", "products.conf", "modelspec.conf"):
    assert data.joinpath(name).is_file(), name
catalog = data.joinpath("config_baselines", "catalog.json")
assert json.loads(catalog.read_text())

entry_points = {
    entry.name: entry
    for entry in package.entry_points
    if entry.group == "console_scripts"
}
assert len(entry_points) == 26
scripts = Path(sysconfig.get_path("scripts"))
commands = {}
for name, entry in entry_points.items():
    command = scripts / (name + (".exe" if os.name == "nt" else ""))
    assert command.is_file(), f"Missing installed command: {name}"
    commands[name] = str(command)
    assert callable(entry.load()), name

with rasterio.Env() as environment:
    assert "netCDF" in environment.drivers()

with TemporaryDirectory() as temporary:
    environment = os.environ.copy()
    environment["MPLBACKEND"] = "Agg"
    environment["MPLCONFIGDIR"] = str(Path(temporary) / "matplotlib")
    environment["NUMBA_CACHE_DIR"] = str(Path(temporary) / "numba")
    for name in (
        "model",
        "mapping",
        "plotatten",
        "plotregr",
        "select",
        "transfer_scp",
    ):
        result = subprocess.run(
            [commands[name], "--help"],
            capture_output=True,
            text=True,
            env=environment,
            timeout=120,
        )
        assert result.returncode == 0, result.stdout + result.stderr
        assert "usage:" in result.stdout.lower(), name
