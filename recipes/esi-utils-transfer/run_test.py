"""Exercise an installed sender without external transfer services."""

from importlib.metadata import version
import os
from pathlib import Path
from tempfile import TemporaryDirectory

from esi_utils_transfer.factory import get_sender_class

assert version("esi-utils-transfer") == os.environ["PKG_VERSION"]
with TemporaryDirectory() as temporary:
    directory = Path(temporary)
    source = directory / "input.txt"
    source.write_text("conda package transfer check\n")
    destination = directory / "received"
    sender = get_sender_class("copy")(
        properties={"remote_directory": str(destination)},
        local_files=[str(source)],
    )
    count, message = sender.send()
    assert count == 1, message
    assert (destination / source.name).read_bytes() == source.read_bytes()
