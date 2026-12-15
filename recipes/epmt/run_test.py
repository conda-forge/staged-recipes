from importlib.metadata import version
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
from unittest.mock import patch

import epmt.epmt_settings as settings
from epmt.epmt_cmds import epmt_run, verify_install_prefix
from epmt.epmtlib import get_username


cli_version = subprocess.check_output(["epmt", "--version"], text=True).strip()
assert cli_version == f"EPMT {version('epmt')}", f"Unexpected CLI version: {cli_version!r}"
for args in (["--help"], ["run", "--help"], ["submit", "--help"]):
    subprocess.run(["epmt", *args], check=True)

subprocess.run(
    [
        sys.executable,
        "-m",
        "pytest",
        "-q",
        "--pyargs",
        "epmt.test.test_settings",
        "epmt.test.test_lib",
        "epmt.test.test_db_schema",
    ],
    check=True,
)

# Avoid epmt check's host-specific perf-counter checks and shared /tmp/epmt.
assert verify_install_prefix(), "The packaged papiex libraries were not found"
with TemporaryDirectory(prefix="epmt-recipe-") as tmp:
    jobid = "12345"
    with patch.object(settings, "epmt_output_prefix", tmp + "/"), patch.dict(
        os.environ, {"SLURM_JOB_ID": jobid}
    ):
        assert epmt_run(["/bin/echo", "epmt-recipe-test"], wrapit=True) == 0
    jobdir = Path(tmp) / get_username() / jobid
    data = list(jobdir.glob("*-papiex.tsv"))
    headers = list(jobdir.glob("*-papiex-header.tsv"))
    assert data and headers, "papiex did not produce collated TSV data and headers"
    assert all(p.stat().st_size > 0 for p in data + headers)
    assert (jobdir / "job_metadata").is_file(), "Job stop metadata was not written"
