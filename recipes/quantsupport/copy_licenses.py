"""Include the Rust dependency notices that cargo-bundle-licenses misses."""

import json
import shutil
import subprocess
from pathlib import Path

metadata = subprocess.check_output(
    ["cargo", "metadata", "--locked", "--format-version", "1"]
)
crates = {
    package["name"]: Path(package["manifest_path"]).parent
    for package in json.loads(metadata)["packages"]
}

# Several crates from the Wasmtime workspace omit its shared license file.
shutil.copyfile(crates["cranelift-codegen"] / "LICENSE", "WASMTIME-LICENSE")
# Include the Joe and Kuo direction-number notice alongside the crate licenses.
shutil.copytree(crates["sobol_burley"] / "licenses", "sobol-licenses")
