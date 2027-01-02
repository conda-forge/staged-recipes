# Stand-in for upstream's protoc-runner helper, which ships its own protoc
# binary. Use the protoc from conda-forge's libprotobuf instead.
import shutil
from pathlib import Path


def get_protoc_path() -> Path:
    return Path(shutil.which("protoc"))
